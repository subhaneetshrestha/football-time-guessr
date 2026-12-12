/// Why the daily round could not be loaded.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The server could not be reached, timed out, or answered with an error.
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

/// The server answered, but not with a round that matches the contract.
final class InvalidDataFailure extends Failure {
  const InvalidDataFailure(super.message);
}
