import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';
import 'claim_model.dart';

class ClaimService {
  ClaimService({ApiClient? apiClient})
    : _api = (apiClient ?? ApiClient.instance).dio;

  static const int maxFileSize = 10 * 1024 * 1024;
  static const int maxAttachments = 5;
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  final Dio _api;

  Future<ClaimsResult> fetchClaims() async {
    try {
      final response = await _api.get<Map<String, dynamic>>('/claims');
      return ClaimsResult.fromJson(response.data ?? const <String, dynamic>{});
    } on DioException catch (error) {
      throw Exception(ApiClient.instance.errorMessage(error));
    }
  }

  Future<ClaimItem> createClaim({
    required int contractId,
    required int claimTypeId,
    required DateTime incidentDate,
    required String location,
    required String description,
    List<PlatformFile> attachments = const [],
  }) async {
    if (attachments.length > maxAttachments) {
      throw Exception('Vous pouvez joindre jusqu’à 5 pièces justificatives.');
    }

    final attachmentFiles = <String, MultipartFile>{};
    for (var i = 0; i < attachments.length; i++) {
      final file = attachments[i];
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

      final Uint8List bytes = await file.readAsBytes();
      if (bytes.length > maxFileSize) {
        throw Exception(
          'Chaque pièce justificative ne doit pas dépasser 10 Mo.',
        );
      }

      attachmentFiles['attachments[$i]'] = MultipartFile.fromBytes(
        bytes,
        filename: file.name,
      );
    }

    try {
      final formData = FormData.fromMap({
        'contract_id': contractId,
        'claim_type_id': claimTypeId,
        'incident_date': _dateOnly(incidentDate),
        'location': location.trim(),
        'description': description.trim(),
        ...attachmentFiles,
      });
      final response = await _api.post<Map<String, dynamic>>(
        '/claims',
        data: formData,
      );
      final data = response.data?['data'];
      if (data is Map) {
        return ClaimItem.fromJson(Map<String, dynamic>.from(data));
      }
      throw Exception('Réponse du serveur invalide.');
    } on DioException catch (error) {
      throw Exception(ApiClient.instance.errorMessage(error));
    }
  }

  String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  String _dateOnly(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}
