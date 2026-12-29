import 'dart:js_interop';

import 'package:web/web.dart' as web;

@JS('google.accounts.id.initialize')
external void googleInitialize(JSObject config);

@JS('google.accounts.id.renderButton')
external void googleRenderButton(web.HTMLElement element, JSObject options);

@JS('google.accounts.id.disableAutoSelect')
external void googleDisableAutoSelect();

class GoogleAuthService {
  static const String clientId =
      '603330134626-e2sbr5necrq5ufma26l4f27rvr0rvh88.apps.googleusercontent.com';

  static bool _initialized = false;

  static void initialize({
    required void Function(String credential) onCredential,
  }) {
    googleInitialize(
      {
            'client_id': clientId,
            'auto_select': false,
            'ux_mode': 'popup',
            'callback': ((JSObject response) {
              final data = response.dartify();

              if (data is Map) {
                final credential = data['credential'];

                if (credential is String && credential.isNotEmpty) {
                  onCredential(credential);
                }
              }
            }).toJS,
          }.jsify()
          as JSObject,
    );

    _initialized = true;
  }

  static void renderButton(web.HTMLElement element) {
    if (!_initialized) {
      throw StateError('Google non initialise.');
    }

    googleRenderButton(
      element,
      {
            'type': 'standard',
            'theme': 'outline',
            'size': 'large',
            'text': 'continue_with',
            'shape': 'rectangular',
            'logo_alignment': 'left',
            'width': 300,
            'locale': 'fr',
          }.jsify()
          as JSObject,
    );
  }

  static void logout() {
    if (_initialized) {
      googleDisableAutoSelect();
    }
  }
}
