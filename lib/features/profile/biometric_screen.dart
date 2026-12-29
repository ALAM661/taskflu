import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../auth/face_capture_screen.dart';
import '../auth/services/auth_service.dart';
import '../auth/services/face_auth_service.dart';
import '../auth/services/passkey_auth_service.dart';

class BiometricScreen extends StatefulWidget {
  const BiometricScreen({super.key});

  @override
  State<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends State<BiometricScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFEAF2FC);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _enabled = false;
  bool _nativeEnabled = false;
  bool _nativeAvailable = false;
  bool _passkeysAvailable = false;
  List<Map<String, dynamic>> _passkeys = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    setState(() => _loading = true);
    try {
      final enabled = await FaceAuthService.instance.isEnabled();
      final nativeEnabled = await AuthService.instance.nativeBiometricsEnabled;
      final passkeysAvailable = await PasskeyAuthService.instance.isAvailable();
      final passkeys = passkeysAvailable
          ? await PasskeyAuthService.instance.list()
          : const <Map<String, dynamic>>[];
      var nativeAvailable = false;
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.windows)) {
        nativeAvailable =
            await _localAuth.isDeviceSupported() &&
            await _localAuth.canCheckBiometrics;
      }

      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _nativeEnabled = nativeEnabled && nativeAvailable;
        _nativeAvailable = nativeAvailable;
        _passkeysAvailable = passkeysAvailable;
        _passkeys = passkeys;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.instance.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _enrollFace() async {
    final enrolled = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const FaceCaptureScreen(purpose: FaceCapturePurpose.enroll),
      ),
    );
    if (enrolled == true) await _loadState();
  }

  Future<void> _changeFaceSetting(bool enabled) async {
    if (enabled) {
      await _enrollFace();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Supprimer la référence faciale ?',
          style: TextStyle(color: dark),
        ),
        content: const Text(
          'La référence chiffrée sera supprimée du compte. Vous pourrez la réenregistrer plus tard.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      await FaceAuthService.instance.delete();
      await _loadState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Référence biométrique supprimée.')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.instance.errorMessage(error))),
        );
      }
    }
  }

  Future<void> _changeNativeSetting(bool enabled) async {
    if (!_nativeAvailable) return;
    if (enabled) {
      try {
        final authenticated = await _localAuth.authenticate(
          localizedReason: 'Confirmez votre identité pour activer la biométrie de cet appareil.',
          options: const AuthenticationOptions(
            biometricOnly: true,
            stickyAuth: true,
          ),
        );
        if (!authenticated) return;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('La biométrie native n’a pas pu être vérifiée.'),
            ),
          );
        }
        return;
      }
    }
    await AuthService.instance.setNativeBiometricsEnabled(enabled);
    if (mounted) setState(() => _nativeEnabled = enabled);
  }

  Future<void> _addPasskey() async {
    if (!_passkeysAvailable || _loading) return;
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Confirmer votre compte',
          style: TextStyle(color: dark),
        ),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, passwordController.text),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
    passwordController.dispose();
    if (password == null || password.isEmpty || !mounted) return;

    setState(() => _loading = true);
    try {
      await PasskeyAuthService.instance.register(password: password);
      await _refreshPasskeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passkey ajoutée à ce compte.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.instance.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshPasskeys() async {
    final passkeys = await PasskeyAuthService.instance.list();
    if (mounted) setState(() => _passkeys = passkeys);
  }

  Future<void> _deletePasskey(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Supprimer cette passkey ?',
          style: TextStyle(color: dark),
        ),
        content: const Text(
          'Cet appareil ne pourra plus ouvrir ce compte avec cette passkey.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      await PasskeyAuthService.instance.delete(id);
      await _refreshPasskeys();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.instance.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget benefit(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: pastel,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: primary, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: dark,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        title: const Text(
          'Reconnaissance faciale',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),

          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  Container(
                    padding: const EdgeInsets.all(25),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: border),
                    ),

                    child: Column(
                      children: [
                        Container(
                          width: 110,
                          height: 110,

                          decoration: const BoxDecoration(
                            color: pastel,
                            shape: BoxShape.circle,
                          ),

                          child: const Icon(
                            Icons.face_retouching_natural,
                            size: 75,
                            color: primary,
                          ),
                        ),

                        const SizedBox(height: 22),

                        const Text(
                          'Votre visage,\nvotre sécurité.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: dark,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          width: 45,
                          height: 4,
                          decoration: BoxDecoration(
                            color: red,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Connectez-vous rapidement à votre '
                          'espace client grâce à la '
                          'reconnaissance faciale.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: muted,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(16),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),

                    child: Row(
                      children: [
                        const Icon(
                          Icons.face_retouching_natural,
                          color: primary,
                          size: 32,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Reconnaissance faciale',
                                style: TextStyle(
                                  color: dark,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                _enabled ? 'Activée' : 'Désactivée',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),

                        Switch(
                          value: _enabled,
                          onChanged: _loading ? null : _changeFaceSetting,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  if (_nativeAvailable) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: border),
                      ),
                      child: SwitchListTile(
                        secondary: const Icon(
                          Icons.fingerprint,
                          color: primary,
                          size: 30,
                        ),
                        title: const Text(
                          'Biométrie native de l’appareil',
                          style: TextStyle(
                            color: dark,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: const Text(
                          'Face ID sur iOS, Windows Hello sur PC ou biométrie Android pour déverrouiller une session sécurisée.',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                        value: _nativeEnabled,
                        onChanged: _loading ? null : _changeNativeSetting,
                        activeThumbColor: primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  if (_passkeysAvailable) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Passkeys de ce compte',
                            style: TextStyle(
                              color: dark,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Connexion navigateur protégée par la vérification de votre appareil.',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          if (_passkeys.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Aucune passkey enregistrée.',
                                style: TextStyle(color: muted),
                              ),
                            )
                          else
                            ..._passkeys.map((passkey) {
                              final id = int.tryParse(passkey['id'].toString());
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.key_outlined,
                                  color: primary,
                                ),
                                title: Text(
                                  passkey['name']?.toString() ?? 'Passkey',
                                ),
                                subtitle: Text(
                                  passkey['last_used_at'] == null
                                      ? 'Jamais utilisée'
                                      : 'Dernière utilisation : ${passkey['last_used_at']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Supprimer la passkey',
                                  onPressed: _loading || id == null
                                      ? null
                                      : () => _deletePasskey(id),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: red,
                                  ),
                                ),
                              );
                            }),
                          OutlinedButton.icon(
                            onPressed: _loading ? null : _addPasskey,
                            icon: const Icon(Icons.add),
                            label: const Text('Ajouter une passkey'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  const Text(
                    'Les avantages',
                    style: TextStyle(
                      color: dark,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(15),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),

                    child: Column(
                      children: [
                        benefit(
                          Icons.bolt_outlined,
                          'Connexion rapide à votre compte',
                        ),

                        const Divider(color: border),

                        benefit(
                          Icons.shield_outlined,
                          'Protection de vos informations',
                        ),

                        const Divider(color: border),

                        benefit(
                          Icons.face_retouching_natural,
                          'Données biométriques protégées',
                        ),

                        const Divider(color: border),

                        benefit(
                          Icons.lock_outline,
                          'Mot de passe toujours disponible',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  ElevatedButton.icon(
                    onPressed: _loading ? null : _enrollFace,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    icon: const Icon(Icons.face_retouching_natural),

                    label: Text(
                      _enabled
                          ? 'Réenregistrer la reconnaissance faciale'
                          : 'Activer la reconnaissance faciale',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),

                  if (_enabled) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: _loading
                          ? null
                          : () => _changeFaceSetting(false),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Supprimer mes données biométriques'),
                      style: TextButton.styleFrom(foregroundColor: red),
                    ),
                  ],

                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),

                    style: OutlinedButton.styleFrom(
                      foregroundColor: primary,
                      minimumSize: const Size(0, 48),

                      side: const BorderSide(color: primary),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    icon: const Icon(Icons.arrow_back),

                    label: const Text('Retour au profil'),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Carrez Connect — Sécurité du compte',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
