import 'dart:convert';

import '../../../core/network/api_client.dart';
import 'passkey_bridge_stub.dart'
    if (dart.library.js_interop) 'passkey_bridge_web.dart'
    as bridge;

class PasskeyAuthService {
  PasskeyAuthService._();

  static final PasskeyAuthService instance = PasskeyAuthService._();

  final _api = ApiClient.instance.dio;

  Future<bool> isAvailable() async {
    try {
      return await bridge.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> authenticate() async {
    final optionsResponse = await _api.post<Map<String, dynamic>>(
      '/passkeys/auth/options',
      data: const {},
    );
    final ceremony = Map<String, dynamic>.from(
      optionsResponse.data ?? const {},
    );
    final options = Map<String, dynamic>.from(ceremony['options'] as Map);
    final credentialJson = await bridge.getCredential(jsonEncode(options));
    final credential = Map<String, dynamic>.from(
      jsonDecode(credentialJson) as Map,
    );
    final response = await _api.post<Map<String, dynamic>>(
      '/passkeys/auth/complete',
      data: {'ceremony_id': ceremony['ceremony_id'], 'credential': credential},
    );
    return Map<String, dynamic>.from(response.data ?? const {});
  }

  Future<void> register({required String password}) async {
    final optionsResponse = await _api.post<Map<String, dynamic>>(
      '/passkeys/register/options',
      data: {'password': password},
    );
    final ceremony = Map<String, dynamic>.from(
      optionsResponse.data ?? const {},
    );
    final options = Map<String, dynamic>.from(ceremony['options'] as Map);
    final credentialJson = await bridge.createCredential(jsonEncode(options));
    final credential = Map<String, dynamic>.from(
      jsonDecode(credentialJson) as Map,
    );
    await _api.post<Map<String, dynamic>>(
      '/passkeys/register',
      data: {'ceremony_id': ceremony['ceremony_id'], 'credential': credential},
    );
  }

  Future<List<Map<String, dynamic>>> list() async {
    final response = await _api.get<Map<String, dynamic>>('/passkeys');
    final entries = response.data?['passkeys'];
    if (entries is! List) return const [];
    return entries
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  Future<void> delete(int id) async {
    await _api.delete<Map<String, dynamic>>('/passkeys/$id');
  }
}
