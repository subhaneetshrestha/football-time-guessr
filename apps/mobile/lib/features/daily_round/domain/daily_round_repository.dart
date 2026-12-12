import 'daily_round.dart';

abstract interface class DailyRoundRepository {
  /// Fetches today's round. Throws a `Failure` when it cannot.
  Future<DailyRound> fetchDaily();
}
