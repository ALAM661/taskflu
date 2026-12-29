import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class AssistanceScreen extends StatelessWidget {
  final String firstName;
  final ValueChanged<String> onNavigate;

  const AssistanceScreen({
    super.key,
    required this.firstName,
    required this.onNavigate,
  });

  static const dark = Color(0xFF082B65);
  static const primary = Color(0xFF1459B8);
  static const red = Color(0xFFD00012);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  static const supportPhone = String.fromEnvironment(
    'SUPPORT_PHONE',
    defaultValue: '',
  );

  void notify(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> callSupport(BuildContext context) async {
    if (supportPhone.isEmpty) {
      notify(context, "Le numero d'assistance sera bientot disponible.");
      return;
    }

    try {
      final launched = await launchUrl(Uri(scheme: 'tel', path: supportPhone));

      if (!launched && context.mounted) {
        notify(context, "Numero d'assistance : $supportPhone");
      }
    } catch (_) {
      if (context.mounted) {
        notify(context, "Numero d'assistance : $supportPhone");
      }
    }
  }

  Widget panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget heading(IconData icon, String title, String subtitle, Color color) {
    return Row(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(icon, color: color, size: 29),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: dark,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget action(
    String label,
    IconData icon,
    Color color,
    VoidCallback callback,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: callback,
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget banner() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [dark, primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "CENTRE D'ASSISTANCE",
                  style: TextStyle(
                    color: Color(0xFFBBD5FA),
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Bonjour $firstName,',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  "Besoin d'aide ?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Nous sommes à vos côtés.',
                  style: TextStyle(color: Color(0xFFDCEBFA)),
                ),
              ],
            ),
          ),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              size: 45,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget aiCard(BuildContext context) {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            Icons.auto_awesome_rounded,
            'Carrez AI',
            'Assistant intelligent',
            primary,
          ),
          const SizedBox(height: 16),
          const Text(
            "Votre assistant personnel pour toutes vos questions d'assurance.",
            style: TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          action(
            'Démarrer une conversation',
            Icons.chat_bubble_outline,
            primary,
            () => onNavigate('Carrez AI'),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.mic_none, size: 17, color: muted),
              SizedBox(width: 7),
              Text(
                'Discussion écrite ou vocale',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget advisorCard(BuildContext context) {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            Icons.headset_mic_outlined,
            'Votre conseiller',
            'Assistance personnalisée',
            red,
          ),
          const SizedBox(height: 16),
          const Text(
            'Parlez directement avec notre équipe pour résoudre votre problème.',
            style: TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          action(
            'Appeler maintenant',
            Icons.phone_in_talk_outlined,
            red,
            () => callSupport(context),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              "Selon les horaires d'ouverture",
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget quickCard(String title, IconData icon, VoidCallback callback) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: callback,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: primary, size: 29),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: dark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: dark,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget faq() {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Questions fréquentes'),
          const SizedBox(height: 10),
          const ExpansionTile(
            title: Text('Comment consulter mon contrat ?'),
            children: [
              Padding(
                padding: EdgeInsets.all(15),
                child: Text(
                  'Accédez à la rubrique Mes contrats depuis votre menu.',
                ),
              ),
            ],
          ),
          const ExpansionTile(
            title: Text('Comment régler un impayé ?'),
            children: [
              Padding(
                padding: EdgeInsets.all(15),
                child: Text(
                  'Consultez Mes paiements ou contactez votre conseiller.',
                ),
              ),
            ],
          ),
          const ExpansionTile(
            title: Text('Comment déclarer un sinistre ?'),
            children: [
              Padding(
                padding: EdgeInsets.all(15),
                child: Text(
                  'Contactez votre conseiller pour connaître la procédure adaptée.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assistance',
                  style: TextStyle(
                    color: dark,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 20),
                banner(),
                const SizedBox(height: 25),
                sectionTitle('Comment souhaitez-vous être aidé ?'),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 720) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: aiCard(context)),
                          const SizedBox(width: 16),
                          Expanded(child: advisorCard(context)),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        aiCard(context),
                        const SizedBox(height: 16),
                        advisorCard(context),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 25),
                sectionTitle('Accès rapides'),
                const SizedBox(height: 15),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return GridView.count(
                      crossAxisCount: constraints.maxWidth >= 720 ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 115,
                      children: [
                        quickCard(
                          'Mes contrats',
                          Icons.shield_outlined,
                          () => onNavigate('Contrats'),
                        ),
                        quickCard(
                          'Mes paiements',
                          Icons.credit_card,
                          () => onNavigate('Paiements'),
                        ),
                        quickCard(
                          'Mes documents',
                          Icons.folder_open_outlined,
                          () => onNavigate('Documents'),
                        ),
                        quickCard(
                          'Un sinistre',
                          Icons.warning_amber_rounded,
                          () => onNavigate('Sinistres'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 25),
                faq(),
                const SizedBox(height: 25),
                const Center(
                  child: Text(
                    'Carrez Connect - Centre d’assistance',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
