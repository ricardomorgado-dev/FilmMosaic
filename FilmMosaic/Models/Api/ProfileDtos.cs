namespace FilmMosaic.Models.Api;

public class ProfileResponse
{
    public string Email { get; set; } = string.Empty;
    public string? DisplayName { get; set; }
    public List<string> Roles { get; set; } = new();
    public string SubscriptionTier { get; set; } = "Free";
}

public class UpdateProfileRequest
{
    public string? DisplayName { get; set; }
}

public class ChangePasswordRequest
{
    public string CurrentPassword { get; set; } = string.Empty;
    public string NewPassword { get; set; } = string.Empty;
}
