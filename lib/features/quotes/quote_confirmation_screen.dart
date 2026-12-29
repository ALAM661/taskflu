import 'package:material_ui/material_ui.dart';

import 'models/quote_model.dart';

class QuoteConfirmationScreen extends StatelessWidget {
  const QuoteConfirmationScreen({
    super.key,
    required this.quote,
    required this.onViewQuotes,
    required this.onNewRequest,
    required this.onHome,
    this.onViewPdf,
  });

  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);
  static const background = Color(0xFFF4F8FC);
  static const success = Color(0xFF059669);

  final QuoteModel quote;
  final VoidCallback onViewQuotes;
  final VoidCallback onNewRequest;
  final VoidCallback onHome;
  final VoidCallback? onViewPdf;

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: dark,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nextStep(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FC),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: dark,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = _formatDate(quote.createdAt);
    return ColoredBox(
      color: background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onHome,
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Retour à l’accueil'),
                    style: TextButton.styleFrom(foregroundColor: primary),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A082B65),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE7F7EF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: success,
                            size: 44,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Demande de devis envoyée',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: dark,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Votre demande a bien été transmise à votre conseiller. '
                        'Vous serez contacté pour la suite de votre dossier.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: muted,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F8FC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          children: [
                            _infoRow('Référence', quote.reference),
                            _infoRow('Produit', quote.product),
                            _infoRow('Statut', quote.statusLabel),
                            if (date.isNotEmpty)
                              _infoRow('Date de demande', date),
                          ],
                        ),
                      ),
                      if (onViewPdf != null) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: onViewPdf,
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 19,
                          ),
                          label: const Text('Voir le PDF de ma demande'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primary,
                            side: const BorderSide(color: border),
                            backgroundColor: const Color(0xFFF4F8FC),
                            minimumSize: const Size(0, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      const Text(
                        'Prochaines étapes',
                        style: TextStyle(
                          color: dark,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _nextStep(
                        Icons.support_agent_outlined,
                        'Étude de votre demande',
                        'Un conseiller analyse les informations transmises.',
                      ),
                      _nextStep(
                        Icons.description_outlined,
                        'Préparation de votre devis',
                        'Vous recevrez votre proposition dès qu’elle sera prête.',
                      ),
                      _nextStep(
                        Icons.notifications_none_outlined,
                        'Suivi dans « Mes devis »',
                        'Retrouvez l’avancement de toutes vos demandes à tout moment.',
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: onViewQuotes,
                        icon: const Icon(Icons.description_outlined, size: 19),
                        label: const Text('Voir mes devis'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: onNewRequest,
                        icon: const Icon(Icons.add, size: 19),
                        label: const Text('Demander un autre devis'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primary,
                          side: const BorderSide(color: border),
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Carrez Connect — Votre espace assurance',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
