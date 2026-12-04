import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/network/api_client.dart';
import 'core/session/session_store.dart';
import 'scenes/login/login_factory.dart';

/// Lets non-widget code (the ApiClient) send the driver back to login.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sessionStore = SharedPrefsSessionStore();
  await sessionStore.load();
  final apiClient = ApiClient(sessionStore: sessionStore)
    ..onSessionExpired = () {
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => LoginFactory.make()),
        (_) => false,
      );
    };
  AppDependencies.instance = AppDependencies(
    sessionStore: sessionStore,
    apiClient: apiClient,
  );

  runApp(const FindriveApp());
}

class FindriveApp extends StatelessWidget {
  const FindriveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'FINDRIVE — Copiloto Financeiro do Motorista',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: LoginFactory.make(),
    );
  }
}
