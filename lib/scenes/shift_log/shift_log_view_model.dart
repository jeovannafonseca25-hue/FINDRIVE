import 'package:flutter/widgets.dart';

import '../../core/events/data_events.dart';
import '../../core/models/shift_model.dart';
import '../../core/network/api_exception.dart';
import 'server_shift_log.dart';
import 'shift_log_coordinator.dart';

/// State and actions of "Meus Turnos": list, manual edit, lunch break.
class ShiftLogViewModel extends ChangeNotifier {
  ShiftLogViewModel({
    required ServerShiftLog server,
    required ShiftLogCoordinator coordinator,
    DataEvents? events,
  }) : _server = server,
       _coordinator = coordinator,
       _events = events {
    _events?.addListener(_onDataChanged);
    load();
  }

  final ServerShiftLog _server;
  final ShiftLogCoordinator _coordinator;
  final DataEvents? _events;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  List<ShiftModel> _shifts = const [];

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  List<ShiftModel> get shifts => _shifts;

  /// Shifts started in the last 7 days.
  List<ShiftModel> get thisWeek {
    final since = DateTime.now().subtract(const Duration(days: 7));
    return _shifts.where((s) => s.startedAt.isAfter(since)).toList();
  }

  double get weekGross => thisWeek.fold(0.0, (t, s) => t + s.grossEarned);
  double get weekNet => thisWeek.fold(0.0, (t, s) => t + s.netProfit);
  double get weekHours => thisWeek.fold(0.0, (t, s) => t + s.onlineHours);
  int get weekRides => thisWeek.fold(0, (t, s) => t + s.ridesCompleted);

  Future<void> load() async {
    _isLoading = _shifts.isEmpty;
    _error = null;
    notifyListeners();
    try {
      _shifts = await _server.fetchShifts();
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onDataChanged() {
    if (!_isSaving) load();
  }

  void openSmartShift(BuildContext context) =>
      _coordinator.openSmartShift(context);

  /// Empty shift for "Novo turno", starting now with an 1h lunch suggestion.
  ShiftModel newDraft({double cpkRate = 0.16}) => ShiftModel(
    shiftId: '',
    isOnline: true,
    startedAt: DateTime.now(),
    onlineDurationSeconds: 0,
    grossEarned: 0,
    fuelSpent: 0,
    kmDriven: 0,
    ridesCompleted: 0,
    cpkRate: _shifts.isNotEmpty ? _shifts.first.cpkRate : cpkRate,
  );

  /// Returns what is wrong with [draft], or null when it can be saved.
  String? validate(ShiftModel draft) {
    final end = draft.endedAt;
    if (end != null && !end.isAfter(draft.startedAt)) {
      return 'Não dá: o fim do turno precisa ser depois do início.';
    }
    final span = (end ?? DateTime.now()).difference(draft.startedAt);
    if (draft.breakMinutes > 0 && draft.breakMinutes >= span.inMinutes) {
      return 'Não dá: a pausa de almoço é maior que o próprio turno.';
    }
    if (draft.breakStart != null && !_isValidTime(draft.breakStart!)) {
      return 'Não entendi o horário do almoço. Use o formato 12:30.';
    }
    if (draft.grossEarned < 0 || draft.fuelSpent < 0) {
      return 'Não dá: valores não podem ser negativos.';
    }
    return null;
  }

  /// Checks the times, recomputes online time without the break and saves.
  /// Returns the message the view shows.
  Future<String> save(ShiftModel draft) async {
    final problem = validate(draft);
    if (problem != null) return problem;
    final end = draft.endedAt;
    final shift = draft.copyWith(
      isOnline: end == null,
      onlineDurationSeconds: ShiftModel.netSeconds(
        draft.startedAt,
        end ?? DateTime.now(),
        draft.breakMinutes,
      ),
    );
    return _run(() async {
      final saved = await _server.saveShift(shift);
      final list = [..._shifts];
      final i = list.indexWhere((s) => s.shiftId == saved.shiftId);
      i >= 0 ? list[i] = saved : list.add(saved);
      list.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      _shifts = list;
      return draft.shiftId.isEmpty ? 'Turno adicionado!' : 'Turno salvo!';
    });
  }

  Future<String> delete(ShiftModel shift) => _run(() async {
    await _server.deleteShift(shift.shiftId);
    _shifts = _shifts.where((s) => s.shiftId != shift.shiftId).toList();
    return 'Turno excluído.';
  });

  static bool _isValidTime(String value) {
    final m = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').firstMatch(value);
    return m != null;
  }

  Future<String> _run(Future<String> Function() action) async {
    _isSaving = true;
    notifyListeners();
    try {
      final message = await action();
      _isSaving = false;
      notifyListeners();
      _events?.changed();
      return message;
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
