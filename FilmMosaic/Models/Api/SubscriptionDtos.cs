using FilmMosaic.Models;

namespace FilmMosaic.Models.Api;

public class SubscriptionResponse
{
    public string Tier { get; set; } = SubscriptionTier.Free.ToString();
}

public class UpdateSubscriptionRequest
{
    public SubscriptionTier Tier { get; set; } = SubscriptionTier.Free;
}
