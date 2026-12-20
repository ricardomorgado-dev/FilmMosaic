using System.Net.Http.Json;
using FilmMosaic.Models;
using Microsoft.Extensions.Options;

namespace FilmMosaic.Services;

public class OmdbOptions
{
    public string BaseUrl { get; set; } = "https://www.omdbapi.com/";
    public string ApiKey { get; set; } = string.Empty;
}

public class OmdbClient : IOmdbClient
{
    private readonly HttpClient _http;
    private readonly OmdbOptions _options;

    public OmdbClient(HttpClient http, IOptions<OmdbOptions> options)
    {
        _http = http;
        _options = options.Value;
        _http.BaseAddress = new Uri(_options.BaseUrl);
    }

    public async Task<OmdbSearchResult> SearchAsync(
        string query,
        int page = 1,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(_options.ApiKey))
            throw new InvalidOperationException("OMDb API key is missing.");

        var cleanedQuery = query.Trim();

        /*
         * OMDb's normal search endpoint is unreliable for extremely short
         * titles such as "It", "Up", or "Us".
         *
         * For one- and two-character searches, use the exact-title endpoint
         * and convert the single result into the same search-response format
         * consumed by the Flutter application.
         *
         * This lets a search for "It" return the exact movie result instead
         * of appearing as an empty result list.
         */
        if (cleanedQuery.Length <= 2)
        {
            return await SearchExactTitleAsync(cleanedQuery, ct);
        }

        var url =
            $"?apikey={Uri.EscapeDataString(_options.ApiKey)}" +
            $"&type=movie" +
            $"&s={Uri.EscapeDataString(cleanedQuery)}" +
            $"&page={page}";

        return await _http.GetFromJsonAsync<OmdbSearchResult>(url, ct)
            ?? new OmdbSearchResult
            {
                Response = "False",
                Error = "OMDb returned an empty response."
            };
    }

    public async Task<OmdbTitle?> GetByImdbIdAsync(
        string imdbId,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(_options.ApiKey))
            throw new InvalidOperationException("OMDb API key is missing.");

        var url =
            $"?apikey={Uri.EscapeDataString(_options.ApiKey)}" +
            $"&i={Uri.EscapeDataString(imdbId)}" +
            $"&plot=short";

        return await _http.GetFromJsonAsync<OmdbTitle>(url, ct);
    }

    private async Task<OmdbSearchResult> SearchExactTitleAsync(
        string title,
        CancellationToken ct)
    {
        var url =
            $"?apikey={Uri.EscapeDataString(_options.ApiKey)}" +
            $"&type=movie" +
            $"&t={Uri.EscapeDataString(title)}" +
            $"&plot=short";

        var result = await _http.GetFromJsonAsync<OmdbTitle>(url, ct);

        if (result == null)
        {
            return new OmdbSearchResult
            {
                Response = "False",
                Error = "OMDb returned an empty response."
            };
        }

        if (!string.Equals(result.Response, "True", StringComparison.OrdinalIgnoreCase))
        {
            return new OmdbSearchResult
            {
                Response = result.Response ?? "False",
                Error = result.Error ?? "No matching movie was found."
            };
        }

        return new OmdbSearchResult
        {
            Response = "True",
            TotalResults = "1",
            Search = new List<OmdbBrief>
            {
                new()
                {
                    ImdbId = result.ImdbId,
                    Title = result.Title,
                    Year = result.Year ?? string.Empty,
                    Poster = result.Poster ?? string.Empty,
                    Type = "movie"
                }
            }
        };
    }
}
