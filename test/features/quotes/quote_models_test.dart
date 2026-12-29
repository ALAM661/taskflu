import 'package:carrez_connect/features/quotes/models/quote_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('quote catalog parses products, extra options and client identity', () {
    final catalog = QuoteCatalog.fromJson({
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

    expect(catalog.crmConnected, isTrue);
    expect(catalog.environment, 'maroc');
    expect(catalog.products, hasLength(3));
    expect(catalog.products.first.available, isTrue);
    expect(catalog.products[1].available, isFalse);
    expect(catalog.products.last.options.single.formId, 188);
    expect(catalog.client.fullName, 'Youssef Alami');
    expect(catalog.client.phone, '0600000000');
  });

  test('quote form parses sections, fields, documents and prefill', () {
    final form = QuoteFormDefinition.fromJson({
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
              'name': 'civilite',
              'label': 'Civilité',
              'type': 'select',
              'required': false,
              'options': ['Monsieur', 'Madame'],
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
      'documents': [
        {
          'key': 'field:5',
          'id': 5,
          'source': 'field',
          'name': 'permis',
          'label': 'Permis de conduire',
          'type': 'file',
          'required': true,
          'options': [],
          'value': '',
        },
      ],
      'identity': {
        'full_name': 'Youssef Alami',
        'first_name': 'Youssef',
        'last_name': 'Alami',
        'email': 'youssef@example.test',
        'phone': '0600000000',
      },
      'environment': 'maroc',
    });

    expect(form.productKey, 'auto');
    expect(form.formId, 58);
    expect(form.mode, 'ddc');
    expect(form.sections, hasLength(2));
    expect(form.sections.first.fields, hasLength(2));
    expect(form.sections.first.fields.first.required, isTrue);
    expect(form.sections.first.fields.first.initialValue, 'Alami');
    expect(form.sections.first.fields.last.options, ['Monsieur', 'Madame']);
    expect(form.sections.last.optional, isTrue);
    expect(form.documents.single.label, 'Permis de conduire');
    expect(form.documents.single.required, isTrue);
    expect(form.identity.firstName, 'Youssef');
  });

  test('quotes overview parses stats, statuses and categories', () {
    final overview = QuoteOverview.fromJson({
      'data': [
        {
          'id': 15,
          'reference': 'DEV-20261228-ABC123',
          'product': 'Assurance Auto',
          'product_key': 'auto',
          'form_name': 'AUTO',
          'status': 'Devis envoyé',
          'status_label': 'Devis envoyé',
          'status_category': 'available',
          'created_at': '2026-12-28T09:30:00+01:00',
          'currency': 'MAD',
        },
        {
          'id': 14,
          'reference': 'DEV-20261227-XYZ789',
          'product': 'Assurance Habitation',
          'status': 'Perdu (tarif)',
          'status_category': 'closed',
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

    expect(overview.crmConnected, isTrue);
    expect(overview.quotes, hasLength(2));
    expect(overview.quotes.first.statusLabel, 'Devis envoyé');
    expect(overview.quotes.first.resolvedStatusCategory, 'available');
    expect(overview.quotes.first.currency, 'MAD');
    expect(overview.quotes.last.resolvedStatusCategory, 'closed');
    expect(overview.stats.total, 2);
    expect(overview.stats.available, 1);
    expect(overview.stats.closed, 1);
  });

  test('incomplete payloads and legacy quote payloads fall back safely', () {
    final overview = QuoteOverview.fromJson({});
    expect(overview.quotes, isEmpty);
    expect(overview.stats.total, 0);
    expect(overview.crmConnected, isTrue);

    final quote = QuoteModel.fromJson({
      'id': '9',
      'status': 'available',
      'amount': '1 200,50',
    });
    expect(quote.id, 9);
    expect(quote.reference, '9');
    expect(quote.product, 'Assurance');
    expect(quote.statusLabel, 'Disponible');
    expect(quote.resolvedStatusCategory, 'available');
  });
}
