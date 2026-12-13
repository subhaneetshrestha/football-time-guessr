import '../../../core/telemetry/http_error_details.dart';

/// Why the daily round could not be loaded.
sealed class Failure implements Exception {
  const Failure(this.message, {this.request});

  final String message;

  /// The API call that failed, for error reports.
  final HttpErrorDetails? request;

  @override
  String toString() => '$runtimeType: $message';
}

/// The server could not be reached or timed out.
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.request});
}

/// The server answered with an error status.
final class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.request});
}

/// The server answered, but not with a round that matches the contract.
final class InvalidDataFailure extends Failure {
  const InvalidDataFailure(super.message, {super.request});
}
