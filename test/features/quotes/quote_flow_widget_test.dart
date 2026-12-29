import 'dart:async';
import 'dart:typed_data';

import 'package:carrez_connect/features/quotes/models/quote_model.dart';
import 'package:carrez_connect/features/quotes/quote_pdf_screen.dart';
import 'package:carrez_connect/features/quotes/quotes_screen.dart';
import 'package:carrez_connect/features/quotes/request_quote_screen.dart';
import 'package:carrez_connect/features/quotes/services/quote_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeQuoteService extends QuoteService {
  FakeQuoteService({
    required this.catalog,
    required this.forms,
    required this.overview,
    this.pdfCompleter,
  });

  final QuoteCatalog catalog;
  final Map<String, QuoteFormDefinition> forms;
  final QuoteOverview overview;
  final Completer<Uint8List>? pdfCompleter;

  String? lastProduct;
  int? lastFormId;
  Map<String, String>? lastFields;
  int catalogCalls = 0;
  int pdfFetchCalls = 0;
  int? lastPdfQuoteId;
  final List<int> downloadedPdfIds = [];

  @override
  Future<Uint8List> fetchQuotePdf(int quoteId) async {
    pdfFetchCalls++;
    lastPdfQuoteId = quoteId;
    final completer = pdfCompleter;
    if (completer != null) return completer.future;
    return Uint8List.fromList('%PDF-1.4'.codeUnits);
  }

  @override
  Future<void> downloadQuotePdf(QuoteModel quote) async {
    downloadedPdfIds.add(quote.id);
  }

  @override
  Future<QuoteCatalog> fetchCatalog() async {
    catalogCalls++;
    return catalog;
  }

  @override
  Future<QuoteFormDefinition> fetchForm({
    required String product,
    int? formId,
  }) async {
    lastProduct = product;
    lastFormId = formId;
    final key = formId == null ? product : '$product:$formId';
    return forms[key] ?? forms[product] ?? _autoForm();
  }

  @override
  Future<QuoteOverview> fetchOverview() async => overview;

  @override
  Future<QuoteModel> submitQuote({
    required String product,
    int? formId,
    required Map<String, String> fields,
    Map<int, PlatformFile> files = const {},
  }) async {
    lastProduct = product;
    lastFormId = formId;
    lastFields = Map<String, String>.from(fields);
    return QuoteModel(
      id: 77,
      reference: 'DEV-20261228-ABC123',
      product: 'Assurance Auto',
      productKey: product,
      status: 'Nouveau',
      statusCategory: 'new',
      createdAt: DateTime.utc(2026, 12, 28, 9, 30),
      currency: 'MAD',
    );
  }
}

QuoteCatalog _catalog() {
  return QuoteCatalog.fromJson({
    'data': {
      'products': [
        {
          'key': 'auto',
          'label': 'Assurance Auto',
          'subtitle': 'Protégez votre véhicule',
          'available': true,
          'form_id': 58,
          'form_name': 'AUTO',
          'options': [],
        },
        {
          'key': 'prevoyance',
          'label': 'Prévoyance',
          'subtitle': 'Protégez vos proches',
          'available': false,
          'form_id': null,
          'form_name': null,
          'options': [],
        },
        {
          'key': 'autres',
          'label': 'Autres assurances',
          'subtitle': 'Découvrez nos offres',
          'available': true,
          'form_id': null,
          'form_name': null,
          'options': [
            {'form_id': 188, 'name': 'Voyage', 'label': 'Voyage'},
          ],
        },
      ],
      'client': {
        'full_name': 'Youssef Alami',
        'first_name': 'Youssef',
        'last_name': 'Alami',
        'email': 'youssef@example.test',
        'phone': '0600000000',
      },
    },
    'meta': {'crm_connected': true, 'environment': 'maroc'},
  });
}

