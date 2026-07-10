/// Thrown for any non-2xx response from the backend, carrying enough
/// context for the UI to decide how to react (e.g. fall back to the
/// static question bank when AI suggestions aren't configured yet).
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;

  ApiException({required this.statusCode, required this.message, this.code});

  bool get isAiNotConfigured => code == 'not_configured';
  bool get isAiRequestFailed => code == 'request_failed';

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class NetworkUnavailableException implements Exception {
  final String message;
  NetworkUnavailableException([this.message = 'Could not reach the server.']);

  @override
  String toString() => message;
}
