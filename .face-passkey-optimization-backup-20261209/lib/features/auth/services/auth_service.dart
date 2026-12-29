import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/api_client.dart';
import '../models/account_model.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final _api = ApiClient.instance;
  static const _nativeBiometricsKey = 'carrez_native_biometrics_enabled';

  AccountModel? _currentAccount;

  AccountModel? get currentAccount => _currentAccount;

  bool get isAuthenticated => _currentAccount != null;

  Future<void> register({
    required AccountModel account,
    required String password,
  }) async {
    await _api.dio.post<Map<String, dynamic>>(
      '/register',
      data: {
        'first_name': account.firstName,
        'last_name': account.lastName,
        'email': account.email.trim().toLowerCase(),
        'password': password,
        'password_confirmation': password,
      },
    );
  }

  Future<AccountModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _api.dio.post<Map<String, dynamic>>(
      '/login',
      data: {'email': email.trim().toLowerCase(), 'password': password},
    );
    return _acceptSession(response.data ?? const {});
  }

  Future<AccountModel> restoreSession() async {
    final response = await _api.dio.get<Map<String, dynamic>>('/user');
    final data = Map<String, dynamic>.from(response.data?['user'] as Map);
    final account = AccountModel.fromJson(data);
    _currentAccount = account;
    return account;
  }

Future<void> updateProfile({
  required String name,
  required String phone,
  required String address,
}) async {
  await _api.dio.patch<Map<String, dynamic>>(
    '/user/profile',
    data: {
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
    },
  );

  await restoreSession();
}

  Future<AccountModel> acceptFaceSession(Map<String, dynamic> session) async {
    return _acceptSession(session);
  }

  Future<AccountModel> _acceptSession(Map<String, dynamic> session) async {
    final token = session['token']?.toString();
    final user = session['user'];
    if (token == null || token.isEmpty || user is! Map) {
      throw Exception('Réponse de connexion invalide.');
    }

    await _api.saveToken(token);
    final account = AccountModel.fromJson(Map<String, dynamic>.from(user));
    _currentAccount = account;
    return account;
  }

  Future<bool> hasSavedSession() async {
    final token = await _api.readToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> get nativeBiometricsEnabled async =>
      await _storage.read(key: _nativeBiometricsKey) == 'true';

  Future<void> setNativeBiometricsEnabled(bool enabled) async {
    await _storage.write(
      key: _nativeBiometricsKey,
      value: enabled ? 'true' : 'false',
    );
  }

  AccountModel loginWithGoogleDemo(String credential) {
    final parts = credential.split('.');

    if (parts.length != 3) {
      throw Exception('Jeton Google invalide.');
    }

    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );

    final data = Map<String, dynamic>.from(jsonDecode(payload) as Map);

    final email = data['email']?.toString() ?? '';
    final firstName = data['given_name']?.toString() ?? '';
    final lastName = data['family_name']?.toString() ?? '';

    if (email.isEmpty || data['email_verified'] != true) {
      throw Exception('Adresse Google non disponible.');
    }

    final account = AccountModel(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: '',
      contractNumber: '',
    );

    _currentAccount = account;

    return account;
  }

  static const String _rememberEmailKey = 'carrez_remember_email';

  Future<String?> getRememberedEmail() async {
    return await _storage.read(key: _rememberEmailKey);
  }

  Future<void> saveRememberedEmail(String email) async {
    await _storage.write(key: _rememberEmailKey, value: email.trim());
  }

  Future<void> clearRememberedEmail() async {
    await _storage.delete(key: _rememberEmailKey);
  }

  Future<void> logout() async {
    if (await hasSavedSession()) {
      try {
        await _api.dio.post<void>('/logout');
      } catch (_) {
        // Le jeton local est supprimé même si le serveur est indisponible.
      }
    }
    await _api.clearToken();
    _currentAccount = null;
  }
}
