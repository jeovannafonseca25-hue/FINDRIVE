/// Error raised by `ApiClient` for any failed request.
class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode});

  /// HTTP status, or null when the server could not be reached.
  final int? statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;
  bool get isNetworkError => statusCode == null;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
