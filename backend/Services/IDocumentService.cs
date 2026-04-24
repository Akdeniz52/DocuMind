using DocuMind.Models.DTOs;

namespace DocuMind.Services;

public interface IDocumentService
{
    Task<DocumentUploadResponse> UploadAsync(IFormFile file, Guid userId);
    Task<List<DocumentResponse>> GetUserDocumentsAsync(Guid userId);
    Task<DocumentResponse> GetDocumentByIdAsync(Guid documentId, Guid userId);
    Task<(Stream Stream, string ContentType, string FileName)> GetDocumentFileAsync(Guid documentId, Guid userId);
    Task DeleteDocumentAsync(Guid documentId, Guid userId);
    Task<List<DocumentSearchResultDto>> SearchDocumentsAsync(string query, Guid userId, int limit = 10);
}
