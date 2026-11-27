import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:findrive/core/network/api_exception.dart';
import 'package:findrive/scenes/login/login_coordinator.dart';
import 'package:findrive/scenes/login/login_factory.dart';
import 'package:findrive/scenes/login/login_view.dart';
import 'package:findrive/scenes/login/login_view_model.dart';
import 'package:findrive/scenes/login/server_login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServerLogin implements ServerLogin {
  int calls = 0;
  int registerCalls = 0;
  ApiException? error;

  @override
  Future<void> fetchLogin({
    required String email,
    required String password,
  }) async {
    calls++;
    if (error != null) throw error!;
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCalls++;
  }
}

class _FakeLoginCoordinator implements LoginCoordinator {
  int homeNavigations = 0;

  @override
  void navigateToHome(BuildContext context) {
    homeNavigations++;
  }
}

Widget _app(Widget home) => MaterialApp(theme: AppTheme.light(), home: home);

void main() {
  testWidgets('LoginFactory.make builds the login scene', (tester) async {
    await tester.pumpWidget(_app(LoginFactory.make()));

    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('renders e-mail, password and primary button', (tester) async {
    final server = _FakeServerLogin();
    final coordinator = _FakeLoginCoordinator();
    final viewModel = LoginViewModel(
      serverLogin: server,
      coordinator: coordinator,
    );
    await tester.pumpWidget(_app(LoginView(viewModel: viewModel)));

    expect(find.byType(AppTextField), findsNWidgets(2));
    expect(find.byType(PasswordField), findsOneWidget);

    final button = tester.widget<AppButton>(
      find.byKey(const Key('login_submit')),
    );
    expect(button.variant, AppButtonVariant.primary);

    await tester.enterText(find.byKey(const Key('login_email')), 'a@b.com');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();

    expect(viewModel.email, 'a@b.com');
    expect(server.calls, 0);
  });

  testWidgets('register mode shows the name field and calls register', (
    tester,
  ) async {
    final server = _FakeServerLogin();
    final coordinator = _FakeLoginCoordinator();
    final viewModel = LoginViewModel(
      serverLogin: server,
      coordinator: coordinator,
    );
    await tester.pumpWidget(_app(LoginView(viewModel: viewModel)));

    expect(find.byKey(const Key('login_name')), findsNothing);
    await tester.tap(find.byKey(const Key('login_toggle_mode')));
    await tester.pump();
    expect(find.byKey(const Key('login_name')), findsOneWidget);

    viewModel
      ..onNameChanged('Juliana')
      ..onEmailChanged('juliana@findrive.dev')
      ..onPasswordChanged('123456');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();

    expect(server.registerCalls, 1);
    expect(server.calls, 0);
    expect(coordinator.homeNavigations, 1);
  });

  testWidgets('shows the server error and stays on login', (tester) async {
    final server = _FakeServerLogin()
      ..error = const ApiException(
        statusCode: 400,
        message: 'E-mail ou senha incorretos.',
      );
    final coordinator = _FakeLoginCoordinator();
    final viewModel = LoginViewModel(
      serverLogin: server,
      coordinator: coordinator,
    );
    await tester.pumpWidget(_app(LoginView(viewModel: viewModel)));

    viewModel
      ..onEmailChanged('carlos@findrive.dev')
      ..onPasswordChanged('errada');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();

    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
    expect(coordinator.homeNavigations, 0);
  });
}
