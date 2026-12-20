using FilmMosaic.Data;
using FilmMosaic.Models;
using FilmMosaic.Models.Api;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FilmMosaic.Controllers.Api;

[ApiController]
[Route("api/admin/movies")]
[Authorize(
    AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme,
    Roles = "Administrator")]
public class AdminMovieManagementApiController : ControllerBase
{
    private readonly ApplicationDbContext _db;

    public AdminMovieManagementApiController(ApplicationDbContext db)
    {
        _db = db;
    }

    [HttpPut("{id:int}")]
    public async Task<ActionResult<MovieResponse>> UpdateMovie(
        int id,
        UpdateMovieRequest request,
        CancellationToken ct)
    {
        var movie = await _db.Movies
            .Include(m => m.MovieGenres)
                .ThenInclude(mg => mg.Genre)
            .Include(m => m.VideoSources)
            .FirstOrDefaultAsync(m => m.Id == id, ct);

        if (movie == null)
        {
            return NotFound(new { message = "Movie not found." });
        }

        if (!string.IsNullOrWhiteSpace(request.Title)) movie.Title = request.Title.Trim();

        movie.Year = Clean(request.Year) ?? movie.Year;
        movie.Rated = Clean(request.Rated);
        movie.Runtime = Clean(request.Runtime);
        movie.Director = Clean(request.Director);
        movie.Writer = Clean(request.Writer);
        movie.Actors = Clean(request.Actors);
        movie.Plot = Clean(request.Plot);
        movie.Language = Clean(request.Language);
        movie.Country = Clean(request.Country);
        movie.Awards = Clean(request.Awards);
        movie.RottenTomatoesRating = Clean(request.RottenTomatoesRating);
        movie.MinimumSubscriptionTier = request.MinimumSubscriptionTier;

        if (request.Genres != null)
        {
            _db.MovieGenres.RemoveRange(movie.MovieGenres);
            movie.MovieGenres.Clear();

            var names = request.Genres
                .Select(g => g.Trim())
                .Where(g => !string.IsNullOrWhiteSpace(g))
                .Distinct(StringComparer.OrdinalIgnoreCase)
                .ToList();

            foreach (var name in names)
            {
                var genre = await _db.Genres.FirstOrDefaultAsync(g => g.Name == name, ct);

                if (genre == null)
                {
                    genre = new Genre { Name = name };
                    _db.Genres.Add(genre);
                }

                movie.MovieGenres.Add(new MovieGenre
                {
                    Movie = movie,
                    Genre = genre
                });
            }
        }

        if (request.VideoSources != null)
        {
            _db.MovieVideoSources.RemoveRange(movie.VideoSources);
            movie.VideoSources.Clear();

            foreach (var source in request.VideoSources)
            {
                if (string.IsNullOrWhiteSpace(source.VideoUrl))
                {
                    continue;
                }

                movie.VideoSources.Add(new MovieVideoSource
                {
                    Movie = movie,
                    Quality = string.IsNullOrWhiteSpace(source.Quality)
                        ? "720p"
                        : source.Quality.Trim(),
                    VideoUrl = source.VideoUrl.Trim()
                });
            }
        }

        await _db.SaveChangesAsync(ct);

        return Ok(MovieResponseMapper.ToMovieResponse(movie));
    }

    private static string? Clean(string? value)
    {
        if (string.IsNullOrWhiteSpace(value) || value == "N/A")
        {
            return null;
        }

        return value.Trim();
    }
}
