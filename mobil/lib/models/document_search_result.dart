import 'document.dart';

/// Decodes `DocumentSearchResultDto` returned by `/api/documents/search`.
class DocumentSearchResult {
  const DocumentSearchResult({
    required this.id,
    required this.title,
    required this.fileName,
    required this.fileType,
    required this.summary,
    required this.keywords,
    required this.status,
    required this.hybridScore,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String fileName;
  final String fileType;
  final String? summary;
  final List<String> keywords;
  final int status;

  /// Cosine-similarity + keyword-boost composite in the [0, 1] range.
  final double hybridScore;
  final String createdAt;

  factory DocumentSearchResult.fromJson(Map<String, dynamic> json) {
    return DocumentSearchResult(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? '',
      fileType: parseFileType(json['fileType']),
      summary: json['summary'] as String?,
      keywords: parseKeywords(json['keywords']),
      status: parseStatus(json['status']),
      hybridScore: (json['hybridScore'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}
