/// The failed API call behind an `http` error report.
final class HttpErrorDetails {
  const HttpErrorDetails({
    required this.method,
    required this.path,
    this.status,
    this.requestId,
  });

  final String method;
  final String path;

  /// Null when the server never answered.
  final int? status;

  /// The server's `X-Request-Id`, which finds its log line. Null when the
  /// server never answered.
  final String? requestId;

  Map<String, Object> get properties => {
    'method': method,
    'path': path,
    'status': ?status,
    'request_id': ?requestId,
  };
}
