import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import 'models/payment_models.dart';
import 'services/payment_service.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen>
    with WidgetsBindingObserver {
  static const _border = Color(0xFFDCE5F0);
  static const _muted = Color(0xFF64748B);

  final PaymentService _service = PaymentService();

  PaymentSummary? _summary;
  List<PaymentTransaction> _payments = const [];
  List<PaymentTransaction> _schedules = const [];
  List<PaymentContract> _contracts = const [];
  String _tab = 'history';
  String _statusFilter = 'all';
  String _contractFilter = 'all';
  DateTime? _from;
  DateTime? _to;
  String? _error;
  bool _loading = true;
  bool _working = false;
  bool _requestInFlight = false;
  Timer? _autoRefresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _autoRefresh = Timer.periodic(
      const Duration(seconds: 60),
      (_) => unawaited(_load(showLoading: false)),
    );
  }

  Future<void> _load({bool showLoading = true}) async {
    if (_requestInFlight) return;
    _requestInFlight = true;
    if (showLoading && mounted) setState(() => _loading = true);
    try {
      final values = await Future.wait<Object>([
        _service.fetchSummary(),
        _service.fetchPayments(
          status: _statusFilter,
          contractReference: _contractFilter,
          from: _from,
          to: _to,
        ),
        _service.fetchSchedules(
          status: _statusFilter,
          contractReference: _contractFilter,
          from: _from,
          to: _to,
        ),
        _service.fetchContracts(),
      ]);

      if (!mounted) return;
      setState(() {
        _summary = values[0] as PaymentSummary;
        _payments = values[1] as List<PaymentTransaction>;
        _schedules = values[2] as List<PaymentTransaction>;
        _contracts = values[3] as List<PaymentContract>;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = ApiClient.instance.errorMessage(error));
    } finally {
      _requestInFlight = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_load(showLoading: false));
    }
  }

  @override
  void dispose() {
    _autoRefresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() => _load(showLoading: false);

  Future<void> _loadDemoData() async {
    setState(() => _working = true);
    try {
      await _service.createDemoData();
      await _load(showLoading: false);
      if (mounted) _showMessage('Données de démonstration chargées. Aucun paiement réel.');
    } catch (error) {
      if (mounted) _showMessage(ApiClient.instance.errorMessage(error));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _pay(PaymentTransaction payment) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payer cette échéance ?', style: TextStyle(color: AppTheme.darkBlue)),
        content: Text(
          '${_formatMoney(payment.amount, currency: payment.currency)} · ${payment.contractLabel}\n\n'
          'Le paiement en ligne est en mode test. Aucun débit ne sera effectué.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    try {
      final message = await _service.checkout(payment.id);
      if (mounted) _showMessage(message);
    } catch (error) {
      if (mounted) _showMessage(ApiClient.instance.errorMessage(error));
    }
  }

  Future<void> _downloadReceipt(PaymentTransaction payment) async {
    try {
      await _service.downloadReceipt(payment);
      if (mounted) _showMessage('Reçu téléchargé.');
    } catch (error) {
      if (mounted) _showMessage(ApiClient.instance.errorMessage(error));
    }
  }

  Future<void> _chooseDate({required bool start}) async {
    final now = DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: (start ? _from : _to) ?? now,
      firstDate: DateTime(now.year - 12),
      lastDate: DateTime(now.year + 5),
      helpText: start ? 'Date de début' : 'Date de fin',
      cancelText: 'Annuler',
      confirmText: 'Choisir',
    );
    if (value == null || !mounted) return;
    setState(() {
      if (start) {
        _from = value;
        if (_to != null && _to!.isBefore(value)) _to = value;
      } else {
        _to = value;
        if (_from != null && _from!.isAfter(value)) _from = value;
      }
    });
  }

  void _clearFilters() {
    setState(() {
      _statusFilter = 'all';
      _contractFilter = 'all';
      _from = null;
      _to = null;
    });
    _load(showLoading: false);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatMoney(double amount, {String currency = 'EUR'}) {
    final parts = amount.abs().toStringAsFixed(2).split('.');
    final grouped = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '\u202f',
    );
    final symbol = switch (currency) {
      'EUR' => '€',
      'USD' => r'$',
      'GBP' => '£',
      'CHF' => 'CHF',
      _ => currency,
    };
    return '${amount < 0 ? '-' : ''}$grouped,${parts.last} $symbol';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  String _statusLabel(String status) => switch (status) {
    'paid' => 'Payé',
    'pending' => 'En attente',
    'failed' => 'Échoué',
    'overdue' => 'Impayé',
    'refunded' => 'Remboursé',
    _ => status,
  };

  Color _statusColor(String status) => switch (status) {
    'paid' => const Color(0xFF14804A),
    'pending' => const Color(0xFFB7791F),
    'failed' || 'overdue' => AppTheme.red,
    'refunded' => AppTheme.primary,
    _ => _muted,
  };

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.darkBlue,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ],
    );
  }

  Widget _summaryCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    String? footnote,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
                const SizedBox(height: 5),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (footnote != null) ...[
                  const SizedBox(height: 3),
                  Text(footnote, style: const TextStyle(color: _muted, fontSize: 10)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCards(PaymentSummary summary) {
    final cards = [
      _summaryCard(
        label: 'Total payé',
        value: _formatMoney(summary.totalPaid),
        icon: Icons.check_circle_outline,
        color: const Color(0xFF14804A),
        footnote: summary.totalRefunded > 0
            ? '${_formatMoney(summary.totalRefunded)} remboursés'
            : null,
      ),
      _summaryCard(
        label: 'Reste à payer',
        value: _formatMoney(summary.remaining),
        icon: Icons.account_balance_wallet_outlined,
        color: AppTheme.red,
        footnote: summary.overdueCount > 0
            ? '${summary.overdueCount} impayé(s)'
            : null,
      ),
      _summaryCard(
        label: 'Prochaine échéance',
        value: summary.nextDue == null
            ? 'Aucune'
            : _formatMoney(
                summary.nextDue!.amount,
                currency: summary.nextDue!.currency,
              ),
        icon: Icons.event_available_outlined,
        color: AppTheme.primary,
        footnote: summary.nextDue == null
            ? 'Aucune échéance à venir'
            : _formatDate(summary.nextDue!.dueAt),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: [
              for (var index = 0; index < cards.length; index++) ...[
                cards[index],
                if (index != cards.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < cards.length; index++) ...[
              Expanded(child: cards[index]),
              if (index != cards.length - 1) const SizedBox(width: 12),
            ],
          ],
        );
      },
    );
  }

  Widget _demoNotice() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0D38B)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, color: Color(0xFF9A6700), size: 20),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Données de démonstration — aucun paiement bancaire réel. Le CRM et Stripe ne sont pas connectés.',
              style: TextStyle(color: Color(0xFF795600), fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Filtrer les paiements',
            style: TextStyle(color: AppTheme.darkBlue, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _dropdownFilter(
                value: _statusFilter,
                label: 'Tous les statuts',
                items: const [
                  ('all', 'Tous les statuts'),
                  ('paid', 'Payé'),
                  ('pending', 'En attente'),
                  ('failed', 'Échoué'),
                  ('overdue', 'Impayé'),
                  ('refunded', 'Remboursé'),
                ],
                onChanged: (value) => setState(() => _statusFilter = value),
              ),
              _dropdownFilter(
                value: _contractFilter,
                label: 'Tous les contrats',
                items: [
                  const ('all', 'Tous les contrats'),
                  for (final contract in _contracts)
                    (contract.reference, contract.label),
                ],
                onChanged: (value) => setState(() => _contractFilter = value),
                width: 250,
              ),
              OutlinedButton.icon(
                onPressed: () => _chooseDate(start: true),
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(_from == null ? 'Du' : _formatDate(_from)),
              ),
              OutlinedButton.icon(
                onPressed: () => _chooseDate(start: false),
                icon: const Icon(Icons.event_outlined, size: 16),
                label: Text(_to == null ? 'Au' : _formatDate(_to)),
              ),
              ElevatedButton.icon(
                onPressed: _loading ? null : () => _load(),
                icon: const Icon(Icons.filter_alt_outlined, size: 18),
                label: const Text('Appliquer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                ),
              ),
              TextButton(
                onPressed: _clearFilters,
                child: const Text('Effacer'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdownFilter({
    required String value,
    required String label,
    required List<(String, String)> items,
    required ValueChanged<String> onChanged,
    double width = 190,
  }) {
    final available = items.any((item) => item.$1 == value) ? value : 'all';
    return SizedBox(
      width: width,
      height: 46,
      child: DropdownButtonFormField<String>(
        initialValue: available,
        isExpanded: true,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          labelText: label,
        ),
        items: [
          for (final item in items)
            DropdownMenuItem(value: item.$1, child: Text(item.$2, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }

  Widget _tabs() {
    const tabs = [
      ('history', 'Historique'),
      ('schedules', 'Échéanciers'),
      ('unpaid', 'Impayés'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tab in tabs)
          ChoiceChip(
            label: Text(tab.$2),
            selected: _tab == tab.$1,
            selectedColor: AppTheme.primary,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: _tab == tab.$1 ? Colors.white : AppTheme.darkBlue,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(color: _tab == tab.$1 ? AppTheme.primary : _border),
            onSelected: (_) => setState(() => _tab = tab.$1),
          ),
      ],
    );
  }

  List<PaymentTransaction> _visibleTransactions() {
    if (_tab == 'schedules') return _schedules;
    if (_tab == 'unpaid') {
      return _payments
          .where((payment) => const {'pending', 'failed', 'overdue'}.contains(payment.status))
          .toList();
    }
    return _payments;
  }

  Widget _transactionCard(PaymentTransaction payment) {
    final statusColor = _statusColor(payment.status);
    final eventDate = payment.paidAt ?? payment.dueAt ?? payment.createdAt;
    final typeLabel = payment.isInstallment
        ? 'Paiement fractionné'
        : 'Paiement classique';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.lightBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  payment.isInstallment ? Icons.event_repeat : Icons.receipt_long_outlined,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payment.contractLabel,
                      style: const TextStyle(
                        color: AppTheme.darkBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$typeLabel · ${payment.contractReference}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                    if (payment.isInstallment && payment.installmentNumber != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Échéance ${payment.installmentNumber}/${payment.installmentCount ?? '—'}',
                          style: const TextStyle(color: AppTheme.primary, fontSize: 11),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatMoney(payment.amount, currency: payment.currency),
                    style: const TextStyle(
                      color: AppTheme.darkBlue,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _statusBadge(payment.status, statusColor),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _border),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 16, color: _muted),
                  const SizedBox(width: 6),
                  Text(
                    payment.status == 'paid' ? 'Payé le ${_formatDate(eventDate)}' : 'Échéance ${_formatDate(eventDate)}',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                children: [
                  if (payment.canPay)
                    OutlinedButton.icon(
                      onPressed: () => _pay(payment),
                      icon: const Icon(Icons.lock_outline, size: 16),
                      label: const Text('Payer maintenant'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.primary),
                        minimumSize: const Size(0, 38),
                      ),
                    ),
                  IconButton(
                    tooltip: payment.receiptAvailable
                        ? 'Télécharger le reçu'
                        : 'Reçu non disponible',
                    onPressed: payment.receiptAvailable
                        ? () => _downloadReceipt(payment)
                        : null,
                    icon: const Icon(Icons.download_outlined),
                    color: AppTheme.primary,
                    disabledColor: const Color(0xFFB9C4D0),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _emptyState({required bool demoAvailable, required bool noFilterResults}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const Icon(Icons.receipt_long_outlined, size: 44, color: AppTheme.primary),
          const SizedBox(height: 12),
          const Text(
            'Aucun paiement à afficher',
            style: TextStyle(color: AppTheme.darkBlue, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
              noFilterResults
                  ? 'Aucun paiement ne correspond aux filtres sélectionnés.'
                  : demoAvailable
                  ? 'Le compte CRM n’est pas encore relié. Vous pouvez charger des exemples locaux.'
                  : 'Vos paiements apparaîtront ici lorsqu’ils seront transmis par le CRM.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          if (demoAvailable) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _working ? null : _loadDemoData,
              icon: _working
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.science_outlined),
              label: const Text('Charger la démonstration locale'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 46),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _errorState() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppTheme.primary, size: 42),
          const SizedBox(height: 12),
          const Text(
            'Impossible de charger les paiements',
            style: TextStyle(color: AppTheme.darkBlue, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(_error ?? 'Une erreur est survenue.', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _load(),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _bodyContent() {
    if (_loading && _summary == null) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }

    if (_summary == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        children: [_errorState()],
      );
    }

    final summary = _summary!;
    final entries = _visibleTransactions();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mes paiements',
                          style: TextStyle(
                            color: AppTheme.darkBlue,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Suivez vos règlements, échéances et justificatifs.',
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualiser',
                    onPressed: _loading ? null : _refresh,
                    icon: const Icon(Icons.refresh, color: AppTheme.primary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (summary.isDemo) ...[
                _demoNotice(),
                const SizedBox(height: 16),
              ],
              if (_error != null) ...[
                _errorState(),
                const SizedBox(height: 16),
              ],
              _summaryCards(summary),
              const SizedBox(height: 22),
              if (summary.nextDue != null) ...[
                _sectionTitle('Prochaine échéance'),
                const SizedBox(height: 10),
                _transactionCard(summary.nextDue!),
                const SizedBox(height: 10),
              ],
              _sectionTitle(
                _tab == 'schedules'
                    ? 'Échéanciers'
                    : _tab == 'unpaid'
                    ? 'Impayés et paiements à régulariser'
                    : 'Historique des transactions',
                subtitle: _tab == 'schedules'
                    ? 'Détail des paiements fractionnés par échéance.'
                    : null,
              ),
              const SizedBox(height: 10),
              _tabs(),
              const SizedBox(height: 12),
              _filters(),
              const SizedBox(height: 14),
              if (entries.isEmpty)
                _emptyState(
                  demoAvailable: summary.demoAvailable && summary.paymentCount == 0,
                  noFilterResults: summary.paymentCount > 0,
                )
              else
                for (final payment in entries) _transactionCard(payment),
              const SizedBox(height: 6),
              const Text(
                'Les reçus ne sont téléchargeables que lorsqu’ils sont fournis par le CRM.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.background,
      child: Stack(
        children: [
          RefreshIndicator(
            color: AppTheme.primary,
            onRefresh: _refresh,
            child: _bodyContent(),
          ),
          if (_loading && _summary != null)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 2, color: AppTheme.primary),
            ),
        ],
      ),
    );
  }
}
