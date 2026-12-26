import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/old_shell.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/application/opened_links.dart';
import 'package:fic_hoard/application/shared_links.dart';
import 'package:fic_hoard/application/updates/update_checks.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/discover/discover_page.dart';
import 'package:fic_hoard/presentation/discover/found_card.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_hoard.dart';

/// The sizes the app is tested at: a phone, and a wide window (a browser,
/// a tablet on its side).
const devices = {'phone': Size(412, 914), 'wide': Size(1280, 800)};

/// Makes the test's screen the size of [device]. Called before the app is
/// started; without it a test has Flutter's own 800 by 600.
void useDevice(String device, {double pixelRatio = 1}) {
  final view =
      TestWidgetsFlutterBinding.ensureInitialized()
            .platformDispatcher
            .implicitView!
        ..devicePixelRatio = pixelRatio
        ..physicalSize = devices[device]! * pixelRatio;
  addTearDown(view.reset);
}

/// The bar the four places are in: along the bottom of a phone, along the
/// top of a wide window.
final Finder placesBar = find.byKey(const Key('places'));

/// The names on the four places, in their order.
const placeNames = ['Home', 'Discover', 'Hoard', 'Account'];

/// What says [message] over itself, to a pointer resting on it or to the
/// keyboard walked to it. (`find.byTooltip` goes by what a screen reader
/// is told of a thing: something with a name of its own, as the app's
/// name has, is not told what comes up over it as part of that name.)
Finder tipped(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);

/// The place called [name], in the bar.
Finder placeCalled(String name) =>
    find.descendant(of: placesBar, matching: find.text(name));

/// Expects [name] to be the place that is open, and said to be: marked as
/// the selected one for a screen reader, and no other.
void expectOpenPlace(WidgetTester tester, String name) {
  for (final place in placeNames) {
    expect(
      tester.getSemantics(placeCalled(place)),
      isSemantics(isSelected: place == name),
      reason: '$place is ${place == name ? '' : 'not '}the open place',
    );
  }
}

/// Every address the app has opened outside itself since it was started.
final opened = <String>[];

/// The address the tests' phone has for its server.
const phoneServer = 'https://hoard.example';

/// What a phone that has been signed in as [username] has kept.
MemoryStore signedInPhone(FakeHoard hoard, {String username = 'reader'}) =>
    MemoryStore({
      StoreKey.server: phoneServer,
      StoreKey.token: hoard.join(username),
    });

/// What a phone that has chosen its server, and no more, has kept.
MemoryStore phoneWithServer() => MemoryStore({StoreKey.server: phoneServer});

/// Starts the whole app as a reader's device would, against [hoard].
///
/// [store] is what the device kept from before (nothing: a first start).
/// [pickFile] is the file the reader chooses when asked for one.
/// [inBrowser] is the app as a page of its server. With [started] false
/// the app is shown before it has heard from its server; [whenStarted]
/// happens once it has, before anything is shown.
///
/// The stand-in server answers without a clock and without a network, so
/// when this completes, and after every `pumpAndSettle` that follows a
/// press, everything the app asked has been answered and drawn.
Future<Session> pumpApp(
  WidgetTester tester, {
  FakeHoard? hoard,
  AppStore? store,
  String location = '/',
  bool inBrowser = false,
  bool started = true,
  void Function()? whenStarted,
  PickFile? pickFile,
  SaveFile? saveFile,
  SharedLinks? shares,
  OpenedLinks? links,
  ReaderDevice? reader,
  String? version,
  OpenLink? openLink,
  RealLink? realLinks,
  OldShell? oldShell,
}) async {
  final server = hoard ?? FakeHoard();
  final session = Session(
    store: store ?? MemoryStore(),
    connect: (address) => server.client(server: address),
    home: inBrowser ? Uri.parse(phoneServer) : null,
  );
  // (As the app is put together: downloads are the reader's before the
  // session first asks the server anything.)
  reader?.offline?.belongsTo(session);
  if (reader?.checks case final checks?) UpdateChecks.belongTo(session, checks);
  if (started) await session.start();
  whenStarted?.call();
  opened.clear();
  // A press that lands on something else (a message lying over the button,
  // a button off the screen) is a failed test, not a warning.
  WidgetController.hitTestWarningShouldBeFatal = true;
  // A test that starts the app a second time gets a new app, as a device
  // would: nothing of the first is left on the screen.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    FicHoardApp(
      session: session,
      initialLocation: location,
      now: () => server.now,
      openLink: openLink ?? (address) async => opened.add('$address'),
      links: realLinks,
      version: version,
      oldShell: oldShell,
      // A reader who chooses no file, unless the test says which.
      pickFile: pickFile ?? () async => null,
      // A phone, which has nowhere to save a file, unless the test says.
      saveFile: saveFile,
      sharedLinks: shares,
      openedLinks: links,
      // A device with no reader (a browser), unless the test has one.
      reader: reader,
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

/// The address the app is at: what a browser shows for it.
String addressOf(WidgetTester tester) =>
    '${_router(tester).routerDelegate.currentConfiguration.uri}';

/// Sends the app to [address], as a link to it pressed somewhere does.
void goTo(WidgetTester tester, String address) => _router(tester).go(address);

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first));

