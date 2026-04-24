import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/helpers.dart';
import '../../core/widgets/keyword_badge.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/document.dart';
import '../../providers/document_provider.dart';

class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({super.key, required this.documentId});

  final String documentId;

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  Future<Document>? _initialLoad;

  @override
  void initState() {
    super.initState();
    final provider = context.read<DocumentProvider>();
    _initialLoad = provider.fetchDocument(widget.documentId);
    _initialLoad!.then((doc) {
      if (!mounted) return;
      // Start polling only if the document is still being processed.
      if (doc.status == 1) {
        provider.startStatusPolling(widget.documentId);
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    context.read<DocumentProvider>().clearActiveDocument();
    super.dispose();
  }

  Future<void> _refresh() async {
    final provider = context.read<DocumentProvider>();
    try {
      final doc = await provider.fetchDocument(widget.documentId);
      if (doc.status == 1) {
        provider.startStatusPolling(widget.documentId);
      } else {
        provider.stopStatusPolling();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentProvider>();
    final active = provider.activeDocument;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(
          active?.title ?? 'Doküman',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<Document>(
        future: _initialLoad,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              active == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && active == null) {
            return _ErrorState(
              message: snapshot.error
                  .toString()
                  .replaceFirst('Exception: ', ''),
              onRetry: _refresh,
            );
          }

          final doc = active;
          if (doc == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _HeaderCard(doc: doc),
                const SizedBox(height: 16),
                if (doc.status == 1) const _ProcessingNotice(),
                if (doc.status == 1) const SizedBox(height: 16),
                if (doc.status == 3) ...[
                  const _FailureNotice(),
                  const SizedBox(height: 16),
                ],
                if (doc.keywords.isNotEmpty) ...[
                  _SectionTitle(
                    icon: Icons.label_outline,
                    title: 'Anahtar Kelimeler (${doc.keywords.length})',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: doc.keywords
                        .map((k) => KeywordBadge(label: k))
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                ],
                if (doc.summary != null && doc.summary!.trim().isNotEmpty) ...[
                  const _SectionTitle(
                    icon: Icons.notes,
                    title: 'Özet',
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        doc.summary!,
                        style: const TextStyle(height: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (doc.modelUsed != null && doc.modelUsed!.isNotEmpty)
                  _ModelFooter(modelUsed: doc.modelUsed!),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.doc});
  final Document doc;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            getFileIcon(doc.fileType, size: 36),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc.fileName,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Yüklenme: ${formatDate(doc.createdAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  StatusBadge(status: doc.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProcessingNotice extends StatelessWidget {
  const _ProcessingNotice();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              valueColor:
                  AlwaysStoppedAnimation<Color>(scheme.onTertiaryContainer),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Belge işleniyor. Sonuçlar otomatik olarak güncellenecek.',
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _FailureNotice extends StatelessWidget {
  const _FailureNotice();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Belge işlenirken bir hata oluştu. Lütfen yeniden yüklemeyi deneyin.',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _ModelFooter extends StatelessWidget {
  const _ModelFooter({required this.modelUsed});
  final String modelUsed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Center(
        child: Text(
          'Kullanılan AI modeli: $modelUsed',
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      ),
    );
  }
}
