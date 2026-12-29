import 'package:carrez_connect/features/claims/claim_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('claims overview parses CRM data, options and stats', () {
    final result = ClaimsResult.fromJson({
      'data': [
        {
          'id': 12,
          'reference': 'SIN-20261228-ABCDE',
          'subject': 'Déclaration de sinistre — Auto — 2026-12-20',
          'claim_type': 'Sinistres',
          'contract_id': 72,
          'contract_label': 'Auto · AXA · Dossier #72',
          'status': 'En attente',
          'status_category': 'waiting',
          'incident_date': '2026-12-20',
          'location': 'Lyon',
          'description': 'Collision dans un parking.',
          'declared_at': '2026-12-28T09:30:00+01:00',
          'attachments': [
            {
              'name': 'constat',
              'field_id': 5,
              'view_url': 'https://example.test/api/documents/...',
            },
          ],
          'attachments_count': 1,
        },
      ],
      'contracts': [
        {
          'id': 72,
          'label': 'Auto · AXA · Dossier #72',
          'form_name': 'Auto',
          'partner': 'AXA',
          'reference': 'CRM-72',
        },
      ],
      'claim_types': [
        {'id': 10, 'name': 'Sinistres'},
        {'id': 11, 'name': 'Accompagnement en cas de sinistre'},
      ],
      'meta': {
        'crm_connected': true,
        'total': 1,
        'in_progress': 0,
        'waiting': 1,
        'closed': 0,
      },
    });

    expect(result.crmConnected, isTrue);
    expect(result.claims, hasLength(1));
    expect(result.claims.first.reference, 'SIN-20261228-ABCDE');
    expect(result.claims.first.statusCategory, 'waiting');
    expect(result.claims.first.incidentDate?.day, 20);
    expect(result.claims.first.attachmentsCount, 1);
    expect(result.contracts.single.partner, 'AXA');
    expect(result.claimTypes, hasLength(2));
    expect(result.stats.total, 1);
    expect(result.stats.waiting, 1);
    expect(result.stats.inProgress, 0);
    expect(result.stats.closed, 0);
  });

  test('empty and incomplete payloads fall back safely', () {
    final result = ClaimsResult.fromJson({});

    expect(result.crmConnected, isTrue);
    expect(result.claims, isEmpty);
    expect(result.contracts, isEmpty);
    expect(result.claimTypes, isEmpty);
    expect(result.stats.total, 0);
    expect(result.stats.closed, 0);

    final claim = ClaimItem.fromJson({
      'id': '7',
      'location': '  ',
      'attachments': 'invalid',
    });

    expect(claim.id, 7);
    expect(claim.reference, 'SIN-');
    expect(claim.statusCategory, 'progress');
    expect(claim.location, isNull);
    expect(claim.attachments, isEmpty);
  });

  test('unlinked overview reports the CRM connection as unavailable', () {
    final result = ClaimsResult.fromJson({
      'data': [],
      'meta': {'crm_connected': false, 'total': 0},
    });

    expect(result.crmConnected, isFalse);
    expect(result.stats.total, 0);
  });
}
