import 'package:carrez_connect/features/documents/document_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CRM document rows parse API metadata', () {
    final document = DocumentItem.fromJson({
      'id': '72:5',
      'lead_id': 72,
      'field_id': 5,
      'name': 'Contrat',
      'type': 'Contrat',
      'reference': 'CRM-72-5',
      'added_at': '2026-12-20T10:00:00+00:00',
      'size': '120 Ko',
      'mime_type': 'application/pdf',
      'download_name': 'contrat.pdf',
      'download_available': true,
      'view_url': 'https://example.test/api/documents/...',
    });

    expect(document.id, '72:5');
    expect(document.leadId, 72);
    expect(document.fieldId, 5);
    expect(document.type, 'Contrat');
    expect(document.reference, 'CRM-72-5');
    expect(document.addedDate.toUtc().year, 2026);
    expect(document.size, '120 Ko');
    expect(document.downloadAvailable, isTrue);
    expect(document.viewUrl, isNotEmpty);
  });

  test('missing identifiers are recovered from the composite id', () {
    final document = DocumentItem.fromJson({
      'id': '91:12',
      'name': 'Attestation',
      'type': 'Attestation',
      'download_available': false,
    });

    expect(document.leadId, 91);
    expect(document.fieldId, 12);
    expect(document.downloadAvailable, isFalse);
    expect(document.viewUrl, isNull);
  });
}
