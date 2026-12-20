using System.ComponentModel.DataAnnotations;

namespace FilmMosaic.Models;

public class ViewingHistoryItem
{
    public int Id { get; set; }

    [Required]
    public string UserId { get; set; } = string.Empty;

    public ApplicationUser User { get; set; } = null!;

    public int MovieId { get; set; }

    public Movie Movie { get; set; } = null!;

    public DateTime StartedAtUtc { get; set; } = DateTime.UtcNow;

    public DateTime LastWatchedAtUtc { get; set; } = DateTime.UtcNow;

    public int PositionSeconds { get; set; }

    public int? DurationSeconds { get; set; }

    public bool Completed { get; set; }
}
