import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';
import '../models/document.dart';
import '../models/document_search_result.dart';
import '../services/document_service.dart';

/// Owns the document list, the search-result list, and one-shot detail polling.
class DocumentProvider extends ChangeNotifier {
  DocumentProvider(this._documentService);

  final DocumentService _documentService;

  List<Document> _documents = [];
  List<DocumentSearchResult> _searchResults = [];
  Document? _activeDocument;

  bool _isLoading = false;
  bool _isUploading = false;
  bool _isSearching = false;
  bool _isSearchActive = false;
  String? _errorMessage;

  Timer? _pollTimer;

  List<Document> get documents => _documents;
  List<DocumentSearchResult> get searchResults => _searchResults;
  Document? get activeDocument => _activeDocument;

  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  bool get isSearching => _isSearching;
  bool get isSearchActive => _isSearchActive;
  String? get errorMessage => _errorMessage;

  // --- Listing ---------------------------------------------------------------

  Future<void> fetchDocuments() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _documents = await _documentService.getDocuments();
    } catch (e) {
      _errorMessage = dioErrorToMessage(e);
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Upload ---------------------------------------------------------------

  /// Returns the new document id on success so the caller can refresh / route.
  Future<String> uploadDocument(File file) async {
    _isUploading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _documentService.uploadDocument(file);
      // Refresh the list so the new card appears immediately.
      await fetchDocuments();
      return result.documentId;
    } catch (e) {
      _errorMessage = dioErrorToMessage(e);
      rethrow;
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }

  // --- Delete ---------------------------------------------------------------

  Future<void> deleteDocument(String id) async {
    try {
      await _documentService.deleteDocument(id);
      _documents.removeWhere((d) => d.id == id);
      _searchResults.removeWhere((d) => d.id == id);
      notifyListeners();
    } catch (e) {
      _errorMessage = dioErrorToMessage(e);
      rethrow;
    }
  }

  // --- Search ---------------------------------------------------------------

  /// Backend rejects queries shorter than 2 characters with HTTP 400, so we
  /// short-circuit here and just clear the result list.
  Future<void> searchDocuments(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < AppConstants.searchMinChars) {
      _isSearchActive = false;
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _isSearchActive = true;
    notifyListeners();
    try {
      _searchResults = await _documentService.searchDocuments(trimmed);
    } catch (e) {
      _searchResults = [];
      _errorMessage = dioErrorToMessage(e);
      rethrow;
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _isSearchActive = false;
    _searchResults = [];
    notifyListeners();
  }

  // --- Single document + status polling -------------------------------------

  Future<Document> fetchDocument(String id) async {
    final doc = await _documentService.getDocument(id);
    _activeDocument = doc;
    notifyListeners();
    return doc;
  }

  /// Polls `/api/documents/{id}` every 3s until the status leaves the
  /// `Processing` state, then auto-stops.
  void startStatusPolling(String id) {
    stopStatusPolling();
    _pollTimer = Timer.periodic(AppConstants.statusPollInterval, (_) async {
      try {
        final doc = await _documentService.getDocument(id);
        _activeDocument = doc;
        notifyListeners();
        if (doc.status != 1) {
          stopStatusPolling();
        }
      } catch (_) {
        // Swallow transient errors during polling; user can pull-to-refresh.
      }
    });
  }

  void stopStatusPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void clearActiveDocument() {
    stopStatusPolling();
    _activeDocument = null;
  }

  @override
  void dispose() {
    stopStatusPolling();
    super.dispose();
  }
}
