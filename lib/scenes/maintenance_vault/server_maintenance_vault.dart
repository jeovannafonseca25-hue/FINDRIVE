import '../../core/di/app_dependencies.dart';
import '../../core/models/maintenance_model.dart';
import '../../core/network/api_client.dart';

import 'package:findrive_design_system/findrive_design_system.dart';

abstract interface class ServerMaintenanceVault {
  Future<MaintenanceModel> fetchVault();
  Future<void> updateRetention(double percent);

  /// Saves the new vault balance after a deposit.
  Future<void> updateBalance(double balance);
}

class DefaultServerMaintenanceVault implements ServerMaintenanceVault {
  const DefaultServerMaintenanceVault();

  @override
  Future<MaintenanceModel> fetchVault() async {
    return const MaintenanceModel(
      vaultBalance: 1240.00,
      retentionPercent: 10.0,
      cpkAmount: 0.16,
      items: [
        MaintenanceItemStatus(
          name: 'Troca de Óleo e Filtro (Sintético)',
          remainingKm: 1570,
          estimatedCost: 190.00,
          isWarning: true,
        ),
        MaintenanceItemStatus(
          name: 'Pastilhas de Freio Dianteiras',
          remainingKm: 11570,
          estimatedCost: 220.00,
          isWarning: false,
        ),
        MaintenanceItemStatus(
          name: 'Jogo de Pneus (4 unidades)',
          remainingKm: 16570,
          estimatedCost: 1200.00,
          isWarning: false,
        ),
        MaintenanceItemStatus(
          name: 'Alinhamento e Balanceamento 3D',
          remainingKm: 4200,
          estimatedCost: 120.00,
          isWarning: false,
        ),
        MaintenanceItemStatus(
          name: 'Correia Dentada / Tensores',
          remainingKm: 28000,
          estimatedCost: 550.00,
          isWarning: false,
        ),
      ],
    );
  }

  @override
  Future<void> updateRetention(double percent) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<void> updateBalance(double balance) async {}
}

/// Maintenance vault stored in the json-server `maintenance` collection.
class RemoteServerMaintenanceVault implements ServerMaintenanceVault {
  RemoteServerMaintenanceVault(this._deps);

  final AppDependencies _deps;
  int? _recordId;

  @override
  Future<MaintenanceModel> fetchVault() async {
    final json = ApiClient.first(
      await _deps.apiClient.get(
        '/maintenance',
        query: {'userId': '${_deps.userId}'},
      ),
      'Carteira de manutenção',
    );
    _recordId = (json['id'] as num).toInt();
    return MaintenanceModel.fromJson(json);
  }

  @override
  Future<void> updateRetention(double percent) async {
    if (_recordId == null) await fetchVault();
    await _deps.apiClient.patch('/maintenance/$_recordId', {
      'retentionPercent': percent,
    });
  }

  @override
  Future<void> updateBalance(double balance) async {
    if (_recordId == null) await fetchVault();
    await _deps.apiClient.patch('/maintenance/$_recordId', {
      'vaultBalance': balance,
    });
  }
}
