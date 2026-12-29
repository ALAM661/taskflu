Future<bool> isAvailable() async => false;

Future<String> createCredential(String optionsJson) => Future.error(
  UnsupportedError(
    'Les passkeys Web ne sont pas disponibles sur cette plateforme.',
  ),
);

Future<String> getCredential(String optionsJson) => Future.error(
  UnsupportedError(
    'Les passkeys Web ne sont pas disponibles sur cette plateforme.',
  ),
);
