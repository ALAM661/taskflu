import '../../../core/network/api_client.dart';

class AssistantService {
  AssistantService._();

  static final AssistantService instance = AssistantService._();

  final _api = ApiClient.instance;

  Future<String> chat({
    required String message,
    List<Map<String, String>> history = const [],
  }) async {
    final response = await _api.dio.post<Map<String, dynamic>>(
      '/assistant/chat',
      data: {'message': message, 'history': history},
    );

    final reply = response.data?['reply'];

    if (reply is! String || reply.trim().isEmpty) {
      throw Exception('Reponse Carrez AI indisponible.');
    }

    return reply.trim();
  }
}
