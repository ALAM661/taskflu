import '../../../core/network/api_client.dart';
import '../models/profile_model.dart';

class ProfileService {
  Future<ProfileModel> fetchProfile({required String firstName}) async {
    final response = await ApiClient.instance.dio.get<Map<String, dynamic>>(
      '/user',
    );

    final user = response.data?['user'];

    if (user is! Map) {
      throw Exception('Impossible de récupérer le profil.');
    }

    return ProfileModel.fromJson(Map<String, dynamic>.from(user));
  }
}
