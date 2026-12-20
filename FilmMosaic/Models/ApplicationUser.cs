using Microsoft.AspNetCore.Identity;

namespace FilmMosaic.Models;

public class ApplicationUser : IdentityUser
{
    public string? DisplayName { get; set; }
}