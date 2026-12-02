import 'package:findrive_design_system/findrive_design_system.dart';

import '../../core/di/app_dependencies.dart';
import '../../core/models/goal_model.dart';
import '../../core/models/maintenance_model.dart';
import '../../core/models/shift_model.dart';
import '../../core/models/smart_alert_model.dart';
import '../../core/models/vehicle_model.dart';
import '../../core/network/api_client.dart';

abstract interface class ServerHome {
  Future<GoalModel> fetchTodayGoal();
  Future<ShiftModel> fetchActiveShift();
  Future<VehicleModel> fetchActiveVehicle();
  Future<MaintenanceModel> fetchMaintenanceVault();
  Future<List<SmartAlertModel>> fetchSmartAlerts();
  Future<ShiftModel> toggleShiftStatus(bool start);

  /// Persists the current shift totals (e.g. after a new ride).
  Future<ShiftModel> updateShift(ShiftModel shift);
}

class DefaultServerHome implements ServerHome {
  const DefaultServerHome();

  @override
  Future<GoalModel> fetchTodayGoal() async {
    return const GoalModel(
      targetMonthlyNetIncome: 4500.0,
      householdFixedCosts: 2100.0,
      vehicleFixedCosts: 2720.0,
      workingDaysPerMonth: 22,
      maintenanceRetentionRate: 0.10,
      fuelExpenseRate: 0.24,
      daysOffWeeklyCount: 2,
    );
  }

  @override
  Future<ShiftModel> fetchActiveShift() async {
    return ShiftModel(
      shiftId: 'shf_99410',
      isOnline: true,
      startedAt: DateTime.now().subtract(const Duration(hours: 5, minutes: 24)),
      onlineDurationSeconds: (5 * 3600) + (24 * 60),
      grossEarned: 315.00,
      fuelSpent: 75.00,
      kmDriven: 180,
      ridesCompleted: 11,
      cpkRate: 0.16,
    );
  }

  @override
  Future<VehicleModel> fetchActiveVehicle() async {
    return const VehicleModel(
      id: 'veh_0921',
      model: 'Chevrolet Onix 1.0 Flex',
      plate: 'BRA2E19',
      year: 2024,
      regime: VehicleRegime.rented,
      currentOdometerKm: 48430,
      periodicCost: 680.00,
      rentalCompany: 'Localiza Meoo',
      breakEvenRides: 28,
      breakEvenDay: 'Quarta-feira',
    );
  }

  @override
  Future<MaintenanceModel> fetchMaintenanceVault() async {
    return const MaintenanceModel(
      vaultBalance: 1240.00,
      retentionPercent: 10.0,
      cpkAmount: 0.16,
      items: [
        MaintenanceItemStatus(
          name: 'Troca de Óleo e Filtro',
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
          name: 'Pneus (4 unidades)',
          remainingKm: 16570,
          estimatedCost: 1200.00,
          isWarning: false,
        ),
      ],
    );
  }

  @override
  Future<List<SmartAlertModel>> fetchSmartAlerts() async {
    return const [
      SmartAlertModel(
        id: 'notif_9102',
        title: 'Conta de Energia Vence Amanhã!',
        message: 'Sua conta de luz de R\$ 180,00 vence amanhã. No seu ritmo atual, faltam apenas 2 corridas médias para cobrir.',
        billAmount: 180.00,
        ridesEquivalent: 2,
        priority: SmartNotificationPriority.high,
      ),
    ];
  }

  @override
  Future<ShiftModel> toggleShiftStatus(bool start) async {
    return ShiftModel(
      shiftId: 'shf_99410',
      isOnline: start,
      startedAt: DateTime.now(),
      onlineDurationSeconds: start ? 3600 : 0,
      grossEarned: start ? 55.0 : 0.0,
      fuelSpent: start ? 15.0 : 0.0,
      kmDriven: start ? 25 : 0,
      ridesCompleted: start ? 2 : 0,
    );
  }

  @override
  Future<ShiftModel> updateShift(ShiftModel shift) async => shift;
}

/// Dashboard data from the json-server mock, scoped to the logged-in driver.
class RemoteServerHome implements ServerHome {
  RemoteServerHome(this._deps);

  final AppDependencies _deps;

  ApiClient get _api => _deps.apiClient;
  Map<String, String> get _mine => {'userId': '${_deps.userId}'};

  @override
  Future<GoalModel> fetchTodayGoal() async => GoalModel.fromJson(
    ApiClient.first(await _api.get('/goals', query: _mine), 'Meta'),
  );

  @override
  Future<ShiftModel> fetchActiveShift() async {
    final list = await _api.get(
      '/shifts',
      query: {..._mine, '_sort': 'id', '_order': 'desc', '_limit': '1'},
    );
    return ShiftModel.fromJson(ApiClient.first(list, 'Turno'));
  }

  @override
  Future<VehicleModel> fetchActiveVehicle() async => VehicleModel.fromJson(
    ApiClient.first(await _api.get('/vehicles', query: _mine), 'Veículo'),
  );

  @override
  Future<MaintenanceModel> fetchMaintenanceVault() async =>
      MaintenanceModel.fromJson(
        ApiClient.first(
          await _api.get('/maintenance', query: _mine),
          'Carteira',
        ),
      );

  @override
  Future<List<SmartAlertModel>> fetchSmartAlerts() async {
    final list = await _api.get('/alerts', query: _mine) as List;
    return [
      for (final raw in list)
        SmartAlertModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    ];
  }

  /// Going online opens a new shift record; going offline closes the
  /// current one with the elapsed time.
  @override
  Future<ShiftModel> toggleShiftStatus(bool start) async {
    if (start) {
      final created = await _api.post('/shifts', {
        'userId': _deps.userId,
        ...ShiftModel(
          shiftId: '',
          isOnline: true,
          startedAt: DateTime.now(),
          onlineDurationSeconds: 0,
          grossEarned: 0,
          fuelSpent: 0,
          kmDriven: 0,
          ridesCompleted: 0,
        ).toJson(),
      });
      return ShiftModel.fromJson(Map<String, dynamic>.from(created as Map));
    }
    final current = await fetchActiveShift();
    final now = DateTime.now();
    final net = ShiftModel.netSeconds(
      current.startedAt,
      now,
      current.breakMinutes,
    );
    return updateShift(
      current.copyWith(
        isOnline: false,
        endedAt: now,
        onlineDurationSeconds: net > current.onlineDurationSeconds
            ? net
            : current.onlineDurationSeconds,
      ),
    );
  }

  @override
  Future<ShiftModel> updateShift(ShiftModel shift) async {
    final saved = await _api.patch('/shifts/${shift.shiftId}', shift.toJson());
    return ShiftModel.fromJson(Map<String, dynamic>.from(saved as Map));
  }
}
