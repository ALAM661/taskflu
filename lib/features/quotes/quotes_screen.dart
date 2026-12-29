import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import 'models/quote_model.dart';
import 'quote_pdf_screen.dart';
import 'services/quote_service.dart';

class QuotesScreen extends StatefulWidget {
  final VoidCallback onRequestQuote;
  final ValueChanged<String>? onRequestProductQuote;
  final VoidCallback onAssistance;
  final QuoteService? service;

  const QuotesScreen({
    super.key,
    required this.onRequestQuote,
    this.onRequestProductQuote,
    required this.onAssistance,
    this.service,
  });

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  static const dark = Color(0xFF082B65);
  static const primary = Color(0xFF1459B8);
  static const red = Color(0xFFD00012);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final searchController = TextEditingController();
  late final QuoteService _service;
  List<QuoteModel> _quotes = const [];
  QuoteStats? _stats;
  String? _error;
  bool _loading = true;
  bool _requestInFlight = false;
  String selectedStatus = 'all';

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? QuoteService();
    _loadQuotes();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadQuotes() async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final overview = await _service.fetchOverview();
      if (!mounted) return;
      setState(() {
        _quotes = overview.quotes;
        _stats = overview.stats;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _quoteErrorMessage(error));
    } finally {
      _requestInFlight = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  String _quoteErrorMessage(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401) {
        return 'Votre session a expiré. Reconnectez-vous puis réessayez.';
      }
      if (statusCode == 403) {
        return 'Vous n’êtes pas autorisé à consulter ces devis.';
      }
      if (statusCode == 404) {
        return 'Le service de gestion des devis n’est pas encore connecté au serveur.';
      }
      if (statusCode != null && statusCode >= 500) {
        return 'Le serveur n’a pas pu récupérer vos devis. Réessayez dans quelques instants.';
      }
    }

    if (error is FormatException) return error.message;
    return ApiClient.instance.errorMessage(error);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  String _formatAmount(QuoteModel quote) {
    final amount = quote.amount;
    if (amount == null) return '';
    final formatted = amount.toStringAsFixed(2).replaceAll('.', ',');
    final symbol = switch (quote.currency.toUpperCase()) {
      'EUR' => '€',
      'USD' => r'$',
      'GBP' => '£',
      _ => quote.currency,
    };
    return '$formatted $symbol';
  }

  List<QuoteModel> get _filteredQuotes {
    final query = searchController.text.trim().toLowerCase();
    return _quotes
        .where((quote) {
          final matchesStatus =
              selectedStatus == 'all' ||
              quote.resolvedStatusCategory == selectedStatus;
          if (!matchesStatus) return false;
          if (query.isEmpty) return true;
          return quote.reference.toLowerCase().contains(query) ||
              quote.product.toLowerCase().contains(query) ||
              quote.formName.toLowerCase().contains(query) ||
              quote.status.toLowerCase().contains(query) ||
              quote.statusLabel.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  Widget panel({required Widget child}) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x14082B65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    );
  }

  Widget actionButton(String title, VoidCallback action, {bool white = false}) {
    return ElevatedButton.icon(
      onPressed: action,
      icon: const Icon(Icons.add, size: 19),
      label: Text(title),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 56),
        backgroundColor: white ? Colors.white : primary,
        foregroundColor: white ? dark : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget pageHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mes devis',
              style: TextStyle(
                color: dark,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Consultez et suivez vos demandes d’assurance.',
              style: TextStyle(color: muted, fontSize: 14),
            ),
          ],
        );

