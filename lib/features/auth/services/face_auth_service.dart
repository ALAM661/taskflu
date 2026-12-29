import '../../../core/network/api_client.dart';

import 'package:dio/dio.dart';

class FaceAuthService {
  FaceAuthService._();

  static final FaceAuthService instance = FaceAuthService._();

  final _api = ApiClient.instance.dio;

  Future<bool> isEnabled() async {
    final response = await _api.get<Map<String, dynamic>>('/face/credential');
    return response.data?['enabled'] == true;
  }

  Future<Map<String, dynamic>> detect(String image) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/face/detect',
      data: {'image': image},
    );
    return response.data ?? const {};
  }

  Future<Map<String, dynamic>> enroll(List<String> frames) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/face/enroll',
      data: {'frames': frames},
    );
    return response.data ?? const {};
  }

  Future<Map<String, dynamic>> verify({
    required String email,
    required List<String> frames,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/face/verify',
      data: {'email': email.trim(), 'frames': frames},
      options: Options(
        connectTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
      ),
    );
    return response.data ?? const {};
  }

  Future<void> delete() async {
    await _api.delete<Map<String, dynamic>>('/face/credential');
  }
}
