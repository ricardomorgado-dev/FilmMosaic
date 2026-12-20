using FilmMosaic.Models;

namespace FilmMosaic.Services;

public interface IOmdbClient
{
    Task<OmdbSearchResult> SearchAsync(string query, int page = 1, CancellationToken ct = default);
    Task<OmdbTitle?> GetByImdbIdAsync(string imdbId, CancellationToken ct = default);
}
