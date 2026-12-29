import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import 'models/quote_model.dart';
import 'quote_confirmation_screen.dart';
import 'quote_form_screen.dart';
import 'quote_pdf_screen.dart';
import 'services/quote_service.dart';

class RequestQuoteScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback? onViewQuotes;
  final QuoteService? service;
  final String? initialProductKey;
  final String? initialProductLabel;
  final int? initialFormId;

  const RequestQuoteScreen({
    super.key,
    required this.onBack,
    this.onViewQuotes,
    this.service,
    this.initialProductKey,
    this.initialProductLabel,
    this.initialFormId,
  });

  @override
  State<RequestQuoteScreen> createState() => _RequestQuoteScreenState();
}

class _RequestQuoteScreenState extends State<RequestQuoteScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFEAF2FC);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  late final QuoteService _service;
  QuoteCatalog? _catalog;
  String? _error;
  bool _loading = true;
  bool _loadInFlight = false;

  String? _activeProductKey;
  int? _activeFormId;
  String? _activeProductLabel;
  QuoteModel? _submitted;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? QuoteService();
    final initialKey = widget.initialProductKey?.trim() ?? '';
    if (initialKey.isNotEmpty) {
      _activeProductKey = initialKey;
      _activeFormId = widget.initialFormId;
      final initialLabel = widget.initialProductLabel?.trim() ?? '';
      _activeProductLabel = initialLabel.isNotEmpty
          ? initialLabel
          : _productLabelFor(initialKey);
      _loading = false;
      return;
    }
    _loadCatalog();
  }

  String _productLabelFor(String productKey) {
    return switch (productKey) {
      'auto' => 'Assurance Auto',
      'habitation' => 'Assurance Habitation',
      'sante' => 'Assurance Santé',
      'moto' => 'Assurance Moto',
      'vtc' => 'Assurance VTC',
      'professionnelle' => 'Assurance Professionnelle',
      'flotte' => 'Assurance Flotte Automobile',
      'prevoyance' => 'Prévoyance',
      'autres' => 'Autres assurances',
      _ => 'Assurance',
    };
  }

  void _backToProducts() {
    setState(() {
      _activeProductKey = null;
      _activeFormId = null;
      _activeProductLabel = null;
    });
    if (_catalog == null && !_loading && !_loadInFlight) {
      _loadCatalog();
    }
  }

  Future<void> _loadCatalog() async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final catalog = await _service.fetchCatalog();
      if (!mounted) return;
      setState(() => _catalog = catalog);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    } finally {
      _loadInFlight = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorMessage(Object error) {
    if (error is FormatException) return error.message;
    return ApiClient.instance.errorMessage(error);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openPdf(QuoteModel quote) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuotePdfScreen(quote: quote, service: _service),
      ),
    );
  }

  void _openForm(String productKey, int? formId, String productLabel) {
    setState(() {
      _activeProductKey = productKey;
      _activeFormId = formId;
      _activeProductLabel = productLabel;
    });
  }

  void _selectProduct(QuoteProduct product) {
    if (!product.available) {
      _showMessage(
        'Ce produit d’assurance n’est pas encore disponible dans votre espace.',
      );
      return;
    }
    if (product.key == 'autres') {
      _showExtraOptions(product);
      return;
    }
    _openForm(product.key, null, product.label);
  }

  Future<void> _showExtraOptions(QuoteProduct product) async {
    if (product.options.isEmpty) {
      _showMessage('Aucune autre assurance n’est disponible pour le moment.');
      return;
    }
    final selected = await showModalBottomSheet<QuoteProductOption>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        final maxHeight = MediaQuery.sizeOf(context).height * 0.72;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Choisissez votre assurance',
                    style: TextStyle(
                      color: dark,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sélectionnez le type de contrat à assurer.',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: product.options.length,
                      separatorBuilder: (_, _) =>
                          const Divider(color: border, height: 1),
                      itemBuilder: (context, index) {
                        final option = product.options[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: pastel,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.shield_outlined,
                              color: primary,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            option.label,
                            style: const TextStyle(
                              color: dark,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: primary,
                          ),
                          onTap: () => Navigator.of(context).pop(option),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (selected != null && mounted) {
      _openForm('autres', selected.formId, selected.label);
    }
  }

  IconData _iconFor(String key) {
    return switch (key) {
      'auto' => Icons.directions_car_outlined,
      'habitation' => Icons.home_outlined,
      'sante' => Icons.favorite_border,
      'moto' => Icons.two_wheeler,
      'vtc' => Icons.local_taxi_outlined,
      'professionnelle' => Icons.business_center_outlined,
      'prevoyance' => Icons.shield_outlined,
      'autres' => Icons.more_horiz,
      _ => Icons.verified_user_outlined,
    };
  }

  Widget productCard(BuildContext context, QuoteProduct product) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _selectProduct(product),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: pastel,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconFor(product.key),
                      color: primary,
                      size: 25,
                    ),
                  ),
                  const Spacer(),
                  if (product.available)
                    const Icon(Icons.arrow_outward, color: muted, size: 17)
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border),
                      ),
                      child: const Text(
                        'Bientôt',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: product.available ? dark : muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    product.subtitle.isNotEmpty
                        ? product.subtitle
                        : 'Découvrez nos offres',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

  Widget banner() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [dark, primary, Color(0xFF367FD5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.note_add_outlined, color: Colors.white, size: 38),
          SizedBox(height: 18),
          Text(
            'Votre assurance,\nsur mesure.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Trouvez une assurance adaptée à vos besoins.',
            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08082B65),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _productsContent() {
    if (_loading) {
      return _panel(
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              CircularProgressIndicator(color: primary),
              SizedBox(height: 14),
              Text(
                'Chargement des produits d’assurance…',
                style: TextStyle(color: muted, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }
    if (_error != null) {
      return _panel(
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, color: primary, size: 42),
            const SizedBox(height: 12),
            const Text(
              'Impossible de charger les produits d’assurance',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadCatalog,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    final products = _catalog?.products ?? const <QuoteProduct>[];
    if (products.isEmpty) {
      return _panel(
        child: const Column(
          children: [
            Icon(Icons.inbox_outlined, color: primary, size: 42),
            SizedBox(height: 12),
            Text(
              'Aucun produit d’assurance n’est disponible pour le moment.',
              textAlign: TextAlign.center,
              style: TextStyle(color: dark, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: constraints.maxWidth >= 750 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 150,
          children: [
            for (final product in products) productCard(context, product),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted != null) {
      return QuoteConfirmationScreen(
        quote: _submitted!,
        onViewPdf: () => _openPdf(_submitted!),
        onViewQuotes: widget.onViewQuotes ?? widget.onBack,
        onNewRequest: () {
          setState(() {
            _submitted = null;
            _activeProductKey = null;
            _activeFormId = null;
            _activeProductLabel = null;
          });
          if (_catalog == null && !_loading && !_loadInFlight) {
            _loadCatalog();
          }
        },
        onHome: widget.onBack,
      );
    }

    if (_activeProductKey != null) {
      return QuoteFormScreen(
        key: ValueKey('${_activeProductKey}_$_activeFormId'),
        productKey: _activeProductKey!,
        productLabel: _activeProductLabel ?? 'Assurance',
        formId: _activeFormId,
        service: _service,
        onBack: _backToProducts,
        onSubmitted: (quote) {
          setState(() => _submitted = quote);
        },
      );
    }

    return ColoredBox(
      color: background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Retour à l’accueil'),
                    style: TextButton.styleFrom(foregroundColor: primary),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Demander un devis',
                  style: TextStyle(
                    color: dark,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Choisissez votre produit d’assurance.',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
                const SizedBox(height: 22),
                banner(),
                const SizedBox(height: 26),
                Row(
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
                        'Nos produits d’assurance',
                        style: TextStyle(
                          color: dark,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _productsContent(),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.support_agent_outlined,
                        color: primary,
                        size: 35,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Besoin d’aide ?',
                              style: TextStyle(
                                color: dark,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Notre équipe vous accompagne '
                              'dans le choix de votre assurance.',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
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
