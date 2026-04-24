using System.Security.Claims;
using DocuMind.Models;
using DocuMind.Models.DTOs;
using DocuMind.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DocuMind.Controllers;

[ApiController]
[Route("api/documents")]
[Authorize]
public class DocumentController(IDocumentService documentService) : ControllerBase
{
    [HttpPost("upload")]
    [RequestSizeLimit(50 * 1024 * 1024)]
    public async Task<ActionResult<ApiResponse<DocumentUploadResponse>>> Upload([FromForm] IFormFile file)
    {
        var userId = GetUserId();
        var result = await documentService.UploadAsync(file, userId);
        return Ok(ApiResponse<DocumentUploadResponse>.Ok(result, "Document uploaded and queued for processing."));
    }

    [HttpGet("search")]
    public async Task<ActionResult<ApiResponse<List<DocumentSearchResultDto>>>> Search([FromQuery(Name = "q")] string? q)
    {
        if (string.IsNullOrWhiteSpace(q) || q.Trim().Length < 2)
        {
            return BadRequest(ApiResponse<List<DocumentSearchResultDto>>.Fail("Search query must be at least 2 characters."));
        }

        var userId = GetUserId();
        var results = await documentService.SearchDocumentsAsync(q.Trim(), userId);
        return Ok(ApiResponse<List<DocumentSearchResultDto>>.Ok(results));
    }

    [HttpGet]
    public async Task<ActionResult<ApiResponse<List<DocumentResponse>>>> GetMyDocuments()
    {
        var userId = GetUserId();
        var documents = await documentService.GetUserDocumentsAsync(userId);
        return Ok(ApiResponse<List<DocumentResponse>>.Ok(documents));
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<ApiResponse<DocumentResponse>>> GetById(Guid id)
    {
        var userId = GetUserId();
        var document = await documentService.GetDocumentByIdAsync(id, userId);
        return Ok(ApiResponse<DocumentResponse>.Ok(document));
    }

    [HttpGet("{id:guid}/file")]
    public async Task<IActionResult> GetFile(Guid id)
    {
        var userId = GetUserId();
        var (stream, contentType, _) = await documentService.GetDocumentFileAsync(id, userId);
        return new FileStreamResult(stream, contentType) { EnableRangeProcessing = true };
    }

    [HttpDelete("{id:guid}")]
    public async Task<ActionResult<ApiResponse<object>>> Delete(Guid id)
    {
        var userId = GetUserId();
        await documentService.DeleteDocumentAsync(id, userId);
        return Ok(ApiResponse<object>.Ok(null, "Document deleted."));
    }

    private Guid GetUserId()
    {
        var userIdClaim = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(userIdClaim, out var userId))
        {
            throw new UnauthorizedAccessException("Invalid token.");
        }

        return userId;
    }
}
