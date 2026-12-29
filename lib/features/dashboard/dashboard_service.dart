import '../auth/services/auth_service.dart';
import 'dashboard_model.dart';

class DashboardService {
  Future<DashboardModel> fetchDashboard() async {
    final account = AuthService.instance.currentAccount;

    return DashboardModel(
      firstName: account?.firstName ?? 'Client',
      lastName: account?.lastName ?? '',
      contractsCount: 0,
      quotesCount: 0,
      documentsCount: 0,
      contracts: const [],
    );
  }
}
