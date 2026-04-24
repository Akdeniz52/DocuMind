using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using DocuMind.Data;
using DocuMind.Models;
using DocuMind.Models.DTOs;
using Microsoft.EntityFrameworkCore;
using Pgvector;
using Pgvector.EntityFrameworkCore;

namespace DocuMind.Services;

public class DocumentService(
    AppDbContext dbContext,
    IServiceScopeFactory scopeFactory,
    IWebHostEnvironment environment,
    IHttpClientFactory httpClientFactory,
    ILogger<DocumentService> logger) : IDocumentService
{
    private const long MaxFileSize = 50 * 1024 * 1024;
    private static readonly string[] AllowedExtensions = [".pdf", ".docx"];

    public async Task<DocumentUploadResponse> UploadAsync(IFormFile file, Guid userId)
    {
        ValidateFile(file);

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        var fileType = extension == ".pdf" ? FileType.PDF : FileType.DOCX;
        var uploadsRoot = Path.Combine(environment.ContentRootPath, "uploads", userId.ToString());
        Directory.CreateDirectory(uploadsRoot);

        var savedFileName = $"{Guid.NewGuid()}_{Path.GetFileName(file.FileName)}";
        var absoluteFilePath = Path.Combine(uploadsRoot, savedFileName);
        await using (var stream = new FileStream(absoluteFilePath, FileMode.Create))
        {
            await file.CopyToAsync(stream);
        }

        var document = new Document
        {
            UserId = userId,
            Title = Path.GetFileNameWithoutExtension(file.FileName),
            FileName = file.FileName,
            FileType = fileType,
            FilePath = absoluteFilePath,
            Status = DocumentStatus.Pending,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };

        dbContext.Documents.Add(document);
        await dbContext.SaveChangesAsync();

        _ = Task.Run(async () =>
        {
            try
            {
                using var scope = scopeFactory.CreateScope();
                var aiService = scope.ServiceProvider.GetRequiredService<IAIService>();
                await aiService.ProcessDocumentAsync(document.Id);
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Background processing failed for document {DocumentId}", document.Id);
            }
        });

        return new DocumentUploadResponse
        {
            DocumentId = document.Id,
            Status = DocumentStatus.Processing.ToString()
        };
    }

    public async Task<List<DocumentResponse>> GetUserDocumentsAsync(Guid userId)
    {
        var documents = await dbContext.Documents
            .Where(x => x.UserId == userId)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return documents.Select(MapDocument).ToList();
    }

    public async Task<DocumentResponse> GetDocumentByIdAsync(Guid documentId, Guid userId)
    {
        var document = await dbContext.Documents
            .FirstOrDefaultAsync(x => x.Id == documentId && x.UserId == userId)
            ?? throw new KeyNotFoundException("Document not found.");

        return MapDocument(document);
    }

    public async Task<(Stream Stream, string ContentType, string FileName)> GetDocumentFileAsync(
        Guid documentId,
        Guid userId)
    {
        var document = await dbContext.Documents
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.Id == documentId && x.UserId == userId)
            ?? throw new KeyNotFoundException("Document not found.");

        if (!File.Exists(document.FilePath))
        {
            throw new KeyNotFoundException("Document file not found on disk.");
        }

        var stream = new FileStream(
            document.FilePath,
            FileMode.Open,
            FileAccess.Read,
            FileShare.Read,
            bufferSize: 4096,
            FileOptions.Asynchronous);

        var contentType = document.FileType == FileType.PDF
            ? "application/pdf"
            : "application/vnd.openxmlformats-officedocument.wordprocessingml.document";

        return (stream, contentType, document.FileName);
    }

    public async Task DeleteDocumentAsync(Guid documentId, Guid userId)
    {
        var document = await dbContext.Documents
            .FirstOrDefaultAsync(x => x.Id == documentId && x.UserId == userId)
            ?? throw new KeyNotFoundException("Document not found.");

        if (File.Exists(document.FilePath))
        {
            File.Delete(document.FilePath);
        }

        dbContext.Documents.Remove(document);
        await dbContext.SaveChangesAsync();
    }

    public async Task<List<DocumentSearchResultDto>> SearchDocumentsAsync(string query, Guid userId, int limit = 10)
    {
        var trimmed = query.Trim();
        var likePattern = $"%{trimmed}%";

        // 1) Literal isim eşleşmeleri: embedding olmasa da bu listede her zaman görünürler.
        var nameRows = await dbContext.Documents
            .AsNoTracking()
            .Where(d => d.UserId == userId &&
                (EF.Functions.ILike(d.FileName, likePattern) ||
                 EF.Functions.ILike(d.Title, likePattern)))
            .OrderByDescending(d => d.CreatedAt)
            .Take(limit * 2)
            .Select(d => new SearchRow
            {
                Id = d.Id,
                Title = d.Title,
                FileName = d.FileName,
                FileType = d.FileType,
                Summary = d.Summary,
                Keywords = d.Keywords,
                Status = d.Status,
                CreatedAt = d.CreatedAt,
                Distance = null
            })
            .ToListAsync();

        // 2) Semantik arama; AI servisi cevap vermezse sessizce atlanır, isim sonuçları yine döner.
        List<SearchRow> semanticRows = [];
        try
        {
            var client = httpClientFactory.CreateClient("AIService");
            var embedRequestJson = JsonSerializer.Serialize(new { text = trimmed });
            using var embedResponse = await client.PostAsync(
                "/embed",
                new StringContent(embedRequestJson, Encoding.UTF8, "application/json"));

            embedResponse.EnsureSuccessStatusCode();

            var embedJson = await embedResponse.Content.ReadAsStringAsync();
            var embedResult = JsonSerializer.Deserialize<EmbedApiResponse>(embedJson, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });

            if (embedResult is not null && embedResult.Success && embedResult.Embedding.Length > 0)
            {
                var queryVector = new Vector(embedResult.Embedding);

                semanticRows = await dbContext.Documents
                    .AsNoTracking()
                    .Where(d => d.UserId == userId && d.Embedding != null)
                    .Select(d => new SearchRow
                    {
                        Id = d.Id,
                        Title = d.Title,
                        FileName = d.FileName,
                        FileType = d.FileType,
                        Summary = d.Summary,
                        Keywords = d.Keywords,
                        Status = d.Status,
                        CreatedAt = d.CreatedAt,
                        Distance = d.Embedding!.CosineDistance(queryVector)
                    })
                    .OrderBy(x => x.Distance)
                    .Take(limit * 3)
                    .ToListAsync();
            }
            else
            {
                logger.LogWarning(
                    "Embedding service returned no vector for search query. Success={Success}, Error={Error}",
                    embedResult?.Success,
                    embedResult?.Error);
            }
        }
        catch (Exception ex)
        {
            logger.LogWarning(ex, "Semantic search unavailable, falling back to name matches only.");
        }

        // 3) Birleştirme: isim eşleşmesi her zaman 1.0 ile en üste gelir; semantikler kendi hibrit skoruyla sıralanır.
        var merged = new Dictionary<Guid, (SearchRow Row, double HybridScore)>();

        foreach (var row in semanticRows)
        {
            var semanticSimilarity = 1.0 - (row.Distance ?? 1.0);
            var keywordBoost = CalculateKeywordBoost(trimmed, row.Keywords, row.Title);
            var hybridScore = semanticSimilarity * 0.7 + Math.Min(keywordBoost, 1.0) * 0.3;
            merged[row.Id] = (row, hybridScore);
        }

        foreach (var row in nameRows)
        {
            merged[row.Id] = (row, 1.0);
        }

        return merged.Values
            .OrderByDescending(t => t.HybridScore)
            .ThenByDescending(t => t.Row.CreatedAt)
            .Take(limit)
            .Select(t => new DocumentSearchResultDto
            {
                Id = t.Row.Id,
                Title = t.Row.Title,
                FileName = t.Row.FileName,
                FileType = t.Row.FileType.ToString(),
                Summary = t.Row.Summary,
                Keywords = t.Row.Keywords,
                Status = t.Row.Status.ToString(),
                HybridScore = t.HybridScore,
                CreatedAt = t.Row.CreatedAt
            })
            .ToList();
    }

    private static double CalculateKeywordBoost(string query, string[] keywords, string title)
    {
        var queryLower = query.ToLower();
        var titleLower = title.ToLower();

        double boost = 0;

        // Adım 1: Tam sorgu eşleşmesi (keywords + title)
        foreach (var kw in keywords)
        {
            if (string.IsNullOrEmpty(kw))
            {
                continue;
            }

            if (kw.ToLower().Contains(queryLower))
            {
                boost += 0.40;
                break;
            }
        }

        if (titleLower.Contains(queryLower))
        {
            boost += 0.20;
        }

        // Adım 2: Her keyword için sorguda geçiş
        foreach (var kw in keywords)
        {
            if (string.IsNullOrEmpty(kw))
            {
                continue;
            }

            if (queryLower.Contains(kw.ToLower()))
            {
                boost += 0.20;
            }
        }

        // Adım 3: Tek kelime eşleşmesi
        var words = query.Split([' '], StringSplitOptions.RemoveEmptyEntries);
        foreach (var word in words)
        {
            if (word.Length < 3)
            {
                continue;
            }

            var wordLower = word.ToLower();

            foreach (var kw in keywords)
            {
                if (string.IsNullOrEmpty(kw))
                {
                    continue;
                }

                if (kw.ToLower().Contains(wordLower))
                {
                    boost += 0.15;
                    break;
                }
            }
        }

        return boost;
    }

    private sealed class SearchRow
    {
        public Guid Id { get; set; }
        public string Title { get; set; } = string.Empty;
        public string FileName { get; set; } = string.Empty;
        public FileType FileType { get; set; }
        public string? Summary { get; set; }
        public string[] Keywords { get; set; } = [];
        public DocumentStatus Status { get; set; }
        public DateTime CreatedAt { get; set; }
        public double? Distance { get; set; }
    }

    private sealed class EmbedApiResponse
    {
        [JsonPropertyName("embedding")]
        public float[] Embedding { get; set; } = [];

        [JsonPropertyName("success")]
        public bool Success { get; set; }

        [JsonPropertyName("error")]
        public string? Error { get; set; }
    }

    private static DocumentResponse MapDocument(Document document)
    {
        return new DocumentResponse
        {
            Id = document.Id,
            UserId = document.UserId,
            Title = document.Title,
            FileName = document.FileName,
            FileType = document.FileType,
            Summary = document.Summary,
            ModelUsed = document.ModelUsed,
            Keywords = document.Keywords,
            Status = document.Status,
            CreatedAt = document.CreatedAt,
            UpdatedAt = document.UpdatedAt
        };
    }

    private static void ValidateFile(IFormFile file)
    {
        if (file.Length == 0)
        {
            throw new InvalidOperationException("File cannot be empty.");
        }

        if (file.Length > MaxFileSize)
        {
            throw new InvalidOperationException("File size exceeds 50MB limit.");
        }

        var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (!AllowedExtensions.Contains(extension))
        {
            throw new InvalidOperationException("Only PDF and DOCX files are allowed.");
        }
    }
}
