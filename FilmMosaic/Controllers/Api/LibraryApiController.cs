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
[Route("api/library")]
[Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
public class LibraryApiController : ControllerBase
{
    private readonly ApplicationDbContext _db;

    public LibraryApiController(ApplicationDbContext db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<ActionResult<LibraryResponse>> GetLibrary(CancellationToken ct)
    {
        var userId = GetUserId();

        var items = await _db.UserMovieListItems
            .AsNoTracking()
            .Include(item => item.Movie)
            .Where(item => item.UserId == userId)
            .ToListAsync(ct);

        return Ok(new LibraryResponse
        {
            FavoriteImdbIds = items
                .Where(item => item.Type == UserMovieListType.Favorite)
                .Select(item => item.Movie.ImdbId)
                .Distinct()
                .ToList(),
            WatchlistImdbIds = items
                .Where(item => item.Type == UserMovieListType.Watchlist)
                .Select(item => item.Movie.ImdbId)
                .Distinct()
                .ToList()
        });
    }

    [HttpPost("favorites/{imdbId}")]
    public Task<IActionResult> AddFavorite(string imdbId, CancellationToken ct)
    {
        return AddItem(imdbId, UserMovieListType.Favorite, ct);
    }

    [HttpDelete("favorites/{imdbId}")]
    public Task<IActionResult> RemoveFavorite(string imdbId, CancellationToken ct)
    {
        return RemoveItem(imdbId, UserMovieListType.Favorite, ct);
    }

    [HttpPost("watchlist/{imdbId}")]
    public Task<IActionResult> AddWatchlist(string imdbId, CancellationToken ct)
    {
        return AddItem(imdbId, UserMovieListType.Watchlist, ct);
    }

    [HttpDelete("watchlist/{imdbId}")]
    public Task<IActionResult> RemoveWatchlist(string imdbId, CancellationToken ct)
    {
        return RemoveItem(imdbId, UserMovieListType.Watchlist, ct);
    }

    private async Task<IActionResult> AddItem(string imdbId, UserMovieListType type, CancellationToken ct)
    {
        var userId = GetUserId();

        var movie = await _db.Movies.FirstOrDefaultAsync(m => m.ImdbId == imdbId, ct);

        if (movie == null)
        {
            return BadRequest(new
            {
                message = "This movie must be in the local catalog before it can be added to the user's library."
            });
        }

        var exists = await _db.UserMovieListItems.AnyAsync(item =>
            item.UserId == userId &&
            item.MovieId == movie.Id &&
            item.Type == type,
            ct);

        if (!exists)
        {
            _db.UserMovieListItems.Add(new UserMovieListItem
            {
                UserId = userId,
                MovieId = movie.Id,
                Type = type,
                CreatedAtUtc = DateTime.UtcNow
            });

            await _db.SaveChangesAsync(ct);
        }

        return NoContent();
    }

    private async Task<IActionResult> RemoveItem(string imdbId, UserMovieListType type, CancellationToken ct)
    {
        var userId = GetUserId();

        var item = await _db.UserMovieListItems
            .Include(x => x.Movie)
            .FirstOrDefaultAsync(x =>
                x.UserId == userId &&
                x.Movie.ImdbId == imdbId &&
                x.Type == type,
                ct);

        if (item != null)
        {
            _db.UserMovieListItems.Remove(item);
            await _db.SaveChangesAsync(ct);
        }

        return NoContent();
    }

    private string GetUserId()
    {
        return User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? throw new InvalidOperationException("User id claim is missing.");
    }
}
