namespace FilmMosaic.Services;

public interface IPosterStorage
{
    Task<string?> SavePosterAsync(string? posterUrl, string imdbId, CancellationToken ct = default);
}