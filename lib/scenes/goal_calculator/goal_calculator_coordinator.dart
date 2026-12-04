import 'package:flutter/material.dart';

import '../fixed_expenses/fixed_expenses_factory.dart';

abstract interface class GoalCalculatorCoordinator {
  void pop(BuildContext context);

  /// Opens the fixed expenses (bills and debts) screen.
  void openFixedExpenses(BuildContext context);
}

class DefaultGoalCalculatorCoordinator implements GoalCalculatorCoordinator {
  @override
  void pop(BuildContext context) {
    Navigator.of(context).maybePop();
  }

  @override
  void openFixedExpenses(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FixedExpensesFactory.make()),
    );
  }
}
