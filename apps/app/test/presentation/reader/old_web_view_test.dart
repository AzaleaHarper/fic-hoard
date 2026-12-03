// The reader on a phone whose own means of showing a web page is too old
// to read a fic site's page with: said, with the way to update it, in
// place of a page that would load and never come to anything.

import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/old_web_view_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/pump_reader.dart';

const _said =
    'Fic Hoard cannot open a fic on this phone as it is. It shows a fic '
    "site's pages with a part of Android called Android System WebView, "
    'and this phone has version 69 of it. Version 105 or newer is needed. '
    'Update it, then try again.';

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late FakePhone phone;
  late Uri page;

  setUpAll(loadReaderFonts);

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    stockCatalogue(hoard);
    phone = FakePhone()
      ..webView = const WebViewPart(
        package: 'com.google.android.webview',
        version: 69,
      );
    page = ao3Chapter(longWay, 4);
    phone.site.put(
      page,
      storyPage(longWay, here: 4),
      chapter: chapterOf(longWay, 4),
    );
  });

  /// Time passes, the page being looked at once a second as it does.
  Future<void> seconds(WidgetTester tester, int count) async {
    for (var second = 0; second < count; second++) {
      hoard.now = hoard.now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  }

  /// Opens the fic from its card on the hoard.
  Future<void> open(WidgetTester tester) async {
    phone.site.put(
      Uri.parse('https://archiveofourown.org/works/1234567/navigate#chapter-4'),
      OtherPage(forward: page),
    );
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/hoard',
      reader: phone.reader,
    );
    await pressOn(
      tester,
      onCard('The Long Way Round', 'Continue at chapter 4'),
    );
  }

  testWidgets('a fic opened says what the phone has, what is needed and '
      'what to update, and no page of the site is opened to wait on', (
    tester,
  ) async {
    await open(tester);

    expect(find.text(_said), findsOneWidget);
    expect(find.text('Update Android System WebView'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Loading…'), findsNothing);
    expect(find.byType(ChapterView), findsNothing);
    expect(phone.windows, 0);
    expect(phone.site.looks, 0);
  });

  testWidgets('"Update Android System WebView" goes to that part in the '
      'phone’s store', (tester) async {
    await open(tester);

    await press(tester, 'Update Android System WebView');

    expect(phone.outside, [
      Uri.parse('market://details?id=com.google.android.webview'),
    ]);
  });

  testWidgets('on a phone where Chrome is what shows a site’s page '
      '(Android 7 to 9), it is Chrome that is named, and Chrome that '
      '"Update Chrome" goes to in the store', (tester) async {
    phone.webView = const WebViewPart(
      package: 'com.android.chrome',
      version: 69,
    );
    await open(tester);

    expect(
      find.text(
        'Fic Hoard cannot open a fic on this phone as it is. On this phone '
        "it shows a fic site's pages with Chrome, and this phone has "
        'version 69 of it. Version 105 or newer is needed. Update Chrome, '
        'then try again.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Android System WebView'), findsNothing);

    await press(tester, 'Update Chrome');

    expect(phone.outside, [
      Uri.parse('market://details?id=com.android.chrome'),
    ]);
  });

  testWidgets('on a phone with no store, to its page on the web', (
    tester,
  ) async {
    phone.refuses = (address) => address.isScheme('market');
    await open(tester);

    await press(tester, 'Update Android System WebView');

    expect(phone.outside, [
      Uri.parse(
        'https://play.google.com/store/apps/details'
        '?id=com.google.android.webview',
      ),
    ]);
  });

  testWidgets('and where nothing opens either, that is said', (tester) async {
    phone.opensNothing = true;
    await open(tester);

    await press(tester, 'Update Android System WebView');

    expect(
      find.text('No app on this device can open that link.'),
      findsOneWidget,
    );
    expect(find.text(_said), findsOneWidget);
  });

  testWidgets('"Try again" with it still old says the same', (tester) async {
    await open(tester);

    await press(tester, 'Try again');

    expect(find.text(_said), findsOneWidget);
    expect(phone.windows, 0);
  });

  testWidgets('"Try again" once it is updated opens the fic', (tester) async {
    await open(tester);
    phone.webView = const WebViewPart(
      package: 'com.android.chrome',
      version: 143,
    );

    await press(tester, 'Try again');
    await seconds(tester, 3);

    expect(find.byType(OldWebViewPage), findsNothing);
    expect(find.byType(ChapterView), findsOneWidget);
    expect(find.text('Chapter 4'), findsOneWidget);
    expect(phone.windows, 1);
  });

  testWidgets('the phone’s Back leaves it, for where the fic was opened '
      'from', (tester) async {
    await open(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(OldWebViewPage), findsNothing);
    expectOpenPlace(tester, 'Hoard');
  });

  testWidgets('and so does "Close reader"', (tester) async {
    await open(tester);

    await press(tester, 'Close reader');

    expect(find.byType(OldWebViewPage), findsNothing);
    expectOpenPlace(tester, 'Hoard');
  });

  testWidgets('a phone that does not say its version is tried', (tester) async {
    phone.webView = const WebViewPart(
      package: 'com.google.android.webview',
      version: 0,
    );

    await open(tester);
    await seconds(tester, 3);

    expect(find.byType(OldWebViewPage), findsNothing);
    expect(find.byType(ChapterView), findsOneWidget);
  });
}
