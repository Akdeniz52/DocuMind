using DocuMind.Data;
using DocuMind.Helpers;
using DocuMind.Models;
using DocuMind.Models.DTOs;
using Google.Apis.Auth;
using Microsoft.EntityFrameworkCore;

namespace DocuMind.Services;

public class AuthService(AppDbContext dbContext, JwtHelper jwtHelper, IConfiguration configuration) : IAuthService
{
    public async Task<AuthResponse> RegisterAsync(RegisterRequest request)
    {
        var existingUser = await dbContext.Users.FirstOrDefaultAsync(x => x.Email == request.Email);
        if (existingUser is not null)
        {
            throw new InvalidOperationException("Email is already registered.");
        }

        var user = new User
        {
            Email = request.Email.Trim().ToLowerInvariant(),
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
            FullName = request.FullName.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        dbContext.Users.Add(user);
        await dbContext.SaveChangesAsync();

        return new AuthResponse
        {
            Token = jwtHelper.GenerateToken(user),
            User = MapUser(user)
        };
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Email == normalizedEmail);
        if (user is null || string.IsNullOrWhiteSpace(user.PasswordHash))
        {
            throw new UnauthorizedAccessException("Invalid email or password.");
        }

        var validPassword = BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash);
        if (!validPassword)
        {
            throw new UnauthorizedAccessException("Invalid email or password.");
        }

        return new AuthResponse
        {
            Token = jwtHelper.GenerateToken(user),
            User = MapUser(user)
        };
    }

    public async Task<AuthResponse> GoogleAuthAsync(GoogleAuthRequest request)
    {
        var clientId = configuration["Google:ClientId"];
        if (string.IsNullOrWhiteSpace(clientId))
        {
            throw new InvalidOperationException("Google ClientId is missing.");
        }

        if (string.IsNullOrWhiteSpace(request.IdToken))
        {
            throw new UnauthorizedAccessException("Invalid Google token.");
        }

        GoogleJsonWebSignature.Payload payload;
        try
        {
            payload = await GoogleJsonWebSignature.ValidateAsync(request.IdToken, new GoogleJsonWebSignature.ValidationSettings
            {
                Audience = [clientId]
            });
        }
        catch (InvalidJwtException ex)
        {
            throw new UnauthorizedAccessException("Invalid Google token.", ex);
        }
        catch (HttpRequestException ex)
        {
            throw new HttpRequestException("Google token verification is unavailable.", ex, System.Net.HttpStatusCode.ServiceUnavailable);
        }

        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Email == payload.Email);
        if (user is null)
        {
            user = new User
            {
                Email = payload.Email,
                FullName = payload.Name,
                GoogleId = payload.Subject,
                PasswordHash = null,
                CreatedAt = DateTime.UtcNow
            };

            dbContext.Users.Add(user);
        }
        else
        {
            user.GoogleId ??= payload.Subject;
            if (string.IsNullOrWhiteSpace(user.FullName))
            {
                user.FullName = payload.Name;
            }
        }

        await dbContext.SaveChangesAsync();

        return new AuthResponse
        {
            Token = jwtHelper.GenerateToken(user),
            User = MapUser(user)
        };
    }

    public async Task<UserProfileResponse> GetCurrentUserAsync(Guid userId)
    {
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId)
            ?? throw new KeyNotFoundException("User not found.");

        return MapUser(user);
    }

    public async Task<UserProfileResponse> UpdateProfileAsync(Guid userId, UpdateProfileRequest request)
    {
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId)
            ?? throw new KeyNotFoundException("User not found.");

        user.FullName = request.FullName.Trim();
        await dbContext.SaveChangesAsync();
        return MapUser(user);
    }

    private static UserProfileResponse MapUser(User user)
    {
        return new UserProfileResponse
        {
            Id = user.Id,
            Email = user.Email,
            FullName = user.FullName,
            CreatedAt = user.CreatedAt
        };
    }
}
