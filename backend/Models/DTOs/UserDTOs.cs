using System.ComponentModel.DataAnnotations;

namespace DocuMind.Models.DTOs;

public class UserProfileResponse
{
    public Guid Id { get; set; }
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

public class UpdateProfileRequest
{
    [Required]
    public string FullName { get; set; } = string.Empty;
}
