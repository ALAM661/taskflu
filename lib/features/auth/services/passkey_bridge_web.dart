import 'dart:js_interop';

@JS('CarrezPasskeys.isAvailable')
external JSBoolean _isAvailable();

@JS('CarrezPasskeys.createCredential')
external JSPromise<JSString> _createCredential(JSString optionsJson);

@JS('CarrezPasskeys.getCredential')
external JSPromise<JSString> _getCredential(JSString optionsJson);

Future<bool> isAvailable() async => _isAvailable().toDart;

Future<String> createCredential(String optionsJson) async =>
    (await _createCredential(optionsJson.toJS).toDart).toDart;

Future<String> getCredential(String optionsJson) async =>
    (await _getCredential(optionsJson.toJS).toDart).toDart;
