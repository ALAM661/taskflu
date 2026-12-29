import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import 'services/auth_service.dart';
import '../dashboard/dashboard_screen.dart';
import 'forgot_password_screen.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/carrez_logo.dart';
import 'register_screen.dart';
import 'face_capture_screen.dart';
import 'services/passkey_auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool rememberMe = false;
  bool nativeBiometricsAvailable = false;
  bool _passkeysAvailable = false;
  final LocalAuthentication localAuthentication = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    loadRememberedEmail();
    _loadPasskeyAvailability();
  }

  Future<void> _loadPasskeyAvailability() async {
    final available = await PasskeyAuthService.instance.isAvailable();
    if (mounted && available != _passkeysAvailable) {
      setState(() => _passkeysAvailable = available);
    }
  }

  Future<void> loadRememberedEmail() async {
    try {
      final savedState = await Future.wait<Object?>([
        AuthService.instance.getRememberedEmail(),
        AuthService.instance.nativeBiometricsEnabled,
        AuthService.instance.hasSavedSession(),
      ]);
      final email = savedState[0] as String?;
      final biometricEnabled = savedState[1] as bool;
      final hasSession = savedState[2] as bool;
      var biometricAvailable = false;

      if (!kIsWeb &&
          biometricEnabled &&
          hasSession &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.windows)) {
        biometricAvailable =
            await localAuthentication.isDeviceSupported() &&
            await localAuthentication.canCheckBiometrics;
      }

      if (!mounted) return;
      final rememberedEmail =
          email != null && email.isNotEmpty && emailController.text.isEmpty
          ? email
          : null;
      if (rememberedEmail == null &&
          biometricAvailable == nativeBiometricsAvailable) {
        return;
      }

      setState(() {
        if (rememberedEmail != null) {
          emailController.text = rememberedEmail;
          rememberMe = true;
        }
        nativeBiometricsAvailable = biometricAvailable;
      });
    } catch (_) {
      // La connexion reste disponible si le stockage est inaccessible.
    }
  }

  bool isLoading = false;
  bool hidePassword = true;

  Future<void> openFaceLogin() async {
    final email = emailController.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saisissez une adresse e-mail valide.')),
      );
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            FaceCaptureScreen(purpose: FaceCapturePurpose.verify, email: email),
      ),
    );
  }

  Future<void> loginWithDeviceBiometrics() async {
    if (isLoading) return;
    setState(() => isLoading = true);
    try {
      final authenticated = await localAuthentication.authenticate(
        localizedReason: 'Confirmez votre identité pour ouvrir votre session Carrez Connect.',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (!authenticated) return;

      await AuthService.instance.restoreSession();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.red,
          content: Text(ApiClient.instance.errorMessage(error)),
        ),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> loginWithPasskey() async {
    if (isLoading) return;
    setState(() => isLoading = true);
    try {
      final session = await PasskeyAuthService.instance.authenticate();
      await AuthService.instance.acceptFaceSession(session);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.red,
          content: Text(ApiClient.instance.errorMessage(error)),
        ),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (isLoading) return;

    if (!formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      await AuthService.instance.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      try {
        if (rememberMe) {
          await AuthService.instance.saveRememberedEmail(
            emailController.text.trim(),
          );
        } else {
          await AuthService.instance.clearRememberedEmail();
        }
      } catch (_) {}

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.red,
          content: Text(ApiClient.instance.errorMessage(error)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF2FC), Color(0xFFD7E8FA), Color(0xFFF4F8FC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),

        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),

              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),

                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),

                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.darkBlue.withValues(alpha: 0.10),
                        blurRadius: 40,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),

                  clipBehavior: Clip.antiAlias,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [buildHeader(), buildLoginForm()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Color(0xFFF0F6FD)],
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
        ),
      ),

      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: LoginWavePainter())),

          Padding(
            padding: const EdgeInsets.fromLTRB(26, 18, 26, 48),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Center(child: CarrezLogo(size: 108)),

                const SizedBox(height: 18),

                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Carrez ',
                        style: TextStyle(color: AppTheme.darkBlue),
                      ),

                      TextSpan(
                        text: 'Connect',
                        style: TextStyle(color: AppTheme.red),
                      ),
                    ],
                  ),

                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  width: 58,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 22),

                const Row(
                  crossAxisAlignment: CrossAxisAlignment.center,

                  children: [
                    Expanded(
                      child: Text(
                        'Votre assurance.\nVotre liberté.',
                        style: TextStyle(
                          fontSize: 27,
                          height: 1.2,
                          color: AppTheme.darkBlue,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),

                    SizedBox(width: 8),

                    Icon(
                      Icons.verified_user_outlined,
                      size: 68,
                      color: AppTheme.primary,
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                const Text(
                  'Tout simplement, où que vous soyez.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF45658C),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildLoginForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 24, 26, 26),

      child: Form(
        key: formKey,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.red,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),

                const SizedBox(width: 12),

                const Text(
                  'Bienvenue',
                  style: TextStyle(
                    fontSize: 29,
                    color: AppTheme.darkBlue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Connectez-vous à votre espace personnel.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
            ),

            const SizedBox(height: 28),

            const Text(
              'Adresse e-mail',
              style: TextStyle(
                color: AppTheme.darkBlue,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 9),

            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,

              decoration: const InputDecoration(
                hintText: 'exemple@email.fr',
                prefixIcon: Icon(Icons.email_outlined),
              ),

              validator: (value) {
                if (value == null ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())) {
                  return 'Adresse e-mail invalide';
                }

                return null;
              },
            ),

            const SizedBox(height: 22),

            const Text(
              'Mot de passe',
              style: TextStyle(
                color: AppTheme.darkBlue,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 9),

            TextFormField(
              controller: passwordController,
              obscureText: hidePassword,

              decoration: InputDecoration(
                hintText: 'Votre mot de passe',

                prefixIcon: const Icon(Icons.lock_outline),

                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFF64748B),
                  ),

                  onPressed: () {
                    setState(() {
                      hidePassword = !hidePassword;
                    });
                  },
                ),
              ),

              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Mot de passe obligatoire';
                }

                return null;
              },
            ),

            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: rememberMe,
                      activeColor: AppTheme.primary,
                      onChanged: isLoading
                          ? null
                          : (value) async {
                              setState(() {
                                rememberMe = value ?? false;
                              });

                              if (!rememberMe) {
                                try {
                                  await AuthService.instance
                                      .clearRememberedEmail();
                                } catch (_) {}
                              }
                            },
                    ),
                    const Text(
                      'Se souvenir de moi',
                      style: TextStyle(
                        color: AppTheme.darkBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ForgotPasswordScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Mot de passe oublié ?',
                    style: TextStyle(color: AppTheme.red, fontSize: 12),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            ElevatedButton(
              onPressed: isLoading ? null : login,

              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.red,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
              ),

              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        Flexible(child: Text('Se connecter')),
                        SizedBox(width: 12),
                        Icon(Icons.arrow_forward),
                      ],
                    ),
            ),

            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: isLoading ? null : openFaceLogin,
              icon: const Icon(Icons.face_retouching_natural),
              label: const Text('Se connecter avec mon visage'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.darkBlue,
                backgroundColor: const Color(0xFFEAF2FC),
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: Color(0xFF9FC4ED), width: 1.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            if (false && _passkeysAvailable) ...[
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: isLoading ? null : loginWithPasskey,
                icon: const Icon(Icons.key_outlined),
                label: const Text('Se connecter avec une passkey'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.darkBlue,
                  backgroundColor: const Color(0xFFF7FAFE),
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: Color(0xFF9FC4ED)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],

            if (nativeBiometricsAvailable) ...[
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: isLoading ? null : loginWithDeviceBiometrics,
                icon: const Icon(Icons.fingerprint),
                label: Text(
                  defaultTargetPlatform == TargetPlatform.iOS
                      ? 'Se connecter avec Face ID'
                      : defaultTargetPlatform == TargetPlatform.windows
                      ? 'Se connecter avec Windows Hello'
                      : 'Se connecter avec la biométrie',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.darkBlue,
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: Color(0xFF9FC4ED)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 25),

            const Row(
              children: [
                Expanded(child: Divider(color: Color(0xFFCBD9EA))),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),

                  child: Text('ou', style: TextStyle(color: Color(0xFF64748B))),
                ),

                Expanded(child: Divider(color: Color(0xFFCBD9EA))),
              ],
            ),

            const SizedBox(height: 20),

            const SizedBox(height: 16),

            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.red,

                minimumSize: const Size(double.infinity, 54),

                side: const BorderSide(color: AppTheme.red, width: 1.5),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),

                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),

              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RegisterScreen(),
                  ),
                );
              },

              child: const Text(
                'Créer mon espace client',
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 24),

            const Row(
              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                Icon(Icons.shield_outlined, color: AppTheme.primary, size: 17),

                SizedBox(width: 8),

                Flexible(
                  child: Text(
                    'Espace client Carrez Conseil',
                    textAlign: TextAlign.center,

                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// FORMES ONDULEES BLEUES ET ROUGES

class LoginWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final lightPaint = Paint()..color = const Color(0xFFE1EEFC);

    final lightPath = Path()
      ..moveTo(w, h * 0.20)
      ..quadraticBezierTo(w * 0.68, h * 0.45, w * 0.57, h * 0.75)
      ..quadraticBezierTo(w * 0.35, h, 0, h * 0.86)
      ..lineTo(0, h)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(lightPath, lightPaint);

    final bluePaint = Paint()..color = const Color(0xFFBBD8F7);

    final bluePath = Path()
      ..moveTo(w, h * 0.58)
      ..quadraticBezierTo(w * 0.65, h * 0.94, w * 0.15, h)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(bluePath, bluePaint);

    final darkPaint = Paint()..color = AppTheme.darkBlue;

    final darkPath = Path()
      ..moveTo(w, h * 0.80)
      ..quadraticBezierTo(w * 0.72, h * 0.96, w * 0.30, h)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(darkPath, darkPaint);

    final redPaint = Paint()..color = AppTheme.red;

    final redPath = Path()
      ..moveTo(w, h * 0.91)
      ..quadraticBezierTo(w * 0.76, h * 0.99, w * 0.48, h)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant LoginWavePainter oldDelegate) {
    return false;
  }
}
