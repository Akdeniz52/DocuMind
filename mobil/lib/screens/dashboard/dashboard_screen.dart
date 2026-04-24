import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../core/widgets/keyword_badge.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/document.dart';
import '../../models/document_search_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/theme_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DocumentProvider>().fetchDocuments().catchError(_showError);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(AppConstants.searchDebounce, () {
      final provider = context.read<DocumentProvider>();
      if (value.trim().length < AppConstants.searchMinChars) {
        provider.clearSearch();
      } else {
        provider.searchDocuments(value).catchError(_showError);
      }
    });
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  Future<void> _pickAndUpload() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.allowedFileExtensions,
        withData: false,
      );
      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      if (!mounted) return;
      await context.read<DocumentProvider>().uploadDocument(file);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doküman yüklendi ve kuyruğa alındı.')),
      );
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _confirmDelete(String id, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Belgeyi Sil'),
        content: Text('"$title" silinsin mi? Bu işlem geri alınamaz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<DocumentProvider>().deleteDocument(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doküman silindi.')),
      );
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final docProvider = context.watch<DocumentProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDarkActive =
        Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: isDarkActive ? 'Açık Tema' : 'Koyu Tema',
            icon: Icon(isDarkActive
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined),
            onPressed: themeProvider.toggleTheme,
          ),
          IconButton(
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          try {
            await context.read<DocumentProvider>().fetchDocuments();
          } catch (e) {
            _showError(e);
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _SearchBar(
              controller: _searchController,
              onChanged: _onSearchChanged,
              isSearching: docProvider.isSearching,
              onClear: () {
                _searchController.clear();
                _onSearchChanged('');
              },
            ),
            const SizedBox(height: 14),
            _UploadCard(
              isUploading: docProvider.isUploading,
              onUpload: _pickAndUpload,
            ),
            const SizedBox(height: 18),
            if (docProvider.isSearchActive)
              _SearchResults(
                results: docProvider.searchResults,
                isLoading: docProvider.isSearching,
                onTap: (id) => context.push('/document/$id'),
              )
            else
              _DocumentList(
                documents: docProvider.documents,
                isLoading: docProvider.isLoading,
                onTap: (id) => context.push('/document/$id'),
                onLongPress: (doc) => _confirmDelete(doc.id, doc.title),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.isSearching,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool isSearching;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Belge ara (en az 2 karakter)',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: isSearching
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : (controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: onClear,
                  )),
      ),
    );
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({required this.isUploading, required this.onUpload});

  final bool isUploading;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.upload_file,
                      color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yeni Doküman Yükle',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'PDF veya DOCX dosyası seç (maks 50 MB).',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: isUploading ? null : onUpload,
              icon: isUploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.add),
              label: Text(isUploading ? 'Yükleniyor...' : 'PDF veya DOCX Yükle'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentList extends StatelessWidget {
  const _DocumentList({
    required this.documents,
    required this.isLoading,
    required this.onTap,
    required this.onLongPress,
  });

  final List<Document> documents;
  final bool isLoading;
  final ValueChanged<String> onTap;
  final void Function(Document doc) onLongPress;

  @override
  Widget build(BuildContext context) {
    if (isLoading && documents.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (documents.isEmpty) {
      return const _EmptyState(
        icon: Icons.folder_open_outlined,
        title: 'Henüz belge yüklenmedi',
        message:
            'Yukarıdaki butonu kullanarak ilk PDF veya DOCX dosyanızı yükleyin.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Belgelerim (${documents.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        ...documents.map(
          (doc) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DocumentCard(
              title: doc.title,
              fileType: doc.fileType,
              status: doc.status,
              keywords: doc.keywords,
              createdAt: doc.createdAt,
              onTap: () => onTap(doc.id),
              onLongPress: () => onLongPress(doc),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.results,
    required this.isLoading,
    required this.onTap,
  });

  final List<DocumentSearchResult> results;
  final bool isLoading;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (isLoading && results.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (results.isEmpty) {
      return const _EmptyState(
        icon: Icons.search_off,
        title: 'Sonuç bulunamadı',
        message: 'Farklı anahtar kelimelerle tekrar arayın.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Arama Sonuçları (${results.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        ...results.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DocumentCard(
              title: r.title,
              fileType: r.fileType,
              status: r.status,
              keywords: r.keywords,
              createdAt: r.createdAt,
              hybridScore: r.hybridScore,
              onTap: () => onTap(r.id),
            ),
          ),
        ),
      ],
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.title,
    required this.fileType,
    required this.status,
    required this.keywords,
    required this.createdAt,
    required this.onTap,
    this.onLongPress,
    this.hybridScore,
  });

  final String title;
  final String fileType;
  final int status;
  final List<String> keywords;
  final String createdAt;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double? hybridScore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibleKeywords = keywords.take(3).toList();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  getFileIcon(fileType),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatDate(createdAt),
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: status),
                ],
              ),
              if (visibleKeywords.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: visibleKeywords
                      .map((k) => KeywordBadge(label: k))
                      .toList(),
                ),
              ],
              if (hybridScore != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.auto_awesome,
                        size: 14, color: scheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${(hybridScore! * 100).round()}% eşleşme',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(icon, size: 56, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