/// Types [text] into the box labelled [label].
Future<void> typeInto(WidgetTester tester, String label, String text) async {
  final box = find.widgetWithText(TextField, label);
  await reveal(tester, box);
  await tester.enterText(box, text);
}

/// Unfolds Browse's filters, if they are folded.
Future<void> openFilters(WidgetTester tester) async {
  if (find.text('Rating').evaluate().isNotEmpty) return;
  await pressOn(tester, find.textContaining(RegExp('^Filters')));
}

/// Browse's one line about a search of the sites: how many fics came, and
/// how many of the places searched had trouble or were not asked. It
/// opens what each place said.
Finder sitesLine() => find.ancestor(
  of: find.textContaining(
    RegExp(r'^(Nothing shown yet|[\d,]+ fics?)( · .*)?$'),
  ),
  matching: find.byType(TextButton),
);

/// Opens what each place searched said, under [sitesLine], if it is not
/// open.
Future<void> openSites(WidgetTester tester) async {
  await reveal(tester, sitesLine());
  final open = find.descendant(
    of: sitesLine(),
    matching: find.byIcon(Icons.expand_less),
  );
  if (open.evaluate().isEmpty) await pressOn(tester, sitesLine());
}

/// Presses the thing that says [text], and waits for all that follows.
Future<void> press(WidgetTester tester, String text) =>
    pressOn(tester, find.text(text));

/// Moves the screen at [position] down by [by] (up, when it is less than
/// nothing). True when it moved at all: a loop that looks through a screen
/// stops when this is false, so that looking always ends.
///
/// The screen is moved directly, not by a drag: a drag that lands on a box
/// of text scrolls the box, and the screen stays where it is.
Future<bool> _scroll(
  WidgetTester tester,
  ScrollPosition position,
  double by,
) async {
  final before = position.pixels;
  position.jumpTo((before + by).clamp(0, position.maxScrollExtent).toDouble());
  await tester.pumpAndSettle();
  return position.pixels != before;
}

