using System.ComponentModel.DataAnnotations;
using Pgvector;

namespace DocuMind.Models;

public enum FileType
{
    PDF = 0,
    DOCX = 1
}

public enum DocumentStatus
{
    Pending = 0,
    Processing = 1,
    Completed = 2,
    Failed = 3
}

public class Document
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }

    [Required]
    [MaxLength(256)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MaxLength(512)]
    public string FileName { get; set; } = string.Empty;

    public FileType FileType { get; set; }

    [Required]
    [MaxLength(1024)]
    public string FilePath { get; set; } = string.Empty;

    public string? Summary { get; set; }

    [MaxLength(128)]
    public string? ModelUsed { get; set; }

    public string[] Keywords { get; set; } = [];

    public Vector? Embedding { get; set; }

    public DocumentStatus Status { get; set; } = DocumentStatus.Pending;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public User User { get; set; } = null!;
}
