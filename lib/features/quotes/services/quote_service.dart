import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';

import '../../../core/network/api_client.dart';
import '../models/quote_model.dart';

class QuoteService {
  QuoteService({ApiClient? apiClient})
    : _api = (apiClient ?? ApiClient.instance).dio,
      _client = apiClient ?? ApiClient.instance;

  static const int maxFileSize = 10 * 1024 * 1024;
  static const int maxAttachments = 20;
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  final Dio _api;
  final ApiClient _client;

  Future<List<QuoteModel>> fetchQuotes() async {
    final overview = await fetchOverview();
    return overview.quotes;
  }

  Future<QuoteOverview> fetchOverview() async {
    final response = await _api.get<Map<String, dynamic>>('/quotes');
    return QuoteOverview.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<QuoteCatalog> fetchCatalog() async {
    final response = await _api.get<Map<String, dynamic>>('/quotes/catalog');
    return QuoteCatalog.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<QuoteFormDefinition> fetchForm({
    required String product,
    int? formId,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      '/quotes/forms/$product',
      queryParameters: formId == null ? null : {'form_id': formId},
    );
    final data = response.data?['data'];
    if (data is Map) {
      return QuoteFormDefinition.fromJson(Map<String, dynamic>.from(data));
    }
    throw const FormatException(
      'La réponse du serveur pour le formulaire est invalide.',
    );
  }

  Future<Uint8List> fetchQuotePdf(int quoteId) async {
    if (quoteId <= 0) {
      throw Exception('Le document PDF est indisponible pour ce devis.');
    }

    try {
      final response = await _api.get<List<int>>(
        '/quotes/$quoteId/pdf',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Le document PDF est vide ou indisponible.');
      }

      return Uint8List.fromList(bytes);
    } on DioException catch (error) {
      throw Exception(_client.errorMessage(error));
    }
  }

  Future<void> downloadQuotePdf(QuoteModel quote) async {
    if (quote.id <= 0) {
      throw Exception('Le document PDF est indisponible pour ce devis.');
    }

    try {
      final response = await _api.get<List<int>>(
        '/quotes/${quote.id}/pdf/download',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Le document PDF est vide ou indisponible.');
      }

      await FileSaver.instance.saveFile(
        name: pdfFileName(quote),
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
    } on DioException catch (error) {
      throw Exception(_client.errorMessage(error));
    }
  }

  Future<QuoteModel> submitQuote({
    required String product,
    int? formId,
    required Map<String, String> fields,
    Map<int, PlatformFile> files = const {},
  }) async {
    if (files.length > maxAttachments) {
      throw Exception(
        'Vous pouvez joindre jusqu’à $maxAttachments pièces justificatives.',
      );
    }

    final uploadedFiles = <String, MultipartFile>{};
    for (final entry in files.entries) {
      final file = entry.value;
      final extension = _extensionOf(file.name);
      if (!allowedExtensions.contains(extension)) {
        throw Exception(
          'Les pièces justificatives doivent être au format PDF, JPG ou PNG.',
        );
      }

      final length = await file.length();
      if (length != null && length > maxFileSize) {
        throw Exception(
          'Chaque pièce justificative ne doit pas dépasser 10 Mo.',
        );
      }

      Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (_) {
        throw Exception('Impossible de lire le fichier « ${file.name} ».');
      }
      if (bytes.length > maxFileSize) {
        throw Exception(
          'Chaque pièce justificative ne doit pas dépasser 10 Mo.',
        );
      }

      uploadedFiles['files[${entry.key}]'] = MultipartFile.fromBytes(
        bytes,
        filename: file.name,
      );
    }

    final submittedFields = <String, String>{};
    for (final entry in fields.entries) {
      final value = entry.value.trim();
      if (entry.key.trim().isNotEmpty && value.isNotEmpty) {
        submittedFields[entry.key] = value;
      }
    }

    try {
      final formData = FormData.fromMap({
        'product': product,
        'form_id': ?formId,
        'fields': jsonEncode(submittedFields),
        ...uploadedFiles,
      });
      final response = await _api.post<Map<String, dynamic>>(
        '/quotes',
        data: formData,
      );
      final data = response.data?['data'];
      if (data is Map) {
        return QuoteModel.fromJson(Map<String, dynamic>.from(data));
      }
      throw Exception('Réponse du serveur invalide.');
    } on DioException catch (error) {
      throw Exception(_client.errorMessage(error));
    }
  }

  String pdfFileName(QuoteModel quote) {
    final rawReference = quote.reference.trim().isEmpty
        ? '${quote.id}'
        : quote.reference.trim();
    final reference = rawReference
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final category = quote.resolvedStatusCategory;
    final prefix = category == 'available' || category == 'accepted'
        ? 'Carrez-Devis'
        : 'Carrez-Demande-de-devis';
    return '$prefix-${reference.isEmpty ? quote.id : reference}';
  }

  String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }
}
