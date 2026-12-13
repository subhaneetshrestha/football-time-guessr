import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/guess_duration.dart';

import '../../../support/fake_map_surface.dart';
import '../../../support/pump_app.dart';

const _tick = Duration(milliseconds: 250);

Future<void> _runOut(WidgetTester tester, TestClock clock) async {
  clock.advance(guessDuration);
  await tester.pump(_tick);
}

void main() {
  testWidgets('the countdown follows the clock', (tester) async {
    final clock = TestClock();
    await pumpRound(tester, clock: clock.call);
    expect(find.bySemanticsLabel('40 seconds left'), findsOneWidget);

    clock.advance(const Duration(seconds: 15));
    await tester.pump(_tick);

    expect(find.bySemanticsLabel('25 seconds left'), findsOneWidget);
  });

  testWidgets('when time runs out the guess locks and the answer shows', (
    tester,
  ) async {
    final clock = TestClock();
    final map = FakeMapSurface();
    await pumpRound(tester, clock: clock.call, map: map);
    await map.tap(tester);

    await _runOut(tester, clock);

    expect(find.text("Time's up"), findsOneWidget);
    expect(
      find.text(
        "The whistle went before you locked in. Here's where and when it was.",
      ),
      findsOneWidget,
    );
    expect(find.text('2001 at Venue 1'), findsOneWidget);
    expect(find.text('Secret match title 1'), findsWidgets);
    expect(find.text('Lock in guess'), findsNothing);
    expect(
      find.bySemanticsLabel('World map with your pin and the answer.'),
      findsOneWidget,
    );
    final later = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.add),
    );
    expect(later.onPressed, isNull);
    expect(find.bySemanticsLabel(RegExp(r'seconds left')), findsNothing);
    expect(find.bySemanticsLabel('Answer: 2001'), findsOneWidget);
  });

  testWidgets('a timed-out photo stays put until the player taps Next', (
    tester,
  ) async {
    final clock = TestClock();
    await pumpRound(tester, clock: clock.call);
    await _runOut(tester, clock);

    clock.advance(guessDuration * 5);
    await tester.pump(_tick);
    expect(find.text('Photo 1 of 2'), findsOneWidget);

    await tester.tap(find.text('Next photo'));
    await tester.pump();

    expect(find.text('Photo 2 of 2'), findsOneWidget);
    expect(find.text("Time's up"), findsNothing);
    expect(find.bySemanticsLabel('40 seconds left'), findsOneWidget);
  });

  testWidgets('locking in before time is up shows the plain answer', (
    tester,
  ) async {
    final clock = TestClock();
    final map = FakeMapSurface();
    await pumpRound(tester, clock: clock.call, map: map);
    await map.tap(tester);
    await tester.tap(find.text('Lock in guess'));
    await tester.pump();

    clock.advance(guessDuration * 2);
    await tester.pump(_tick);

    expect(find.text('The answer'), findsOneWidget);
    expect(find.text("Time's up"), findsNothing);
  });

  testWidgets('with reduced motion time still runs out and shows the answer', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final clock = TestClock();
    await pumpRound(tester, clock: clock.call);

    await _runOut(tester, clock);

    expect(find.text("Time's up"), findsOneWidget);
    expect(find.text('2001 at Venue 1'), findsOneWidget);
    expect(find.text('Next photo'), findsOneWidget);
  });

  testWidgets('screen readers get Next as its own button and hear time up', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final clock = TestClock();
    await pumpRound(tester, clock: clock.call);
    await _runOut(tester, clock);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Next photo')),
      matchesSemantics(
        label: 'Next photo',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(
        find.text(
          "The whistle went before you locked in. Here's where and when it was.",
        ),
      ),
      isSemantics(isLiveRegion: true),
    );
    semantics.dispose();
  });
}
