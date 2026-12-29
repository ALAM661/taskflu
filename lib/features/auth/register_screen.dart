import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import 'widgets/google_sign_in_button.dart';
import '../dashboard/dashboard_screen.dart';
import 'models/account_model.dart';
import 'services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/carrez_logo.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;
  bool hideConfirmation = true;
  bool acceptConditions = false;

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // CREATION DU COMPTE

  void handleGoogleCredential(String credential) {
    if (!mounted || credential.isEmpty) return;

    if (!acceptConditions) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez accepter les conditions d’utilisation.'),
        ),
      );
      return;
    }

    try {
      AuthService.instance.loginWithGoogleDemo(credential);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
        (route) => false,
      );
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.red,
          content: Text(ApiClient.instance.errorMessage(error)),
        ),
      );
    }
  }

  Future<void> register() async {
    if (isLoading) return;

    if (!formKey.currentState!.validate()) return;

    if (!acceptConditions) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez accepter les conditions.')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final account = AccountModel(
        firstName: firstNameController.text.trim(),
        lastName: lastNameController.text.trim(),
        email: emailController.text.trim().toLowerCase(),
        phone: '',
        contractNumber: '',
      );

      await AuthService.instance.register(
        account: account,
        password: passwordController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.primary,
          content: Text('Votre compte a été créé avec succès !'),
        ),
      );

      Navigator.pop(context);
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

  // CHAMPS DU FORMULAIRE

  Widget buildField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,

        style: const TextStyle(fontSize: 14),

        decoration: InputDecoration(
          labelText: label,

          labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),

          prefixIcon: Icon(icon, color: AppTheme.primary, size: 20),

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),

        validator:
            validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Champ obligatoire';
              }

              return null;
            },
      ),
    );
  }

  // STRUCTURE PRINCIPALE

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
              padding: const EdgeInsets.all(12),

              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),

                child: Container(
                  clipBehavior: Clip.antiAlias,

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),

                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.darkBlue.withValues(alpha: 0.10),
                        blurRadius: 35,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [buildHeader(), buildForm()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // EN-TETE COMPACT SANS ICONE DE PERSONNAGE

  Widget buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Color(0xFFF0F6FD)],
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
        ),
      ),

      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),

            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,

                  children: [
                    const Center(child: CarrezLogo(size: 85)),

                    Positioned(
                      left: 0,

                      child: IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },

                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppTheme.darkBlue,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                const Text(
                  'Créer mon espace client',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkBlue,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 8),

                Container(
                  width: 45,
                  height: 3,

                  decoration: BoxDecoration(
                    color: AppTheme.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Retrouvez toutes vos assurances dans un seul espace.',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF45658C),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(
            height: 30,
            width: double.infinity,

            child: CustomPaint(painter: RegisterWavePainter()),
          ),
        ],
      ),
    );
  }

  // TITRES DES SECTIONS

  Widget buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,

          decoration: BoxDecoration(
            color: AppTheme.red,
            borderRadius: BorderRadius.circular(5),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Text(
            title,

            style: const TextStyle(
              color: AppTheme.darkBlue,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // NOM ET PRENOM

  Widget buildNameFields() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lastName = buildField(
          label: 'Nom',
          icon: Icons.person_outline,
          controller: lastNameController,
        );

        final firstName = buildField(
          label: 'Prénom',
          icon: Icons.person_outline,
          controller: firstNameController,
        );

        if (constraints.maxWidth < 340) {
          return Column(children: [lastName, firstName]);
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Expanded(child: lastName),

            const SizedBox(width: 10),

            Expanded(child: firstName),
          ],
        );
      },
    );
  }

  // FORMULAIRE D'INSCRIPTION

  Widget buildForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),

      child: Form(
        key: formKey,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,

              controlAffinity: ListTileControlAffinity.leading,

              activeColor: AppTheme.primary,
              value: acceptConditions,

              onChanged: (value) {
                setState(() {
                  acceptConditions = value ?? false;
                });
              },

              title: const Text(
                'J’accepte les conditions d’utilisation et la politique de confidentialité.',

                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF45658C),
                  height: 1.4,
                ),
              ),
            ),

            GoogleSignInButton(onCredential: handleGoogleCredential),

            const SizedBox(height: 20),

            const Row(
              children: [
                Expanded(child: Divider(color: Color(0xFFCBD9EA))),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'ou inscrivez-vous par e-mail',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                ),
                Expanded(child: Divider(color: Color(0xFFCBD9EA))),
              ],
            ),

            const SizedBox(height: 22),

            buildSectionTitle('Informations personnelles'),

            const SizedBox(height: 16),

            buildNameFields(),

            buildField(
              label: 'Adresse e-mail',
              icon: Icons.email_outlined,
              controller: emailController,
              keyboardType: TextInputType.emailAddress,

              validator: (value) {
                if (value == null ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())) {
                  return 'Adresse e-mail invalide';
                }

                return null;
              },
            ),

            const SizedBox(height: 5),

            buildSectionTitle('Sécurité du compte'),

            const SizedBox(height: 16),

            TextFormField(
              controller: passwordController,
              obscureText: hidePassword,

              style: const TextStyle(fontSize: 14),

              decoration: InputDecoration(
                labelText: 'Mot de passe',

                labelStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),

                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppTheme.primary,
                  size: 20,
                ),

                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),

                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFF64748B),
                    size: 20,
                  ),

                  onPressed: () {
                    setState(() {
                      hidePassword = !hidePassword;
                    });
                  },
                ),
              ),

              validator: (value) {
                if (value == null || value.length < 12) {
                  return '12 caractères minimum';
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            TextFormField(
              obscureText: hideConfirmation,

              style: const TextStyle(fontSize: 14),

              decoration: InputDecoration(
                labelText: 'Confirmer le mot de passe',

                labelStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),

                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppTheme.primary,
                  size: 20,
                ),

                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),

                suffixIcon: IconButton(
                  icon: Icon(
                    hideConfirmation ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFF64748B),
                    size: 20,
                  ),

                  onPressed: () {
                    setState(() {
                      hideConfirmation = !hideConfirmation;
                    });
                  },
                ),
              ),

              validator: (value) {
                if (value != passwordController.text) {
                  return 'Les mots de passe ne correspondent pas';
                }

                return null;
              },
            ),

            const SizedBox(height: 8),

            const Text(
              '12 caractères minimum.',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),

            const SizedBox(height: 8),

            const SizedBox(height: 12),

            // BOUTON CREER MON COMPTE
            ElevatedButton(
              onPressed: isLoading ? null : register,

              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.red,
                foregroundColor: Colors.white,

                minimumSize: const Size(double.infinity, 50),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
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
                        Flexible(
                          child: Text(
                            'Créer mon compte',

                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        SizedBox(width: 10),

                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
            ),

            const SizedBox(height: 14),

            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.red,

                minimumSize: const Size(double.infinity, 46),

                side: const BorderSide(color: AppTheme.red, width: 1.5),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              onPressed: () {
                Navigator.pop(context);
              },

              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Icon(Icons.arrow_back, size: 17),

                  SizedBox(width: 8),

                  Flexible(
                    child: Text(
                      'Retour à la connexion',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            const Row(
              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                Icon(Icons.shield_outlined, color: AppTheme.primary, size: 15),

                SizedBox(width: 6),

                Flexible(
                  child: Text(
                    'Espace client Carrez Conseil',
                    textAlign: TextAlign.center,

                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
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

// ONDULATIONS BLEUES ET ROUGES

class RegisterWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final lightPaint = Paint()..color = const Color(0xFFBBD8F7);

    final lightPath = Path()
      ..moveTo(0, h * 0.55)
      ..quadraticBezierTo(w * 0.55, h * 1.4, w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(lightPath, lightPaint);

    final bluePaint = Paint()..color = AppTheme.darkBlue;

    final bluePath = Path()
      ..moveTo(w * 0.25, h)
      ..quadraticBezierTo(w * 0.72, h, w, h * 0.28)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(bluePath, bluePaint);

    final redPaint = Paint()..color = AppTheme.red;

    final redPath = Path()
      ..moveTo(w * 0.48, h)
      ..quadraticBezierTo(w * 0.80, h, w, h * 0.68)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant RegisterWavePainter oldDelegate) {
    return false;
  }
}
