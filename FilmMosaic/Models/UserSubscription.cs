using System.ComponentModel.DataAnnotations;

namespace FilmMosaic.Models;

public enum SubscriptionTier
{
    Free = 0,
    Standard = 1,
    Premium = 2
}

public class UserSubscription
{
    public int Id { get; set; }

    [Required]
    public string UserId { get; set; } = string.Empty;

    public ApplicationUser User { get; set; } = null!;

    public SubscriptionTier Tier { get; set; } = SubscriptionTier.Free;

    public DateTime UpdatedAtUtc { get; set; } = DateTime.UtcNow;
}
