import '../../core/di/app_dependencies.dart';
import '../../core/models/goal_model.dart';
import '../../core/network/api_client.dart';

abstract interface class ServerGoalCalculator {
  Future<GoalModel> fetchCurrentSettings();
  Future<void> saveSettings(GoalModel settings);
}

class DefaultServerGoalCalculator implements ServerGoalCalculator {
  const DefaultServerGoalCalculator();

  @override
  Future<GoalModel> fetchCurrentSettings() async {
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
  Future<void> saveSettings(GoalModel settings) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}

/// Goal settings stored in the json-server `goals` collection.
class RemoteServerGoalCalculator implements ServerGoalCalculator {
  RemoteServerGoalCalculator(this._deps);

  final AppDependencies _deps;
  int? _recordId;

  @override
  Future<GoalModel> fetchCurrentSettings() async {
    final json = ApiClient.first(
      await _deps.apiClient.get('/goals', query: {'userId': '${_deps.userId}'}),
      'Meta',
    );
    _recordId = (json['id'] as num).toInt();
    return GoalModel.fromJson(json);
  }

  @override
  Future<void> saveSettings(GoalModel settings) async {
    if (_recordId == null) await fetchCurrentSettings();
    await _deps.apiClient.patch('/goals/$_recordId', settings.toJson());
  }
}
