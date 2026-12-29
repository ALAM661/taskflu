import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'claim_model.dart';
import 'claim_service.dart';

class ClaimsScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onContactAdvisor;

  const ClaimsScreen({super.key, this.embedded = false, this.onContactAdvisor});

  @override
  State<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends State<ClaimsScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFDCEBFA);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);
  static const success = Color(0xFF14804A);
  static const warning = Color(0xFF9A6B20);

  static const int pageSize = 5;

  final ClaimService _service = ClaimService();
  final TextEditingController _searchController = TextEditingController();

  late Future<ClaimsResult> _claimsFuture;
  String _searchQuery = '';
  String _statusFilter = 'all';
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _claimsFuture = _service.fetchClaims();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setSearchQuery(String value) {
    setState(() {
      _searchQuery = value;
      _currentPage = 1;
    });
  }

  void _setStatusFilter(String value) {
    setState(() {
      _statusFilter = value;
      _currentPage = 1;
    });
  }

  List<ClaimItem> _filterClaims(List<ClaimItem> claims) {
    final query = _searchQuery.trim().toLowerCase();

    final filtered = claims.where((claim) {
      final matchesSearch =
          query.isEmpty ||
          claim.reference.toLowerCase().contains(query) ||
          claim.subject.toLowerCase().contains(query) ||
          claim.claimType.toLowerCase().contains(query) ||
          claim.contractLabel.toLowerCase().contains(query) ||
          claim.status.toLowerCase().contains(query) ||
          (claim.location?.toLowerCase().contains(query) ?? false);

      final matchesStatus =
          _statusFilter == 'all' || claim.statusCategory == _statusFilter;

      return matchesSearch && matchesStatus;
    }).toList();

    filtered.sort((a, b) {
      final aDate = a.declaredAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.declaredAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return filtered;
  }

  Future<void> _refreshClaims() async {
    final future = _service.fetchClaims();
    setState(() {
      _claimsFuture = future;
    });
    await future;
  }

  String _errorText(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openDeclarationDialog(ClaimsResult result) async {
    if (!result.crmConnected) {
      _showMessage(
        "Votre dossier n'est pas encore relié à votre espace client CRM.",
      );
      return;
    }
    if (result.contracts.isEmpty || result.claimTypes.isEmpty) {
      _showMessage(
        'Aucun contrat actif ou type de sinistre disponible pour le moment.',
      );
      return;
    }

    final created = await showDialog<bool>(
      context: context,
      builder: (context) => _ClaimDeclarationDialog(
        service: _service,
        contracts: result.contracts,
        claimTypes: result.claimTypes,
      ),
    );
    if (created == true && mounted) {
      _showMessage(
        'Votre déclaration de sinistre a été transmise à votre conseiller.',
      );
      await _refreshClaims();
    }
  }

  Future<void> _openDetails(ClaimItem claim) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ClaimDetailsDialog(claim: claim),
    );
  }

  BoxDecoration cardDecoration({double radius = 18}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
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

  Widget searchField() {
    return TextField(
      controller: _searchController,
      onChanged: _setSearchQuery,
      style: const TextStyle(color: dark, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Rechercher un sinistre, une référence...',
        hintStyle: const TextStyle(color: muted, fontSize: 13),
        prefixIcon: const Icon(Icons.search, color: primary),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close, color: muted),
                onPressed: () {
                  _searchController.clear();
                  _setSearchQuery('');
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
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }

  Widget declareButton() {
    return ElevatedButton.icon(
      onPressed: () {
        final snapshot = _claimsFuture;
        snapshot
            .then((result) {
              if (mounted) _openDeclarationDialog(result);
            })
            .catchError((_) {});
      },
      icon: const Icon(Icons.add_alert_outlined, size: 18),
      label: const Text('Déclarer un sinistre'),
      style: ElevatedButton.styleFrom(
        backgroundColor: red,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget banner() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDCEBFA), Color(0xFFF4F8FC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _ClaimsWavePainter())),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mes sinistres',
                  style: TextStyle(
                    color: dark,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: red,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Déclarez un sinistre et suivez son traitement en temps réel.',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget statisticCard(int value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value.toString(),
                    style: const TextStyle(
                      color: dark,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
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

  Widget statistics(ClaimsResult result) {
    final stats = result.stats;
    final cards = <Widget>[
      statisticCard(
        stats.total,
        'Total sinistres',
        Icons.report_problem_outlined,
        primary,
      ),
      statisticCard(
        stats.inProgress,
        'En cours',
        Icons.autorenew_rounded,
        const Color(0xFF1976D2),
      ),
      statisticCard(
        stats.waiting,
        'En attente',
        Icons.hourglass_bottom_rounded,
        warning,
      ),
      statisticCard(stats.closed, 'Clôturés', Icons.task_alt_rounded, success),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 760) {
          return Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i != cards.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              cards[i],
              if (i != cards.length - 1) const SizedBox(width: 12),
            ],
          ],
        );
      },
    );
  }

  Widget statusFilters(List<ClaimItem> claims) {
    final filters = <String, String>{
      'all': 'Tous',
      'progress': 'En cours',
      'waiting': 'En attente',
      'closed': 'Clôturés',
    };

    int countFor(String key) {
      if (key == 'all') return claims.length;
      return claims.where((claim) => claim.statusCategory == key).length;
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: filters.entries.map((entry) {
        final selected = _statusFilter == entry.key;
        return ChoiceChip(
          label: Text('${entry.value} (${countFor(entry.key)})'),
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
          onSelected: (_) => _setStatusFilter(entry.key),
        );
      }).toList(),
    );
  }

  Widget controls(ClaimsResult result) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField(),
                    const SizedBox(height: 12),
                    declareButton(),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: searchField()),
                  const SizedBox(width: 12),
                  declareButton(),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          statusFilters(result.claims),
          if (widget.onContactAdvisor != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: widget.onContactAdvisor,
                icon: const Icon(Icons.support_agent, size: 18),
                label: const Text('Contacter mon conseiller'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget emptyState({
    required bool crmConnected,
    required bool noData,
    required bool canDeclare,
  }) {
    final String message;
    if (!crmConnected) {
      message =
          "Votre dossier n'est pas encore relié à votre espace client CRM.";
    } else if (noData) {
      message =
          "Aucun sinistre n'est encore enregistré dans votre espace client.";
    } else {
      message = 'Modifiez votre recherche ou votre filtre de statut.';
    }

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
            child: const Icon(
              Icons.health_and_safety_outlined,
              color: primary,
              size: 42,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            noData ? 'Aucun sinistre déclaré' : 'Aucun résultat trouvé',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13, height: 1.5),
          ),
          if (noData && canDeclare) ...[
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () {
                _claimsFuture
                    .then((result) {
                      if (mounted) _openDeclarationDialog(result);
                    })
                    .catchError((_) {});
              },
              icon: const Icon(Icons.add_alert_outlined, size: 18),
              label: const Text('Déclarer un sinistre'),
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget claimCardItem(ClaimItem claim) {
    return InkWell(
      onTap: () => _openDetails(claim),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 720) {
              return _claimMobileRow(claim);
            }
            return _claimDesktopRow(claim);
          },
        ),
      ),
    );
  }

  Widget _claimMobileRow(ClaimItem claim) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                claim.reference,
                style: const TextStyle(
                  color: dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _statusBadge(claim.status, claim.statusCategory),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          claim.subject,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _metaItem(Icons.shield_outlined, claim.contractLabel),
            _metaItem(
              Icons.event_outlined,
              _formatClaimDate(claim.incidentDate ?? claim.declaredAt),
            ),
            _metaItem(
              Icons.attach_file,
              '${claim.attachmentsCount} pièce${claim.attachmentsCount > 1 ? 's' : ''}',
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Voir le suivi',
              style: TextStyle(
                color: primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.chevron_right, color: primary, size: 18),
          ],
        ),
      ],
    );
  }

  Widget _claimDesktopRow(ClaimItem claim) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                claim.reference,
                style: const TextStyle(
                  color: dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                claim.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            claim.contractLabel,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: dark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Text(
            _formatClaimDate(claim.incidentDate ?? claim.declaredAt),
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
        const SizedBox(width: 12),
        _statusBadge(claim.status, claim.statusCategory),
        const SizedBox(width: 12),
        SizedBox(
          width: 46,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.attach_file, color: muted, size: 15),
              const SizedBox(width: 3),
              Text(
                '${claim.attachmentsCount}',
                style: const TextStyle(
                  color: dark,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: primary, size: 20),
      ],
    );
  }

  Widget _metaItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: muted),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: muted, fontSize: 11)),
      ],
    );
  }

  Widget _statusBadge(String status, String category) {
    final color = _claimStatusColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget claimsCard(List<ClaimItem> claims, int totalPages) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Historique et suivi des sinistres',
                    style: TextStyle(
                      color: dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${claims.length} sinistre${claims.length > 1 ? 's' : ''}',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: border),
          for (var i = 0; i < claims.length; i++) ...[
            claimCardItem(claims[i]),
            if (i != claims.length - 1) const Divider(height: 1, color: border),
          ],
          pagination(_currentPage, totalPages),
        ],
      ),
    );
  }

  Widget pagination(int currentPage, int totalPages) {
    if (totalPages <= 1) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_left, size: 18, color: primary),
            onPressed: currentPage > 1
                ? () => setState(() => _currentPage = currentPage - 1)
                : null,
          ),
          Text(
            'Page $currentPage sur $totalPages',
            style: const TextStyle(color: muted, fontSize: 12),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_right, size: 18, color: primary),
            onPressed: currentPage < totalPages
                ? () => setState(() => _currentPage = currentPage + 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget content(ClaimsResult result) {
    final filtered = _filterClaims(result.claims);
    final totalPages = (filtered.length / pageSize).ceil();

    List<ClaimItem> paged = const <ClaimItem>[];
    if (filtered.isNotEmpty) {
      var start = (_currentPage - 1) * pageSize;
      if (start >= filtered.length) {
        start = 0;
      }
      paged = filtered.skip(start).take(pageSize).toList();
    }

    final canDeclare =
        result.crmConnected &&
        result.contracts.isNotEmpty &&
        result.claimTypes.isNotEmpty;

    return RefreshIndicator(
      color: primary,
      onRefresh: _refreshClaims,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                banner(),
                const SizedBox(height: 20),
                statistics(result),
                const SizedBox(height: 20),
                controls(result),
                const SizedBox(height: 20),
                if (filtered.isEmpty)
                  emptyState(
                    crmConnected: result.crmConnected,
                    noData: result.claims.isEmpty,
                    canDeclare: canDeclare,
                  )
                else
                  claimsCard(paged, totalPages),
                const SizedBox(height: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget errorState(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: red, size: 46),
            const SizedBox(height: 12),
            const Text(
              'Impossible de charger vos sinistres.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorText(error),
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _claimsFuture = _service.fetchClaims();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: FutureBuilder<ClaimsResult>(
          future: _claimsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: primary),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return errorState(snapshot.error ?? 'Erreur inconnue');
            }
            return content(snapshot.data!);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return _buildBody();
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        title: const Text('Carrez Connect'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }
}

class _ClaimDeclarationDialog extends StatefulWidget {
  const _ClaimDeclarationDialog({
    required this.service,
    required this.contracts,
    required this.claimTypes,
  });

  final ClaimService service;
  final List<ClaimContract> contracts;
  final List<ClaimTypeOption> claimTypes;

  @override
  State<_ClaimDeclarationDialog> createState() =>
      _ClaimDeclarationDialogState();
}

class _ClaimDeclarationDialogState extends State<_ClaimDeclarationDialog> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _contractId;
  int? _claimTypeId;
  DateTime? _incidentDate;
  String? _dateError;
  String? _formError;
  bool _submitting = false;
  final List<PlatformFile> _files = <PlatformFile>[];

  @override
  void dispose() {
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: muted, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: red, width: 1.5),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _incidentDate ?? today,
      firstDate: DateTime(today.year - 10),
      lastDate: today,
    );
    if (picked != null && mounted) {
      setState(() {
        _incidentDate = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _pickAttachment() async {
    if (_files.length >= ClaimService.maxAttachments) {
      setState(() {
        _formError = 'Vous pouvez joindre jusqu’à 5 pièces justificatives.';
      });
      return;
    }
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Choisir une pièce justificative',
        type: FileType.custom,
        allowedExtensions: ClaimService.allowedExtensions,
      );
      if (picked != null && mounted) {
        setState(() {
          _files.add(picked);
          _formError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _formError = 'Impossible de sélectionner le fichier.';
        });
      }
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _files.removeAt(index);
      _formError = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final fieldsValid = _formKey.currentState?.validate() ?? false;
    final dateValid = _incidentDate != null;
    setState(() {
      _dateError = dateValid ? null : 'Sélectionnez la date du sinistre.';
      _formError = null;
    });
    if (!fieldsValid || !dateValid) return;

    setState(() {
      _submitting = true;
    });

    try {
      await widget.service.createClaim(
        contractId: _contractId!,
        claimTypeId: _claimTypeId!,
        incidentDate: _incidentDate!,
        location: _locationController.text,
        description: _descriptionController.text,
        attachments: _files,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _formError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.add_alert_outlined, color: red),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Déclarer un sinistre',
              style: TextStyle(
                color: dark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: _contractId,
                  isExpanded: true,
                  decoration: _fieldDecoration('Contrat concerné'),
                  dropdownColor: Colors.white,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  items: [
                    for (final contract in widget.contracts)
                      DropdownMenuItem(
                        value: contract.id,
                        child: Text(
                          contract.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _submitting
                      ? null
                      : (value) => setState(() => _contractId = value),
                  validator: (value) =>
                      value == null ? 'Sélectionnez un contrat.' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _claimTypeId,
                  isExpanded: true,
                  decoration: _fieldDecoration('Type de sinistre'),
                  dropdownColor: Colors.white,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  items: [
                    for (final type in widget.claimTypes)
                      DropdownMenuItem(
                        value: type.id,
                        child: Text(
                          type.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _submitting
                      ? null
                      : (value) => setState(() => _claimTypeId = value),
                  validator: (value) => value == null
                      ? 'Sélectionnez un type de sinistre.'
                      : null,
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _submitting ? null : _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: _fieldDecoration('Date du sinistre')
                        .copyWith(errorText: _dateError),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _incidentDate == null
                                ? 'Sélectionner une date'
                                : _formatClaimDate(_incidentDate),
                            style: TextStyle(
                              color: _incidentDate == null ? muted : dark,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(Icons.expand_more, color: muted, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _locationController,
                  enabled: !_submitting,
                  style: const TextStyle(color: dark, fontSize: 14),
                  decoration: _fieldDecoration('Lieu du sinistre'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Indiquez le lieu du sinistre.';
                    }
                    if (value.trim().length > 255) {
                      return 'Le lieu ne doit pas dépasser 255 caractères.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_submitting,
                  maxLines: 4,
                  style: const TextStyle(color: dark, fontSize: 14),
                  decoration: _fieldDecoration('Description du sinistre'),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return 'Décrivez le sinistre.';
                    }
                    if (text.length < 10) {
                      return 'La description est trop courte.';
                    }
                    if (text.length > 5000) {
                      return 'La description ne doit pas dépasser 5 000 caractères.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pièces justificatives',
                        style: TextStyle(
                          color: dark,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${_files.length}/${ClaimService.maxAttachments}',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed:
                      _submitting ||
                          _files.length >= ClaimService.maxAttachments
                      ? null
                      : _pickAttachment,
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: const Text('Ajouter une pièce'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    minimumSize: const Size(0, 44),
                    alignment: Alignment.centerLeft,
                    side: const BorderSide(color: border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Formats acceptés : PDF, JPG ou PNG · 10 Mo maximum par fichier.',
                  style: TextStyle(color: muted, fontSize: 11),
                ),
                for (var i = 0; i < _files.length; i++) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.only(left: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F8FC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 18,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _files[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: dark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Retirer',
                          visualDensity: VisualDensity.compact,
                          onPressed: _submitting
                              ? null
                              : () => _removeAttachment(i),
                          icon: const Icon(Icons.close, size: 18, color: red),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _formError!,
                    style: const TextStyle(
                      color: red,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: red,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Envoyer la déclaration'),
        ),
      ],
    );
  }
}

class _ClaimDetailsDialog extends StatelessWidget {
  const _ClaimDetailsDialog({required this.claim});

  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final ClaimItem claim;

  @override
  Widget build(BuildContext context) {
    final isClosed = claim.statusCategory == 'closed';
    final isWaiting = claim.statusCategory == 'waiting';
    final statusColor = _claimStatusColor(claim.statusCategory);

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.health_and_safety_outlined, color: primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Suivi du sinistre ${claim.reference}',
              style: const TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    claim.status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _timelineStep('Déclaré', Icons.check_circle, true),
                  _timelineConnector(true),
                  _timelineStep(
                    isWaiting ? 'En attente' : 'En cours',
                    isWaiting
                        ? Icons.hourglass_bottom_rounded
                        : Icons.autorenew_rounded,
                    isWaiting || isClosed || claim.statusCategory == 'progress',
                  ),
                  _timelineConnector(isClosed),
                  _timelineStep('Clôturé', Icons.task_alt_rounded, isClosed),
                ],
              ),
              const SizedBox(height: 18),
              _detailLine('Type de sinistre', claim.claimType),
              _detailLine('Contrat', claim.contractLabel),
              _detailLine(
                'Date du sinistre',
                _formatClaimDate(claim.incidentDate),
              ),
              _detailLine('Lieu du sinistre', claim.location ?? '—'),
              _detailLine(
                'Date de déclaration',
                _formatClaimDate(claim.declaredAt),
              ),
              _detailLine(
                'Pièces justificatives',
                '${claim.attachmentsCount} fichier${claim.attachmentsCount > 1 ? 's' : ''}',
              ),
              if (claim.attachments.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final attachment in claim.attachments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 16,
                          color: muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            attachment.name,
                            style: const TextStyle(
                              color: dark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Description',
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F8FC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Text(
                  claim.description.isEmpty ? '—' : claim.description,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: dark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineStep(String label, IconData icon, bool active) {
    final color = active ? primary : muted;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineConnector(bool active) {
    return Container(
      width: 26,
      height: 2,
      margin: const EdgeInsets.only(bottom: 18),
      color: active ? primary : border,
    );
  }
}

Color _claimStatusColor(String category) {
  switch (category) {
    case 'closed':
      return const Color(0xFF14804A);
    case 'waiting':
      return const Color(0xFF9A6B20);
    default:
      return const Color(0xFF1459B8);
  }
}

String _formatClaimDate(DateTime? date) {
  if (date == null) return '—';
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _ClaimsWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    void drawWave(double peakY, Color color) {
      final path = Path()
        ..moveTo(0, height)
        ..lineTo(0, peakY)
        ..quadraticBezierTo(
          width * 0.25,
          peakY - height * 0.3,
          width * 0.5,
          peakY,
        )
        ..quadraticBezierTo(width * 0.75, peakY + height * 0.3, width, peakY)
        ..lineTo(width, height)
        ..close();

      canvas.drawPath(path, Paint()..color = color);
    }

    drawWave(height * 0.62, const Color(0xFFF4F8FC));
    drawWave(height * 0.42, const Color(0xFFE6F2FF));
  }

  @override
  bool shouldRepaint(covariant _ClaimsWavePainter oldDelegate) {
    return false;
  }
}
