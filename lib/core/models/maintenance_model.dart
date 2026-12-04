import 'package:findrive_design_system/findrive_design_system.dart';

/// Modelo de Fundo Preventivo e Desgaste de Peças (CPK).
class MaintenanceModel {
  const MaintenanceModel({
    required this.vaultBalance,
    required this.retentionPercent,
    required this.cpkAmount,
    required this.items,
  });

  factory MaintenanceModel.fromJson(Map<String, dynamic> json) =>
      MaintenanceModel(
        vaultBalance: (json['vaultBalance'] as num).toDouble(),
        retentionPercent: (json['retentionPercent'] as num).toDouble(),
        cpkAmount: (json['cpkAmount'] as num).toDouble(),
        items: [
          for (final raw in (json['items'] as List? ?? const []))
            MaintenanceItemStatus(
              name: (raw as Map)['name'] as String,
              remainingKm: (raw['remainingKm'] as num).toInt(),
              estimatedCost: (raw['estimatedCost'] as num).toDouble(),
              isWarning: raw['isWarning'] as bool? ?? false,
            ),
        ],
      );

  final double vaultBalance;
  final double retentionPercent;
  final double cpkAmount;
  final List<MaintenanceItemStatus> items;

  MaintenanceModel copyWith({
    double? vaultBalance,
    double? retentionPercent,
    double? cpkAmount,
    List<MaintenanceItemStatus>? items,
  }) {
    return MaintenanceModel(
      vaultBalance: vaultBalance ?? this.vaultBalance,
      retentionPercent: retentionPercent ?? this.retentionPercent,
      cpkAmount: cpkAmount ?? this.cpkAmount,
      items: items ?? this.items,
    );
  }
}
