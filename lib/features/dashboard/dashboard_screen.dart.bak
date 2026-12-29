import 'package:material_ui/material_ui.dart';

import '../contracts/contracts_screen.dart';
import '../profile/profile_screen.dart';
import '../../shared/widgets/carrez_logo.dart';
import 'dashboard_model.dart';
import 'dashboard_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const primary = Color(0xFF527B69);
  static const dark = Color(0xFF244D40);
  static const red = Color(0xFFB91010);
  static const pastel = Color(0xFFE8F0EB);
  static const background = Color(0xFFF7F9F8);
  static const textDark = Color(0xFF243B32);
  static const muted = Color(0xFF718078);
  static const border = Color(0xFFE4EAE6);

  final DashboardService service = DashboardService();

  late Future<DashboardModel> dashboardFuture;

  String currentPage = 'Accueil';

  @override
  void initState() {
    super.initState();
    dashboardFuture = service.fetchDashboard();
  }

  void openPage(String page) {
    setState(() => currentPage = page);
  }

  Future<void> refreshDashboard() async {
    setState(() {
      dashboardFuture = service.fetchDashboard();
    });

    await dashboardFuture;
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: textDark,
      ),
    );
  }

  BoxDecoration cardDecoration({
    Color color = Colors.white,
    double radius = 20,
    bool showBorder = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: showBorder ? Border.all(color: border) : null,
    );
  }

  Widget iconBox(IconData icon, {double size = 48, double iconSize = 25}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: pastel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, size: iconSize, color: primary),
    );
  }

  Widget header(DashboardModel data) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CarrezLogo(size: 55),
              const SizedBox(width: 12),
              const Expanded(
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
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => openPage('Notifications'),
                icon: iconBox(
                  Icons.notifications_outlined,
                  size: 44,
                  iconSize: 24,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          const Divider(color: border),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Heureux de vous retrouver',
                      style: TextStyle(fontSize: 14, color: muted),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Bonjour, ${data.firstName} !',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Votre assurance. Votre liberté.',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => openPage('Profil'),
                borderRadius: BorderRadius.circular(30),
                child: CircleAvatar(
                  radius: 27,
                  backgroundColor: pastel,
                  child: Text(
                    data.initials,
                    style: const TextStyle(
                      color: primary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget counter(int value, String label, IconData icon, String page) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => openPage(page),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          child: Column(
            children: [
              Icon(icon, color: primary, size: 25),
              const SizedBox(height: 9),
              Text(
                value.toString().padLeft(2, '0'),
                style: const TextStyle(
                  fontSize: 29,
                  color: dark,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget protectionCard(DashboardModel data) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(color: primary, radius: 24, showBorder: false),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MON ESPACE ASSURANCE',
                      style: TextStyle(
                        color: Color(0xFFE0EDE5),
                        fontSize: 10,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Votre protection,\nnotre priorité.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Gérez vos assurances en toute simplicité.',
                      style: TextStyle(color: Color(0xFFE0EDE5), fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 78,
                height: 78,
                decoration: const BoxDecoration(
                  color: Color(0xFF719483),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white,
                  size: 44,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: cardDecoration(radius: 18, showBorder: false),
            child: Row(
              children: [
                counter(
                  data.contractsCount,
                  'Contrats',
                  Icons.shield_outlined,
                  'Contrats',
                ),
                Container(width: 1, height: 60, color: border),
                counter(
                  data.quotesCount,
                  'Devis',
                  Icons.description_outlined,
                  'Devis',
                ),
                Container(width: 1, height: 60, color: border),
                counter(
                  data.documentsCount,
                  'Documents',
                  Icons.folder_open_outlined,
                  'Documents',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget serviceTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required String page,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => openPage(page),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  iconBox(icon),
                  const Spacer(),
                  const Icon(Icons.arrow_outward, color: muted, size: 17),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    style: const TextStyle(
                      color: textDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    maxLines: 2,
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget servicesGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 150,
      children: [
        serviceTile(
          title: 'Mes contrats',
          subtitle: 'Mes garanties',
          icon: Icons.shield_outlined,
          page: 'Contrats',
        ),
        serviceTile(
          title: 'Mes devis',
          subtitle: 'Mes demandes',
          icon: Icons.description_outlined,
          page: 'Devis',
        ),
        serviceTile(
          title: 'Mes documents',
          subtitle: 'Mes attestations',
          icon: Icons.folder_open_outlined,
          page: 'Documents',
        ),
        serviceTile(
          title: 'Mes paiements',
          subtitle: 'Mes échéances',
          icon: Icons.account_balance_wallet_outlined,
          page: 'Paiements',
        ),
        serviceTile(
          title: 'Mes sinistres',
          subtitle: 'Déclarer et suivre',
          icon: Icons.warning_amber_rounded,
          page: 'Sinistres',
        ),
        serviceTile(
          title: 'Mon conseiller',
          subtitle: 'Nous contacter',
          icon: Icons.support_agent_outlined,
          page: 'Contact',
        ),
      ],
    );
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

  Widget contractCard(ContractModel contract) {
    final isActive = contract.status.toLowerCase() == 'actif';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: cardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openPage('Contrats'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                iconBox(contractIcon(contract.type), size: 60, iconSize: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contract.name,
                        style: const TextStyle(
                          color: textDark,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        contract.reference,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isActive ? primary : muted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              contract.status,
                              style: TextStyle(
                                color: isActive ? primary : muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: primary, size: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget portfolio(DashboardModel data) {
    if (data.contracts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(25),
        decoration: cardDecoration(),
        child: const Column(
          children: [
            Icon(Icons.folder_open_outlined, size: 40, color: primary),
            SizedBox(height: 12),
            Text('Aucun contrat disponible.', style: TextStyle(color: muted)),
          ],
        ),
      );
    }

    return Column(children: data.contracts.map(contractCard).toList());
  }

  Widget contactButton(String label, IconData icon) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => openPage(label),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 2),
            child: Column(
              children: [
                Icon(icon, color: primary, size: 25),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget advisorCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(color: pastel, radius: 24, showBorder: false),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.support_agent_outlined,
                  color: primary,
                  size: 30,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Toujours à vos côtés.',
                      style: TextStyle(
                        color: dark,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Votre conseiller vous accompagne.',
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              contactButton('Appeler', Icons.phone_outlined),
              const SizedBox(width: 8),
              contactButton('WhatsApp', Icons.chat_bubble_outline),
              const SizedBox(width: 8),
              contactButton('E-mail', Icons.mail_outline),
            ],
          ),
        ],
      ),
    );
  }

  Widget homeContent(DashboardModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header(data),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              protectionCard(data),
              const SizedBox(height: 28),
              sectionTitle('Mes services'),
              const SizedBox(height: 16),
              servicesGrid(),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(child: sectionTitle('Mon portefeuille')),
                  TextButton(
                    onPressed: () => openPage('Contrats'),
                    child: const Text(
                      'Tout voir →',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              portfolio(data),
              const SizedBox(height: 18),
              sectionTitle("Besoin d'assistance ?"),
              const SizedBox(height: 16),
              advisorCard(),
              const SizedBox(height: 24),
              const Center(
                child: Text(
                  'Mode démonstration — données fictives',
                  style: TextStyle(fontSize: 11, color: muted),
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ],
    );
  }

  Widget placeholderPage(DashboardModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header(data),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => openPage('Accueil'),
                  icon: const Icon(Icons.arrow_back, color: primary),
                  label: const Text(
                    "Retour à l'accueil",
                    style: TextStyle(color: primary),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: cardDecoration(),
                child: Column(
                  children: [
                    iconBox(Icons.shield_outlined, size: 70, iconSize: 38),
                    const SizedBox(height: 20),
                    sectionTitle(currentPage),
                    const SizedBox(height: 15),
                    const Text(
                      'Cette rubrique sera connectée aux données du CRM.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget navItem(String page, IconData icon) {
    final selected = currentPage == page;

    return Expanded(
      child: InkWell(
        onTap: () => openPage(page),
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: selected ? pastel : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: selected ? primary : muted, size: 25),
              ),
              const SizedBox(height: 5),
              Text(
                page,
                style: TextStyle(
                  color: selected ? dark : muted,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                height: 3,
                width: 18,
                decoration: BoxDecoration(
                  color: selected ? red : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget bottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  navItem('Accueil', Icons.home_outlined),
                  navItem('Contrats', Icons.shield_outlined),
                  navItem('Contact', Icons.chat_bubble_outline),
                  navItem('Profil', Icons.person_outline),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<DashboardModel>(
          future: dashboardFuture,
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
                    const Text('Impossible de charger votre espace.'),
                    const SizedBox(height: 15),
                    TextButton(
                      onPressed: refreshDashboard,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data!;

            if (currentPage == 'Contrats') {
              return const ContractsScreen(embedded: true);
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: RefreshIndicator(
                  color: primary,
                  onRefresh: refreshDashboard,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: currentPage == 'Accueil'
                        ? homeContent(data)
                        : currentPage == 'Profil'
                        ? ProfileScreen(
                            firstName: data.firstName,
                            initials: data.initials,
                            onBack: () => openPage('Accueil'),
                          )
                        : placeholderPage(data),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: bottomNavigation(),
    );
  }
}
