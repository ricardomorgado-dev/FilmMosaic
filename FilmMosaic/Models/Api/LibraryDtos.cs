namespace FilmMosaic.Models.Api;

public class LibraryResponse
{
    public List<string> FavoriteImdbIds { get; set; } = new();
    public List<string> WatchlistImdbIds { get; set; } = new();
}
