import '../quotes/quotes_screen.dart';
import '../assistance/ai_chat_screen.dart';
import '../assistance/assistance_screen.dart';
import '../quotes/request_quote_screen.dart';

import 'package:material_ui/material_ui.dart';

import '../contracts/contracts_screen.dart';
import '../claims/claims_screen.dart';
import '../documents/documents_screen.dart';
import '../payments/payments_screen.dart';
import '../profile/profile_screen.dart';
import '../auth/login_screen.dart';
import '../auth/services/auth_service.dart';
import '../../shared/widgets/carrez_logo.dart';
import 'dashboard_model.dart';
import 'dashboard_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFDCEBFA);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final scaffoldKey = GlobalKey<ScaffoldState>();
  final DashboardService service = DashboardService();

  late Future<DashboardModel> dashboardFuture;

  String currentPage = 'Accueil';
  String? quoteProductKey;

  @override
  void initState() {
    super.initState();
    dashboardFuture = service.fetchDashboard();
  }

  void openPage(String page) {
    if (scaffoldKey.currentState?.isDrawerOpen == true) {
      scaffoldKey.currentState?.closeDrawer();
    }

    setState(() {
      currentPage = page;
      if (page == 'Demander un devis') quoteProductKey = null;
    });
  }

  void openQuoteForProduct(String productKey) {
    if (scaffoldKey.currentState?.isDrawerOpen == true) {
      scaffoldKey.currentState?.closeDrawer();
    }

    setState(() {
      quoteProductKey = productKey;
      currentPage = 'Demander un devis';
    });
  }

  Future<void> refreshDashboard() async {
    setState(() {
      dashboardFuture = service.fetchDashboard();
    });

    await dashboardFuture;
  }

  // DECONNEXION

  Future<void> logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text(
          'Souhaitez-vous déconnecter de votre espace client ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    AuthService.instance.logout();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // DECORATION DES CARTES

  BoxDecoration cardDecoration({
    Color color = Colors.white,
    double radius = 18,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: dark.withValues(alpha: 0.035),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: dark,
      ),
    );
  }

  Widget iconBox(IconData icon, {Color color = primary, double size = 46}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  // MENU LATERAL

  Widget menuItem(String page, String label, IconData icon) {
    final selected =
        currentPage == page ||
        (page == 'Contact' && currentPage == 'Carrez AI');

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: selected ? primary : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => openPage(page),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected ? Colors.white : const Color(0xFFBBD8F7),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 4,
                    height: 19,
                    decoration: BoxDecoration(
                      color: red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget sidebar(DashboardModel data, bool desktop) {
    return Container(
      width: 250,
      color: dark,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 15),
              child: Row(
                children: [
                  const CarrezLogo(size: 55),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Carrez Connect',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'ESPACE CLIENT',
                          style: TextStyle(
                            color: Color(0xFFBBD8F7),
                            fontSize: 10,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!desktop)
                    IconButton(
                      onPressed: () {
                        scaffoldKey.currentState?.closeDrawer();
                      },
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                ],
              ),
            ),

            const Divider(color: Color(0xFF345585)),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: primary,
                    child: Text(
                      data.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.firstName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Mon espace personnel',
                          style: TextStyle(
                            color: Color(0xFFBBD8F7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 10, 0, 12),
                    child: Text(
                      'MENU PRINCIPAL',
                      style: TextStyle(
                        color: Color(0xFFA6C4EB),
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  menuItem(
                    'Accueil',
                    'Tableau de bord',
                    Icons.dashboard_outlined,
                  ),

                  menuItem('Contrats', 'Mes contrats', Icons.shield_outlined),

                  menuItem('Devis', 'Mes devis', Icons.description_outlined),

                  menuItem(
                    'Documents',
                    'Mes documents',
                    Icons.folder_open_outlined,
                  ),

                  menuItem(
                    'Paiements',
                    'Mes paiements',
                    Icons.credit_card_outlined,
                  ),

                  menuItem(
                    'Sinistres',
                    'Mes sinistres',
                    Icons.warning_amber_rounded,
                  ),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 22, 0, 12),
                    child: Text(
                      'MON ESPACE',
                      style: TextStyle(
                        color: Color(0xFFA6C4EB),
                        fontSize: 10,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),

                  menuItem(
                    'Notifications',
                    'Notifications',
                    Icons.notifications_outlined,
                  ),

                  menuItem(
                    'Contact',
                    'Assistance',
                    Icons.support_agent_outlined,
                  ),

                  menuItem('Profil', 'Mon profil', Icons.person_outline),
                ],
              ),
            ),

            const Divider(color: Color(0xFF345585)),

            Padding(
              padding: const EdgeInsets.all(15),
              child: ListTile(
                onTap: logout,
                leading: const Icon(Icons.logout, color: Color(0xFFFF9393)),
                title: const Text(
                  'Déconnexion',
                  style: TextStyle(
                    color: Color(0xFFFF9393),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // BARRE SUPERIEURE

  Widget topBar(DashboardModel data, bool desktop) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          if (!desktop) ...[
            IconButton(
              tooltip: 'Ouvrir le menu',
              onPressed: () {
                scaffoldKey.currentState?.openDrawer();
              },
              icon: const Icon(Icons.menu_rounded, color: dark, size: 27),
            ),
            const SizedBox(width: 6),
          ],

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text.rich(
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
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                Text(
                  currentPage == 'Accueil'
                      ? 'Tableau de bord'
                      : (currentPage == 'Contact' ? 'Assistance' : currentPage),
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Notifications',
            onPressed: () => openPage('Notifications'),
            icon: iconBox(Icons.notifications_outlined, size: 40),
          ),

          const SizedBox(width: 6),

          InkWell(
            onTap: () => openPage('Profil'),
            borderRadius: BorderRadius.circular(30),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: pastel,
              child: Text(
                data.initials,
                style: const TextStyle(
                  color: dark,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // MESSAGE DE BIENVENUE

  Widget welcome(DashboardModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bonjour, ${data.firstName} !',
          style: const TextStyle(
            fontSize: 28,
            color: dark,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Bienvenue dans votre espace assurance.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
      ],
    );
  }

  // BANNIERE PRINCIPALE

  Widget protectionCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [dark, primary, Color(0xFF367FD5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -65,
            top: -60,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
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
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(23),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MON ESPACE ASSURANCE',
                        style: TextStyle(
                          color: pastel,
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Votre assurance,\nà portée de main.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'Tous vos services dans un seul espace.',
                        style: TextStyle(color: pastel, fontSize: 13),
                      ),

                      const SizedBox(height: 20),

                      ElevatedButton(
                        onPressed: () => openPage('Contrats'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: dark,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Mes garanties',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: Colors.white,
                    size: 37,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // COMPTEURS

  Widget counter(int value, String label, IconData icon, String page) {
    return Expanded(
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openPage(page),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 16),
            child: Column(
              children: [
                iconBox(icon, size: 39),
                const SizedBox(height: 10),
                Text(
                  value.toString().padLeft(2, '0'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget statistics(DashboardModel data) {
    return Row(
      children: [
        counter(
          data.contractsCount,
          'Contrats',
          Icons.shield_outlined,
          'Contrats',
        ),
        const SizedBox(width: 9),
        counter(data.quotesCount, 'Devis', Icons.description_outlined, 'Devis'),
        const SizedBox(width: 9),
        counter(
          data.documentsCount,
          'Documents',
          Icons.folder_open_outlined,
          'Documents',
        ),
      ],
    );
  }

  // ACTIONS RAPIDES

  Widget actionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required String page,
    Color color = primary,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => openPage(page),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  iconBox(icon, color: color),
                  const Spacer(),
                  const Icon(Icons.arrow_outward, size: 17, color: muted),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    style: const TextStyle(
                      color: dark,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    style: const TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget quickActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: constraints.maxWidth >= 850 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 145,
          children: [
            actionCard(
              title: 'Demander un devis',
              subtitle: 'Une nouvelle assurance',
              icon: Icons.note_add_outlined,
              page: 'Demander un devis',
            ),
            actionCard(
              title: 'Déclarer un sinistre',
              subtitle: 'Déclaration et suivi',
              icon: Icons.warning_amber_rounded,
              page: 'Sinistres',
              color: red,
            ),
            actionCard(
              title: 'Mes attestations',
              subtitle: 'Consulter mes documents',
              icon: Icons.download_outlined,
              page: 'Documents',
            ),
            actionCard(
              title: 'Mon conseiller',
              subtitle: 'Nous contacter',
              icon: Icons.support_agent_outlined,
              page: 'Contact',
            ),
          ],
        );
      },
    );
  }

  // PORTEFEUILLE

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

  Widget portfolio(DashboardModel data) {
    if (data.contracts.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(23),
        decoration: cardDecoration(),
        child: Column(
          children: [
            iconBox(Icons.folder_open_outlined, size: 55),
            const SizedBox(height: 12),
            const Text(
              'Aucun contrat disponible',
              style: TextStyle(color: dark, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            const Text(
              'Vos contrats apparaîtront ici.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Column(
      children: data.contracts.map((contract) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: cardDecoration(),
          child: ListTile(
            onTap: () => openPage('Contrats'),
            contentPadding: const EdgeInsets.all(14),
            leading: iconBox(contractIcon(contract.type)),
            title: Text(
              contract.name,
              style: const TextStyle(color: dark, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${contract.reference}\n${contract.status}',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right, color: primary),
          ),
        );
      }).toList(),
    );
  }

  // ACTIVITE RECENTE

  Widget recentActivity() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: cardDecoration(),
      child: Column(
        children: [
          iconBox(Icons.history_rounded, size: 50),
          const SizedBox(height: 12),
          const Text(
            'Historique bientôt disponible',
            style: TextStyle(color: dark, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Retrouvez ici vos futures activités.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ASSISTANCE

  Widget advisorCard() {
    return Material(
      color: pastel,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openPage('Contact'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 53,
                height: 53,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.support_agent_outlined,
                  color: primary,
                  size: 29,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Besoin d'aide ?",
                      style: TextStyle(
                        color: dark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Votre conseiller vous accompagne.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),

              const Icon(Icons.chevron_right, color: primary),
            ],
          ),
        ),
      ),
    );
  }

  // CONTENU DE L'ACCUEIL

  Widget homeContent(DashboardModel data) {
    return RefreshIndicator(
      color: primary,
      onRefresh: refreshDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                welcome(data),

                const SizedBox(height: 20),

                protectionCard(),

                const SizedBox(height: 17),

                statistics(data),

                const SizedBox(height: 26),

                sectionTitle('Actions rapides'),

                const SizedBox(height: 13),

                quickActions(),

                const SizedBox(height: 25),

                Row(
                  children: [
                    Expanded(child: sectionTitle('Mes contrats')),
                    TextButton(
                      onPressed: () => openPage('Contrats'),
                      child: const Text(
                        'Tout voir',
                        style: TextStyle(color: primary),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                portfolio(data),

                const SizedBox(height: 25),

                sectionTitle('Activité récente'),

                const SizedBox(height: 13),

                recentActivity(),

                const SizedBox(height: 25),

                advisorCard(),

                const SizedBox(height: 20),

                const Center(
                  child: Text(
                    'Carrez Connect — Espace client de démonstration',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ),

                const SizedBox(height: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // RUBRIQUES EN ATTENTE DE CONNEXION CRM

  Widget placeholderPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: cardDecoration(),
            child: Column(
              children: [
                iconBox(Icons.dashboard_customize_outlined, size: 65),
                const SizedBox(height: 20),
                sectionTitle(currentPage),
                const SizedBox(height: 13),
                const Text(
                  'Cette rubrique sera prochainement connectée au CRM.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => openPage('Accueil'),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text("Retour à l'accueil"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // NAVIGATION ENTRE LES PAGES

  Widget pageContent(DashboardModel data) {
    if (currentPage == 'Accueil') {
      return homeContent(data);
    }

    if (currentPage == 'Devis') {
      return QuotesScreen(
        onRequestQuote: () => openPage('Demander un devis'),
        onRequestProductQuote: openQuoteForProduct,
        onAssistance: () => openPage('Contact'),
      );
    }

    if (currentPage == 'Demander un devis') {
      return RequestQuoteScreen(
        initialProductKey: quoteProductKey,
        onBack: () => openPage('Accueil'),
        onViewQuotes: () => openPage('Devis'),
      );
    }

    if (currentPage == 'Contrats') {
      return const ContractsScreen(embedded: true);
    }

    if (currentPage == 'Documents') {
      return const DocumentsScreen(embedded: true);
    }

    if (currentPage == 'Sinistres') {
      return ClaimsScreen(
        embedded: true,
        onContactAdvisor: () => openPage('Contact'),
      );
    }

    if (currentPage == 'Paiements') {
      return const PaymentsScreen();
    }

    if (currentPage == 'Carrez AI') {
      return AiChatScreen(
        firstName: data.firstName,
        onBack: () => openPage('Contact'),
      );
    }

    if (currentPage == 'Contact') {
      return AssistanceScreen(firstName: data.firstName, onNavigate: openPage);
    }

    if (currentPage == 'Profil') {
      return SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ProfileScreen(
              firstName: data.firstName,
              initials: data.initials,
              onBack: () => openPage('Accueil'),
            ),
          ),
        ),
      );
    }

    return placeholderPage();
  }

  // INTERFACE RESPONSIVE

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardModel>(
      future: dashboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: background,
            body: Center(child: CircularProgressIndicator(color: primary)),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            backgroundColor: background,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de charger votre espace.'),
                  const SizedBox(height: 15),
                  ElevatedButton(
                    onPressed: refreshDashboard,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data!;

        final desktop = MediaQuery.of(context).size.width >= 1000;

        return Scaffold(
          key: scaffoldKey,
          backgroundColor: background,

          drawer: desktop
              ? null
              : Drawer(
                  width: 285,
                  backgroundColor: dark,
                  child: sidebar(data, false),
                ),

          body: SafeArea(
            child: Row(
              children: [
                if (desktop) sidebar(data, true),

                Expanded(
                  child: Column(
                    children: [
                      topBar(data, desktop),

                      Expanded(child: pageContent(data)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
