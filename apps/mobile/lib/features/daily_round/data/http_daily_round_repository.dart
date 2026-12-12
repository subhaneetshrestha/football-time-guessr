import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/daily_round.dart';
import '../domain/daily_round_repository.dart';
import '../domain/failure.dart';
import 'daily_round_parser.dart';

/// Reads the daily round from the Go API over plain `dart:io` HTTP.
class HttpDailyRoundRepository implements DailyRoundRepository {
  HttpDailyRoundRepository({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 10),
  });

  final String baseUrl;
  final Duration timeout;

  @override
  Future<DailyRound> fetchDaily() async {
    final url = _dailyUrl();
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(url).timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw NetworkFailure('Server answered ${response.statusCode}');
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      return parseDailyRound(jsonDecode(body));
    } on FormatException catch (error) {
      throw InvalidDataFailure(error.message);
    } on IOException catch (error) {
      throw NetworkFailure('$error');
    } on TimeoutException {
      throw const NetworkFailure('The server took too long to answer');
    } finally {
      client.close(force: true);
    }
  }

  /// A [baseUrl] `HttpClient` can't request is a broken build setting, but
  /// the player still sees it as a server the app can't reach.
  Uri _dailyUrl() {
    final url = Uri.tryParse('$baseUrl/rounds/daily');
    if (url == null ||
        !(url.isScheme('http') || url.isScheme('https')) ||
        url.host.isEmpty) {
      throw NetworkFailure('API_BASE_URL "$baseUrl" is not an http(s) URL');
    }
    return url;
  }
}
