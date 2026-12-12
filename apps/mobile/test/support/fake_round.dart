import 'package:football_time_guessr/features/daily_round/domain/attribution.dart';
import 'package:football_time_guessr/features/daily_round/domain/daily_round.dart';
import 'package:football_time_guessr/features/daily_round/domain/daily_round_repository.dart';
import 'package:football_time_guessr/features/daily_round/domain/date_precision.dart';
import 'package:football_time_guessr/features/daily_round/domain/difficulty.dart';
import 'package:football_time_guessr/features/daily_round/domain/failure.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/round_photo.dart';

/// Answers each `fetchDaily` call with the next result, repeating the last.
class FakeRepository implements DailyRoundRepository {
  FakeRepository(this.results);

  final List<Object> results;
  int calls = 0;

  @override
  Future<DailyRound> fetchDaily() async {
    final result = results[calls < results.length ? calls : results.length - 1];
    calls++;
    if (result is Failure) throw result;
    return result as DailyRound;
  }
}

RoundPhoto fakePhoto(int n) => RoundPhoto(
  id: 'Q$n',
  imageUrl: 'https://example.test/$n.jpg',
  takenAt: DateTime(2000 + n, 6, 13),
  datePrecision: DatePrecision.day,
  title: 'Secret match title $n',
  description: 'Secret description $n',
  location: GeoPoint(lat: 10.0 * n, lng: 20.0 * n),
  venueName: 'Venue $n',
  difficulty: Difficulty.easy,
  attribution: Attribution(
    artist: 'Artist $n',
    license: 'CC BY-SA 4.0',
    sourceUrl: 'https://example.test/file/$n',
  ),
);

final fakeRound = DailyRound(
  date: '2026-12-12',
  startYear: 1872,
  endYear: 2026,
  photos: [fakePhoto(1), fakePhoto(2)],
);
