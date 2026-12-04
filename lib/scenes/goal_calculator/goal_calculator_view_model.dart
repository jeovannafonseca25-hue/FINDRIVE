import 'package:flutter/widgets.dart';

import '../../core/events/data_events.dart';
import '../../core/models/goal_model.dart';
import '../../core/network/api_exception.dart';
import 'goal_calculator_coordinator.dart';
import 'server_goal_calculator.dart';

/// ViewModel da Calculadora de Meta Reversa & Modo Folga Garantida.
///
/// Custos da casa e do veículo vêm das Despesas Fixas; ticket médio e
/// corridas por hora vêm do perfil do veículo.
class GoalCalculatorViewModel extends ChangeNotifier {
  GoalCalculatorViewModel({
    required ServerGoalCalculator server,
    required GoalCalculatorCoordinator coordinator,
    DataEvents? events,
  }) : _server = server,
       _coordinator = coordinator,
       _events = events {
    _events?.addListener(_onDataChanged);
    load();
  }

  final ServerGoalCalculator _server;
  final GoalCalculatorCoordinator _coordinator;
  final DataEvents? _events;

  GoalModel? _settings;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _error;
  int _formVersion = 0;

  double _netIncomeTarget = 4500.0;
  int _daysOffPerWeek = 2;
  double _retentionRate = 0.10;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isDirty => _isDirty;
  String? get error => _error;
  int get formVersion => _formVersion;

  double get netIncomeTarget => _netIncomeTarget;
  double get householdCosts => _settings?.householdFixedCosts ?? 0;
  double get vehicleCosts => _settings?.vehicleFixedCosts ?? 0;
  int get daysOffPerWeek => _daysOffPerWeek;
  double get retentionPercent => _retentionRate * 100;
  double get fuelPercent => (_settings?.fuelExpenseRate ?? 0.24) * 100;
  double get averageTicket => _settings?.ridesAverageTicket ?? 0;
  double get ridesPerHour => _settings?.ridesPerHour ?? 2;

  int get workingDaysPerMonth {
    final workDaysPerWeek = (7 - _daysOffPerWeek).clamp(1, 7);
    return (workDaysPerWeek * 4.33).round();
  }

  GoalModel get computedGoal {
    final base =
        _settings ??
        const GoalModel(
          targetMonthlyNetIncome: 0,
          householdFixedCosts: 0,
          vehicleFixedCosts: 0,
          workingDaysPerMonth: 22,
          maintenanceRetentionRate: 0.10,
          fuelExpenseRate: 0.24,
        );
    return base.copyWith(
      targetMonthlyNetIncome: _netIncomeTarget,
      workingDaysPerMonth: workingDaysPerMonth,
      maintenanceRetentionRate: _retentionRate,
      daysOffWeeklyCount: _daysOffPerWeek,
    );
  }

  Future<void> load() async {
    _isLoading = _settings == null;
    _error = null;
    notifyListeners();
    try {
      final settings = await _server.fetchCurrentSettings();
      _settings = settings;
      _netIncomeTarget = settings.targetMonthlyNetIncome;
      _daysOffPerWeek = settings.daysOffWeeklyCount;
      _retentionRate = settings.maintenanceRetentionRate;
      _isDirty = false;
      _formVersion++;
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onDataChanged() {
    if (!_isSaving) {
      if (_isDirty) {
        _refreshDerivedOnly();
      } else {
        load();
      }
    }
  }

  /// Picks up new expense totals / vehicle numbers without losing edits.
  Future<void> _refreshDerivedOnly() async {
    try {
      _settings = await _server.fetchCurrentSettings();
      notifyListeners();
    } on ApiException {
      // Keep the current values; the next load will retry.
    }
  }

  void updateNetIncome(double val) {
    _netIncomeTarget = val;
    _isDirty = true;
    notifyListeners();
  }

  void updateDaysOff(int days) {
    _daysOffPerWeek = days;
    _isDirty = true;
    notifyListeners();
  }

  void updateRetentionRate(double rate) {
    _retentionRate = rate;
    _isDirty = true;
    notifyListeners();
  }

  void openFixedExpenses(BuildContext context) =>
      _coordinator.openFixedExpenses(context);

  /// Saves the goal; returns the message the view shows.
  Future<String> save() async {
    _isSaving = true;
    notifyListeners();
    try {
      final goal = computedGoal;
      await _server.saveSettings(goal);
      _settings = goal;
      _isDirty = false;
      _isSaving = false;
      notifyListeners();
      _events?.changed();
      return 'Meta salva! Novo alvo diário de '
          'R\$ ${goal.dailyGrossTarget.toStringAsFixed(2).replaceAll('.', ',')}.';
    } on ApiException catch (e) {
      _isSaving = false;
      notifyListeners();
      return 'Não foi possível salvar: ${e.message}';
    }
  }

  @override
  void dispose() {
    _events?.removeListener(_onDataChanged);
    super.dispose();
  }
}
