import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/account_model.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  final Pbkdf2 _algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );

  AccountModel? _currentAccount;

  AccountModel? get currentAccount => _currentAccount;

  bool get isAuthenticated => _currentAccount != null;

  String _normalizeEmail(String email) {
    return email.trim().toLowerCase();
  }

  String _accountKey(String email) {
    return 'carrez_demo_account_${_normalizeEmail(email)}';
  }

  Future<String> _hashPassword(String password, List<int> salt) async {
    final key = await _algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );

    return base64Encode(await key.extractBytes());
  }

  Future<void> register({
    required AccountModel account,
    required String password,
  }) async {
    final email = _normalizeEmail(account.email);
    final key = _accountKey(email);

    if (password.length < 12) {
      throw Exception('Le mot de passe doit contenir au moins 12 caractères.');
    }

    final existing = await _storage.read(key: key);

    if (existing != null) {
      throw Exception('Un compte existe déjà avec cette adresse e-mail.');
    }

    final random = Random.secure();

    final salt = List<int>.generate(16, (_) => random.nextInt(256));

    final passwordHash = await _hashPassword(password, salt);

    await _storage.write(
      key: key,
      value: jsonEncode({
        'account': account.toJson(),
        'salt': base64Encode(salt),
        'password_hash': passwordHash,
      }),
    );
  }

  Future<AccountModel> login({
    required String email,
    required String password,
  }) async {
    final stored = await _storage.read(key: _accountKey(email));

    if (stored == null) {
      throw Exception('Adresse e-mail ou mot de passe incorrect.');
    }

    final data = Map<String, dynamic>.from(jsonDecode(stored) as Map);

    final salt = base64Decode(data['salt'] as String);

    final passwordHash = await _hashPassword(password, salt);

    final expected = base64Decode(data['password_hash'] as String);

    final actual = base64Decode(passwordHash);

    int difference = expected.length ^ actual.length;

    for (int i = 0; i < expected.length && i < actual.length; i++) {
      difference |= expected[i] ^ actual[i];
    }

    if (difference != 0) {
      throw Exception('Adresse e-mail ou mot de passe incorrect.');
    }

    final account = AccountModel.fromJson(
      Map<String, dynamic>.from(data['account'] as Map),
    );

    _currentAccount = account;

    return account;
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
    _currentAccount = null;
  }
}
