import '../../../core/network/api_client.dart';
import '../models/advisor_contact.dart';

class AdvisorContactService {
  AdvisorContactService._();

  static final _api = ApiClient.instance;

  static Future<AdvisorContactResult> fetchAdvisor() async {
    final response = await _api.dio.get<Map<String, dynamic>>('/user/advisor');
    final data = response.data;
    if (data == null || data['advisor'] != null && data['advisor'] is! Map) {
      throw const FormatException('Réponse conseiller invalide.');
    }
    return AdvisorContactResult.fromJson(data);
  }

  static Future<void> requestCallback({
    required DateTime date,
    required String timeSlot,
  }) async {
    await _api.dio.post<Map<String, dynamic>>(
      '/user/advisor/callbacks',
      data: {
        'requested_date': date.toIso8601String().substring(0, 10),
        'time_slot': timeSlot,
      },
    );
  }
}
