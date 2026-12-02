import '../events/data_events.dart';
import '../network/api_client.dart';
import '../session/session_store.dart';

/// Shared infrastructure handed to the scene factories.
///
/// Created once in `main()`. Factories fall back to it when a test does not
/// inject its own server.
class AppDependencies {
  AppDependencies({
    required this.sessionStore,
    required this.apiClient,
    DataEvents? events,
  }) : events = events ?? DataEvents();

  /// Fired after any save so other scenes reload their data.
  final DataEvents events;

  factory AppDependencies.inMemory() {
    final store = InMemorySessionStore();
    return AppDependencies(
      sessionStore: store,
      apiClient: ApiClient(sessionStore: store),
    );
  }

  final SessionStore sessionStore;
  final ApiClient apiClient;

  static AppDependencies? _instance;

  static AppDependencies get instance =>
      _instance ??= AppDependencies.inMemory();

  static set instance(AppDependencies value) => _instance = value;

  /// Id of the logged-in driver; every remote server filters by it.
  int get userId {
    final session = sessionStore.current;
    if (session == null) throw StateError('No logged-in driver.');
    return session.userId;
  }
}
