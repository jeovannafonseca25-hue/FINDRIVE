import 'package:flutter/material.dart';

import '../smart_shift/smart_shift_factory.dart';

/// Navigation out of the shift log scene.
abstract interface class ShiftLogCoordinator {
  /// Opens the best-hours heatmap (Smart Shift).
  void openSmartShift(BuildContext context);
}

class DefaultShiftLogCoordinator implements ShiftLogCoordinator {
  @override
  void openSmartShift(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => SmartShiftFactory.make()));
  }
}
