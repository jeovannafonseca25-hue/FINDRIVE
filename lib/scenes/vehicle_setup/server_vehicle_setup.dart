import '../../core/di/app_dependencies.dart';
import '../../core/models/vehicle_model.dart';
import '../../core/network/api_client.dart';

import 'package:findrive_design_system/findrive_design_system.dart';

abstract interface class ServerVehicleSetup {
  Future<VehicleModel> fetchVehicle();
  Future<void> saveVehicle(VehicleModel vehicle);
}

class DefaultServerVehicleSetup implements ServerVehicleSetup {
  const DefaultServerVehicleSetup();

  @override
  Future<VehicleModel> fetchVehicle() async {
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
      depreciationPerKm: 0.14,
    );
  }

  @override
  Future<void> saveVehicle(VehicleModel vehicle) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}

/// Vehicle profile stored in the json-server `vehicles` collection.
class RemoteServerVehicleSetup implements ServerVehicleSetup {
  RemoteServerVehicleSetup(this._deps);

  final AppDependencies _deps;
  String? _recordId;

  @override
  Future<VehicleModel> fetchVehicle() async {
    final vehicle = VehicleModel.fromJson(
      ApiClient.first(
        await _deps.apiClient.get(
          '/vehicles',
          query: {'userId': '${_deps.userId}'},
        ),
        'Veículo',
      ),
    );
    _recordId = vehicle.id;
    return vehicle;
  }

  @override
  Future<void> saveVehicle(VehicleModel vehicle) async {
    if (_recordId == null) await fetchVehicle();
    await _deps.apiClient.patch('/vehicles/$_recordId', vehicle.toJson());
  }
}
