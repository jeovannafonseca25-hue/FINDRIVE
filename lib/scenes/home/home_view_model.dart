import 'package:flutter/material.dart';

import '../../core/events/data_events.dart';
import '../../core/models/goal_model.dart';
import '../../core/models/maintenance_model.dart';
import '../../core/models/shift_model.dart';
import '../../core/models/smart_alert_model.dart';
import '../../core/models/vehicle_model.dart';
import '../../core/models/vehicle_profile.dart';
import '../../core/network/api_exception.dart';
import 'home_coordinator.dart';
import 'server_home.dart';

/// ViewModel do Dashboard Principal FINDRIVE.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required ServerHome serverHome,
    required HomeCoordinator coordinator,
    DataEvents? events,
  }) : _serverHome = serverHome,
       _coordinator = coordinator,
       _events = events {
    _events?.addListener(_onDataChanged);
    loadData();
  }

  final ServerHome _serverHome;
  final HomeCoordinator _coordinator;
  final DataEvents? _events;

  bool _isLoading = true;
  bool _isOverlayActive = true;

  GoalModel? _goal;
  ShiftModel? _shift;
  VehicleModel? _vehicle;
  MaintenanceModel? _maintenance;
  List<SmartAlertModel> _alerts = const [];

  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isOverlayActive => _isOverlayActive;

  GoalModel? get goal => _goal;
  ShiftModel? get shift => _shift;
  VehicleModel? get vehicle => _vehicle;
  MaintenanceModel? get maintenance => _maintenance;
  List<SmartAlertModel> get alerts => _alerts;

  double get dailyGoalAmount => _goal?.dailyGrossTarget ?? 0;
  double get earnedSoFar => _shift?.grossEarned ?? 0;

  /// Hours left at the vehicle's own pace (ticket x rides per hour).
  double get remainingHours {
    final perHour = _goal?.estimatedGrossPerHour ?? 0;
    if (perHour <= 0) return 0;
    return ((dailyGoalAmount - earnedSoFar) / perHour).clamp(0.0, 16.0);
  }

  /// Value of one average ride for this vehicle and category.
  double get averageRideValue => _goal?.ridesAverageTicket ?? 0;

  /// Rides still needed to hit today's goal.
  int get remainingRides {
    final t = averageRideValue;
    if (t <= 0) return 0;
    final left = dailyGoalAmount - earnedSoFar;
    return left <= 0 ? 0 : (left / t).ceil();
  }

  /// Silent refresh when another scene saved something.
  void _onDataChanged() => loadData(silent: true);

  Future<void> loadData({bool silent = false}) async {
    _isLoading = !silent || _shift == null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _serverHome.fetchTodayGoal(),
        _serverHome.fetchActiveShift(),
        _serverHome.fetchActiveVehicle(),
        _serverHome.fetchMaintenanceVault(),
        _serverHome.fetchSmartAlerts(),
      ]);

      _goal = results[0] as GoalModel;
      _shift = results[1] as ShiftModel;
      _vehicle = results[2] as VehicleModel;
      _maintenance = results[3] as MaintenanceModel;
      _alerts = results[4] as List<SmartAlertModel>;
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleShift() async {
    if (_shift == null) return;
    final newStatus = !_shift!.isOnline;
    try {
      _shift = await _serverHome.toggleShiftStatus(newStatus);
      _notifyOthers();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    }
    notifyListeners();
  }

  /// Adds one average ride (value depends on moto/car/electric and category)
  /// to the shift right away and saves it on the server.
  Future<void> addSimulatedRide([double? amount]) async {
    if (_shift == null) return;
    final isMoto = _vehicle?.type == VehicleType.motorcycle;
    _shift = _shift!.copyWith(
      grossEarned: _shift!.grossEarned + (amount ?? averageRideValue),
      kmDriven: _shift!.kmDriven + (isMoto ? 5 : 9),
      ridesCompleted: _shift!.ridesCompleted + 1,
      onlineDurationSeconds:
          _shift!.onlineDurationSeconds + (isMoto ? 900 : 1500),
    );
    notifyListeners();
    try {
      _shift = await _serverHome.updateShift(_shift!);
      _notifyOthers();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    }
    notifyListeners();
  }

  /// Tell other scenes, without reloading this one.
  void _notifyOthers() {
    _events?.removeListener(_onDataChanged);
    _events?.changed();
    _events?.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    _events?.removeListener(_onDataChanged);
    super.dispose();
  }

  void toggleOverlay(bool value) {
    _isOverlayActive = value;
    notifyListeners();
  }

  void openGoalCalculator(BuildContext context) {
    _coordinator.navigateToGoalCalculator(context);
  }

  void openShifts(BuildContext context) {
    _coordinator.navigateToShifts(context);
  }

  void openMaintenanceVault(BuildContext context) {
    _coordinator.navigateToMaintenanceVault(context);
  }

  void openVehicleSetup(BuildContext context) {
    _coordinator.navigateToVehicleSetup(context);
  }

  void openOverlay(BuildContext context) {
    _coordinator.navigateToOverlay(context);
  }
}
