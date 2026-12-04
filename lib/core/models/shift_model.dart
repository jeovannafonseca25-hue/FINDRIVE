import 'package:findrive_design_system/findrive_design_system.dart';

/// Modelo de Turno de Trabalho e Monitoramento de Horas em Tempo Real.
class ShiftModel {
  const ShiftModel({
    required this.shiftId,
    required this.isOnline,
    required this.startedAt,
    required this.onlineDurationSeconds,
    required this.grossEarned,
    required this.fuelSpent,
    required this.kmDriven,
    required this.ridesCompleted,
    this.cpkRate = 0.16,
    this.endedAt,
    this.breakStart,
    this.breakMinutes = 0,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> json) => ShiftModel(
    shiftId: json['id'].toString(),
    isOnline: json['isOnline'] as bool,
    startedAt: DateTime.parse(json['startedAt'] as String).toLocal(),
    onlineDurationSeconds: (json['onlineDurationSeconds'] as num).toInt(),
    grossEarned: (json['grossEarned'] as num).toDouble(),
    fuelSpent: (json['fuelSpent'] as num).toDouble(),
    kmDriven: (json['kmDriven'] as num).toInt(),
    ridesCompleted: (json['ridesCompleted'] as num).toInt(),
    cpkRate: (json['cpkRate'] as num?)?.toDouble() ?? 0.16,
    endedAt: json['endedAt'] == null
        ? null
        : DateTime.parse(json['endedAt'] as String).toLocal(),
    breakStart: json['breakStart'] as String?,
    breakMinutes: (json['breakMinutes'] as num?)?.toInt() ?? 0,
  );

  /// Body for json-server; `id` and `userId` are handled by the server layer.
  Map<String, dynamic> toJson() => {
    'isOnline': isOnline,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'endedAt': endedAt?.toUtc().toIso8601String(),
    'breakStart': breakStart,
    'breakMinutes': breakMinutes,
    'onlineDurationSeconds': onlineDurationSeconds,
    'grossEarned': grossEarned,
    'fuelSpent': fuelSpent,
    'kmDriven': kmDriven,
    'ridesCompleted': ridesCompleted,
    'cpkRate': cpkRate,
  };

  /// Online time between [start] and [end] minus the lunch break.
  static int netSeconds(DateTime start, DateTime end, int breakMinutes) {
    final total = end.difference(start).inSeconds - breakMinutes * 60;
    return total > 0 ? total : 0;
  }

  final String shiftId;
  final bool isOnline;
  final DateTime startedAt;

  /// When the shift ended; null while it is still running.
  final DateTime? endedAt;

  /// Lunch break start as "HH:mm" (any time of the day), or null.
  final String? breakStart;

  /// Lunch break length in minutes; it does not count as online time.
  final int breakMinutes;

  /// Online time already net of the lunch break.
  final int onlineDurationSeconds;
  final double grossEarned;
  final double fuelSpent;
  final int kmDriven;
  final int ridesCompleted;
  final double cpkRate;

  double get onlineHours =>
      onlineDurationSeconds > 0 ? onlineDurationSeconds / 3600.0 : 0.0;

  String get onlineDurationFormatted {
    final hours = onlineDurationSeconds ~/ 3600;
    final minutes = (onlineDurationSeconds % 3600) ~/ 60;
    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  /// Custo de desgaste veicular acumulado neste turno (CPK x KM rodados).
  double get wearMaintenanceCost => kmDriven * cpkRate;

  /// Lucro Líquido Real do Turno:
  /// Faturamento Bruto - Combustível - Desgaste Veicular (CPK).
  double get netProfit {
    final net = grossEarned - fuelSpent - wearMaintenanceCost;
    return net > 0 ? net : 0.0;
  }

  /// Taxa Líquida Real por Hora ($/hora limpo).
  double get netHourlyRate {
    if (onlineHours <= 0.05) return 0.0;
    return netProfit / onlineHours;
  }

  NetRatePerformance get performance {
    if (netHourlyRate >= 35.0) return NetRatePerformance.high;
    if (netHourlyRate >= 22.0) return NetRatePerformance.normal;
    return NetRatePerformance.low;
  }

  ShiftModel copyWith({
    String? shiftId,
    bool? isOnline,
    DateTime? startedAt,
    int? onlineDurationSeconds,
    double? grossEarned,
    double? fuelSpent,
    int? kmDriven,
    int? ridesCompleted,
    double? cpkRate,
    DateTime? endedAt,
    bool clearEndedAt = false,
    String? breakStart,
    bool clearBreak = false,
    int? breakMinutes,
  }) {
    return ShiftModel(
      endedAt: clearEndedAt ? null : (endedAt ?? this.endedAt),
      breakStart: clearBreak ? null : (breakStart ?? this.breakStart),
      breakMinutes: clearBreak ? 0 : (breakMinutes ?? this.breakMinutes),
      shiftId: shiftId ?? this.shiftId,
      isOnline: isOnline ?? this.isOnline,
      startedAt: startedAt ?? this.startedAt,
      onlineDurationSeconds:
          onlineDurationSeconds ?? this.onlineDurationSeconds,
      grossEarned: grossEarned ?? this.grossEarned,
      fuelSpent: fuelSpent ?? this.fuelSpent,
      kmDriven: kmDriven ?? this.kmDriven,
      ridesCompleted: ridesCompleted ?? this.ridesCompleted,
      cpkRate: cpkRate ?? this.cpkRate,
    );
  }
}
