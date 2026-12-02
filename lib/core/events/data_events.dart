import 'package:flutter/foundation.dart';

/// App-wide signal that saved data changed (vehicle, goal, expenses, shift).
///
/// Scenes listen to it to reload what they show, so a change made in one tab
/// shows up in the others without leaving the app.
class DataEvents extends ChangeNotifier {
  void changed() => notifyListeners();
}
