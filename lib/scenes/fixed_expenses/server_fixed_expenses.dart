import '../../core/di/app_dependencies.dart';
import '../../core/models/fixed_expense.dart';
import '../../core/network/api_client.dart';

/// Fixed monthly bills of the driver (home and vehicle).
abstract interface class ServerFixedExpenses {
  Future<List<FixedExpense>> fetchExpenses();

  /// Creates the expense when it is new, otherwise updates it.
  Future<FixedExpense> saveExpense(FixedExpense expense);

  Future<void> deleteExpense(String id);
}

/// Offline implementation used by tests and demos.
class InMemoryServerFixedExpenses implements ServerFixedExpenses {
  InMemoryServerFixedExpenses([List<FixedExpense>? initial])
    : _items = [...?initial];

  final List<FixedExpense> _items;
  int _nextId = 100;

  @override
  Future<List<FixedExpense>> fetchExpenses() async => List.of(_items);

  @override
  Future<FixedExpense> saveExpense(FixedExpense expense) async {
    if (expense.isNew) {
      final created = expense.copyWith(id: '${_nextId++}');
      _items.add(created);
      return created;
    }
    final i = _items.indexWhere((e) => e.id == expense.id);
    if (i >= 0) _items[i] = expense;
    return expense;
  }

  @override
  Future<void> deleteExpense(String id) async =>
      _items.removeWhere((e) => e.id == id);
}

/// Expenses in the json-server `expenses` collection. After every change the
/// monthly totals are written to the driver's goal, so the reverse goal
/// always matches the bills.
class RemoteServerFixedExpenses implements ServerFixedExpenses {
  RemoteServerFixedExpenses(this._deps);

  final AppDependencies _deps;

  ApiClient get _api => _deps.apiClient;
  Map<String, String> get _mine => {'userId': '${_deps.userId}'};

  @override
  Future<List<FixedExpense>> fetchExpenses() async {
    final list = await _api.get(
      '/expenses',
      query: {..._mine, '_sort': 'dueDay', '_order': 'asc'},
    );
    return [
      for (final raw in list as List)
        FixedExpense.fromJson(Map<String, dynamic>.from(raw as Map)),
    ];
  }

  @override
  Future<FixedExpense> saveExpense(FixedExpense expense) async {
    final body = {'userId': _deps.userId, ...expense.toJson()};
    final saved = expense.isNew
        ? await _api.post('/expenses', body)
        : await _api.patch('/expenses/${expense.id}', body);
    await _syncGoalTotals();
    return FixedExpense.fromJson(Map<String, dynamic>.from(saved as Map));
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _api.delete('/expenses/$id');
    await _syncGoalTotals();
  }

  Future<void> _syncGoalTotals() async {
    final all = await fetchExpenses();
    final goal = ApiClient.first(
      await _api.get('/goals', query: _mine),
      'Meta',
    );
    await _api.patch('/goals/${goal['id']}', {
      'householdFixedCosts': FixedExpense.totalOf(all, ExpenseCategory.home),
      'vehicleFixedCosts': FixedExpense.totalOf(all, ExpenseCategory.vehicle),
    });
  }
}
