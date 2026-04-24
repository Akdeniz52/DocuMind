namespace DocuMind.Services;

public interface IAIService
{
    Task ProcessDocumentAsync(Guid documentId);
}
