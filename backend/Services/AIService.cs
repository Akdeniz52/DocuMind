using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using DocuMind.Data;
using DocuMind.Models;
using Microsoft.EntityFrameworkCore;
using Pgvector;

namespace DocuMind.Services;

public class AIService(
    AppDbContext dbContext,
    IHttpClientFactory httpClientFactory,
    ILogger<AIService> logger) : IAIService
{
    public async Task ProcessDocumentAsync(Guid documentId)
    {
        var document = await dbContext.Documents.FirstOrDefaultAsync(x => x.Id == documentId);
        if (document is null)
        {
            return;
        }

        try
        {
            document.Status = DocumentStatus.Processing;
            document.UpdatedAt = DateTime.UtcNow;
            await dbContext.SaveChangesAsync();

            var requestBody = new ProcessRequest
            {
                DocumentId = document.Id,
                FilePath = document.FilePath,
                FileType = document.FileType.ToString(),
                FileName = document.FileName
            };

            var client = httpClientFactory.CreateClient("AIService");
            var response = await client.PostAsync(
                "/process",
                new StringContent(JsonSerializer.Serialize(requestBody), Encoding.UTF8, "application/json"));

            response.EnsureSuccessStatusCode();

            var responseText = await response.Content.ReadAsStringAsync();
            var aiResponse = JsonSerializer.Deserialize<ProcessResponse>(responseText, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });

            if (aiResponse is null)
            {
                throw new InvalidOperationException("AI service returned invalid response.");
            }

            if (!aiResponse.Success)
            {
                throw new InvalidOperationException(aiResponse.Error ?? "AI service failed to process document.");
            }

            if (aiResponse.Keywords.Length == 0)
            {
                throw new InvalidOperationException("AI service returned empty keywords.");
            }

            document.Keywords = aiResponse.Keywords;
            document.Summary = aiResponse.Summary;
            document.ModelUsed = aiResponse.ModelUsed;

            if (aiResponse.Embedding is { Length: > 0 })
            {
                document.Embedding = new Vector(aiResponse.Embedding);
            }
            else
            {
                logger.LogWarning("No embedding returned for document {DocumentId}", documentId);
            }

            document.Status = DocumentStatus.Completed;
            document.UpdatedAt = DateTime.UtcNow;
            await dbContext.SaveChangesAsync();
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to process document {DocumentId}", documentId);
            document.Status = DocumentStatus.Failed;
            document.UpdatedAt = DateTime.UtcNow;
            await dbContext.SaveChangesAsync();
        }
    }

    private class ProcessRequest
    {
        [JsonPropertyName("document_id")]
        public Guid DocumentId { get; set; }

        [JsonPropertyName("file_path")]
        public string FilePath { get; set; } = string.Empty;

        [JsonPropertyName("file_type")]
        public string FileType { get; set; } = string.Empty;

        [JsonPropertyName("file_name")]
        public string FileName { get; set; } = string.Empty;
    }

    private class ProcessResponse
    {
        [JsonPropertyName("success")]
        public bool Success { get; set; }

        [JsonPropertyName("error")]
        public string? Error { get; set; }

        [JsonPropertyName("keywords")]
        public string[] Keywords { get; set; } = [];

        [JsonPropertyName("summary")]
        public string Summary { get; set; } = string.Empty;

        [JsonPropertyName("model_used")]
        public string? ModelUsed { get; set; }

        [JsonPropertyName("embedding")]
        public float[]? Embedding { get; set; }
    }
}