/// Presses [target], scrolling to it first if it is further up or down
/// the screen, and waits for all that follows.
Future<void> pressOn(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  if (target.hitTestable().evaluate().isEmpty) {
    // On the screen but under something (a message along the bottom): the
    // reader scrolls it clear.
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Lets [count] seconds pass, on the server's clock and the screen's
/// together, a second at a time, then lets the screen settle.
Future<void> passSeconds(
  WidgetTester tester,
  FakeHoard hoard,
  int count,
) async {
  for (var second = 0; second < count; second++) {
    hoard.now = hoard.now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pumpAndSettle();
}

/// Moves the test's clock on a frame at a time until [done] holds, then
/// lets the screen settle. Fails, naming [what], if it never comes.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() done,
  String what, {
  int frames = 400,
}) async {
  for (var frame = 0; frame < frames && !done(); frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'never came: $what');
  await tester.pumpAndSettle();
}

/// Has the reader look away from the app and back (another app, the phone
/// locked), with [hoard]'s clock some minutes on: it is on the way back
/// that the app asks what happened somewhere else meanwhile.
Future<void> lookAwayAndBack(WidgetTester tester, FakeHoard hoard) async {
  // (Each step a phone takes on the way out of an app and back into it.)
  const away = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  away.forEach(tester.binding.handleAppLifecycleStateChanged);
  hoard.now = hoard.now.add(const Duration(minutes: 3));
  [
    ...away.reversed.skip(1),
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await tester.pumpAndSettle();
}

/// Scrolls the screen, as little as it takes, until all of [target] is on
/// it: what a reader does before pressing something further up or down.
Future<void> reveal(WidgetTester tester, Finder target) async {
  // The screens build only what is near the part showing, so something
  // far off is looked for by scrolling: up to the top, then down to the
  // bottom, stopping where it turns up.
  if (target.evaluate().isEmpty) {
    final screen = find.byType(Scrollable).first;
    final position = tester.state<ScrollableState>(screen).position;
    while (target.evaluate().isEmpty && position.pixels > 0) {
      if (!await _scroll(tester, position, -300)) break;
    }
    while (target.evaluate().isEmpty &&
        position.pixels < position.maxScrollExtent) {
      if (!await _scroll(tester, position, 300)) break;
    }
  }
  final context = tester.element(target);
  for (final policy in [
    ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    ScrollPositionAlignmentPolicy.keepVisibleAtStart,
  ]) {
    await Scrollable.ensureVisible(context, alignmentPolicy: policy);
  }
  await tester.pumpAndSettle();
}

/// How far down the screen has been scrolled.
double scrolledTo(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

/// How far down the whole of the screen [target] is (not the part of the
/// screen that is showing), scrolling to it first if it is further up or
/// down: what is higher on the screen has the smaller number.
Future<double> depthOf(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  return scrolledTo(tester) + tester.getTopLeft(target).dy;
}

/// The box labelled [label] as it is being typed in: the same one for as
/// long as the screen has not put another in its place.
EditableTextState typingIn(WidgetTester tester, String label) =>
    tester.state<EditableTextState>(
      find.descendant(
        of: find.widgetWithText(TextField, label),
        matching: find.byType(EditableText),
      ),
    );

/// Expects a screen reader to be told [label] somewhere on the screen,
/// scrolling to it first if it is further up or down.
Future<void> expectSaid(WidgetTester tester, Pattern label) async {
  final said = find.bySemanticsLabel(label);
  await reveal(tester, said);
  expect(said, findsOneWidget);
}

/// Expects the screen to say [text] somewhere, scrolling to it first if it
/// is further up or down.
Future<void> expectShown(WidgetTester tester, String text) async {
  await reveal(tester, find.text(text));
  expect(find.text(text), findsOneWidget);
}

/// The shelf called [name] in the row of shelves on the hoard screen.
Finder shelfChip(String name) => find.descendant(
  of: find.byType(ChoiceChip),
  matching: find.textContaining(RegExp('^$name  ')),
);

/// The card of the fic called [title].
Finder cardOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(FicCard));

/// What says [text] on the card of the fic called [title].
Finder onCard(String title, String text) =>
    find.descendant(of: cardOf(title), matching: find.text(text));

/// Opens the "More" row of the card of the fic called [title]: what is
/// not on the card itself is under it.
Future<void> openMore(WidgetTester tester, String title) =>
    pressOn(tester, onCard(title, 'More'));

/// Chooses [option] in the list named [label] (inside [within], when there
/// is more than one such list on the screen).
Future<void> choose(
  WidgetTester tester,
  String label,
  String option, {
  Finder? within,
}) async {
  final named = find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((widget) => widget is Choice),
  );
  final list = find.descendant(
    of: within == null ? named : find.descendant(of: within, matching: named),
    matching: find.byWidgetPredicate((widget) => widget is DropdownButton),
  );
  await pressOn(tester, list);
  // The list is open: the option in it is the last thing saying so (the
  // first may be the closed list showing what is chosen now).
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

/// The titles of the fic cards on the screen, top to bottom.
List<String> cardTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<FicCard>(find.byType(FicCard)))
    card.entry.work.title,
];

/// The card of the fic called [title] in one of Discover's lists.
Finder foundCardOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(FoundCard));

/// What says [text] on the card of the fic called [title] in Discover.
Finder onFound(String title, String text) =>
    find.descendant(of: foundCardOf(title), matching: find.text(text));

/// The titles of the fics Discover is showing, top to bottom: read as a
/// reader reads them, from the top of the screen down to its end (the
/// screen builds only what is near what is shown). Each stretch scrolled is
/// waited out, and with it any page the end of the list asks for.
Future<List<String>> foundTitles(WidgetTester tester) =>
    _readDown<FoundCard>(tester, (card) => card.item.work.title);

