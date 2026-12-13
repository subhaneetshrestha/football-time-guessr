import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/telemetry/http_error_details.dart';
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

  static const _path = '/rounds/daily';
  static const _requestIdHeader = 'x-request-id';

  final String baseUrl;
  final Duration timeout;

  @override
  Future<DailyRound> fetchDaily() async {
    final url = _dailyUrl();
    final client = HttpClient()..connectionTimeout = timeout;
    HttpErrorDetails request = const HttpErrorDetails(
      method: 'GET',
      path: _path,
    );
    try {
      final httpRequest = await client.getUrl(url).timeout(timeout);
      httpRequest.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await httpRequest.close().timeout(timeout);
      request = HttpErrorDetails(
        method: 'GET',
        path: _path,
        status: response.statusCode,
        requestId: response.headers.value(_requestIdHeader),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw ServerFailure(
          'Server answered ${response.statusCode}',
          request: request,
        );
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      return parseDailyRound(jsonDecode(body));
    } on FormatException catch (error) {
      throw InvalidDataFailure(error.message, request: request);
    } on IOException catch (error) {
      throw NetworkFailure('$error', request: request);
    } on TimeoutException {
      throw NetworkFailure(
        'The server took too long to answer',
        request: request,
      );
    } finally {
      client.close(force: true);
    }
  }

  /// A [baseUrl] `HttpClient` can't request is a broken build setting, but
  /// the player still sees it as a server the app can't reach.
  Uri _dailyUrl() {
    final url = Uri.tryParse('$baseUrl$_path');
    if (url == null ||
        !(url.isScheme('http') || url.isScheme('https')) ||
        url.host.isEmpty) {
      throw NetworkFailure('API_BASE_URL "$baseUrl" is not an http(s) URL');
    }
    return url;
  }
}
