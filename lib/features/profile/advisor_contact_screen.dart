import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/advisor_contact.dart';
import 'services/advisor_contact_service.dart';

class AdvisorContactScreen extends StatefulWidget {
  const AdvisorContactScreen({super.key});

  @override
  State<AdvisorContactScreen> createState() => _AdvisorContactScreenState();
}

class _AdvisorContactScreenState extends State<AdvisorContactScreen> {
  static const dark = Color(0xFF082B65);
  static const primary = Color(0xFF1459B8);
  static const red = Color(0xFFD00012);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);
  static const pastel = Color(0xFFEAF2FC);

  static const timeSlots = [
    '09:00 – 12:00',
    '12:00 – 14:00',
    '14:00 – 17:00',
    '17:00 – 19:00',
  ];

  late Future<AdvisorContactResult> advisorFuture;

  @override
  void initState() {
    super.initState();
    advisorFuture = AdvisorContactService.fetchAdvisor();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> launchContact(Uri uri, String unavailableMessage) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) showMessage(unavailableMessage);
    } catch (_) {
      if (mounted) showMessage(unavailableMessage);
    }
  }

  Future<void> callAdvisor(AdvisorContact advisor) async {
    final phone = advisor.phone.trim();
    if (phone.isEmpty) return;
    await launchContact(
      Uri(scheme: 'tel', path: phone),
      'Aucune application ne peut appeler ce numéro.',
    );
  }

  Future<void> emailAdvisor(AdvisorContact advisor) async {
    final email = advisor.email.trim();
    if (email.isEmpty) return;
    await launchContact(
      Uri(
        scheme: 'mailto',
        path: email,
        queryParameters: const {'subject': 'Demande de contact'},
      ),
      'Aucune application ne peut envoyer d’e-mail.',
    );
  }

  Future<void> whatsappAdvisor(AdvisorContact advisor) async {
    final phone = advisor.whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.isEmpty) return;
    await launchContact(
      Uri.https('wa.me', '/$phone'),
      'WhatsApp n’est pas disponible sur cet appareil.',
    );
  }

  Future<void> requestCallback() async {
    final result = await showModalBottomSheet<_CallbackSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _CallbackSheet(),
    );
    if (result == null || !mounted) return;

    try {
      await AdvisorContactService.requestCallback(
        date: result.date,
        timeSlot: result.timeSlot,
      );
      if (mounted) {
        showMessage(
          'Votre demande de rappel a été transmise à votre conseiller.',
        );
      }
    } catch (_) {
      if (mounted) {
        showMessage('Impossible d’enregistrer votre demande. Réessayez.');
      }
    }
  }

  BoxDecoration cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: dark.withValues(alpha: 0.035),
        blurRadius: 16,
        offset: const Offset(0, 5),
      ),
    ],
  );

  Widget advisorHero(AdvisorContact advisor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [dark, primary, Color(0xFF347DD2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: advisor.fullName.trim().isEmpty
                    ? const Icon(Icons.person_outline, color: primary, size: 31)
                    : Text(
                        advisor.fullName
                            .split(RegExp(r'\s+'))
                            .where((part) => part.isNotEmpty)
                            .take(2)
                            .map((part) => part[0].toUpperCase())
                            .join(),
                        style: const TextStyle(
                          color: primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'VOTRE CONSEILLER',
                      style: TextStyle(
                        color: Color(0xFFDCEBFA),
                        fontSize: 11,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      advisor.fullName.isEmpty
                          ? 'Conseiller affecté'
                          : advisor.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (advisor.environment.isNotEmpty) ...[
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          advisor.environment == 'france' ? 'France' : 'Maroc',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.verified_user_outlined, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0x55FFFFFF)),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Un accompagnement personnalisé, en toute confiance.',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget sectionHeading(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 22,
                decoration: BoxDecoration(
                  color: red,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: dark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 5),
            child: Text(
              subtitle,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget contactActions(AdvisorContact advisor) {
    final actions = <Widget>[];
    if (advisor.phone.trim().isNotEmpty) {
      actions.add(
        _ContactAction(
          icon: Icons.call_outlined,
          label: 'Appeler',
          color: primary,
          onPressed: () => callAdvisor(advisor),
        ),
      );
    }
    if (advisor.email.trim().isNotEmpty) {
      actions.add(
        _ContactAction(
          icon: Icons.mail_outline,
          label: 'E-mail',
          color: dark,
          onPressed: () => emailAdvisor(advisor),
        ),
      );
    }
    if (advisor.whatsapp.trim().isNotEmpty) {
      actions.add(
        _ContactAction(
          icon: Icons.chat_outlined,
          label: 'WhatsApp',
          color: const Color(0xFF168A5B),
          onPressed: () => whatsappAdvisor(advisor),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: actions.isEmpty
          ? [
              const Text(
                'Les coordonnées de contact ne sont pas disponibles.',
                style: TextStyle(color: muted, fontSize: 13),
              ),
            ]
          : actions,
    );
  }

  Widget contactDetail({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: muted, fontSize: 11)),
                const SizedBox(height: 3),
                Text(
                  value.isEmpty ? 'Non renseigné dans le CRM' : value,
                  style: TextStyle(
                    color: value.isEmpty ? muted : dark,
                    fontSize: 13,
                    fontWeight: value.isEmpty
                        ? FontWeight.w400
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget callbackCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: pastel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.event_available_outlined,
                  color: primary,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Être rappelé',
                      style: TextStyle(
                        color: dark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Choisissez le jour et le moment qui vous conviennent.',
                      style: TextStyle(color: muted, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: requestCallback,
              icon: const Icon(Icons.calendar_month_outlined, size: 19),
              label: const Text('Choisir une date et un créneau'),
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget advisorContent(AdvisorContact advisor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        advisorHero(advisor),
        sectionHeading(
          'Échanger avec votre conseiller',
          'Choisissez votre moyen de contact préféré.',
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              contactDetail(
                icon: Icons.phone_outlined,
                label: 'Téléphone professionnel',
                value: advisor.phone,
                color: primary,
              ),
              const Divider(height: 1, color: border),
              contactDetail(
                icon: Icons.mail_outline,
                label: 'E-mail professionnel',
                value: advisor.email,
                color: dark,
              ),
              const Divider(height: 1, color: border),
              contactDetail(
                icon: Icons.chat_outlined,
                label: 'WhatsApp',
                value: advisor.whatsapp,
                color: const Color(0xFF168A5B),
              ),
              const SizedBox(height: 12),
              contactActions(advisor),
            ],
          ),
        ),
        sectionHeading(
          'Un moment qui vous convient',
          'Planifiez un rappel selon vos disponibilités.',
        ),
        callbackCard(),
        const SizedBox(height: 18),
        const Text(
          'Vos coordonnées sont utilisées uniquement pour le suivi de votre demande.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 11, height: 1.4),
        ),
      ],
    );
  }

  Widget noAdvisor(AdvisorContactResult result) {
    final title = result.status == 'unlinked'
        ? 'Dossier CRM non relié'
        : 'Aucun conseiller affecté';
    final message = switch (result.status) {
      'unlinked' => 'Votre compte n’est pas encore relié à un dossier client CRM. Les coordonnées restent masquées tant que ce lien de confiance n’est pas établi.',
      _ => 'Aucune affectation active n’est renseignée dans le CRM pour ce dossier. Les coordonnées apparaîtront dès qu’un conseiller y sera affecté.',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: pastel,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.support_agent_outlined,
              color: primary,
              size: 34,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              advisorFuture = AdvisorContactService.fetchAdvisor();
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Actualiser'),
            style: OutlinedButton.styleFrom(foregroundColor: primary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        title: const Text(
          'Contacter mon conseiller',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: border),
        ),
      ),
      body: FutureBuilder<AdvisorContactResult>(
        future: advisorFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      color: primary,
                      size: 42,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Impossible de charger les informations du conseiller.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => setState(() {
                        advisorFuture = AdvisorContactService.fetchAdvisor();
                      }),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                child: snapshot.data?.advisor == null
                    ? noAdvisor(snapshot.data!)
                    : advisorContent(snapshot.data!.advisor!),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ContactAction extends StatelessWidget {
  const _ContactAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 19),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.25)),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _CallbackSelection {
  const _CallbackSelection(this.date, this.timeSlot);

  final DateTime date;
  final String timeSlot;
}

class _CallbackSheet extends StatefulWidget {
  const _CallbackSheet();

  @override
  State<_CallbackSheet> createState() => _CallbackSheetState();
}

class _CallbackSheetState extends State<_CallbackSheet> {
  static const dark = Color(0xFF082B65);
  static const primary = Color(0xFF1459B8);
  static const red = Color(0xFFD00012);

  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  String? selectedTimeSlot;

  String formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      helpText: 'Choisir la date du rappel',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );
    if (date != null && mounted) setState(() => selectedDate = date);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE5F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Demander un rappel',
                style: TextStyle(
                  color: dark,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Sélectionnez une date et un créneau horaire.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: chooseDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(formatDate(selectedDate)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Créneau souhaité',
                style: TextStyle(color: dark, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _AdvisorContactScreenState.timeSlots.map((slot) {
                  final selected = selectedTimeSlot == slot;
                  return ChoiceChip(
                    label: Text(slot),
                    selected: selected,
                    onSelected: (_) => setState(() => selectedTimeSlot = slot),
                    selectedColor: const Color(0xFFEAF2FC),
                    labelStyle: TextStyle(
                      color: selected ? primary : const Color(0xFF475569),
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: selected ? primary : const Color(0xFFDCE5F0),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedTimeSlot == null
                      ? null
                      : () => Navigator.pop(
                          context,
                          _CallbackSelection(selectedDate, selectedTimeSlot!),
                        ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('Confirmer ma demande'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
