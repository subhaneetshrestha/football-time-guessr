import 'package:flutter_test/flutter_test.dart';

import '../../../support/pump_app.dart';

void main() {
  testWidgets('a screen reader double-tap on the map drops the pin', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpRound(tester);
    final lockIn = find.bySemanticsLabel('Lock in guess');

    expect(tester.getSemantics(lockIn), isSemantics(isEnabled: false));
    expect(
      tester.getSemantics(find.bySemanticsLabel(mapLabel)),
      isSemantics(isButton: true, hasTapAction: true),
    );

    tester.semantics.tap(find.semantics.byLabel(mapLabel));
    await tester.pump();

    expect(
      find.text('No pin yet. Tap the pitch to drop one, then lock in.'),
      findsNothing,
    );
    expect(
      tester.getSemantics(lockIn),
      isSemantics(isEnabled: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
