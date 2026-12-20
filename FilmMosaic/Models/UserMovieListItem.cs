using System.ComponentModel.DataAnnotations;

namespace FilmMosaic.Models;

public enum UserMovieListType
{
    Favorite = 1,
    Watchlist = 2
}

public class UserMovieListItem
{
    public int Id { get; set; }

    [Required]
    public string UserId { get; set; } = string.Empty;

    public ApplicationUser User { get; set; } = null!;

    public int MovieId { get; set; }

    public Movie Movie { get; set; } = null!;

    public UserMovieListType Type { get; set; }

    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
}
