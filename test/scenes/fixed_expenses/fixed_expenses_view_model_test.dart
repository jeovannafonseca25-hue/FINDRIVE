import 'package:findrive/core/events/data_events.dart';
import 'package:findrive/core/models/fixed_expense.dart';
import 'package:findrive/scenes/fixed_expenses/fixed_expenses_coordinator.dart';
import 'package:findrive/scenes/fixed_expenses/fixed_expenses_factory.dart';
import 'package:findrive/scenes/fixed_expenses/fixed_expenses_view.dart';
import 'package:findrive/scenes/fixed_expenses/fixed_expenses_view_model.dart';
import 'package:findrive/scenes/fixed_expenses/server_fixed_expenses.dart';
import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCoordinator implements FixedExpensesCoordinator {
  @override
  void close(BuildContext context) {}
}

const _rent = FixedExpense(
  id: '1',
  name: 'Aluguel',
  amount: 1200,
  dueDay: 5,
  category: ExpenseCategory.home,
);
const _car = FixedExpense(
  id: '2',
  name: 'Parcela do carro',
  amount: 890,
  dueDay: 15,
  category: ExpenseCategory.vehicle,
);

Future<FixedExpensesViewModel> _vm(
  ServerFixedExpenses server, [
  DataEvents? events,
]) async {
  final vm = FixedExpensesViewModel(
    server: server,
    coordinator: _FakeCoordinator(),
    events: events,
  );
  await Future<void>.delayed(Duration.zero);
  return vm;
}

void main() {
  test('totals split home and vehicle bills', () async {
    final vm = await _vm(InMemoryServerFixedExpenses([_rent, _car]));

    expect(vm.totalOf(ExpenseCategory.home), 1200);
    expect(vm.totalOf(ExpenseCategory.vehicle), 890);
    expect(vm.total, 2090);
  });

  test('adding a debt saves it and notifies the goal screen', () async {
    final events = DataEvents();
    var notified = 0;
    events.addListener(() => notified++);
    final server = InMemoryServerFixedExpenses([_rent]);
    final vm = await _vm(server, events);

    final message = await vm.save(
      const FixedExpense(
        id: '',
        name: '  Empréstimo  ',
        amount: 350,
        dueDay: 20,
        category: ExpenseCategory.home,
      ),
    );

    expect(message, contains('adicionada'));
    expect(vm.items.map((e) => e.name), contains('Empréstimo'));
    expect(vm.totalOf(ExpenseCategory.home), 1550);
    expect((await server.fetchExpenses()).length, 2);
    expect(notified, 1);
  });

  test('validates name, amount and due day', () async {
    final vm = await _vm(InMemoryServerFixedExpenses());
    const blank = FixedExpense(
      id: '',
      name: '',
      amount: 100,
      dueDay: 10,
      category: ExpenseCategory.home,
    );

    expect(await vm.save(blank), startsWith('Falta'));
    expect(
      await vm.save(blank.copyWith(name: 'Luz', amount: 0)),
      startsWith('Falta'),
    );
    expect(
      await vm.save(blank.copyWith(name: 'Luz', dueDay: 40)),
      startsWith('Não'),
    );
    expect(vm.items, isEmpty);
  });

  test('deleting removes the bill from the totals', () async {
    final vm = await _vm(InMemoryServerFixedExpenses([_rent, _car]));

    await vm.delete(_car);

    expect(vm.totalOf(ExpenseCategory.vehicle), 0);
    expect(vm.items.single.id, '1');
  });

  testWidgets('factory lists bills grouped by category', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: FixedExpensesFactory.make(
          server: InMemoryServerFixedExpenses([_rent, _car]),
          coordinator: _FakeCoordinator(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FixedExpensesView), findsOneWidget);
    expect(find.text('Aluguel'), findsOneWidget);
    expect(find.text('Parcela do carro'), findsOneWidget);
    expect(find.text('Vence todo dia 15'), findsOneWidget);
    expect(find.text('Nova despesa'), findsOneWidget);
  });
}
