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
[Route("api/recommendations")]
[Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
public class RecommendationsApiController : ControllerBase
{
    private readonly ApplicationDbContext _db;

    public RecommendationsApiController(ApplicationDbContext db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<ActionResult<RecommendationsResponse>> GetRecommendations(CancellationToken ct)
    {
        var userId = GetUserId();

        var watchedMovieIds = await _db.ViewingHistoryItems
            .Where(h => h.UserId == userId)
            .Select(h => h.MovieId)
            .Distinct()
            .ToListAsync(ct);

        var libraryMovieIds = await _db.UserMovieListItems
            .Where(item => item.UserId == userId)
            .Select(item => item.MovieId)
            .Distinct()
            .ToListAsync(ct);

        var sourceMovieIds = watchedMovieIds
            .Concat(libraryMovieIds)
            .Distinct()
            .ToList();

        var preferredGenres = await _db.MovieGenres
            .Where(mg => sourceMovieIds.Contains(mg.MovieId))
            .Select(mg => mg.Genre.Name)
            .Distinct()
            .ToListAsync(ct);

        var baseQuery = _db.Movies
            .AsNoTracking()
            .Include(m => m.MovieGenres)
                .ThenInclude(mg => mg.Genre)
            .Include(m => m.VideoSources)
            .AsQueryable();

        var becauseYouWatched = new List<MovieResponse>();

        if (preferredGenres.Count > 0)
        {
            becauseYouWatched = await baseQuery
                .Where(m => !watchedMovieIds.Contains(m.Id))
                .Where(m => m.MovieGenres.Any(mg => preferredGenres.Contains(mg.Genre.Name)))
                .OrderByDescending(m => m.ViewCount)
                .ThenByDescending(m => m.AddedAtUtc)
                .Take(20)
                .Select(m => MovieResponseMapper.ToMovieResponse(m))
                .ToListAsync(ct);
        }

        var trending = await baseQuery
            .OrderByDescending(m => m.ViewCount)
            .ThenByDescending(m => m.AddedAtUtc)
            .Take(20)
            .Select(m => MovieResponseMapper.ToMovieResponse(m))
            .ToListAsync(ct);

        var continueWatching = await _db.ViewingHistoryItems
            .AsNoTracking()
            .Include(h => h.Movie)
                .ThenInclude(m => m.MovieGenres)
                    .ThenInclude(mg => mg.Genre)
            .Include(h => h.Movie)
                .ThenInclude(m => m.VideoSources)
            .Where(h => h.UserId == userId && !h.Completed && h.PositionSeconds > 0)
            .OrderByDescending(h => h.LastWatchedAtUtc)
            .Take(20)
            .Select(h => MovieResponseMapper.ToMovieResponse(h.Movie))
            .ToListAsync(ct);

        return Ok(new RecommendationsResponse
        {
            BecauseYouWatched = becauseYouWatched,
            Trending = trending,
            ContinueWatching = continueWatching
        });
    }

    private string GetUserId()
    {
        return User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? throw new InvalidOperationException("User id claim is missing.");
    }
}
