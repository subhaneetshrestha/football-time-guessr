import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/attribution.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/attribution_line.dart';
import 'package:football_time_guessr/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _credit = 'Photo by Artist 1 · ';
const _linkLabel = "Licence CC BY-SA 4.0. Opens the photo's source page.";

/// Pumps the credit for a photo whose source page is [sourceUrl]. Returns
/// the URLs the line asked to open, each answered with [opens].
Future<List<Uri>> _pumpCredit(
  WidgetTester tester, {
  String sourceUrl = 'https://example.test/file/1',
  bool opens = true,
  bool settled = true,
}) async {
  final opened = <Uri>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: AttributionLine(
          attribution: Attribution(
            artist: 'Artist 1',
            license: 'CC BY-SA 4.0',
            sourceUrl: sourceUrl,
          ),
          settled: settled,
          openUrl: (url) async {
            opened.add(url);
            return opens;
          },
        ),
      ),
    ),
  );
  return opened;
}

void main() {
  testWidgets('tapping the licence opens the source page', (tester) async {
    final opened = await _pumpCredit(tester);

    expect(find.textContaining(_credit), findsOneWidget);
    await tester.tapOnText(find.textRange.ofSubstring('BY-SA'));

    expect(opened, [Uri.parse('https://example.test/file/1')]);
  });

  testWidgets('tapping the artist opens nothing', (tester) async {
    final opened = await _pumpCredit(tester);

    await tester.tapOnText(find.textRange.ofSubstring('Photo'));

    expect(opened, isEmpty);
  });

  testWidgets('a screen reader hears the licence as a link and can open it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final opened = await _pumpCredit(tester);

    expect(
      find.semantics.byLabel(_linkLabel).evaluate().single,
      isSemantics(isLink: true, hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel(_linkLabel));

    expect(opened, [Uri.parse('https://example.test/file/1')]);
    semantics.dispose();
  });

  testWidgets('says so when no app could open the page', (tester) async {
    await _pumpCredit(tester, opens: false);

    await tester.tapOnText(find.textRange.ofSubstring('BY-SA'));
    await tester.pump();

    expect(find.text("Couldn't open the link."), findsOneWidget);
  });

  testWidgets('while guessing the licence is plain text, not a link', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final opened = await _pumpCredit(tester, settled: false);

    expect(find.textContaining(_credit), findsOneWidget);
    expect(find.semantics.byLabel(_linkLabel), findsNothing);
    await tester.tapOnText(find.textRange.ofSubstring('BY-SA'));

    expect(opened, isEmpty);
    semantics.dispose();
  });

  testWidgets('a source that is not a web page is plain text', (tester) async {
    final semantics = tester.ensureSemantics();
    final opened = await _pumpCredit(tester, sourceUrl: 'intent://evil');

    expect(find.textContaining(_credit), findsOneWidget);
    expect(find.semantics.byLabel(_linkLabel), findsNothing);
    await tester.tapOnText(find.textRange.ofSubstring('BY-SA'));

    expect(opened, isEmpty);
    semantics.dispose();
  });
}
