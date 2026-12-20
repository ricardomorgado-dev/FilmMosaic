namespace FilmMosaic.Services;

public class PosterStorage : IPosterStorage
{
    private readonly HttpClient _httpClient;
    private readonly IConfiguration _configuration;

    public PosterStorage(HttpClient httpClient, IConfiguration configuration)
    {
        _httpClient = httpClient;
        _configuration = configuration;
    }

    public async Task<string?> SavePosterAsync(string? posterUrl, string imdbId, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(posterUrl) || posterUrl == "N/A")
            return null;

        var storagePath = _configuration["PosterStorage:Path"] ?? "/app/posters";

        Directory.CreateDirectory(storagePath);

        var extension = Path.GetExtension(new Uri(posterUrl).AbsolutePath);

        if (string.IsNullOrWhiteSpace(extension))
            extension = ".jpg";

        var fileName = $"{imdbId}{extension}";
        var fullPath = Path.Combine(storagePath, fileName);

        if (File.Exists(fullPath))
            return $"/posters/{fileName}";

        using var response = await _httpClient.GetAsync(posterUrl, ct);

        if (!response.IsSuccessStatusCode)
            return null;

        await using var fileStream = File.Create(fullPath);
        await response.Content.CopyToAsync(fileStream, ct);

        return $"/posters/{fileName}";
    }
}