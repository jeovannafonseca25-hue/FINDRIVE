import 'package:findrive/core/models/goal_model.dart';
import 'package:findrive/core/models/vehicle_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('motorcycle rides are cheaper but more frequent than car rides', () {
    final moto = VehicleProfile.of(VehicleType.motorcycle, RideCategory.moto);
    final car = VehicleProfile.of(VehicleType.combustion, RideCategory.x);

    expect(moto.averageTicket, lessThan(car.averageTicket));
    expect(moto.ridesPerHour, greaterThan(car.ridesPerHour));
    expect(moto.cpk, lessThan(car.cpk));
  });

  test('electric spends less on energy; Black pays more per ride', () {
    final ev = VehicleProfile.of(VehicleType.electric, RideCategory.x);
    final evBlack = VehicleProfile.of(VehicleType.electric, RideCategory.black);
    final gas = VehicleProfile.of(VehicleType.combustion, RideCategory.x);

    expect(ev.energyExpenseRate, lessThan(gas.energyExpenseRate));
    expect(evBlack.averageTicket, greaterThan(ev.averageTicket));
  });

  test('an invalid category falls back to the type default', () {
    final p = VehicleProfile.of(VehicleType.motorcycle, RideCategory.black);
    expect(p.category, RideCategory.moto);
  });

  test('premium catalog models are flagged', () {
    expect(
      VehicleProfile.isPremiumModel(VehicleType.electric, 'BYD Seal'),
      isTrue,
    );
    expect(
      VehicleProfile.isPremiumModel(VehicleType.electric, 'BYD Dolphin Mini'),
      isFalse,
    );
  });

  test('goal needs more rides per day on a motorcycle', () {
    GoalModel goalFor(VehicleProfile p) => GoalModel(
      targetMonthlyNetIncome: 3000,
      householdFixedCosts: 1500,
      vehicleFixedCosts: 500,
      workingDaysPerMonth: 22,
      maintenanceRetentionRate: p.maintenanceRetentionRate,
      fuelExpenseRate: p.energyExpenseRate,
      ridesAverageTicket: p.averageTicket,
      ridesPerHour: p.ridesPerHour,
    );

    final moto = goalFor(
      VehicleProfile.of(VehicleType.motorcycle, RideCategory.moto),
    );
    final car = goalFor(
      VehicleProfile.of(VehicleType.combustion, RideCategory.x),
    );

    expect(moto.estimatedRidesPerDay, greaterThan(car.estimatedRidesPerDay));
    expect(moto.estimatedHoursNeededPerDay, greaterThan(0));
  });
}
