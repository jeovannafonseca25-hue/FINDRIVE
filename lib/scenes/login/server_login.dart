import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/session/session.dart';

/// Backend de autenticação para motoristas do FINDRIVE.
abstract interface class ServerLogin {
  Future<void> fetchLogin({required String email, required String password});

  Future<void> register({
    required String name,
    required String email,
    required String password,
  });
}

/// Implementação offline, sem rede, usada em testes e demonstrações.
class DefaultServerLogin implements ServerLogin {
  const DefaultServerLogin();

  @override
  Future<void> fetchLogin({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }
}

/// Autenticação real contra o mock json-server-auth (`/login`, `/register`).
/// Guarda a sessão (token + usuário) no [ApiClient.sessionStore].
class RemoteServerLogin implements ServerLogin {
  const RemoteServerLogin(this._api);

  final ApiClient _api;

  @override
  Future<void> fetchLogin({
    required String email,
    required String password,
  }) async {
    final json = await _guard(
      () => _api.post('/login', {
        'email': email.trim().toLowerCase(),
        'password': password,
      }),
    );
    await _api.sessionStore.save(
      Session.fromAuthJson(Map<String, dynamic>.from(json as Map)),
    );
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final json = await _guard(
      () => _api.post('/register', {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      }),
    );
    await _api.sessionStore.save(
      Session.fromAuthJson(Map<String, dynamic>.from(json as Map)),
    );
  }

  /// Translates json-server-auth messages into Portuguese for the UI.
  Future<dynamic> _guard(Future<dynamic> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.isNetworkError) rethrow;
      final message = switch (e.message) {
        'Cannot find user' ||
        'Incorrect password' => 'E-mail ou senha incorretos.',
        'Email already exists' => 'Este e-mail já está cadastrado.',
        'Email format is invalid' => 'E-mail inválido.',
        'Password is too short' => 'A senha precisa de ao menos 4 caracteres.',
        _ => 'Não foi possível autenticar. Tente novamente.',
      };
      throw ApiException(statusCode: e.statusCode, message: message);
    }
  }
}
