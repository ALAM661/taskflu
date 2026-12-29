import 'package:material_ui/material_ui.dart';

class BiometricScreen extends StatelessWidget {
  const BiometricScreen({super.key});

  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFEAF2FC);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  void activateFaceRecognition(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.face_retouching_natural,
          color: primary,
          size: 48,
        ),
        title: const Text(
          'Reconnaissance faciale',
          style: TextStyle(color: dark),
        ),
        content: const Text(
          "L'authentification par reconnaissance faciale "
          "n'est pas encore disponible. "
          "Elle sera intégrée sur les appareils compatibles.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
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

                        const Expanded(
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
                                'Désactivée',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),

                        Switch(
                          value: false,
                          onChanged: (_) {
                            activateFaceRecognition(context);
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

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
                    onPressed: () {
                      activateFaceRecognition(context);
                    },

                    style: ElevatedButton.styleFrom(
                      backgroundColor: red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    icon: const Icon(Icons.face_retouching_natural),

                    label: const Text(
                      'Activer la reconnaissance faciale',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),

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
