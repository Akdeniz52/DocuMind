using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using DocuMind.Models;
using Microsoft.IdentityModel.Tokens;

namespace DocuMind.Helpers;

public class JwtHelper(IConfiguration configuration)
{
    public string GenerateToken(User user)
    {
        var secretKey = configuration["JwtSettings:SecretKey"]
            ?? throw new InvalidOperationException("JwtSettings:SecretKey is missing.");
        var issuer = configuration["JwtSettings:Issuer"] ?? "DocuApp";
        var audience = configuration["JwtSettings:Audience"] ?? "DocuApp";
        var expiryDaysRaw = configuration["JwtSettings:ExpiryDays"] ?? "7";
        var expiryDays = int.TryParse(expiryDaysRaw, out var parsedDays) ? parsedDays : 7;

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secretKey));
        var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
        var claims = new[]
        {
            new Claim(ClaimTypes.NameIdentifier, user.Id.ToString()),
            new Claim(ClaimTypes.Email, user.Email),
            new Claim(ClaimTypes.Name, user.FullName)
        };

        var token = new JwtSecurityToken(
            issuer: issuer,
            audience: audience,
            claims: claims,
            expires: DateTime.UtcNow.AddDays(expiryDays),
            signingCredentials: creds
        );

        return new JwtSecurityTokenHandler().WriteToken(token);
    }
}