QuoteFormDefinition _autoForm() {
  return QuoteFormDefinition.fromJson({
    'product': {'key': 'auto', 'label': 'Assurance Auto'},
    'form': {'id': 58, 'name': 'AUTO', 'label': 'Auto', 'mode': 'ddc'},
    'sections': [
      {
        'key': 'section:1',
        'id': 1,
        'name': 'Identité',
        'optional': false,
        'fields': [
          {
            'key': 'ddc:10',
            'id': 10,
            'source': 'ddc',
            'name': 'nom',
            'label': 'Nom',
            'type': 'text',
            'required': true,
            'options': [],
            'value': 'Alami',
          },
          {
            'key': 'ddc:11',
            'id': 11,
            'source': 'ddc',
            'name': 'prenom',
            'label': 'Prénom',
            'type': 'text',
            'required': true,
            'options': [],
            'value': '',
          },
        ],
      },
      {
        'key': 'section:2',
        'id': 2,
        'name': 'Conjoint',
        'optional': true,
        'fields': [
          {
            'key': 'ddc:12',
            'id': 12,
            'source': 'ddc',
            'name': 'nom_conjoint',
            'label': 'Nom du conjoint',
            'type': 'text',
            'required': false,
            'options': [],
            'value': '',
          },
        ],
      },
    ],
    'documents': [],
    'identity': {
      'full_name': 'Youssef Alami',
      'first_name': 'Youssef',
      'last_name': 'Alami',
    },
    'environment': 'maroc',
  });
}

QuoteFormDefinition _voyageForm() {
  return QuoteFormDefinition.fromJson({
    'product': {'key': 'autres', 'label': 'Autres assurances'},
    'form': {'id': 188, 'name': 'Voyage', 'label': 'Voyage', 'mode': 'fields'},
    'sections': [],
    'documents': [],
    'identity': const <String, dynamic>{},
    'environment': 'maroc',
  });
}

QuoteOverview _overview() {
  return QuoteOverview.fromJson({
    'data': [
      {
        'id': 15,
        'reference': 'DEV-20261228-ABC123',
        'product': 'Assurance Auto',
        'product_key': 'auto',
        'form_name': 'AUTO',
        'status': 'Devis envoyé',
        'status_category': 'available',
        'created_at': '2026-12-28T09:30:00+01:00',
        'currency': 'MAD',
      },
      {
        'id': 14,
        'reference': 'DEV-20261227-XYZ789',
        'product': 'Assurance Habitation',
        'product_key': 'habitation',
        'form_name': 'MRH',
        'status': 'Perdu (tarif)',
        'status_category': 'closed',
        'created_at': '2026-12-27T11:00:00+01:00',
        'currency': 'MAD',
      },
    ],
    'meta': {
      'crm_connected': true,
      'total': 2,
      'new': 0,
      'in_progress': 0,
      'waiting': 0,
      'available': 1,
      'accepted': 0,
      'closed': 1,
    },
  });
}

