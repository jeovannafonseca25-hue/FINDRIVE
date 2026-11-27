import 'package:findrive_design_system/findrive_design_system.dart';

/// Modelo de Alerta Inteligente que converte despesas a vencer em esforço de trabalho.
class SmartAlertModel {
  const SmartAlertModel({
    required this.id,
    required this.title,
    required this.message,
    required this.billAmount,
    required this.ridesEquivalent,
    this.priority = SmartNotificationPriority.high,
  });

  factory SmartAlertModel.fromJson(Map<String, dynamic> json) =>
      SmartAlertModel(
        id: json['id'].toString(),
        title: json['title'] as String,
        message: json['message'] as String,
        billAmount: (json['billAmount'] as num).toDouble(),
        ridesEquivalent: (json['ridesEquivalent'] as num).toInt(),
        priority: SmartNotificationPriority.values.byName(
          (json['priority'] as String?) ?? 'high',
        ),
      );

  final String id;
  final String title;
  final String message;
  final double billAmount;
  final int ridesEquivalent;
  final SmartNotificationPriority priority;
}
