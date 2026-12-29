import 'package:material_ui/material_ui.dart';

import 'contract_model.dart';

class ContractDetailsScreen extends StatelessWidget {
  final InsuranceContract contract;

  const ContractDetailsScreen({super.key, required this.contract});

  static const primary = Color(0xFF527B69);
  static const dark = Color(0xFF244D40);
  static const pastel = Color(0xFFE8F0EB);
  static const background = Color(0xFFF7F9F8);
  static const muted = Color(0xFF718078);
  static const border = Color(0xFFE4EAE6);

  IconData get contractIcon {
    switch (contract.type.toLowerCase()) {
      case 'auto':
        return Icons.directions_car_outlined;
      case 'habitation':
        return Icons.home_outlined;
      case 'sante':
        return Icons.health_and_safety_outlined;
      default:
        return Icons.shield_outlined;
    }
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 25, bottom: 14),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: dark,
        ),
      ),
    );
  }

  Widget card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget information(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            value.trim().isEmpty ? 'Non renseigné' : value,
            style: const TextStyle(
              color: dark,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget contractHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(contractIcon, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 20),
          Text(
            contract.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            contract.reference,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  contract.status,
                  style: const TextStyle(
                    color: dark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  contract.formula,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget documentCard(BuildContext context, ContractDocument document) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: card(
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: pastel,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.picture_as_pdf_outlined, color: primary),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.name,
                    style: const TextStyle(
                      color: dark,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    document.type,
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Télécharger',
              icon: const Icon(Icons.download_outlined, color: primary),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Téléchargement disponible après connexion au CRM.',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final premium = contract.premium;

    final premiumText = premium == null
        ? 'Non renseignée'
        : '${premium.toStringAsFixed(2)} ${contract.currency}';

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        title: const Text(
          'Détails du contrat',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  contractHeader(),
                  sectionTitle('Informations du contrat'),
                  card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        information('Numéro du contrat', contract.reference),
                        const Divider(color: border),
                        information("Compagnie d'assurance", contract.company),
                        const Divider(color: border),
                        information('Formule souscrite', contract.formula),
                        const Divider(color: border),
                        information('Date de début', contract.startDate),
                        const Divider(color: border),
                        information("Date d'échéance", contract.endDate),
                        const Divider(color: border),
                        information('Cotisation', premiumText),
                        const Divider(color: border),
                        information(
                          'Fréquence de paiement',
                          contract.paymentFrequency,
                        ),
                      ],
                    ),
                  ),
                  sectionTitle('Mes garanties'),
                  card(
                    contract.guarantees.isEmpty
                        ? const Text('Aucune garantie disponible.')
                        : Column(
                            children: contract.guarantees
                                .map(
                                  (guarantee) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline,
                                          color: primary,
                                          size: 23,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            guarantee,
                                            style: const TextStyle(
                                              color: dark,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  sectionTitle('Documents du contrat'),
                  if (contract.documents.isEmpty)
                    card(const Text('Aucun document disponible.')),
                  ...contract.documents.map(
                    (document) => documentCard(context, document),
                  ),
                  sectionTitle("Besoin d'assistance ?"),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: pastel,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.support_agent_outlined,
                          color: primary,
                          size: 35,
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Une question sur votre contrat ?',
                                style: TextStyle(
                                  color: dark,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Votre conseiller est à votre disposition.',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, color: primary),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Service de contact à connecter.',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Center(
                    child: Text(
                      'Mode démonstration — données fictives',
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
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
