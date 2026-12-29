import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_saver/file_saver.dart';

import '../../../core/network/api_client.dart';
import '../models/payment_models.dart';

class PaymentService {
  PaymentService({ApiClient? apiClient})
    : _api = (apiClient ?? ApiClient.instance).dio;

  final Dio _api;

  Future<PaymentSummary> fetchSummary() async {
    final response = await _api.get<Map<String, dynamic>>('/payments/summary');
    return PaymentSummary.fromJson(response.data ?? const {});
  }

  Future<List<PaymentTransaction>> fetchPayments({
    String? status,
    String? contractReference,
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      '/payments',
      queryParameters: _filters(
        status: status,
        contractReference: contractReference,
        from: from,
        to: to,
      ),
    );
    return _transactions(response.data?['data']);
  }

  Future<List<PaymentTransaction>> fetchSchedules({
    String? status,
    String? contractReference,
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      '/payments/schedules',
      queryParameters: _filters(
        status: status,
        contractReference: contractReference,
        from: from,
        to: to,
      ),
    );
    return _transactions(response.data?['data']);
  }

  Future<List<PaymentContract>> fetchContracts() async {
    final response = await _api.get<Map<String, dynamic>>('/payments/contracts');
    final values = response.data?['data'];
    if (values is! List) return const [];

    return values
        .whereType<Map>()
        .map((item) => PaymentContract.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<String> checkout(int paymentId) async {
    try {
      final response = await _api.post<Map<String, dynamic>>(
        '/payments/$paymentId/checkout',
      );
      return response.data?['message']?.toString() ??
          'Le paiement en ligne n’est pas disponible.';
    } on DioException catch (error) {
      throw Exception(ApiClient.instance.errorMessage(error));
    }
  }

  Future<void> downloadReceipt(PaymentTransaction payment) async {
    final response = await _api.get<List<int>>(
      '/payments/${payment.id}/receipt',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Le reçu est vide ou indisponible.');
    }

    final contentType = response.headers
        .value('content-type')
        ?.split(';')
        .first
        .trim()
        .toLowerCase();
    final (extension, mimeType) = switch (contentType) {
      'image/png' => ('png', MimeType.png),
      'image/jpeg' => ('jpg', MimeType.jpeg),
      _ => ('pdf', MimeType.pdf),
    };

    await FileSaver.instance.saveFile(
      name: 'Carrez-recu-${payment.id}',
      bytes: Uint8List.fromList(bytes),
      fileExtension: extension,
      mimeType: mimeType,
    );
  }

  Map<String, dynamic> _filters({
    String? status,
    String? contractReference,
    DateTime? from,
    DateTime? to,
  }) {
    final values = <String, dynamic>{};
    if (status != null && status != 'all') values['status'] = status;
    if (contractReference != null && contractReference != 'all') {
      values['contract_reference'] = contractReference;
    }
    if (from != null) values['from'] = _dateOnly(from);
    if (to != null) values['to'] = _dateOnly(to);
    return values;
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  List<PaymentTransaction> _transactions(dynamic values) {
    if (values is! List) return const [];
    return values
        .whereType<Map>()
        .map((item) => PaymentTransaction.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
