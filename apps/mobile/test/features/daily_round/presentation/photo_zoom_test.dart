import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/photo_viewer.dart';

import '../../../support/fake_map_surface.dart';
import '../../../support/pump_app.dart';

Finder get _viewer => find.byType(PhotoViewer);

Future<void> _doubleTap(WidgetTester tester) async {
  final at = tester.getCenter(_viewer.first);
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(at);
  await tester.pump(kDoubleTapTimeout);
}

Future<void> _pinchOut(WidgetTester tester) async {
  final center = tester.getCenter(_viewer.first);
  final left = await tester.startGesture(center - const Offset(10, 0));
  final right = await tester.startGesture(center + const Offset(10, 0));
  await tester.pump();
  for (var step = 1; step <= 10; step++) {
    await left.moveTo(center - Offset(10.0 + 15 * step, 0));
    await right.moveTo(center + Offset(10.0 + 15 * step, 0));
    await tester.pump();
  }
  await left.up();
  await right.up();
  await tester.pump(kDoubleTapTimeout);
}

/// Runs a page transition to its end. The round's countdown repaints until the
/// guess ends, so the screen never settles and pumpAndSettle would time out.
Future<void> _pumpRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('starts unzoomed with the whole photo and a pinch hint', (
    tester,
  ) async {
    await pumpRound(tester);

    expect(find.text('Pinch to zoom'), findsOneWidget);
    expect(find.text('Reset'), findsNothing);
    expect(find.text('Full screen'), findsOneWidget);
  });

  testWidgets('pinching zooms, never past 400%, and Reset restores it', (
    tester,
  ) async {
    await pumpRound(tester);

    await _pinchOut(tester);

    expect(find.text('400%'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Pinch to zoom'), findsNothing);

    await tester.tap(find.text('Reset'));
    await tester.pump();

    expect(find.text('Reset'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Pinch to zoom'), findsOneWidget);
  });

  testWidgets('double-tapping zooms in and a second double-tap resets', (
    tester,
  ) async {
    await pumpRound(tester);

    await _doubleTap(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('250%'), findsOneWidget);

    await _doubleTap(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Reset'), findsNothing);
  });

  testWidgets('dragging a zoomed photo cannot pull it out of the frame', (
    tester,
  ) async {
    await pumpRound(tester);
    await _pinchOut(tester);
    final frame = tester.getRect(_viewer.first);

    await tester.dragFrom(frame.center, const Offset(2000, 2000));
    await tester.pump(kDoubleTapTimeout);

    final photo = tester.getRect(find.byType(Image).first);
    expect(photo.left, lessThanOrEqualTo(frame.left + 0.5));
    expect(photo.top, lessThanOrEqualTo(frame.top + 0.5));
    expect(photo.right, greaterThanOrEqualTo(frame.right - 0.5));
    expect(photo.bottom, greaterThanOrEqualTo(frame.bottom - 0.5));
  });

  testWidgets('a new photo starts unzoomed', (tester) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    await _doubleTap(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('250%'), findsOneWidget);

    await map.tap(tester);
    await tester.tap(find.text('Lock in guess'));
    await tester.pump();
    await tester.tap(find.text('Next photo'));
    await tester.pump();

    expect(find.text('Photo 2 of 2'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('Full screen opens the photo unzoomed and Exit returns', (
    tester,
  ) async {
    await pumpRound(tester);
    await _doubleTap(tester);
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Full screen'));
    await _pumpRoute(tester);

    expect(find.text('Exit full screen'), findsOneWidget);
    expect(find.text('Full screen'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Pinch to zoom'), findsOneWidget);

    await tester.tap(find.text('Exit full screen'));
    await _pumpRoute(tester);

    expect(find.text('Exit full screen'), findsNothing);
    expect(find.text('Full screen'), findsOneWidget);
  });

  testWidgets('system back leaves full screen', (tester) async {
    await pumpRound(tester);
    await tester.tap(find.text('Full screen'));
    await _pumpRoute(tester);

    await tester.binding.handlePopRoute();
    await _pumpRoute(tester);

    expect(find.text('Exit full screen'), findsNothing);
    expect(find.text('Photo 1 of 2'), findsOneWidget);
  });
}
