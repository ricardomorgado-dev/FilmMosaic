using System.ComponentModel.DataAnnotations;

namespace FilmMosaic.Models;

public class MovieVideoSource
{
    public int Id { get; set; }

    public int MovieId { get; set; }

    public Movie Movie { get; set; } = null!;

    [Required]
    [MaxLength(40)]
    public string Quality { get; set; } = "720p";

    [Required]
    public string VideoUrl { get; set; } = string.Empty;
}
