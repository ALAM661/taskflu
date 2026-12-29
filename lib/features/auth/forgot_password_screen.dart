import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/carrez_logo.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  void sendResetLink() {
    if (!formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Formulaire valide. Envoi du lien non connecté au CRM.'),
      ),
    );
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
                  clipBehavior: Clip.antiAlias,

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

  // EN-TETE BLEU ET ROUGE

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
          Positioned.fill(child: CustomPaint(painter: ResetWavePainter())),

          Padding(
            padding: const EdgeInsets.fromLTRB(26, 18, 26, 48),

            child: Column(
              children: [
                const Center(child: CarrezLogo(size: 108)),

                Align(
                  alignment: Alignment.centerLeft,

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

                // ICONE DE REINITIALISATION
                const Icon(
                  Icons.lock_reset_rounded,
                  size: 75,
                  color: AppTheme.primary,
                ),

                const SizedBox(height: 20),

                const Text(
                  'Mot de passe oublié ?',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkBlue,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  width: 55,
                  height: 4,

                  decoration: BoxDecoration(
                    color: AppTheme.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Récupérez facilement l’accès à votre espace client.',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    color: Color(0xFF45658C),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // FORMULAIRE

  Widget buildForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 26, 26, 26),

      child: Form(
        key: formKey,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 42,

                  decoration: BoxDecoration(
                    color: AppTheme.red,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),

                const SizedBox(width: 12),

                const Expanded(
                  child: Text(
                    'Réinitialiser mon mot de passe',

                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkBlue,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            const Text(
              'Renseignez l’adresse e-mail associée à votre compte pour recevoir un lien de réinitialisation.',

              style: TextStyle(
                color: Color(0xFF64748B),
                height: 1.6,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              'Adresse e-mail',

              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.darkBlue,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 9),

            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,

              decoration: const InputDecoration(
                hintText: 'exemple@email.fr',
                prefixIcon: Icon(Icons.email_outlined, color: AppTheme.primary),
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

            const SizedBox(height: 28),

            ElevatedButton(
              onPressed: sendResetLink,

              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.red,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Flexible(child: Text('Envoyer le lien')),

                  SizedBox(width: 12),

                  Icon(Icons.send_outlined),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Divider(color: Color(0xFFCBD9EA)),

            const SizedBox(height: 20),

            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.red,

                minimumSize: const Size(double.infinity, 54),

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
                  Icon(Icons.arrow_back, size: 18),

                  SizedBox(width: 10),

                  Flexible(
                    child: Text(
                      'Retour à la connexion',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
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

// ONDULATIONS DECORATIVES

class ResetWavePainter extends CustomPainter {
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
  bool shouldRepaint(covariant ResetWavePainter oldDelegate) {
    return false;
  }
}
