import 'package:flutter/widgets.dart';

import '../../core/network/api_exception.dart';
import 'login_coordinator.dart';
import 'server_login.dart';

/// Estado e ações da cena de Login / Cadastro do FINDRIVE.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({
    required ServerLogin serverLogin,
    required LoginCoordinator coordinator,
  }) : _serverLogin = serverLogin,
       _coordinator = coordinator;

  static const demoEmail = 'carlos@findrive.dev';
  static const demoPassword = '123456';

  final ServerLogin _serverLogin;
  final LoginCoordinator _coordinator;

  String _name = '';
  String _email = '';
  String _password = '';
  bool _isLoading = false;
  bool _isRegisterMode = false;
  String? _errorMessage;

  String get name => _name;
  String get email => _email;
  String get password => _password;
  bool get isLoading => _isLoading;
  bool get isRegisterMode => _isRegisterMode;
  String? get errorMessage => _errorMessage;

  bool get canSubmit =>
      _email.trim().isNotEmpty &&
      _password.trim().isNotEmpty &&
      (!_isRegisterMode || _name.trim().isNotEmpty) &&
      !_isLoading;

  void onNameChanged(String value) {
    _name = value;
    _errorMessage = null;
    notifyListeners();
  }

  void onEmailChanged(String value) {
    _email = value;
    _errorMessage = null;
    notifyListeners();
  }

  void onPasswordChanged(String value) {
    _password = value;
    _errorMessage = null;
    notifyListeners();
  }

  void toggleMode() {
    _isRegisterMode = !_isRegisterMode;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loginAsDemo(BuildContext context) {
    _isRegisterMode = false;
    _email = demoEmail;
    _password = demoPassword;
    return submit(context);
  }

  Future<void> submit(BuildContext context) async {
    if (!canSubmit) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_isRegisterMode) {
        await _serverLogin.register(
          name: _name,
          email: _email,
          password: _password,
        );
      } else {
        await _serverLogin.fetchLogin(email: _email, password: _password);
      }
      if (context.mounted) {
        _coordinator.navigateToHome(context);
      }
    } on ApiException catch (e) {
      _errorMessage = e.isNetworkError
          ? 'Servidor indisponível. Rode "npm start" na pasta server.'
          : e.message;
    } catch (_) {
      _errorMessage = 'Falha ao autenticar. Verifique seus dados.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
