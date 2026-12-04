import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/network/api_client.dart';
import 'core/session/session_store.dart';
import 'scenes/login/login_factory.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sessionStore = SharedPrefsSessionStore();
  await sessionStore.load();
  AppDependencies.instance = AppDependencies(
    sessionStore: sessionStore,
    apiClient: ApiClient(sessionStore: sessionStore),
  );

  runApp(const FindriveApp());
}

class FindriveApp extends StatelessWidget {
  const FindriveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FINDRIVE — Copiloto Financeiro do Motorista',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: LoginFactory.make(),
    );
  }
}
