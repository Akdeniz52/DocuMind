import 'dart:io';

import 'package:dio/dio.dart';

import '../core/constants/api_constants.dart';
import '../models/document.dart';
import '../models/document_search_result.dart';

/// Result of a successful upload kick-off (the file is processed async on the
/// backend, so the client only receives an id + queued status).
class UploadResult {
  const UploadResult({required this.documentId, required this.status});

  final String documentId;
  final String status;
}

/// Document CRUD + semantic search calls.
class DocumentService {
  DocumentService(this._dio);

  final Dio _dio;

  Future<List<Document>> getDocuments() async {
    final response =
        await _dio.get<Map<String, dynamic>>(ApiConstants.documents);
    final list = response.data?['data'] as List<dynamic>? ?? const [];
    return list
        .map((e) => Document.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Document> getDocument(String id) async {
    final response = await _dio
        .get<Map<String, dynamic>>(ApiConstants.documentById(id));
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception('Doküman bulunamadı.');
    }
    return Document.fromJson(data);
  }

  Future<UploadResult> uploadDocument(File file) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path, filename: fileName),
    });

    final response = await _dio.post<Map<String, dynamic>>(
      ApiConstants.documentUpload,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception('Yükleme başarısız.');
    }
    return UploadResult(
      documentId: data['documentId']?.toString() ?? '',
      status: data['status']?.toString() ?? 'Processing',
    );
  }

  Future<void> deleteDocument(String id) async {
    await _dio.delete<Map<String, dynamic>>(ApiConstants.documentById(id));
  }

  Future<List<DocumentSearchResult>> searchDocuments(String query) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiConstants.documentSearch,
      queryParameters: {'q': query},
    );
    final list = response.data?['data'] as List<dynamic>? ?? const [];
    return list
        .map((e) =>
            DocumentSearchResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
