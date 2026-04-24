using DocuMind.Models;
using System.Text.Json.Serialization;

namespace DocuMind.Models.DTOs;

public class DocumentResponse
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string FileName { get; set; } = string.Empty;
    public FileType FileType { get; set; }
    public string? Summary { get; set; }
    public string? ModelUsed { get; set; }
    public string[] Keywords { get; set; } = [];
    public DocumentStatus Status { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class DocumentUploadResponse
{
    public Guid DocumentId { get; set; }
    public string Status { get; set; } = "Processing";
}

public class AIProcessRequest
{
    [JsonPropertyName("document_id")]
    public Guid DocumentId { get; set; }

    [JsonPropertyName("file_path")]
    public string FilePath { get; set; } = string.Empty;

    [JsonPropertyName("file_type")]
    public FileType FileType { get; set; }
}

public class AIProcessResponse
{
    public string[] Keywords { get; set; } = [];
    public string Summary { get; set; } = string.Empty;
    public string? ModelUsed { get; set; }
}

public class DocumentSearchResultDto
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string FileName { get; set; } = string.Empty;
    public string FileType { get; set; } = string.Empty;
    public string? Summary { get; set; }
    public string[] Keywords { get; set; } = [];
    public string Status { get; set; } = string.Empty;
    public double HybridScore { get; set; }
    public DateTime CreatedAt { get; set; }
}
