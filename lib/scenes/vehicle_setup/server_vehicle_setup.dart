import 'package:findrive_design_system/findrive_design_system.dart';

import '../../core/di/app_dependencies.dart';
import '../../core/models/vehicle_model.dart';
import '../../core/models/vehicle_profile.dart';
import '../../core/network/api_client.dart';

abstract interface class ServerVehicleSetup {
  Future<VehicleModel> fetchVehicle();
  Future<void> saveVehicle(VehicleModel vehicle);

  /// Pushes the vehicle's operating numbers (ticket, rides per hour, energy
  /// cost, CPK, reserve) into the goal and the maintenance vault.
  Future<void> applyOperatingProfile(VehicleProfile profile);
}

class DefaultServerVehicleSetup implements ServerVehicleSetup {
  const DefaultServerVehicleSetup();

  @override
  Future<VehicleModel> fetchVehicle() async {
    return const VehicleModel(
      id: 'veh_0921',
      model: 'Chevrolet Onix 1.0',
      plate: 'BRA2E19',
      year: 2024,
      regime: VehicleRegime.rented,
      currentOdometerKm: 48430,
      periodicCost: 680.00,
      rentalCompany: 'Localiza Meoo',
      breakEvenRides: 28,
      breakEvenDay: 'Quarta-feira',
      depreciationPerKm: 0.14,
    );
  }

  @override
  Future<void> saveVehicle(VehicleModel vehicle) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> applyOperatingProfile(VehicleProfile profile) async {}
}

/// Vehicle profile stored in the json-server `vehicles` collection.
class RemoteServerVehicleSetup implements ServerVehicleSetup {
  RemoteServerVehicleSetup(this._deps);

  final AppDependencies _deps;
  String? _recordId;

  ApiClient get _api => _deps.apiClient;
  Map<String, String> get _mine => {'userId': '${_deps.userId}'};

  @override
  Future<VehicleModel> fetchVehicle() async {
    final vehicle = VehicleModel.fromJson(
      ApiClient.first(await _api.get('/vehicles', query: _mine), 'Veículo'),
    );
    _recordId = vehicle.id;
    return vehicle;
  }

  @override
  Future<void> saveVehicle(VehicleModel vehicle) async {
    if (_recordId == null) await fetchVehicle();
    await _api.patch('/vehicles/$_recordId', vehicle.toJson());
  }

  @override
  Future<void> applyOperatingProfile(VehicleProfile profile) async {
    final goal = ApiClient.first(
      await _api.get('/goals', query: _mine),
      'Meta',
    );
    await _api.patch('/goals/${goal['id']}', {
      'ridesAverageTicket': profile.averageTicket,
      'ridesPerHour': profile.ridesPerHour,
      'fuelExpenseRate': profile.energyExpenseRate,
      'maintenanceRetentionRate': profile.maintenanceRetentionRate,
    });
    final vault = await _api.get('/maintenance', query: _mine);
    if (vault is List && vault.isNotEmpty) {
      await _api.patch('/maintenance/${(vault.first as Map)['id']}', {
        'cpkAmount': profile.cpk,
        'retentionPercent': profile.maintenanceRetentionRate * 100,
      });
    }
  }
}
