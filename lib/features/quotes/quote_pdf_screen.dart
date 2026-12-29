import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import 'models/quote_model.dart';
import 'services/quote_service.dart';

class QuotePdfScreen extends StatefulWidget {
  const QuotePdfScreen({
    super.key,
    required this.quote,
    this.service,
    this.previewBuilder,
  });

  final QuoteModel quote;
  final QuoteService? service;
  final Widget Function(BuildContext context, Uint8List bytes)? previewBuilder;

  @override
  State<QuotePdfScreen> createState() => _QuotePdfScreenState();
}

class _QuotePdfScreenState extends State<QuotePdfScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);
  static const background = Color(0xFFF4F8FC);

  late final QuoteService _service;
  Uint8List? _bytes;
  String? _error;
  bool _loading = true;
  bool _downloading = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? QuoteService();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final bytes = await _service.fetchQuotePdf(widget.quote.id);
      if (!mounted) return;
      setState(() => _bytes = bytes);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _message(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return text;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _download() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      await _service.downloadQuotePdf(widget.quote);
      _showMessage('Le document PDF a été enregistré.');
    } catch (error) {
      _showMessage(_message(error));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _print() async {
    final bytes = _bytes;
    if (bytes == null || _printing) return;
    setState(() => _printing = true);
    try {
      await Printing.layoutPdf(
        name: '${_service.pdfFileName(widget.quote)}.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      _showMessage('Impossible de lancer l’impression : ${_message(error)}');
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Widget _loadingState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: primary),
          SizedBox(height: 16),
          Text(
            'Préparation de votre document…',
            style: TextStyle(color: muted, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF1FC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_outlined,
                color: primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Document PDF indisponible',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _error ?? 'Le document n’a pas pu être chargé.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadPdf,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: OutlinedButton.styleFrom(
                foregroundColor: primary,
                side: const BorderSide(color: border),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _document(Uint8List bytes) {
    final preview =
        widget.previewBuilder?.call(context, bytes) ??
        PdfPreview(
          build: (_) async => bytes,
          pdfFileName: '${_service.pdfFileName(widget.quote)}.pdf',
          allowPrinting: false,
          allowSharing: false,
          canDebug: false,
          canChangeOrientation: false,
          canChangePageFormat: false,
          useActions: false,
          maxPageWidth: 900,
          padding: const EdgeInsets.all(12),
          loadingWidget: const Center(
            child: CircularProgressIndicator(color: primary),
          ),
        );

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _downloading ? null : _download,
                icon: _downloading
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_outlined, size: 19),
                label: const Text('Télécharger'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: const BorderSide(color: border),
                  minimumSize: const Size(0, 46),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _printing ? null : _print,
                icon: _printing
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.print_outlined, size: 19),
                label: const Text('Imprimer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: preview),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Document PDF',
              style: TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              widget.quote.reference,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? _loadingState()
          : _error != null || _bytes == null
          ? _errorState()
          : _document(_bytes!),
    );
  }
}
