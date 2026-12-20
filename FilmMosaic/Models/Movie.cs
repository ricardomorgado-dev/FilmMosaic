using System.ComponentModel.DataAnnotations;

namespace FilmMosaic.Models;

public class Movie
{
    public int Id { get; set; }

    [Required]
    public string ImdbId { get; set; } = string.Empty;

    [Required]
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

    public int ViewCount { get; set; }

    public string? RottenTomatoesRating { get; set; }

    public DateTime AddedAtUtc { get; set; } = DateTime.UtcNow;

    public List<MovieGenre> MovieGenres { get; set; } = new();

    public SubscriptionTier MinimumSubscriptionTier { get; set; } = SubscriptionTier.Free;

    public List<MovieVideoSource> VideoSources { get; set; } = new();
}