        final button = actionButton('Nouveau devis', widget.onRequestQuote);

        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 15), button],
          );
        }

        return Row(
          children: [
            Expanded(child: title),
            button,
          ],
        );
      },
    );
  }

  Widget banner() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [dark, primary]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Protégez ce qui compte pour vous.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Découvrez nos solutions d’assurance adaptées à vos besoins.',
                  style: TextStyle(
                    color: Color(0xFFDCEBFA),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                actionButton(
                  'Demander un devis',
                  widget.onRequestQuote,
                  white: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.assignment_turned_in_outlined,
            color: Color(0xFFB7D3FA),
            size: 65,
          ),
        ],
      ),
    );
  }

  Widget statistic(
    String title,
    IconData icon,
    Color color, {
    required int? value,
  }) {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 25),
          ),
          const Spacer(),
          Text(
            value == null ? '—' : value.toString().padLeft(2, '0'),
            style: const TextStyle(
              color: dark,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(color: muted, fontSize: 13)),
        ],
      ),
    );
  }

  Widget statistics() {
    final stats = _stats;
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: constraints.maxWidth >= 800 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 155,
          children: [
            statistic(
              'Total devis',
              Icons.description_outlined,
              primary,
              value: _loading ? null : stats?.total ?? 0,
            ),
            statistic(
              'En cours',
              Icons.schedule,
              const Color(0xFFD97706),
              value: _loading ? null : stats?.inProgress ?? 0,
            ),
            statistic(
              'Disponibles',
              Icons.check_circle_outline,
              const Color(0xFF059669),
              value: _loading ? null : stats?.available ?? 0,
            ),
            statistic(
              'Acceptés',
              Icons.verified_outlined,
              const Color(0xFF0E7490),
              value: _loading ? null : stats?.accepted ?? 0,
            ),
          ],
        );
      },
    );
  }

  Widget searchField() {
    return TextField(
      controller: searchController,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: dark, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Rechercher un devis...',
        hintStyle: const TextStyle(color: muted, fontSize: 13),
        prefixIcon: const Icon(Icons.search, color: primary),
        suffixIcon: searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close, color: muted, size: 19),
                onPressed: () {
                  searchController.clear();
                  setState(() {});
                },
              )
            : null,
        filled: true,
        fillColor: background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
      ),
    );
  }

  Widget statusFilter() {
    const statuses = <String, String>{
      'all': 'Tous les statuts',
      'new': 'Nouveau',
      'in_progress': 'En cours',
      'waiting': 'En attente',
      'available': 'Disponible',
      'accepted': 'Accepté',
      'closed': 'Clôturé',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedStatus,
          isExpanded: true,
          style: const TextStyle(color: dark, fontSize: 13),
          items: statuses.entries.map((entry) {
            return DropdownMenuItem<String>(
              value: entry.key,
              child: Text(entry.value),
            );
          }).toList(),
          onChanged: _loading
              ? null
              : (value) {
                  if (value == null) return;
                  setState(() => selectedStatus = value);
                },
        ),
      ),
    );
  }

  Widget quoteHistory() {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Historique de mes devis',
                  style: TextStyle(
                    color: dark,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Actualiser les devis',
                onPressed: _loading ? null : _loadQuotes,
                icon: const Icon(Icons.refresh, color: primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 550) {
                return Column(
                  children: [
                    searchField(),
                    const SizedBox(height: 12),
                    statusFilter(),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: searchField()),
                  const SizedBox(width: 12),
                  SizedBox(width: 190, child: statusFilter()),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const Divider(color: border),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 35),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: primary),
                    SizedBox(height: 14),
                    Text(
                      'Chargement de vos devis…',
                      style: TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
            )
          else if (_error != null)
            _quoteErrorState()
          else if (_quotes.isEmpty)
            _emptyQuotesState()
          else if (_filteredQuotes.isEmpty)
            _noFilteredQuotesState()
          else
            Column(
              children: [
                for (final quote in _filteredQuotes) _quoteCard(quote),
              ],
            ),
        ],
      ),
    );
  }

  Widget _noFilteredQuotesState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          const Icon(Icons.search_off_outlined, color: primary, size: 42),
          const SizedBox(height: 12),
          const Text(
            'Aucun devis ne correspond à vos critères',
            textAlign: TextAlign.center,
            style: TextStyle(color: dark, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Modifiez votre recherche ou sélectionnez un autre statut.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () {
              searchController.clear();
              setState(() => selectedStatus = 'all');
            },
            child: const Text('Réinitialiser les filtres'),
          ),
        ],
      ),
    );
  }

  Widget _emptyQuotesState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 35),
        child: Column(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF1FC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.description_outlined,
                color: primary,
                size: 37,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Aucun devis disponible',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Vos devis apparaîtront ici dès qu’ils seront disponibles.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            actionButton('Demander un devis', widget.onRequestQuote),
          ],
        ),
      ),
    );
  }

  Widget _quoteErrorState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: primary, size: 42),
          const SizedBox(height: 12),
          const Text(
            'Impossible de charger les devis',
            textAlign: TextAlign.center,
            style: TextStyle(color: dark, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _loadQuotes,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  void _openPdf(QuoteModel quote) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuotePdfScreen(quote: quote, service: _service),
      ),
    );
  }

  Widget _quoteCard(QuoteModel quote) {
    final date = _formatDate(quote.createdAt);
    final amount = _formatAmount(quote);
    final statusColor = switch (quote.resolvedStatusCategory) {
      'available' || 'accepted' => const Color(0xFF059669),
      'closed' => red,
      'new' => primary,
      _ => const Color(0xFFD97706),
    };

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.description_outlined, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.product,
                  style: const TextStyle(
                    color: dark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    quote.reference,
                    if (date.isNotEmpty) 'Demandé le $date',
                  ].join(' · '),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  quote.statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (amount.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  amount,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (quote.id > 0) ...[
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => _openPdf(quote),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('PDF'),
                  style: TextButton.styleFrom(
                    foregroundColor: primary,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget productCard(
    String productKey,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final callback = widget.onRequestProductQuote;
          if (callback != null) {
            callback(productKey);
            return;
          }
          widget.onRequestQuote();
        },
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: primary, size: 26),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: dark,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
              const Spacer(),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Demander un devis',
                      style: TextStyle(
                        color: primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward, color: primary, size: 17),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget products() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return GridView.count(
          crossAxisCount: width >= 850 ? 3 : (width >= 420 ? 2 : 1),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 185,
          children: [
            productCard(
              'auto',
              'Automobile',
              'Protégez votre véhicule.',
              Icons.directions_car_outlined,
            ),
            productCard(
              'habitation',
              'Habitation',
              'Protégez votre logement.',
              Icons.home_outlined,
            ),
            productCard(
              'sante',
              'Santé',
              'Prenez soin de votre santé.',
              Icons.favorite_border,
            ),
            productCard(
              'moto',
              'Moto',
              'Roulez en toute sérénité.',
              Icons.two_wheeler,
            ),
            productCard(
              'professionnelle',
              'Professionnelle',
              'Protégez votre activité.',
              Icons.business_center_outlined,
            ),
            productCard(
              'flotte',
              'Flotte automobile',
              'Assurez vos véhicules professionnels.',
              Icons.local_shipping_outlined,
            ),
          ],
        );
      },
    );
  }

  Widget assistance() {
    return panel(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.support_agent_outlined, color: red, size: 34),
        title: const Text(
          'Besoin d’aide pour choisir votre assurance ?',
          style: TextStyle(color: dark, fontWeight: FontWeight.bold),
        ),
        subtitle: const Text(
          'Carrez AI et nos conseillers vous accompagnent.',
          style: TextStyle(color: muted),
        ),
        trailing: const Icon(Icons.chevron_right, color: primary),
        onTap: widget.onAssistance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(22),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: (MediaQuery.sizeOf(context).width - 44)
                  .clamp(0.0, 1250.0)
                  .toDouble(),
              maxWidth: 1250,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                pageHeader(),
                const SizedBox(height: 22),
                banner(),
                const SizedBox(height: 20),
                statistics(),
                const SizedBox(height: 22),
                quoteHistory(),
                const SizedBox(height: 25),
                const Text(
                  'Nos solutions d’assurance',
                  style: TextStyle(
                    color: dark,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                products(),
                const SizedBox(height: 22),
                assistance(),
                const SizedBox(height: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
