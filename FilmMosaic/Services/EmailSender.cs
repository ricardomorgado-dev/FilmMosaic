using Microsoft.AspNetCore.Identity.UI.Services;

namespace FilmMosaic.Services;

public class EmailSender : IEmailSender
{
    public Task SendEmailAsync(string email, string subject, string htmlMessage)
    {
        // For a school project we do not send real emails.
        // In production, connect this to SendGrid, SMTP, Mailgun, etc.
        return Task.CompletedTask;
    }
}