Future<void> _setLargeSurface(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('catalog selection opens the form wizard and submits a quote', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'auto': _autoForm(), 'autres:188': _voyageForm()},
      overview: _overview(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RequestQuoteScreen(
            service: service,
            onBack: () {},
            onViewQuotes: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Assurance Auto'), findsOneWidget);
    expect(find.text('Prévoyance'), findsOneWidget);
    expect(find.text('Bientôt'), findsOneWidget);

    await tester.tap(find.text('Assurance Auto'));
    await tester.pumpAndSettle();

    expect(service.lastProduct, 'auto');
    expect(find.text('Étape 1 sur 3'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('Le champ « Prénom » est obligatoire.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('quote_field_ddc:11')),
      'Youssef',
    );
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Étape 2 sur 3'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Étape 3 sur 3'), findsOneWidget);
    expect(find.text('Alami'), findsOneWidget);
    expect(find.text('Youssef'), findsOneWidget);

    await tester.tap(find.text('Envoyer ma demande'));
    await tester.pumpAndSettle();

    expect(service.lastFields?['ddc:10'], 'Alami');
    expect(service.lastFields?['ddc:11'], 'Youssef');
    expect(find.text('Demande de devis envoyée'), findsOneWidget);
    expect(find.text('DEV-20261228-ABC123'), findsOneWidget);
  });

  testWidgets('autres assurances lists dynamic forms and requests the choice', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'autres:188': _voyageForm()},
      overview: _overview(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RequestQuoteScreen(
            service: service,
            onBack: () {},
            onViewQuotes: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Autres assurances'));
    await tester.pumpAndSettle();
    expect(find.text('Choisissez votre assurance'), findsOneWidget);

    await tester.tap(find.text('Voyage'));
    await tester.pumpAndSettle();

    expect(service.lastProduct, 'autres');
    expect(service.lastFormId, 188);
    expect(find.text('Étape 1 sur 1'), findsOneWidget);
  });

  testWidgets('quotes screen shows CRM stats and filters the list by search', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'auto': _autoForm()},
      overview: _overview(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuotesScreen(
            service: service,
            onRequestQuote: () {},
            onAssistance: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('02'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.textContaining('DEV-20261228-ABC123'), findsOneWidget);
    expect(find.textContaining('DEV-20261227-XYZ789'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Habitation');
    await tester.pumpAndSettle();

    expect(find.text('Assurance Habitation'), findsOneWidget);
    expect(find.textContaining('DEV-20261228-ABC123'), findsNothing);
    expect(find.textContaining('DEV-20261227-XYZ789'), findsOneWidget);
  });

  testWidgets('each insurance card routes the selected product key', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'auto': _autoForm()},
      overview: _overview(),
    );
    String? selectedProduct;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuotesScreen(
            service: service,
            onRequestQuote: () {},
            onRequestProductQuote: (productKey) {
              selectedProduct = productKey;
            },
            onAssistance: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const cards = <String, String>{
      'Automobile': 'auto',
      'Habitation': 'habitation',
      'Santé': 'sante',
      'Moto': 'moto',
      'Professionnelle': 'professionnelle',
      'Flotte automobile': 'flotte',
    };
    for (final entry in cards.entries) {
      final card = find.text(entry.key);
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      expect(selectedProduct, entry.value);
    }
  });

  testWidgets('PDF screen previews the document and downloads it', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'auto': _autoForm()},
      overview: _overview(),
    );
    final quote = _overview().quotes.first;

    expect(service.pdfFileName(quote), 'Carrez-Devis-DEV-20261228-ABC123');

    await tester.pumpWidget(
      MaterialApp(
        home: QuotePdfScreen(
          quote: quote,
          service: service,
          previewBuilder: (context, bytes) =>
              Center(child: Text('Aperçu PDF ${bytes.length}')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(service.pdfFetchCalls, 1);
    expect(service.lastPdfQuoteId, 15);
    expect(find.text('Aperçu PDF 8'), findsOneWidget);
    expect(find.text('Télécharger'), findsOneWidget);
    expect(find.text('Imprimer'), findsOneWidget);

    await tester.tap(find.text('Télécharger'));
    await tester.pumpAndSettle();

    expect(service.downloadedPdfIds, [15]);
    expect(find.text('Le document PDF a été enregistré.'), findsOneWidget);
  });

  testWidgets('quotes history opens the PDF screen for the selected quote', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'auto': _autoForm()},
      overview: _overview(),
      pdfCompleter: Completer<Uint8List>(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuotesScreen(
            service: service,
            onRequestQuote: () {},
            onAssistance: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pdfButton = find.text('PDF').first;
    await tester.ensureVisible(pdfButton);
    await tester.tap(pdfButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(QuotePdfScreen), findsOneWidget);
    expect(service.pdfFetchCalls, 1);
    expect(service.lastPdfQuoteId, 15);
    expect(find.text('Préparation de votre document…'), findsOneWidget);
  });

  testWidgets('confirmation screen opens the submitted quote PDF', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    final service = FakeQuoteService(
      catalog: _catalog(),
      forms: {'auto': _autoForm()},
      overview: _overview(),
      pdfCompleter: Completer<Uint8List>(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RequestQuoteScreen(
            service: service,
            initialProductKey: 'auto',
            onBack: () {},
            onViewQuotes: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quote_field_ddc:11')),
      'Youssef',
    );
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Envoyer ma demande'));
    await tester.pumpAndSettle();

    expect(find.text('Voir le PDF de ma demande'), findsOneWidget);
    await tester.tap(find.text('Voir le PDF de ma demande'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(QuotePdfScreen), findsOneWidget);
    expect(service.pdfFetchCalls, 1);
    expect(service.lastPdfQuoteId, 77);
  });

  testWidgets('direct product entry opens its form without loading catalog', (
    tester,
  ) async {
    await _setLargeSurface(tester);
    const products = <String, String>{
      'auto': 'Assurance Auto',
      'habitation': 'Assurance Habitation',
      'sante': 'Assurance Santé',
      'moto': 'Assurance Moto',
      'professionnelle': 'Assurance Professionnelle',
      'flotte': 'Assurance Flotte Automobile',
    };

    for (final entry in products.entries) {
      final service = FakeQuoteService(
        catalog: _catalog(),
        forms: {entry.key: _autoForm()},
        overview: _overview(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RequestQuoteScreen(
              key: ValueKey('request_${entry.key}'),
              service: service,
              initialProductKey: entry.key,
              onBack: () {},
              onViewQuotes: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(service.catalogCalls, 0);
      expect(service.lastProduct, entry.key);
      expect(find.text('Étape 1 sur 3'), findsOneWidget);
      expect(find.text(entry.value), findsOneWidget);
    }
  });
}
