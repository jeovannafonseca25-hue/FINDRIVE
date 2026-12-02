/// Kind of vehicle the driver uses on the platforms.
enum VehicleType {
  combustion('Carro a combustão'),
  electric('Carro elétrico'),
  motorcycle('Moto');

  const VehicleType(this.label);
  final String label;
}

/// Ride category offered by Uber / 99. It drives the average ticket.
enum RideCategory {
  moto('Moto (Uber Moto / 99Moto)'),
  x('UberX / 99Pop'),
  comfort('Comfort / 99Top'),
  black('Black / Premium');

  const RideCategory(this.label);
  final String label;
}

/// A model the driver can pick, with the category it usually runs in.
class VehicleCatalogItem {
  const VehicleCatalogItem(this.name, {this.premium = false});

  final String name;

  /// Premium models (e.g. BYD Seal, Volvo EX30) qualify for Black.
  final bool premium;
}

/// Operating numbers that change with vehicle type and ride category.
///
/// These are starting estimates for the Brazilian market; the driver can
/// refine the average ticket later as real rides come in.
class VehicleProfile {
  const VehicleProfile({
    required this.type,
    required this.category,
    required this.averageTicket,
    required this.ridesPerHour,
    required this.energyExpenseRate,
    required this.cpk,
    required this.maintenanceRetentionRate,
  });

  factory VehicleProfile.of(VehicleType type, RideCategory category) {
    final cat = categoriesFor(type).contains(category)
        ? category
        : defaultCategoryFor(type);
    return switch (type) {
      VehicleType.motorcycle => VehicleProfile(
        type: type,
        category: cat,
        averageTicket: 9.50,
        ridesPerHour: 3.2,
        energyExpenseRate: 0.15,
        cpk: 0.09,
        maintenanceRetentionRate: 0.08,
      ),
      VehicleType.combustion => VehicleProfile(
        type: type,
        category: cat,
        averageTicket: _carTicket[cat]!,
        ridesPerHour: cat == RideCategory.black ? 1.6 : 2.0,
        energyExpenseRate: 0.24,
        cpk: cat == RideCategory.black ? 0.22 : 0.16,
        maintenanceRetentionRate: 0.10,
      ),
      VehicleType.electric => VehicleProfile(
        type: type,
        category: cat,
        averageTicket: _carTicket[cat]! + (cat == RideCategory.black ? 4 : 0),
        ridesPerHour: cat == RideCategory.black ? 1.6 : 2.0,
        energyExpenseRate: 0.08,
        cpk: cat == RideCategory.black ? 0.14 : 0.10,
        maintenanceRetentionRate: 0.08,
      ),
    };
  }

  static const _carTicket = {
    RideCategory.x: 18.0,
    RideCategory.comfort: 24.0,
    RideCategory.black: 36.0,
    RideCategory.moto: 18.0,
  };

  final VehicleType type;
  final RideCategory category;

  /// Average gross fare per ride (R$).
  final double averageTicket;

  /// Typical completed rides per online hour.
  final double ridesPerHour;

  /// Share of gross revenue spent on fuel or electricity.
  final double energyExpenseRate;

  /// Wear cost per km (tyres, brakes, oil, chain...).
  final double cpk;

  /// Share of gross revenue held in the maintenance vault.
  final double maintenanceRetentionRate;

  /// Net amount per ride after energy cost, used for break-even.
  double get netPerRide => averageTicket * (1 - energyExpenseRate);

  static List<RideCategory> categoriesFor(VehicleType type) => switch (type) {
    VehicleType.motorcycle => const [RideCategory.moto],
    _ => const [RideCategory.x, RideCategory.comfort, RideCategory.black],
  };

  static RideCategory defaultCategoryFor(VehicleType type) =>
      type == VehicleType.motorcycle ? RideCategory.moto : RideCategory.x;

  static List<VehicleCatalogItem> catalogFor(VehicleType type) =>
      switch (type) {
        VehicleType.motorcycle => const [
          VehicleCatalogItem('Honda CG 160'),
          VehicleCatalogItem('Honda Biz 125'),
          VehicleCatalogItem('Honda Pop 110i'),
          VehicleCatalogItem('Yamaha Factor 150'),
          VehicleCatalogItem('Yamaha Fazer 250'),
          VehicleCatalogItem('Honda XRE 300'),
        ],
        VehicleType.combustion => const [
          VehicleCatalogItem('Chevrolet Onix 1.0'),
          VehicleCatalogItem('Hyundai HB20 1.0'),
          VehicleCatalogItem('Fiat Argo 1.0'),
          VehicleCatalogItem('Fiat Mobi'),
          VehicleCatalogItem('Renault Kwid'),
          VehicleCatalogItem('Volkswagen Polo'),
          VehicleCatalogItem('Toyota Corolla', premium: true),
          VehicleCatalogItem('Jeep Compass', premium: true),
        ],
        VehicleType.electric => const [
          VehicleCatalogItem('BYD Dolphin Mini'),
          VehicleCatalogItem('BYD Dolphin'),
          VehicleCatalogItem('Renault Kwid E-Tech'),
          VehicleCatalogItem('GWM Ora 03'),
          VehicleCatalogItem('BYD Seal', premium: true),
          VehicleCatalogItem('BYD Song Plus', premium: true),
          VehicleCatalogItem('Volvo EX30', premium: true),
        ],
      };

  /// Whether a model name from the catalog is premium.
  static bool isPremiumModel(VehicleType type, String model) =>
      catalogFor(type).any((m) => m.premium && m.name == model);
}
