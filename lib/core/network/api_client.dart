import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../session/session_store.dart';
import 'api_config.dart';
import 'api_exception.dart';

/// Thin JSON wrapper over `package:http` that adds the session token.
class ApiClient {
  ApiClient({
    required SessionStore sessionStore,
    String? baseUrl,
    http.Client? httpClient,
  }) : _sessionStore = sessionStore,
       _baseUrl = baseUrl ?? ApiConfig.baseUrl,
       _http = httpClient ?? http.Client();

  final SessionStore _sessionStore;
  final String _baseUrl;
  final http.Client _http;

  SessionStore get sessionStore => _sessionStore;

  /// Called once when the server rejects the saved token (expired or
  /// invalid). The session is already cleared; the app sends the driver
  /// back to the login screen.
  void Function()? onSessionExpired;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, Object body) =>
      _send('POST', path, body: body);

  Future<dynamic> patch(String path, Object body) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Content-Type'] = 'application/json; charset=utf-8';
    final token = _sessionStore.current?.token;
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(ApiConfig.timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(message: 'O servidor demorou para responder.');
    } on http.ClientException {
      throw const ApiException(message: 'Servidor indisponível.');
    }

    final text = utf8.decode(response.bodyBytes);
    final decoded = text.isEmpty ? null : jsonDecode(text);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    if (response.statusCode == 401 && token != null) {
      // Only the first rejected request clears the session and redirects.
      if (_sessionStore.current?.token == token) {
        await _sessionStore.clear();
        onSessionExpired?.call();
      }
      throw const ApiException(
        statusCode: 401,
        message: 'sua sessão expirou. Entre de novo.',
      );
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: decoded is String ? decoded : 'Erro ${response.statusCode}',
    );
  }

  /// First element of a json-server list response, or a 404 error.
  static Map<String, dynamic> first(dynamic list, String what) {
    if (list is List && list.isNotEmpty) {
      return Map<String, dynamic>.from(list.first as Map);
    }
    throw ApiException(statusCode: 404, message: '$what não encontrado.');
  }
}
