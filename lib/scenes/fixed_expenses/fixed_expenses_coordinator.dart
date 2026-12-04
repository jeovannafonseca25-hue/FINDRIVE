import 'package:flutter/material.dart';

/// Navigation out of the fixed expenses scene.
abstract interface class FixedExpensesCoordinator {
  void close(BuildContext context);
}

class DefaultFixedExpensesCoordinator implements FixedExpensesCoordinator {
  @override
  void close(BuildContext context) => Navigator.of(context).maybePop();
}
