using FilmMosaic.Models;
using FilmMosaic.Models.Api;

namespace FilmMosaic.Controllers.Api;

internal static class MovieResponseMapper
{
    public static MovieResponse ToMovieResponse(Movie movie)
    {
        return new MovieResponse
        {
            Id = movie.Id,
            ImdbId = movie.ImdbId,
            Title = movie.Title,
            Year = movie.Year,
            Rated = movie.Rated,
            Runtime = movie.Runtime,
            Director = movie.Director,
            Writer = movie.Writer,
            Actors = movie.Actors,
            Plot = movie.Plot,
            Language = movie.Language,
            Country = movie.Country,
            Awards = movie.Awards,
            PosterUrl = movie.PosterUrl,
            RottenTomatoesRating = movie.RottenTomatoesRating,
            ViewCount = movie.ViewCount,
            MinimumSubscriptionTier = movie.MinimumSubscriptionTier.ToString(),
            Genres = movie.MovieGenres
                .Select(mg => mg.Genre.Name)
                .Distinct()
                .OrderBy(name => name)
                .ToList(),
            VideoSources = movie.VideoSources
                .OrderBy(v => v.Quality)
                .Select(v => new MovieVideoSourceResponse
                {
                    Quality = v.Quality,
                    VideoUrl = v.VideoUrl
                })
                .ToList()

        };
    }
}
