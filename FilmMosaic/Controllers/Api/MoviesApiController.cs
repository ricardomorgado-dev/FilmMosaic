using FilmMosaic.Models;
using FilmMosaic.Models.Api;
using FilmMosaic.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FilmMosaic.Controllers.Api;

[ApiController]
[Route("api/movies")]
[Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
public class MoviesApiController : ControllerBase
{
    private readonly IOmdbClient _omdb;
    private readonly IMovieCatalog _catalog;

    public MoviesApiController(IOmdbClient omdb, IMovieCatalog catalog)
    {
        _omdb = omdb;
        _catalog = catalog;
    }

    [HttpGet("catalog")]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Catalog(CancellationToken ct)
    {
        var movies = await _catalog.GetAllAsync(ct);

        var response = movies
            .Select(MovieResponseMapper.ToMovieResponse)
            .ToList();

        return Ok(response);
    }

    [HttpGet("search")]
    public async Task<IActionResult> Search(
        [FromQuery] string q,
        [FromQuery] int page = 1,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(q))
            return BadRequest(new { message = "Search query is required." });

        var result = await _omdb.SearchAsync(q, page, ct);

        return Ok(result);
    }

    [HttpGet("{imdbId}")]
    public async Task<IActionResult> Details(string imdbId, CancellationToken ct)
    {
        var movie = await _omdb.GetByImdbIdAsync(imdbId, ct);

        if (movie == null ||
            !string.Equals(movie.Response, "True", StringComparison.OrdinalIgnoreCase))
        {
            return NotFound(new { message = "Movie not found." });
        }

        return Ok(movie);
    }

    [HttpPost("catalog/{imdbId}")]
    [Authorize(
        AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme,
        Roles = "Administrator")]
    public async Task<IActionResult> AddToCatalog(string imdbId, CancellationToken ct)
    {
        var omdbMovie = await _omdb.GetByImdbIdAsync(imdbId, ct);

        if (omdbMovie == null ||
            !string.Equals(omdbMovie.Response, "True", StringComparison.OrdinalIgnoreCase))
        {
            return NotFound(new { message = "Movie not found." });
        }

        var savedMovie = await _catalog.AddAsync(omdbMovie, ct);

        if (savedMovie == null)
            return BadRequest(new { message = "Could not add movie to catalog." });

        return Ok(MovieResponseMapper.ToMovieResponse(savedMovie));
    }

    [HttpDelete("catalog/{id:int}")]
    [Authorize(
        AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme,
        Roles = "Administrator")]
    public async Task<IActionResult> DeleteFromCatalog(int id, CancellationToken ct)
    {
        await _catalog.RemoveAsync(id, ct);

        return NoContent();
    }

}
