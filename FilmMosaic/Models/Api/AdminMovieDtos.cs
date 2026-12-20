using FilmMosaic.Models;

namespace FilmMosaic.Models.Api;

public class UpdateMovieRequest
{
    public string? Title { get; set; }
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
    public string? RottenTomatoesRating { get; set; }
    public SubscriptionTier MinimumSubscriptionTier { get; set; } = SubscriptionTier.Free;
    public List<string>? Genres { get; set; }
    public List<UpdateMovieVideoSourceRequest>? VideoSources { get; set; }
}

public class UpdateMovieVideoSourceRequest
{
    public string Quality { get; set; } = "720p";
    public string VideoUrl { get; set; } = string.Empty;
}
