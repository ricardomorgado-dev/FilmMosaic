using System.Security.Claims;
using FilmMosaic.Data;
using FilmMosaic.Models;
using FilmMosaic.Models.Api;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FilmMosaic.Controllers.Api;

[ApiController]
[Route("api/viewing")]
[Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
public class ViewingApiController : ControllerBase
{
    private readonly ApplicationDbContext _db;
    private readonly string _videoStoragePath;

    public ViewingApiController(
        ApplicationDbContext db,
        IConfiguration configuration)
    {
        _db = db;
        _videoStoragePath = configuration["VideoStorage:Path"] ?? "/app/videos";
    }

    [HttpPost("{imdbId}/start")]
    public async Task<ActionResult<StartViewingResponse>> StartViewing(
        string imdbId,
        CancellationToken ct)
    {
        var userId = GetUserId();

        var movie = await _db.Movies
            .FirstOrDefaultAsync(m => m.ImdbId == imdbId, ct);

        if (movie == null)
        {
            return NotFound(new { message = "Movie not found in catalog." });
        }

        var userTier = await GetUserSubscriptionTier(userId, ct);

        if (userTier < movie.MinimumSubscriptionTier)
        {
            return StatusCode(
                StatusCodes.Status403Forbidden,
                new
                {
                    message = $"This movie requires a {movie.MinimumSubscriptionTier} subscription.",
                    requiredTier = movie.MinimumSubscriptionTier.ToString(),
                    currentTier = userTier.ToString()
                });
        }

        /*
         * Each user keeps one active viewing-history record per movie.
         *
         * Older versions created a new row every time playback opened, which
         * resulted in duplicate cards in the history UI. This first looks for
         * the most recently watched matching row and reuses it.
         */
        var item = await _db.ViewingHistoryItems
            .Where(history => history.UserId == userId && history.MovieId == movie.Id)
            .OrderByDescending(history => history.LastWatchedAtUtc)
            .FirstOrDefaultAsync(ct);

        var resumePositionSeconds = 0;

        if (item == null)
        {
            item = new ViewingHistoryItem
            {
                UserId = userId,
                MovieId = movie.Id,
                StartedAtUtc = DateTime.UtcNow,
                LastWatchedAtUtc = DateTime.UtcNow
            };

            _db.ViewingHistoryItems.Add(item);
        }
        else
        {
            // A completed movie starts again from the beginning. An unfinished
            // movie retains its saved position so the player can resume.
            if (item.Completed)
            {
                item.PositionSeconds = 0;
                item.DurationSeconds = null;
                item.Completed = false;
            }
            else
            {
                resumePositionSeconds = Math.Max(0, item.PositionSeconds);
            }

            item.LastWatchedAtUtc = DateTime.UtcNow;
        }

        movie.ViewCount += 1;

        await _db.SaveChangesAsync(ct);

        return Ok(new StartViewingResponse
        {
            HistoryId = item.Id,
            MovieId = movie.Id,
            ImdbId = movie.ImdbId,
            ViewCount = movie.ViewCount,
            ResumePositionSeconds = resumePositionSeconds
        });
    }

    [HttpGet("{imdbId}/sources")]
    public async Task<ActionResult<List<VideoSourceResponse>>> GetAvailableSources(
        string imdbId,
        CancellationToken ct)
    {
        var userId = GetUserId();

        var movie = await _db.Movies
            .AsNoTracking()
            .FirstOrDefaultAsync(m => m.ImdbId == imdbId, ct);

        if (movie == null)
        {
            return NotFound(new { message = "Movie not found in catalog." });
        }

        var userTier = await GetUserSubscriptionTier(userId, ct);

        if (userTier < movie.MinimumSubscriptionTier)
        {
            return StatusCode(
                StatusCodes.Status403Forbidden,
                new
                {
                    message = $"This movie requires a {movie.MinimumSubscriptionTier} subscription.",
                    requiredTier = movie.MinimumSubscriptionTier.ToString(),
                    currentTier = userTier.ToString()
                });
        }

        var sources = BuildAvailableSources(imdbId);

        if (sources.Count == 0)
        {
            return NotFound(new
            {
                message = "No local video has been added for this title yet."
            });
        }

        return Ok(sources);
    }

    [HttpPatch("{historyId:int}/progress")]
    public async Task<IActionResult> UpdateProgress(
        int historyId,
        UpdateViewingProgressRequest request,
        CancellationToken ct)
    {
        var userId = GetUserId();

        var item = await _db.ViewingHistoryItems
            .FirstOrDefaultAsync(
                history => history.Id == historyId && history.UserId == userId,
                ct);

        if (item == null)
        {
            return NotFound(new { message = "Viewing history item not found." });
        }

        var positionSeconds = Math.Max(0, request.PositionSeconds);
        var durationSeconds = request.DurationSeconds ?? item.DurationSeconds;

        /*
         * Do not rely only on the Flutter boolean. Browser video playback can
         * finish a few milliseconds before its reported duration, or a periodic
         * progress update can race the final completion update.
         *
         * Treat a saved position in the final two seconds as completed. This
         * ensures fully watched movies leave the Continue watching section.
         */
        var reachedEnd = durationSeconds.HasValue &&
            durationSeconds.Value > 0 &&
            positionSeconds >= Math.Max(0, durationSeconds.Value - 2);

        item.PositionSeconds = reachedEnd && durationSeconds.HasValue
            ? durationSeconds.Value
            : positionSeconds;

        item.DurationSeconds = durationSeconds;
        item.Completed = request.Completed || reachedEnd;
        item.LastWatchedAtUtc = DateTime.UtcNow;

        await _db.SaveChangesAsync(ct);

        return NoContent();
    }

    [HttpDelete("history/{historyId:int}")]
    public async Task<IActionResult> DeleteHistoryItem(
        int historyId,
        CancellationToken ct)
    {
        var userId = GetUserId();

        var selectedItem = await _db.ViewingHistoryItems
            .FirstOrDefaultAsync(
                history => history.Id == historyId && history.UserId == userId,
                ct);

        if (selectedItem == null)
        {
            return NotFound(new { message = "Viewing history item not found." });
        }

        /*
         * Clean up all old duplicate rows for this user/movie at once.
         * The UI shows one title only, and Remove should fully remove that title
         * from the user's viewing history.
         */
        var matchingItems = await _db.ViewingHistoryItems
            .Where(history =>
                history.UserId == userId &&
                history.MovieId == selectedItem.MovieId)
            .ToListAsync(ct);

        _db.ViewingHistoryItems.RemoveRange(matchingItems);
        await _db.SaveChangesAsync(ct);

        return NoContent();
    }

    [HttpGet("history")]
    public async Task<ActionResult<List<ViewingHistoryResponse>>> GetHistory(
        CancellationToken ct)
    {
        var userId = GetUserId();

        /*
         * Existing databases can already contain duplicated history records
         * from older app versions. Sort newest first, then retain only the
         * first record for each MovieId before sending data to the user.
         */
        var rows = await _db.ViewingHistoryItems
            .AsNoTracking()
            .Include(history => history.Movie)
            .Where(history => history.UserId == userId)
            .OrderByDescending(history => history.LastWatchedAtUtc)
            .ToListAsync(ct);

        var history = rows
            // The rows are newest first, so the first entry per MovieId is
            // the user's latest state for that movie.
            .GroupBy(history => history.MovieId)
            .Select(group => group.First())

            /*
             * This is the Profile > Viewing history endpoint. It deliberately
             * includes completed and unfinished movies, while still returning
             * only one entry per title.
             *
             * Continue watching is filtered separately by the recommendations
             * endpoint, which uses only records where Completed is false.
             */
            .Take(50)
            .Select(history => new ViewingHistoryResponse
            {
                HistoryId = history.Id,
                MovieId = history.MovieId,
                ImdbId = history.Movie.ImdbId,
                Title = history.Movie.Title,
                PosterUrl = history.Movie.PosterUrl,
                Year = history.Movie.Year,
                PositionSeconds = history.PositionSeconds,
                DurationSeconds = history.DurationSeconds,
                Completed = history.Completed,
                LastWatchedAtUtc = history.LastWatchedAtUtc
            })
            .ToList();

        return Ok(history);
    }

    private List<VideoSourceResponse> BuildAvailableSources(string imdbId)
    {
        var candidates = new[]
        {
            (Quality: "480p", FileName: $"{imdbId}.480p.mp4"),
            (Quality: "720p", FileName: $"{imdbId}.720p.mp4"),
            (Quality: "1080p", FileName: $"{imdbId}.1080p.mp4"),
            (Quality: "Original", FileName: $"{imdbId}.mp4")
        };

        return candidates
            .Where(candidate =>
                System.IO.File.Exists(
                    Path.Combine(_videoStoragePath, candidate.FileName)
                )
            )
            .Select(candidate => new VideoSourceResponse
            {
                Quality = candidate.Quality,
                RelativeUrl = $"/videos/{Uri.EscapeDataString(candidate.FileName)}"
            })
            .ToList();
    }

    private async Task<SubscriptionTier> GetUserSubscriptionTier(
        string userId,
        CancellationToken ct)
    {
        var subscription = await _db.UserSubscriptions
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.UserId == userId, ct);

        return subscription?.Tier ?? SubscriptionTier.Free;
    }

    private string GetUserId()
    {
        return User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? throw new InvalidOperationException("User id claim is missing.");
    }
}
