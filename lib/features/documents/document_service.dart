import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import 'document_model.dart';

class DocumentService {
  DocumentService({ApiClient? apiClient})
    : _api = (apiClient ?? ApiClient.instance).dio;

  static const int maxFileSize = 10 * 1024 * 1024;
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  final Dio _api;

  Future<DocumentsResult> fetchDocuments() async {
    try {
      final response = await _api.get<Map<String, dynamic>>('/documents');
      final payload = response.data ?? const <String, dynamic>{};
      final meta = payload['meta'];
      final values = payload['data'];
      final documents = values is List
          ? values
                .whereType<Map>()
                .map(
                  (item) => DocumentItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : <DocumentItem>[];

      return DocumentsResult(
        documents: documents,
        crmConnected: meta is Map ? meta['crm_connected'] != false : true,
      );
    } on DioException catch (error) {
      throw Exception(ApiClient.instance.errorMessage(error));
    }
  }

  Future<DocumentItem> uploadDocument({
    required String type,
    required PlatformFile file,
  }) async {
    final extension = _extensionOf(file.name);
    if (!allowedExtensions.contains(extension)) {
      throw Exception('Le document doit être au format PDF, JPG ou PNG.');
    }

    final length = await file.length();
    if (length != null && length > maxFileSize) {
      throw Exception('Le document ne doit pas dépasser 10 Mo.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > maxFileSize) {
      throw Exception('Le document ne doit pas dépasser 10 Mo.');
    }

    try {
      final formData = FormData.fromMap({
        'type': type,
        'document': MultipartFile.fromBytes(bytes, filename: file.name),
      });
      final response = await _api.post<Map<String, dynamic>>(
        '/documents',
        data: formData,
      );
      final data = response.data?['data'];
      if (data is Map) {
        return DocumentItem.fromJson(Map<String, dynamic>.from(data));
      }
      throw Exception('Réponse du serveur invalide.');
    } on DioException catch (error) {
      throw Exception(ApiClient.instance.errorMessage(error));
    }
  }

  Future<void> downloadDocument(DocumentItem document) async {
    if (document.leadId == null ||
        document.fieldId == null ||
        !document.downloadAvailable) {
      throw Exception('Téléchargement indisponible pour ce document.');
    }

    try {
      final response = await _api.get<List<int>>(
        '/documents/${document.leadId}/${document.fieldId}/download',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Le document est vide ou indisponible.');
      }

      final mimeType = (document.mimeType ??
              response.headers.value('content-type') ??
              '')
          .split(';')
          .first
          .trim()
          .toLowerCase();

      final (extension, saverMime) = switch (mimeType) {
        'image/png' => ('png', MimeType.png),
        'image/jpeg' => ('jpg', MimeType.jpeg),
        _ => ('pdf', MimeType.pdf),
      };

      await FileSaver.instance.saveFile(
        name: _baseName(document.downloadName ?? 'Carrez-document'),
        bytes: Uint8List.fromList(bytes),
        fileExtension: extension,
        mimeType: saverMime,
      );
    } on DioException catch (error) {
      throw Exception(ApiClient.instance.errorMessage(error));
    }
  }

  Future<void> viewDocument(DocumentItem document) async {
    final viewUrl = document.viewUrl;
    if (viewUrl == null || viewUrl.isEmpty || !document.downloadAvailable) {
      throw Exception('Aperçu indisponible pour ce document.');
    }

    final uri = Uri.tryParse(viewUrl);
    if (uri == null) {
      throw Exception('Lien d’aperçu invalide.');
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      throw Exception('Impossible d’ouvrir l’aperçu du document.');
    }
  }

  String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  String _baseName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return name;
    return name.substring(0, dot);
  }
}
