import 'package:findrive_design_system/findrive_design_system.dart';

import 'vehicle_profile.dart';

/// Modelo de domínio para o Veículo do motorista no FINDRIVE.
class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.model,
    required this.plate,
    required this.year,
    required this.regime,
    required this.currentOdometerKm,
    required this.periodicCost,
    this.type = VehicleType.combustion,
    this.category = RideCategory.x,
    this.rentalCompany,
    this.breakEvenRides = 28,
    this.breakEvenDay = 'Quarta-feira',
    this.depreciationPerKm = 0.14,
    this.cpkEstimated = 0.16,
    this.fuelEfficiencyKmPerLiter = 11.5,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) => VehicleModel(
    id: json['id'].toString(),
    model: (json['model'] as String?) ?? '',
    plate: (json['plate'] as String?) ?? '',
    year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
    regime: VehicleRegime.values.byName(json['regime'] as String),
    currentOdometerKm: (json['currentOdometerKm'] as num).toInt(),
    periodicCost: (json['periodicCost'] as num).toDouble(),
    type:
        VehicleType.values.asNameMap()[json['type']] ?? VehicleType.combustion,
    category:
        RideCategory.values.asNameMap()[json['category']] ?? RideCategory.x,
    rentalCompany: json['rentalCompany'] as String?,
    breakEvenRides: (json['breakEvenRides'] as num?)?.toInt() ?? 28,
    breakEvenDay: (json['breakEvenDay'] as String?) ?? 'Quarta-feira',
    depreciationPerKm: (json['depreciationPerKm'] as num?)?.toDouble() ?? 0.14,
    cpkEstimated: (json['cpkEstimated'] as num?)?.toDouble() ?? 0.16,
    fuelEfficiencyKmPerLiter:
        (json['fuelEfficiencyKmPerLiter'] as num?)?.toDouble() ?? 11.5,
  );

  /// Body for json-server; `id` and `userId` are handled by the server layer.
  Map<String, dynamic> toJson() => {
    'model': model,
    'plate': plate,
    'year': year,
    'regime': regime.name,
    'type': type.name,
    'category': category.name,
    'currentOdometerKm': currentOdometerKm,
    'periodicCost': periodicCost,
    'rentalCompany': rentalCompany,
    'breakEvenRides': breakEvenRides,
    'breakEvenDay': breakEvenDay,
    'depreciationPerKm': depreciationPerKm,
    'cpkEstimated': cpkEstimated,
    'fuelEfficiencyKmPerLiter': fuelEfficiencyKmPerLiter,
  };

  final String id;
  final String model;
  final String plate;
  final int year;
  final VehicleRegime regime;

  /// Carro a combustão, carro elétrico ou moto.
  final VehicleType type;

  /// Categoria em que roda (Moto, X, Comfort, Black/Premium).
  final RideCategory category;
  final int currentOdometerKm;

  /// Custo semanal se alugado, ou custo mensal fixo se próprio.
  final double periodicCost;

  final String? rentalCompany;
  final int breakEvenRides;
  final String breakEvenDay;
  final double depreciationPerKm;
  final double cpkEstimated;
  final double fuelEfficiencyKmPerLiter;

  bool get isRented => regime == VehicleRegime.rented;

  /// Operating numbers for this vehicle's type and category.
  VehicleProfile get profile => VehicleProfile.of(type, category);

  VehicleModel copyWith({
    String? id,
    String? model,
    String? plate,
    int? year,
    VehicleRegime? regime,
    VehicleType? type,
    RideCategory? category,
    int? currentOdometerKm,
    double? periodicCost,
    String? rentalCompany,
    int? breakEvenRides,
    String? breakEvenDay,
    double? depreciationPerKm,
    double? cpkEstimated,
    double? fuelEfficiencyKmPerLiter,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      model: model ?? this.model,
      plate: plate ?? this.plate,
      year: year ?? this.year,
      regime: regime ?? this.regime,
      type: type ?? this.type,
      category: category ?? this.category,
      currentOdometerKm: currentOdometerKm ?? this.currentOdometerKm,
      periodicCost: periodicCost ?? this.periodicCost,
      rentalCompany: rentalCompany ?? this.rentalCompany,
      breakEvenRides: breakEvenRides ?? this.breakEvenRides,
      breakEvenDay: breakEvenDay ?? this.breakEvenDay,
      depreciationPerKm: depreciationPerKm ?? this.depreciationPerKm,
      cpkEstimated: cpkEstimated ?? this.cpkEstimated,
      fuelEfficiencyKmPerLiter:
          fuelEfficiencyKmPerLiter ?? this.fuelEfficiencyKmPerLiter,
    );
  }
}
