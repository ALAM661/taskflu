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
  static const _nativeBiometricsOwnerKey = 'carrez_native_biometrics_owner';
  static const _sessionAccountKey = 'carrez_session_account';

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
    await _storage.write(
      key: _sessionAccountKey,
      value: account.email.trim().toLowerCase(),
    );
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

    final account = AccountModel.fromJson(Map<String, dynamic>.from(user));
    await _storage.write(
      key: _sessionAccountKey,
      value: account.email.trim().toLowerCase(),
    );
    await _api.saveToken(token);
    _currentAccount = account;
    return account;
  }

  Future<bool> hasSavedSession() async {
    final token = await _api.readToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> get nativeBiometricsEnabled async {
    final values = await Future.wait<String?>([
      _storage.read(key: _nativeBiometricsKey),
      _storage.read(key: _nativeBiometricsOwnerKey),
      _storage.read(key: _sessionAccountKey),
    ]);
    final enabled = values[0] == 'true';
    final owner = values[1]?.trim().toLowerCase();
    final sessionAccount = values[2]?.trim().toLowerCase();
    return enabled &&
        owner != null &&
        owner.isNotEmpty &&
        owner == sessionAccount;
  }

  Future<void> setNativeBiometricsEnabled(bool enabled) async {
    if (!enabled) {
      await _storage.delete(key: _nativeBiometricsKey);
      await _storage.delete(key: _nativeBiometricsOwnerKey);
      return;
    }

    final owner =
        (_currentAccount?.email ?? await _storage.read(key: _sessionAccountKey))
            ?.trim()
            .toLowerCase();
    if (owner == null || owner.isEmpty) {
      throw StateError('Aucun compte connecté à associer à la biométrie.');
    }
    await _storage.write(key: _nativeBiometricsOwnerKey, value: owner);
    await _storage.write(key: _nativeBiometricsKey, value: 'true');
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
    await _storage.delete(key: _sessionAccountKey);
    _currentAccount = null;
  }
}
