/// Decodes the backend `DocumentResponse` payload.
///
/// The backend serialises the `FileType` and `DocumentStatus` enums as ints
/// for `/api/documents` and `/api/documents/{id}` but as strings ("PDF",
/// "Pending"...) for the search endpoint, so `fromJson` accepts both.
class Document {
  const Document({
    required this.id,
    required this.title,
    required this.fileName,
    required this.fileType,
    required this.summary,
    required this.keywords,
    required this.status,
    required this.modelUsed,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String fileName;

  /// Always normalised to "PDF" or "DOCX".
  final String fileType;

  final String? summary;
  final List<String> keywords;

  /// Normalised to int: 0=Pending, 1=Processing, 2=Completed, 3=Failed.
  final int status;

  final String? modelUsed;
  final String createdAt;
  final String updatedAt;

  factory Document.fromJson(Map<String, dynamic> json) {
    return Document(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? '',
      fileType: parseFileType(json['fileType']),
      summary: json['summary'] as String?,
      keywords: parseKeywords(json['keywords']),
      status: parseStatus(json['status']),
      modelUsed: json['modelUsed'] as String?,
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
    );
  }
}

/// Accepts int (0/1) or string ("PDF"/"DOCX") and returns the normalised label.
String parseFileType(dynamic value) {
  if (value is int) {
    return value == 1 ? 'DOCX' : 'PDF';
  }
  if (value is String) {
    final upper = value.toUpperCase();
    if (upper == 'DOCX') return 'DOCX';
    return 'PDF';
  }
  return 'PDF';
}

/// Accepts int (0..3) or string ("Pending"/...) and returns the int code.
int parseStatus(dynamic value) {
  if (value is int) return value;
  if (value is String) {
    switch (value) {
      case 'Pending':
        return 0;
      case 'Processing':
        return 1;
      case 'Completed':
        return 2;
      case 'Failed':
        return 3;
    }
  }
  return 0;
}

List<String> parseKeywords(dynamic value) {
  if (value is List) {
    return value.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
  }
  return const [];
}
