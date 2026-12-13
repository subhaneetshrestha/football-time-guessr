import '../../domain/daily_round.dart';
import '../../domain/round_photo.dart';
import '../../domain/score.dart';
import 'round_phase.dart';

/// How [settled] scored against [photo]. Points are worked out here each time
/// they are shown, never stored.
PhotoScore scoreSettled(RoundPhoto photo, Settled settled) => scoreGuess(
  pin: settled.pin,
  guessedYear: settled.year,
  venue: photo.location,
  actualYear: photo.year,
);

/// The score of each of [results], which belong to the first photos of
/// [round] in order.
List<PhotoScore> scoreResults(DailyRound round, List<Settled> results) => [
  for (var i = 0; i < results.length; i++)
    scoreSettled(round.photos[i], results[i]),
];

int totalPoints(Iterable<PhotoScore> scores) =>
    scores.fold(0, (sum, score) => sum + score.points);

/// The most a round of [round] can earn.
int maxRoundPoints(DailyRound round) => round.photos.length * maxPhotoPoints;
