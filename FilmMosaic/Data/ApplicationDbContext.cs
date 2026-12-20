using FilmMosaic.Models;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace FilmMosaic.Data;

public class ApplicationDbContext : IdentityDbContext<ApplicationUser>
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options)
    {
    }

    public DbSet<Movie> Movies => Set<Movie>();
    public DbSet<Genre> Genres => Set<Genre>();
    public DbSet<MovieGenre> MovieGenres => Set<MovieGenre>();
    public DbSet<UserMovieListItem> UserMovieListItems => Set<UserMovieListItem>();
    public DbSet<ViewingHistoryItem> ViewingHistoryItems => Set<ViewingHistoryItem>();
    public DbSet<MovieVideoSource> MovieVideoSources => Set<MovieVideoSource>();
    public DbSet<UserSubscription> UserSubscriptions => Set<UserSubscription>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        builder.Entity<Movie>()
            .HasIndex(m => m.ImdbId)
            .IsUnique();

        builder.Entity<Genre>()
            .HasIndex(g => g.Name)
            .IsUnique();

        builder.Entity<MovieGenre>()
            .HasKey(mg => new { mg.MovieId, mg.GenreId });

        builder.Entity<MovieGenre>()
            .HasOne(mg => mg.Movie)
            .WithMany(m => m.MovieGenres)
            .HasForeignKey(mg => mg.MovieId);

        builder.Entity<MovieGenre>()
            .HasOne(mg => mg.Genre)
            .WithMany(g => g.MovieGenres)
            .HasForeignKey(mg => mg.GenreId);

        builder.Entity<UserMovieListItem>()
    .HasIndex(item => new { item.UserId, item.MovieId, item.Type })
    .IsUnique();

        builder.Entity<UserMovieListItem>()
            .HasOne(item => item.User)
            .WithMany()
            .HasForeignKey(item => item.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<UserMovieListItem>()
            .HasOne(item => item.Movie)
            .WithMany()
            .HasForeignKey(item => item.MovieId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<ViewingHistoryItem>()
    .HasOne(item => item.User)
    .WithMany()
    .HasForeignKey(item => item.UserId)
    .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<ViewingHistoryItem>()
            .HasOne(item => item.Movie)
            .WithMany()
            .HasForeignKey(item => item.MovieId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<MovieVideoSource>()
            .HasIndex(source => new { source.MovieId, source.Quality })
            .IsUnique();

        builder.Entity<MovieVideoSource>()
            .HasOne(source => source.Movie)
            .WithMany(movie => movie.VideoSources)
            .HasForeignKey(source => source.MovieId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<UserSubscription>()
            .HasIndex(subscription => subscription.UserId)
            .IsUnique();

        builder.Entity<UserSubscription>()
            .HasOne(subscription => subscription.User)
            .WithMany()
            .HasForeignKey(subscription => subscription.UserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}