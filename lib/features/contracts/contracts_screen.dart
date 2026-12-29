
import 'package:material_ui/material_ui.dart';

import 'contract_model.dart';
import 'contract_service.dart';
import 'contract_details_screen.dart';

class ContractsScreen extends StatefulWidget {
  final bool embedded;

  const ContractsScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<ContractsScreen> createState() =>
      _ContractsScreenState();
}

class _ContractsScreenState extends State<ContractsScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFEAF2FC);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final ContractService service = ContractService();

  final TextEditingController searchController =
      TextEditingController();

  late Future<List<InsuranceContract>> contractsFuture;

  String selectedFilter = 'Tous';
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    contractsFuture = service.fetchContracts();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> refreshContracts() async {
    setState(() {
      contractsFuture = service.fetchContracts();
    });

    await contractsFuture;
  }

  // FILTRAGE DES CONTRATS

  List<InsuranceContract> filterContracts(
    List<InsuranceContract> contracts,
  ) {
    final query = searchQuery.trim().toLowerCase();

    return contracts.where((contract) {
      final matchesSearch =
          contract.name.toLowerCase().contains(query) ||
          contract.reference.toLowerCase().contains(query) ||
          contract.company.toLowerCase().contains(query) ||
          contract.type.toLowerCase().contains(query);

      bool matchesFilter = true;

      switch (selectedFilter) {
        case 'Actifs':
          matchesFilter = contract.isActive;
          break;

        case 'En attente':
          matchesFilter = contract.isPending;
          break;

        case 'Résiliés':
          matchesFilter = contract.isCancelled;
          break;
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // DECORATION

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: dark.withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget iconBox(
    IconData icon, {
    double size = 48,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: pastel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: primary,
        size: size * 0.48,
      ),
    );
  }

  // EN-TETE SIMPLIFIE

  Widget header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mes contrats',
          style: TextStyle(
            color: dark,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 9),

        Container(
          width: 42,
          height: 3,
          decoration: BoxDecoration(
            color: red,
            borderRadius: BorderRadius.circular(5),
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          'Retrouvez toutes vos assurances et garanties.',
          style: TextStyle(
            color: muted,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  // COMPTEURS DYNAMIQUES

  Widget counter(
    int number,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            number.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // PORTEFEUILLE

  Widget summaryCard(
    List<InsuranceContract> contracts,
  ) {
    final active =
        contracts.where((c) => c.isActive).length;

    final pending =
        contracts.where((c) => c.isPending).length;

    final cancelled =
        contracts.where((c) => c.isCancelled).length;

    return Container(
      clipBehavior: Clip.antiAlias,

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),

        gradient: const LinearGradient(
          colors: [
            dark,
            primary,
            Color(0xFF367FD5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),

      child: Stack(
        children: [
          Positioned(
            right: -55,
            top: -70,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.07,
                ),
              ),
            ),
          ),

          Positioned(
            right: -30,
            bottom: -85,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.06,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'MON PORTEFEUILLE',
                            style: TextStyle(
                              color: Color(0xFFDCEBFA),
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            contracts.length.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const Text(
                            "Contrats d'assurance",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.16,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Divider(
                  color: Colors.white.withValues(
                    alpha: 0.25,
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    counter(
                      active,
                      'Actifs',
                      const Color(0xFFA7E8C4),
                    ),

                    Container(
                      width: 1,
                      height: 35,
                      color: Colors.white24,
                    ),

                    counter(
                      pending,
                      'En attente',
                      const Color(0xFFFFDB91),
                    ),

                    Container(
                      width: 1,
                      height: 35,
                      color: Colors.white24,
                    ),

                    counter(
                      cancelled,
                      'Résiliés',
                      const Color(0xFFFFADB5),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // RECHERCHE

  Widget searchField() {
    return TextField(
      controller: searchController,

      onChanged: (value) {
        setState(() => searchQuery = value);
      },

      style: const TextStyle(
        color: dark,
        fontSize: 14,
      ),

      decoration: InputDecoration(
        hintText: 'Rechercher un contrat...',

        hintStyle: const TextStyle(
          color: muted,
          fontSize: 13,
        ),

        prefixIcon: const Icon(
          Icons.search,
          color: primary,
        ),

        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  Icons.close,
                  color: muted,
                ),
                onPressed: () {
                  searchController.clear();

                  setState(() {
                    searchQuery = '';
                  });
                },
              )
            : null,

        filled: true,
        fillColor: Colors.white,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // FILTRES

  Widget filters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: [
        'Tous',
        'Actifs',
        'En attente',
        'Résiliés',
      ].map((filter) {
        final selected = selectedFilter == filter;

        return ChoiceChip(
          label: Text(filter),
          selected: selected,
          showCheckmark: false,
          selectedColor: primary,
          backgroundColor: Colors.white,

          labelStyle: TextStyle(
            color: selected ? Colors.white : dark,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),

          side: BorderSide(
            color: selected ? primary : border,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),

          onSelected: (_) {
            setState(() {
              selectedFilter = filter;
            });
          },
        );
      }).toList(),
    );
  }

  // ICONES DES ASSURANCES

  IconData contractIcon(String type) {
    switch (type.toLowerCase()) {
      case 'auto':
        return Icons.directions_car_outlined;

      case 'habitation':
        return Icons.home_outlined;

      case 'sante':
      case 'santé':
        return Icons.health_and_safety_outlined;

      default:
        return Icons.shield_outlined;
    }
  }

  // INFORMATIONS DES CONTRATS

  Widget information(
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: muted,
            fontSize: 11,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          value.isEmpty ? 'Non renseigné' : value,
          style: const TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // CARTE D'UN CONTRAT

  Widget contractCard(
    InsuranceContract contract,
  ) {
    final statusColor = contract.isActive
        ? const Color(0xFF217A48)
        : contract.isPending
            ? const Color(0xFF9A6B20)
            : contract.isCancelled
                ? red
                : muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              iconBox(
                contractIcon(contract.type),
                size: 50,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      contract.name,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      contract.reference,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),

                      decoration: BoxDecoration(
                        color: statusColor.withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius.circular(20),
                      ),

                      child: Text(
                        '● ${contract.status}',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          const Divider(color: border),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Expanded(
                child: information(
                  'Formule',
                  contract.formula,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: information(
                  "Date d'échéance",
                  contract.endDate,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Material(
            color: pastel,
            borderRadius: BorderRadius.circular(12),

            child: InkWell(
              borderRadius: BorderRadius.circular(12),

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ContractDetailsScreen(
                      contract: contract,
                    ),
                  ),
                );
              },

              child: const Padding(
                padding: EdgeInsets.all(14),

                child: Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: primary,
                      size: 19,
                    ),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Consulter mon contrat',
                        style: TextStyle(
                          color: primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    Icon(
                      Icons.arrow_forward,
                      color: primary,
                      size: 19,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FONCTIONNALITES EN ATTENTE

  void showPending(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$title : fonctionnalité à connecter au CRM.',
        ),
      ),
    );
  }

  // AUCUN CONTRAT

  Widget emptyState({
    required bool noContracts,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: cardDecoration(),

      child: Column(
        children: [
          Container(
            width: 85,
            height: 85,

            decoration: const BoxDecoration(
              color: pastel,
              shape: BoxShape.circle,
            ),

            child: Icon(
              noContracts
                  ? Icons.folder_open_outlined
                  : Icons.search_off,
              color: primary,
              size: 42,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            noContracts
                ? 'Aucun contrat disponible'
                : 'Aucun résultat trouvé',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            noContracts
                ? "Vous n'avez actuellement aucun contrat dans votre espace client de démonstration."
                : 'Modifiez votre recherche ou votre filtre.',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 20),

          if (noContracts)
            SizedBox(
              width: double.infinity,

              child: ElevatedButton.icon(
                onPressed: () {
                  showPending('Demande de devis');
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: red,
                  foregroundColor: Colors.white,

                  minimumSize: const Size(0, 48),

                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                ),

                icon: const Icon(Icons.add),

                label: const Text(
                  'Demander un devis',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: () {
                searchController.clear();

                setState(() {
                  selectedFilter = 'Tous';
                  searchQuery = '';
                });
              },

              icon: const Icon(Icons.refresh),

              label: const Text(
                'Réinitialiser les filtres',
              ),
            ),
        ],
      ),
    );
  }

  // ASSISTANCE

  Widget assistanceCard() {
    return Material(
      color: const Color(0xFFDCEBFA),
      borderRadius: BorderRadius.circular(18),

      child: InkWell(
        borderRadius: BorderRadius.circular(18),

        onTap: () {
          showPending('Contact conseiller');
        },

        child: Padding(
          padding: const EdgeInsets.all(17),

          child: Row(
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: Colors.white,

                child: Icon(
                  Icons.support_agent_outlined,
                  color: primary,
                  size: 28,
                ),
              ),

              const SizedBox(width: 13),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      "Besoin d'aide ?",
                      style: TextStyle(
                        color: dark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    SizedBox(height: 5),

                    Text(
                      'Contactez votre conseiller.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.chevron_right,
                color: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // TITRE DE LA LISTE

  Widget contractsTitle(int count) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 23,

          decoration: BoxDecoration(
            color: red,
            borderRadius: BorderRadius.circular(5),
          ),
        ),

        const SizedBox(width: 10),

        const Expanded(
          child: Text(
            'Mes assurances',
            style: TextStyle(
              color: dark,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        Text(
          '$count contrat${count > 1 ? 's' : ''}',
          style: const TextStyle(
            color: muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // CONTENU PRINCIPAL

  Widget content(
    List<InsuranceContract> contracts,
  ) {
    final filtered = filterContracts(contracts);

    return RefreshIndicator(
      color: primary,
      onRefresh: refreshContracts,

      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            header(),

            const SizedBox(height: 20),

            summaryCard(contracts),

            const SizedBox(height: 20),

            searchField(),

            const SizedBox(height: 12),

            filters(),

            const SizedBox(height: 24),

            contractsTitle(filtered.length),

            const SizedBox(height: 15),

            if (filtered.isEmpty)
              emptyState(
                noContracts: contracts.isEmpty,
              ),

            ...filtered.map(contractCard),

            const SizedBox(height: 22),

            assistanceCard(),

            const SizedBox(height: 22),

            const Text(
              'Carrez Connect — Données CRM non connectées',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }

  // STRUCTURE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 850,
        ),

        child: FutureBuilder<List<InsuranceContract>>(
          future: contractsFuture,

          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: primary,
                ),
              );
            }

            if (snapshot.hasError ||
                !snapshot.hasData) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: primary,
                      size: 35,
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Impossible de charger les contrats.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 15),

                    TextButton(
                      onPressed: refreshContracts,

                      child: const Text(
                        'Réessayer',
                      ),
                    ),
                  ],
                ),
              );
            }

            return content(snapshot.data!);
          },
        ),
      ),
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        title: const Text('Carrez Connect'),
      ),

      body: SafeArea(child: body),
    );
  }
}
