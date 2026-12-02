import 'package:flutter/foundation.dart';

import '../../core/events/data_events.dart';
import '../../core/models/fixed_expense.dart';
import '../../core/network/api_exception.dart';
import 'fixed_expenses_coordinator.dart';
import 'server_fixed_expenses.dart';

/// State and actions of the fixed expenses (bills and debts) scene.
class FixedExpensesViewModel extends ChangeNotifier {
  FixedExpensesViewModel({
    required ServerFixedExpenses server,
    required FixedExpensesCoordinator coordinator,
    DataEvents? events,
  }) : _server = server,
       _coordinator = coordinator,
       _events = events {
    load();
  }

  final ServerFixedExpenses _server;
  final FixedExpensesCoordinator _coordinator;
  final DataEvents? _events;

  FixedExpensesCoordinator get coordinator => _coordinator;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  List<FixedExpense> _items = const [];

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  List<FixedExpense> get items => _items;

  List<FixedExpense> itemsOf(ExpenseCategory c) =>
      _items.where((e) => e.category == c).toList();

  double totalOf(ExpenseCategory c) => FixedExpense.totalOf(_items, c);
  double get total =>
      totalOf(ExpenseCategory.home) + totalOf(ExpenseCategory.vehicle);

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _server.fetchExpenses();
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Returns what is wrong with [expense], or null when it can be saved.
  String? validate(FixedExpense expense) {
    if (expense.name.trim().isEmpty) return 'Falta o nome da despesa.';
    if (expense.amount <= 0) return 'Falta o valor da despesa.';
    if (expense.dueDay < 1 || expense.dueDay > 31) {
      return 'Não existe esse dia de vencimento (use 1 a 31).';
    }
    return null;
  }

  /// Validates and saves; returns the message for the view.
  Future<String> save(FixedExpense expense) async {
    final problem = validate(expense);
    if (problem != null) return problem;
    return _run(() async {
      final saved = await _server.saveExpense(
        expense.copyWith(name: expense.name.trim()),
      );
      final list = [..._items];
      final i = list.indexWhere((e) => e.id == saved.id);
      i >= 0 ? list[i] = saved : list.add(saved);
      list.sort((a, b) => a.dueDay.compareTo(b.dueDay));
      _items = list;
      return expense.isNew
          ? '"${saved.name}" adicionada. Meta atualizada!'
          : '"${saved.name}" salva. Meta atualizada!';
    });
  }

  Future<String> delete(FixedExpense expense) => _run(() async {
    await _server.deleteExpense(expense.id);
    _items = _items.where((e) => e.id != expense.id).toList();
    return '"${expense.name}" removida. Meta atualizada!';
  });

  Future<String> _run(Future<String> Function() action) async {
    _isSaving = true;
    notifyListeners();
    try {
      final message = await action();
      _events?.changed();
      return message;
    } on ApiException catch (e) {
      return 'Não foi possível salvar: ${e.message}';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
