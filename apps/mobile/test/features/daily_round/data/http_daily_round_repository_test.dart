import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/data/http_daily_round_repository.dart';
import 'package:football_time_guessr/features/daily_round/domain/failure.dart';

import '../../../support/contract_example.dart';

void main() {
  late HttpServer server;
  late int statusCode;
  late String body;
  late HttpDailyRoundRepository repository;

  setUp(() async {
    statusCode = HttpStatus.ok;
    body = jsonEncode(contractExample());
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      request.response
        ..statusCode = request.uri.path == '/rounds/daily'
            ? statusCode
            : HttpStatus.notFound
        ..write(body)
        ..close();
    });
    repository = HttpDailyRoundRepository(
      baseUrl: 'http://127.0.0.1:${server.port}',
    );
  });

  tearDown(() => server.close(force: true));

  test('fetches and maps the daily round', () async {
    final round = await repository.fetchDaily();

    expect(round.photos.single.title, contains('Netherlands v Germany'));
  });

  test('turns a malformed body into InvalidDataFailure', () async {
    body = '{"date": 5}';

    expect(repository.fetchDaily(), throwsA(isA<InvalidDataFailure>()));
  });

  test('turns non-JSON into InvalidDataFailure', () async {
    body = '<html>oops</html>';

    expect(repository.fetchDaily(), throwsA(isA<InvalidDataFailure>()));
  });

  test('turns a server error into NetworkFailure', () async {
    statusCode = HttpStatus.internalServerError;

    expect(repository.fetchDaily(), throwsA(isA<NetworkFailure>()));
  });

  test('turns an unreachable server into NetworkFailure', () async {
    await server.close(force: true);

    expect(repository.fetchDaily(), throwsA(isA<NetworkFailure>()));
  });

  test('turns a failed TLS handshake into NetworkFailure', () async {
    final https = HttpDailyRoundRepository(
      baseUrl: 'https://127.0.0.1:${server.port}',
    );

    expect(https.fetchDaily(), throwsA(isA<NetworkFailure>()));
  });

  for (final baseUrl in [
    '',
    'ftp://example.test',
    '10.0.2.2:8080',
    'http://[',
  ]) {
    test('turns the base URL "$baseUrl" into NetworkFailure', () async {
      final misconfigured = HttpDailyRoundRepository(baseUrl: baseUrl);

      expect(misconfigured.fetchDaily(), throwsA(isA<NetworkFailure>()));
    });
  }
}
