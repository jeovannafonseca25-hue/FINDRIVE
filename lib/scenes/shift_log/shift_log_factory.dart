import 'package:flutter/widgets.dart';

import '../../core/di/app_dependencies.dart';
import 'server_shift_log.dart';
import 'shift_log_coordinator.dart';
import 'shift_log_view.dart';
import 'shift_log_view_model.dart';

/// Assembles the "Meus Turnos" scene.
abstract final class ShiftLogFactory {
  static Widget make({
    ShiftLogCoordinator? coordinator,
    ServerShiftLog? server,
  }) {
    final deps = AppDependencies.instance;
    final viewModel = ShiftLogViewModel(
      server: server ?? RemoteServerShiftLog(deps),
      coordinator: coordinator ?? DefaultShiftLogCoordinator(),
      events: deps.events,
    );
    return ShiftLogView(viewModel: viewModel);
  }
}
