import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:findrive/core/events/data_events.dart';
import 'package:findrive/core/models/vehicle_model.dart';
import 'package:findrive/core/models/vehicle_profile.dart';
import 'package:findrive/scenes/vehicle_setup/server_vehicle_setup.dart';
import 'package:findrive/scenes/vehicle_setup/vehicle_setup_coordinator.dart';
import 'package:findrive/scenes/vehicle_setup/vehicle_setup_factory.dart';
import 'package:findrive/scenes/vehicle_setup/vehicle_setup_view.dart';
import 'package:findrive/scenes/vehicle_setup/vehicle_setup_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServerVehicleSetup implements ServerVehicleSetup {
  VehicleModel vehicle = const VehicleModel(
    id: 'veh_1',
    model: 'Renault Kwid',
    plate: 'ABC1D23',
    year: 2023,
    regime: VehicleRegime.rented,
    currentOdometerKm: 50000,
    periodicCost: 680.0,
  );
  int saves = 0;
  VehicleProfile? appliedProfile;

  @override
  Future<VehicleModel> fetchVehicle() async => vehicle;

  @override
  Future<void> saveVehicle(VehicleModel vehicle) async {
    saves++;
    this.vehicle = vehicle;
  }

  @override
  Future<void> applyOperatingProfile(VehicleProfile profile) async {
    appliedProfile = profile;
  }
}

class _FakeVehicleCoordinator implements VehicleSetupCoordinator {
  @override
  void pop(BuildContext context) {}
}

Widget _app(Widget home) => MaterialApp(theme: AppTheme.dark(), home: home);

Future<VehicleSetupViewModel> _loadedVm(
  _FakeServerVehicleSetup server, [
  DataEvents? events,
]) async {
  final vm = VehicleSetupViewModel(
    server: server,
    coordinator: _FakeVehicleCoordinator(),
    events: events,
  );
  await Future<void>.delayed(Duration.zero);
  return vm;
}

void main() {
  testWidgets('VehicleSetupFactory.make shows type, category and model', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        VehicleSetupFactory.make(
          server: _FakeServerVehicleSetup(),
          coordinator: _FakeVehicleCoordinator(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VehicleSetupView), findsOneWidget);
    expect(find.text('Carro a combustão'), findsOneWidget);
    expect(find.text('Carro elétrico'), findsOneWidget);
    expect(find.text('Moto'), findsOneWidget);
    expect(find.text('Renault Kwid'), findsOneWidget);
  });

  test('refuses to save an empty model', () async {
    final server = _FakeServerVehicleSetup();
    final vm = await _loadedVm(server);

    vm.selectModelOption(VehicleSetupViewModel.otherModel);
    final message = await vm.save();

    expect(message, startsWith('Falta'));
    expect(vm.modelError, isNotNull);
    expect(server.saves, 0);
  });

  test(
    'switching to motorcycle lowers the ticket and saves the profile',
    () async {
      final server = _FakeServerVehicleSetup();
      final events = DataEvents();
      var notified = 0;
      events.addListener(() => notified++);
      final vm = await _loadedVm(server, events);
      final carTicket = vm.profile.averageTicket;

      vm.setType(VehicleType.motorcycle);
      expect(vm.availableCategories, [RideCategory.moto]);
      expect(vm.profile.averageTicket, lessThan(carTicket));

      vm.selectModelOption('Honda CG 160');
      final message = await vm.save();

      expect(message, startsWith('Veículo salvo'));
      expect(server.vehicle.type, VehicleType.motorcycle);
      expect(server.vehicle.model, 'Honda CG 160');
      expect(server.appliedProfile?.type, VehicleType.motorcycle);
      expect(vm.isDirty, isFalse);
      expect(notified, 1);
    },
  );

  test('premium electric model moves to Black with a higher ticket', () async {
    final vm = await _loadedVm(_FakeServerVehicleSetup());
    final xTicket = VehicleProfile.of(
      VehicleType.electric,
      RideCategory.x,
    ).averageTicket;

    vm.setType(VehicleType.electric);
    vm.selectModelOption('BYD Seal');

    expect(vm.isPremiumModel, isTrue);
    expect(vm.category, RideCategory.black);
    expect(vm.profile.averageTicket, greaterThan(xTicket));
    expect(vm.profile.energyExpenseRate, lessThan(0.24));
  });

  test('keeps unsaved edits when another scene saves', () async {
    final server = _FakeServerVehicleSetup();
    final events = DataEvents();
    final vm = await _loadedVm(server, events);

    vm.updatePlate('xyz9w87');
    events.changed();
    await Future<void>.delayed(Duration.zero);

    expect(vm.plate, 'XYZ9W87');
    expect(vm.isDirty, isTrue);
  });
}
