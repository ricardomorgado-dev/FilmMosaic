using FilmMosaic.Data;
using FilmMosaic.Models;
using Microsoft.EntityFrameworkCore;

namespace FilmMosaic.Services;

public interface IMovieCatalog
{
    Task<List<Movie>> GetAllAsync(CancellationToken ct = default);
    Task<Movie?> AddAsync(OmdbTitle title, CancellationToken ct = default);
    Task RemoveAsync(int id, CancellationToken ct = default);
}

public class MovieCatalog : IMovieCatalog
{
    private readonly ApplicationDbContext _db;
    private readonly IPosterStorage _posterStorage;

    public MovieCatalog(ApplicationDbContext db, IPosterStorage posterStorage)
    {
        _db = db;
        _posterStorage = posterStorage;
    }

    public Task<List<Movie>> GetAllAsync(CancellationToken ct = default)
    {
        return _db.Movies
            .AsNoTracking()
            .Include(m => m.VideoSources)
            .Include(m => m.MovieGenres)
                .ThenInclude(mg => mg.Genre)
            .OrderByDescending(m => m.AddedAtUtc)
            .ToListAsync(ct);
    }

    public async Task<Movie?> AddAsync(OmdbTitle title, CancellationToken ct = default)
    {
        if (!string.Equals(title.Response, "True", StringComparison.OrdinalIgnoreCase))
            return null;

        var existing = await _db.Movies
            .Include(m => m.VideoSources)
            .Include(m => m.MovieGenres)
                .ThenInclude(mg => mg.Genre)
            .FirstOrDefaultAsync(m => m.ImdbId == title.ImdbId, ct);

        if (existing != null)
            return existing;

        var rottenTomatoesRating = title.Ratings?
            .FirstOrDefault(r => r.Source == "Rotten Tomatoes")
            ?.Value;

        var localPosterUrl = await _posterStorage.SavePosterAsync(
            title.Poster,
            title.ImdbId,
            ct
);

        var movie = new Movie
        {
            ImdbId = title.ImdbId,
            Title = title.Title,
            Year = Clean(title.Year),
            Rated = Clean(title.Rated),
            Runtime = Clean(title.Runtime),
            Director = Clean(title.Director),
            Writer = Clean(title.Writer),
            Actors = Clean(title.Actors),
            Plot = Clean(title.Plot),
            Language = Clean(title.Language),
            Country = Clean(title.Country),
            Awards = Clean(title.Awards),

            PosterUrl = localPosterUrl,

            RottenTomatoesRating = Clean(rottenTomatoesRating),
            AddedAtUtc = DateTime.UtcNow
        };

        var genreNames = SplitGenres(title.Genre);

        foreach (var genreName in genreNames)
        {
            var genre = await _db.Genres
                .FirstOrDefaultAsync(g => g.Name == genreName, ct);

            if (genre == null)
            {
                genre = new Genre { Name = genreName };
                _db.Genres.Add(genre);
            }

            movie.MovieGenres.Add(new MovieGenre
            {
                Movie = movie,
                Genre = genre
            });
        }

        _db.Movies.Add(movie);
        await _db.SaveChangesAsync(ct);

        return movie;
    }

    public async Task RemoveAsync(int id, CancellationToken ct = default)
    {
        var movie = await _db.Movies
            .Include(m => m.MovieGenres)
            .FirstOrDefaultAsync(m => m.Id == id, ct);

        if (movie == null)
            return;

        var posterUrl = movie.PosterUrl;

        _db.MovieGenres.RemoveRange(movie.MovieGenres);
        _db.Movies.Remove(movie);

        await _db.SaveChangesAsync(ct);

        /*
         *
         * if (!string.IsNullOrWhiteSpace(posterUrl) &&
         *     posterUrl.StartsWith("/posters/", StringComparison.OrdinalIgnoreCase))
         * {
         *     var fileName = Path.GetFileName(posterUrl);
         *     var posterPath = Path.Combine(
         *         _configuration["PosterStorage:Path"] ?? "/app/posters",
         *         fileName
         *     );
         *
         *     if (File.Exists(posterPath))
         *     {
         *         File.Delete(posterPath);
         *     }
         * }
         */
    }

    private static List<string> SplitGenres(string? genreText)
    {
        if (string.IsNullOrWhiteSpace(genreText) || genreText == "N/A")
            return new List<string>();

        return genreText
            .Split(',', StringSplitOptions.RemoveEmptyEntries)
            .Select(g => g.Trim())
            .Where(g => !string.IsNullOrWhiteSpace(g))
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();
    }

    private static string? Clean(string? value)
    {
        if (string.IsNullOrWhiteSpace(value) || value == "N/A")
            return null;

        return value.Trim();
    }
}