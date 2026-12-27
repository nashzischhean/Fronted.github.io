import 'dart:typed_data';
import 'package:job_finder_app/l10n/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/resume_model.dart';

class ResumePreviewScreen extends StatefulWidget {
  const ResumePreviewScreen({
    required this.resume,
    required this.loadFile,
    super.key,
  });

  final ResumeModel resume;
  final Future<Uint8List> Function() loadFile;

  @override
  State<ResumePreviewScreen> createState() => _ResumePreviewScreenState();
}

class _ResumePreviewScreenState extends State<ResumePreviewScreen> {
  late Future<Uint8List> _file;

  @override
  void initState() {
    super.initState();
    _file = widget.loadFile();
  }

  void _retry() {
    setState(() {
      _file = widget.loadFile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.resume.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: FutureBuilder<Uint8List>(
        future: _file,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            );
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is ApiException
                ? error.friendlyMessage
                : tr('Could not load this resume: $error');
            return _ResumePreviewError(message: message, onRetry: _retry);
          }

          final bytes = snapshot.data!;
          if (!_containsPdfSignature(bytes)) {
            return _ResumePreviewError(
              message: tr('This file is not a readable PDF.'),
              onRetry: _retry,
            );
          }
          return _PdfDocumentView(bytes: bytes);
        },
      ),
    );
  }

  bool _containsPdfSignature(Uint8List bytes) {
    return String.fromCharCodes(bytes.take(1024)).contains('%PDF-');
  }
}

class _PdfDocumentView extends StatefulWidget {
  const _PdfDocumentView({required this.bytes});

  final Uint8List bytes;

  @override
  State<_PdfDocumentView> createState() => _PdfDocumentViewState();
}

class _PdfDocumentViewState extends State<_PdfDocumentView> {
  late final PdfController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = PdfController(document: PdfDocument.openData(widget.bytes));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error case final error?) {
      return _ResumePreviewError(
        message: tr('Could not open this PDF: $error'),
      );
    }

    return PdfView(
      controller: _controller,
      scrollDirection: Axis.vertical,
      onDocumentError: (error) {
        if (mounted) {
          setState(() => _error = error.toString());
        }
      },
    );
  }
}

class _ResumePreviewError extends StatelessWidget {
  const _ResumePreviewError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_outlined,
              size: 44,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            SizedBox(height: 12),
            Text(tr(message), textAlign: TextAlign.center),
            if (onRetry != null) ...[
              SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: Icon(Icons.refresh),
                label: Text(tr('Try again')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
