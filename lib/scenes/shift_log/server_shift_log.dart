import '../../core/di/app_dependencies.dart';
import '../../core/models/shift_model.dart';
import '../../core/network/api_client.dart';

/// The driver's shift history, editable by hand.
abstract interface class ServerShiftLog {
  /// Most recent shifts first.
  Future<List<ShiftModel>> fetchShifts();

  /// Creates the shift when `shiftId` is empty, otherwise updates it.
  Future<ShiftModel> saveShift(ShiftModel shift);

  Future<void> deleteShift(String shiftId);
}

/// Offline implementation used by tests and demos.
class InMemoryServerShiftLog implements ServerShiftLog {
  InMemoryServerShiftLog([List<ShiftModel>? initial]) : _items = [...?initial];

  final List<ShiftModel> _items;
  int _nextId = 100;

  @override
  Future<List<ShiftModel>> fetchShifts() async =>
      [..._items]..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  @override
  Future<ShiftModel> saveShift(ShiftModel shift) async {
    if (shift.shiftId.isEmpty) {
      final created = shift.copyWith(shiftId: '${_nextId++}');
      _items.add(created);
      return created;
    }
    final i = _items.indexWhere((s) => s.shiftId == shift.shiftId);
    if (i >= 0) _items[i] = shift;
    return shift;
  }

  @override
  Future<void> deleteShift(String shiftId) async =>
      _items.removeWhere((s) => s.shiftId == shiftId);
}

/// Shifts in the json-server `shifts` collection.
class RemoteServerShiftLog implements ServerShiftLog {
  RemoteServerShiftLog(this._deps);

  final AppDependencies _deps;

  ApiClient get _api => _deps.apiClient;

  @override
  Future<List<ShiftModel>> fetchShifts() async {
    final list = await _api.get(
      '/shifts',
      query: {
        'userId': '${_deps.userId}',
        '_sort': 'startedAt',
        '_order': 'desc',
        '_limit': '60',
      },
    );
    return [
      for (final raw in list as List)
        ShiftModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    ];
  }

  @override
  Future<ShiftModel> saveShift(ShiftModel shift) async {
    final body = {'userId': _deps.userId, ...shift.toJson()};
    final saved = shift.shiftId.isEmpty
        ? await _api.post('/shifts', body)
        : await _api.patch('/shifts/${shift.shiftId}', body);
    return ShiftModel.fromJson(Map<String, dynamic>.from(saved as Map));
  }

  @override
  Future<void> deleteShift(String shiftId) => _api.delete('/shifts/$shiftId');
}
