using FilmMosaic.Data;
using FilmMosaic.Models;
using FilmMosaic.Models.Api;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FilmMosaic.Controllers.Api;

[ApiController]
[Route("api/subscriptions")]
[Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
public class SubscriptionsApiController : ControllerBase
{
    private readonly UserManager<ApplicationUser> _userManager;
    private readonly ApplicationDbContext _db;

    public SubscriptionsApiController(
        UserManager<ApplicationUser> userManager,
        ApplicationDbContext db)
    {
        _userManager = userManager;
        _db = db;
    }

    [HttpGet("me")]
    public async Task<ActionResult<SubscriptionResponse>> GetMine(CancellationToken ct)
    {
        var user = await _userManager.GetUserAsync(User);

        if (user == null)
        {
            return Unauthorized();
        }

        var subscription = await _db.UserSubscriptions
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.UserId == user.Id, ct);

        return Ok(new SubscriptionResponse
        {
            Tier = (subscription?.Tier ?? SubscriptionTier.Free).ToString()
        });
    }

    // Project/prototype self-service subscription change.
    // In a real product, this would be connected to payment processing.
    [HttpPut("me")]
    public async Task<IActionResult> SetMine(UpdateSubscriptionRequest request, CancellationToken ct)
    {
        var user = await _userManager.GetUserAsync(User);

        if (user == null)
        {
            return Unauthorized();
        }

        await SetSubscriptionForUser(user.Id, request.Tier, ct);

        return NoContent();
    }

    [HttpPut("users/{email}")]
    [Authorize(
        AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme,
        Roles = "Administrator")]
    public async Task<IActionResult> SetUserSubscription(
        string email,
        UpdateSubscriptionRequest request,
        CancellationToken ct)
    {
        var user = await _userManager.FindByEmailAsync(email);

        if (user == null)
        {
            return NotFound(new { message = "User not found." });
        }

        await SetSubscriptionForUser(user.Id, request.Tier, ct);

        return NoContent();
    }

    private async Task SetSubscriptionForUser(
        string userId,
        SubscriptionTier tier,
        CancellationToken ct)
    {
        var subscription = await _db.UserSubscriptions
            .FirstOrDefaultAsync(s => s.UserId == userId, ct);

        if (subscription == null)
        {
            subscription = new UserSubscription
            {
                UserId = userId
            };

            _db.UserSubscriptions.Add(subscription);
        }

        subscription.Tier = tier;
        subscription.UpdatedAtUtc = DateTime.UtcNow;

        await _db.SaveChangesAsync(ct);
    }
}
