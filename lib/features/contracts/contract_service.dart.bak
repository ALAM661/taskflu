import 'contract_model.dart';

class ContractService {
  Future<List<InsuranceContract>> fetchContracts() async {
    await Future.delayed(const Duration(milliseconds: 500));

    // Donnees fictives pour les tests de l'interface.
    // Cette source sera remplacee par l'API du CRM.

    final response = [
      {
        'id': '1',
        'reference': 'AUTO-2026-001',
        'name': 'Assurance automobile',
        'type': 'auto',
        'status': 'Actif',
        'company': 'Assureur A',
        'formula': 'Tous risques',
        'start_date': '15/01/2026',
        'end_date': '15/01/2027',
        'premium': 49.90,
        'currency': 'EUR',
        'payment_frequency': 'Mensuelle',
        'guarantees': [
          'Responsabilité civile',
          'Dommages tous accidents',
          'Vol et incendie',
          'Assistance automobile',
          'Bris de glace',
        ],
        'documents': [
          {'id': '1', 'name': "Attestation d'assurance", 'type': 'PDF'},
          {'id': '2', 'name': 'Conditions particulières', 'type': 'PDF'},
          {'id': '3', 'name': 'Conditions générales', 'type': 'PDF'},
          {'id': '4', 'name': 'Échéancier de paiement', 'type': 'PDF'},
        ],
      },
      {
        'id': '2',
        'reference': 'HAB-2026-002',
        'name': 'Assurance habitation',
        'type': 'habitation',
        'status': 'Actif',
        'company': 'Assureur B',
        'formula': 'Multirisque habitation',
        'start_date': '01/03/2026',
        'end_date': '01/03/2027',
        'premium': 24.90,
        'currency': 'EUR',
        'payment_frequency': 'Mensuelle',
        'guarantees': [
          'Responsabilité civile',
          'Dégâts des eaux',
          'Incendie',
          'Vol',
        ],
        'documents': [
          {'id': '5', 'name': "Attestation d'assurance", 'type': 'PDF'},
          {'id': '6', 'name': 'Conditions particulières', 'type': 'PDF'},
        ],
      },
    ];

    return response.map((item) => InsuranceContract.fromJson(item)).toList();
  }
}
