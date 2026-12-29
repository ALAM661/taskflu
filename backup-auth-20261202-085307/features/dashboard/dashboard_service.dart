import 'dashboard_model.dart';

class DashboardService {
  Future<DashboardModel> fetchDashboard() async {
    await Future.delayed(const Duration(milliseconds: 500));

    // Donnees temporaires de demonstration.
    // Cette source sera remplacee par l'API CRM.

    return DashboardModel.fromJson({
      'first_name': 'Client',
      'last_name': 'Demo',
      'contracts_count': 2,
      'quotes_count': 1,
      'documents_count': 4,
      'contracts': [
        {
          'id': '1',
          'name': 'Assurance Auto',
          'reference': 'AUTO-2026-001',
          'type': 'auto',
          'status': 'Actif',
        },
        {
          'id': '2',
          'name': 'Assurance Habitation',
          'reference': 'HAB-2026-002',
          'type': 'habitation',
          'status': 'Actif',
        },
      ],
    });
  }
}
