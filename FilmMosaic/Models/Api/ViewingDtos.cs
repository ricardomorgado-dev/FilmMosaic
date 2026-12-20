namespace FilmMosaic.Models.Api;

public class StartViewingResponse
{
    public int HistoryId { get; set; }
    public int MovieId { get; set; }
    public string ImdbId { get; set; } = string.Empty;
    public int ViewCount { get; set; }

    // When a user returns to an unfinished title, Flutter uses this value
    // to seek the player to the saved position.
    public int ResumePositionSeconds { get; set; }
}

public class UpdateViewingProgressRequest
{
    public int PositionSeconds { get; set; }
    public int? DurationSeconds { get; set; }
    public bool Completed { get; set; }
}

public class ViewingHistoryResponse
{
    public int HistoryId { get; set; }
    public int MovieId { get; set; }
    public string ImdbId { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string? PosterUrl { get; set; }
    public string? Year { get; set; }
    public int PositionSeconds { get; set; }
    public int? DurationSeconds { get; set; }
    public bool Completed { get; set; }
    public DateTime LastWatchedAtUtc { get; set; }
}

public class VideoSourceResponse
{
    public string Quality { get; set; } = string.Empty;
    public string RelativeUrl { get; set; } = string.Empty;
}
