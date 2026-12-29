import '../models/profile_model.dart';

class ProfileService {
  Future<ProfileModel> fetchProfile({required String firstName}) async {
    // Source temporaire avant la connexion API CRM.
    return ProfileModel(firstName: firstName);
  }
}
