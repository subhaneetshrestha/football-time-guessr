import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/app.dart';
import 'package:football_time_guessr/features/daily_round/domain/daily_round_repository.dart';
import 'package:football_time_guessr/features/daily_round/domain/failure.dart';

import '../../../support/fake_map_surface.dart';
import '../../../support/fake_reminders.dart';
import '../../../support/fake_round.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  DailyRoundRepository repository, {
  FakeMapSurface? map,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    FootballTimeGuessrApp(
      repository: repository,
      reminders: fakeReminderController(),
      mapSurfaceBuilder: (map ?? FakeMapSurface()).build,
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets(
    'shows the first photo with its credit and a locked guess button',
    (tester) async {
      await _pumpApp(tester, FakeRepository([fakeRound]));

      expect(find.text('Daily round'), findsOneWidget);
      expect(find.text('Photo 1 of 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Football photo 1'), findsOneWidget);
      expect(find.textContaining('Photo by Artist 1 · '), findsOneWidget);
      expect(find.text('Lock in guess'), findsOneWidget);
      expect(
        find.text('No pin yet. Tap the pitch to drop one, then lock in.'),
        findsOneWidget,
      );
      expect(find.text('Where and when was this taken?'), findsOneWidget);
      expect(find.text('Secret match title 1'), findsNothing);
    },
  );

  testWidgets('the year starts mid-timeline and the steppers move it', (
    tester,
  ) async {
    await _pumpApp(tester, FakeRepository([fakeRound]));

    expect(find.text('1949'), findsWidgets);
    await tester.tap(find.byTooltip('One year later'));
    await tester.pump();
    expect(find.text('1950'), findsOneWidget);
    await tester.tap(find.byTooltip('One year earlier'));
    await tester.pump();
    await tester.tap(find.byTooltip('One year earlier'));
    await tester.pump();
    expect(find.text('1948'), findsOneWidget);
  });

  testWidgets('hides the answer until lock-in, then reveals it and advances', (
    tester,
  ) async {
    final map = FakeMapSurface();
    await _pumpApp(tester, FakeRepository([fakeRound]), map: map);

    await map.tap(tester);
    expect(find.text('Lock in guess'), findsOneWidget);
    expect(find.text('Secret match title 1'), findsNothing);

    await tester.tap(find.text('Lock in guess'));
    await tester.pump();

    expect(find.text('The answer'), findsOneWidget);
    expect(find.text('Secret match title 1'), findsWidgets);
    expect(find.text('Secret description 1'), findsOneWidget);
    expect(find.text('2001 at Venue 1'), findsOneWidget);
    expect(find.textContaining('Photo by Artist 1 · '), findsOneWidget);

    await tester.tap(find.text('Next photo'));
    await tester.pump();

    expect(find.text('Photo 2 of 2'), findsOneWidget);
    expect(find.text('Secret match title 1'), findsNothing);
    expect(find.text('Secret match title 2'), findsNothing);
    expect(
      find.text('No pin yet. Tap the pitch to drop one, then lock in.'),
      findsOneWidget,
    );
  });

  testWidgets('ends on full time after the last photo', (tester) async {
    final map = FakeMapSurface();
    await _pumpApp(tester, FakeRepository([fakeRound]), map: map);

    for (var photo = 0; photo < 2; photo++) {
      await map.tap(tester);
      await tester.tap(find.text('Lock in guess'));
      await tester.pump();
      await tester.tap(
        find.text(photo == 0 ? 'Next photo' : 'Blow the final whistle'),
      );
      await tester.pump();
    }

    expect(find.text('Full time'), findsOneWidget);
    expect(
      find.text(
        "That's all 2 photos for 2026-12-12. Come back tomorrow for a fresh round.",
      ),
      findsOneWidget,
    );
    expect(find.text('Lock in guess'), findsNothing);
  });

  testWidgets('offers a retry after a failure', (tester) async {
    final repository = FakeRepository([
      const NetworkFailure('down'),
      fakeRound,
    ]);
    await _pumpApp(tester, repository);

    expect(find.textContaining("Can't reach the game server"), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Photo 1 of 2'), findsOneWidget);
  });
}
