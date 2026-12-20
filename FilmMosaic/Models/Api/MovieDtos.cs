namespace FilmMosaic.Models.Api;

public class MovieResponse
{
    public int Id { get; set; }
    public string ImdbId { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;

    public string? Year { get; set; }
    public string? Rated { get; set; }
    public string? Runtime { get; set; }
    public string? Director { get; set; }
    public string? Writer { get; set; }
    public string? Actors { get; set; }
    public string? Plot { get; set; }
    public string? Language { get; set; }
    public string? Country { get; set; }
    public string? Awards { get; set; }
    public string? PosterUrl { get; set; }
    public string? RottenTomatoesRating { get; set; }

    public List<string> Genres { get; set; } = new();
    public int ViewCount { get; set; }

    public string MinimumSubscriptionTier { get; set; } = "Free";

    public List<MovieVideoSourceResponse> VideoSources { get; set; } = new();
}