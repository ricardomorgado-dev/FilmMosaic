namespace FilmMosaic.Models.Api;

public class MovieVideoSourceResponse
{
    public string Quality { get; set; } = string.Empty;
    public string VideoUrl { get; set; } = string.Empty;
}

public class RecommendationsResponse
{
    public List<MovieResponse> BecauseYouWatched { get; set; } = new();

    public List<MovieResponse> Trending { get; set; } = new();

    public List<MovieResponse> ContinueWatching { get; set; } = new();
}