/// The titles of every fic card of the hoard that is shown, top to bottom,
/// read from the top of the screen down to its end.
Future<List<String>> allCardTitles(WidgetTester tester) =>
    _readDown<FicCard>(tester, (card) => card.entry.work.title);

Future<List<String>> _readDown<T extends Widget>(
  WidgetTester tester,
  String Function(T card) title,
) async {
  final screen = find.byType(Scrollable).first;
  final position = tester.state<ScrollableState>(screen).position;
  while (position.pixels > 0) {
    if (!await _scroll(tester, position, -300)) break;
  }
  final titles = <String>[];
  void read() {
    for (final card in tester.widgetList<T>(find.byType(T))) {
      if (!titles.contains(title(card))) titles.add(title(card));
    }
  }

  read();
  while (position.pixels < position.maxScrollExtent) {
    if (!await _scroll(tester, position, 300)) break;
    read();
  }
  return titles;
}

/// Types [text] into Browse's search box, and waits as long as the box
/// does before it asks, and then for the answer.
Future<void> searchCatalogue(WidgetTester tester, String text) async {
  await typeInto(tester, 'Search the catalogue', text);
  await tester.pump(searchPause);
  await tester.pumpAndSettle();
}

/// The part of a screen named [title].
Finder sectionCalled(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(Section));

/// What says [text] in the part of a screen named [title].
Finder inSection(String title, String text) =>
    find.descendant(of: sectionCalled(title), matching: find.text(text));

/// The things listed in the part of a screen named [title], top to
/// bottom: what each is called, and what is said about it.
List<(String, String)> listed(WidgetTester tester, String title) => [
  for (final row in tester.widgetList<Column>(
    find.descendant(
      of: sectionCalled(title),
      matching: find.byKey(const Key('listed')),
    ),
  ))
    ((row.children[0] as Text).data!, (row.children[1] as Quiet).text),
];

/// The thing called [name] in a list.
Finder listedCalled(String name) =>
    find.descendant(of: find.byType(Listed), matching: find.text(name));

/// What says [text] beside the thing called [name] in a list.
Finder besideListed(String name, String text) => find.descendant(
  of: find.ancestor(of: find.text(name), matching: find.byType(Listed)),
  matching: find.text(text),
);

/// Expects [what] to be nowhere on the screen, top to bottom: a screen
/// builds only what is near the part showing, so all of it is looked
/// through.
Future<void> expectNowhere(WidgetTester tester, Finder what) async {
  final screen = find.byType(Scrollable).first;
  final position = tester.state<ScrollableState>(screen).position;
  while (position.pixels > 0) {
    if (!await _scroll(tester, position, -300)) break;
  }
  expect(what, findsNothing);
  while (position.pixels < position.maxScrollExtent) {
    if (!await _scroll(tester, position, 300)) break;
    expect(what, findsNothing);
  }
}

/// Stands in for the device's clipboard: everything the app copies from
/// now on, oldest first. With [refuses], copying fails as it does where a
/// browser will not allow it.
List<String> useClipboard(WidgetTester tester, {bool refuses = false}) {
  final copied = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.setData') return null;
      if (refuses) throw PlatformException(code: 'refused');
      copied.add((call.arguments as Map)['text'] as String);
      return null;
    });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

/// Another app's "Share", with Fic Hoard chosen: what the device then holds
/// for the app, as the app's Android code keeps it.
/// The links a phone hands the app to open, standing in for Android.
class FakeLinks implements OpenedLinks {
  new([this._waiting]);

  String? _waiting;
  void Function()? _onOpened;

  /// Opens [link] with the app while it is open.
  void open(String link) {
    _waiting = link;
    _onOpened?.call();
  }

  @override
  Future<String?> take() async {
    final link = _waiting;
    _waiting = null;
    return link;
  }

  @override
  void listen(void Function() onOpened) => _onOpened = onOpened;

  /// How often the app was put behind the one a link came from.
  int wentBack = 0;

  @override
  Future<void> goBack() async => wentBack++;
}

class FakeShares implements SharedLinks {
  new([this._waiting]);

  String? _waiting;
  void Function()? _onShared;

  /// Shares [text] to the app while it is open.
  void share(String text) {
    _waiting = text;
    _onShared?.call();
  }

  @override
  Future<String?> take() async {
    final text = _waiting;
    _waiting = null;
    return text;
  }

  @override
  void listen(void Function() onShared) => _onShared = onShared;
}
