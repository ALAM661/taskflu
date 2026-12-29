import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/carrez_logo.dart';
import 'contract_model.dart';
import 'contract_service.dart';
import 'contract_details_screen.dart';

class ContractsScreen extends StatefulWidget {
  final bool embedded;

  const ContractsScreen({super.key, this.embedded = false});

  @override
  State<ContractsScreen> createState() => _ContractsScreenState();
}

class _ContractsScreenState extends State<ContractsScreen> {
  static const primary = Color(0xFF527B69);
  static const dark = Color(0xFF244D40);
  static const pastel = Color(0xFFE8F0EB);
  static const background = Color(0xFFF7F9F8);
  static const muted = Color(0xFF718078);
  static const border = Color(0xFFE4EAE6);
  static const red = Color(0xFFB91010);

  final ContractService service = ContractService();
  final TextEditingController searchController = TextEditingController();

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

  IconData contractIcon(String type) {
    switch (type.toLowerCase()) {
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

  List<InsuranceContract> filterContracts(List<InsuranceContract> contracts) {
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

  Widget header() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CarrezLogo(size: 55),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Carrez ',
                            style: TextStyle(color: dark),
                          ),
                          TextSpan(
                            text: 'Connect',
                            style: TextStyle(color: red),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Votre espace personnel',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.shield_outlined, color: primary, size: 28),
            ],
          ),
          const SizedBox(height: 22),
          const Divider(color: border),
          const SizedBox(height: 16),
          const Text(
            'Mes contrats',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: dark,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Retrouvez et gérez tous vos contrats d'assurance.",
            style: TextStyle(fontSize: 14, color: muted),
          ),
        ],
      ),
    );
  }

  Widget counter(int number, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            number.toString().padLeft(2, '0'),
            style: const TextStyle(
              color: dark,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget summaryCard(List<InsuranceContract> contracts) {
    final active = contracts.where((c) => c.isActive).length;

    final pending = contracts.where((c) => c.isPending).length;

    final cancelled = contracts.where((c) => c.isCancelled).length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MON PORTEFEUILLE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      contracts.length.toString().padLeft(2, '0'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      "Contrats d'assurance",
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                width: 75,
                height: 75,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white,
                  size: 42,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                counter(active, 'Actifs'),
                Container(width: 1, height: 40, color: border),
                counter(pending, 'En attente'),
                Container(width: 1, height: 40, color: border),
                counter(cancelled, 'Résiliés'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget searchField() {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() => searchQuery = value);
      },
      decoration: InputDecoration(
        hintText: 'Rechercher un contrat...',
        prefixIcon: const Icon(Icons.search, color: primary),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  searchController.clear();
                  setState(() => searchQuery = '');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary),
        ),
      ),
    );
  }

  Widget filters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ['Tous', 'Actifs', 'En attente', 'Résiliés'].map((filter) {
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
          side: BorderSide(color: selected ? primary : border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          onSelected: (_) {
            setState(() => selectedFilter = filter);
          },
        );
      }).toList(),
    );
  }

  Widget contractCard(InsuranceContract contract) {
    final statusColor = contract.isActive
        ? primary
        : contract.isPending
        ? const Color(0xFF9A6B20)
        : muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: pastel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  contractIcon(contract.type),
                  color: primary,
                  size: 30,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contract.name,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      contract.reference,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '● ${contract.status}',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: border),
          const SizedBox(height: 10),
          informationRow('Formule', contract.formula),
          const SizedBox(height: 13),
          informationRow('Date d’échéance', contract.endDate),
          const SizedBox(height: 18),
          Material(
            color: pastel,
            borderRadius: BorderRadius.circular(13),
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ContractDetailsScreen(contract: contract),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Consulter mon contrat',
                        style: TextStyle(
                          color: dark,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward, color: primary, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget informationRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value.isEmpty ? 'Non renseigné' : value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: dark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: const Column(
        children: [
          Icon(Icons.folder_open_outlined, color: primary, size: 48),
          SizedBox(height: 15),
          Text(
            'Aucun contrat trouvé',
            style: TextStyle(
              color: dark,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Modifiez votre recherche ou votre filtre.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget content(List<InsuranceContract> contracts) {
    final filtered = filterContracts(contracts);

    return RefreshIndicator(
      color: primary,
      onRefresh: refreshContracts,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  summaryCard(contracts),
                  const SizedBox(height: 24),
                  searchField(),
                  const SizedBox(height: 15),
                  filters(),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Mes assurances',
                          style: TextStyle(
                            color: dark,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${filtered.length} contrat(s)',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty) emptyState(),
                  ...filtered.map(contractCard),
                  const SizedBox(height: 15),
                  const Center(
                    child: Text(
                      'Mode démonstration — données fictives',
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: FutureBuilder<List<InsuranceContract>>(
          future: contractsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: primary),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Impossible de charger les contrats.'),
                    TextButton(
                      onPressed: refreshContracts,
                      child: const Text('Réessayer'),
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
      body: SafeArea(child: body),
    );
  }
}
