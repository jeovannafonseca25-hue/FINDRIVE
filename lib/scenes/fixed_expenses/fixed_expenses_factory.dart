import 'package:flutter/widgets.dart';

import '../../core/di/app_dependencies.dart';
import 'fixed_expenses_coordinator.dart';
import 'fixed_expenses_view.dart';
import 'fixed_expenses_view_model.dart';
import 'server_fixed_expenses.dart';

/// Assembles the fixed expenses scene.
abstract final class FixedExpensesFactory {
  static Widget make({
    FixedExpensesCoordinator? coordinator,
    ServerFixedExpenses? server,
  }) {
    final deps = AppDependencies.instance;
    final viewModel = FixedExpensesViewModel(
      server: server ?? RemoteServerFixedExpenses(deps),
      coordinator: coordinator ?? DefaultFixedExpensesCoordinator(),
      events: deps.events,
    );
    return FixedExpensesView(viewModel: viewModel);
  }
}
