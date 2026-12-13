import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_settings.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_time.dart';

import '../../../support/fake_reminders.dart';
import '../../../support/pump_app.dart';

const _enable = 'Remind me at 9:00 AM';

/// Plays both photos of the fake round to reach the full-time view.
Future<void> _finishRound(WidgetTester tester) async {
  for (var photo = 0; photo < 2; photo++) {
    await tester.tap(find.bySemanticsLabel(mapLabel));
    await tester.pump();
    await tester.tap(find.text('Lock in guess'));
    await tester.pump();
    await tester.tap(
      find.text(photo == 0 ? 'Next photo' : 'Blow the final whistle'),
    );
    await tester.pump();
  }
  await tester.pump();
}

void main() {
  late FakeScheduler scheduler;
  late FakeReminderStore store;

  Future<void> pumpFinishedRound(
    WidgetTester tester, {
    bool grant = true,
    ReminderSettings settings = const RemindersNotAsked(),
  }) async {
    scheduler = FakeScheduler(grantPermission: grant);
    store = FakeReminderStore(settings: settings);
    await pumpRound(
      tester,
      reminders: fakeReminderController(scheduler: scheduler, store: store),
    );
    await _finishRound(tester);
  }

  testWidgets('offers the reminder without asking for permission', (
    tester,
  ) async {
    await pumpFinishedRound(tester);

    expect(find.text('Full time'), findsOneWidget);
    expect(find.text('Remind me when the next round is ready'), findsOneWidget);
    expect(find.bySemanticsLabel(_enable), findsOneWidget);
    expect(scheduler.permissionRequests, 0);
    expect(scheduler.scheduled, isEmpty);
    expect(store.lastFinished, DateTime.utc(2026, 12, 12));
  });

  testWidgets('enabling asks permission, then shows the time with controls', (
    tester,
  ) async {
    await pumpFinishedRound(tester);

    await tester.tap(find.text(_enable));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1);
    expect(store.settings, isA<RemindersOn>());
    // Today's round is finished, so a week from now minus that one.
    expect(scheduler.scheduled, hasLength(6));
    expect(find.text(_enable), findsNothing);
    expect(find.text('9:00 AM'), findsOneWidget);
    expect(find.bySemanticsLabel('Daily reminder at 9:00 AM'), findsOneWidget);
    expect(find.text('Change time'), findsOneWidget);
  });

  testWidgets('a denied permission says so and leaves reminders off', (
    tester,
  ) async {
    await pumpFinishedRound(tester, grant: false);

    await tester.tap(find.text(_enable));
    await tester.pumpAndSettle();

    expect(store.settings, isA<RemindersOff>());
    expect(scheduler.scheduled, isEmpty);
    expect(find.textContaining('Notifications are blocked'), findsOneWidget);
    expect(find.text('Change time'), findsOneWidget);
  });

  testWidgets('the switch turns reminders off and on again', (tester) async {
    await pumpFinishedRound(
      tester,
      settings: RemindersOn(ReminderTime(hour: 18, minute: 30)),
    );
    await tester.pumpAndSettle();
    expect(find.text('6:30 PM'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Daily reminder at 6:30 PM'));
    await tester.pumpAndSettle();
    expect(store.settings, isA<RemindersOff>());
    expect(scheduler.scheduled, isEmpty);

    await tester.tap(find.bySemanticsLabel('Daily reminder at 6:30 PM'));
    await tester.pumpAndSettle();
    expect(store.settings, isA<RemindersOn>());
    expect(scheduler.scheduled, isNotEmpty);
  });

  testWidgets('Change time opens the time picker at the current time', (
    tester,
  ) async {
    await pumpFinishedRound(
      tester,
      settings: RemindersOn(ReminderTime(hour: 18, minute: 30)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change time'));
    await tester.pumpAndSettle();

    expect(find.text('Reminder time'), findsOneWidget);
    expect(find.text('6'), findsWidgets);
    expect(find.text('30'), findsWidgets);
  });
}
