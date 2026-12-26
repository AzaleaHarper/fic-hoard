import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/my_account.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard/my_reading.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/application/offline/shelf_keeper.dart';
import 'package:fic_hoard/application/updates/check_device.dart';
import 'package:fic_hoard/application/updates/update_checks.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/account/import_page.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/clear_of_notice.dart';
import 'package:fic_hoard/presentation/shared/focus_ring.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/main_part.dart';
import 'package:fic_hoard/presentation/shared/seen_stops.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// From this width the places join the bar along the top; under it they are
/// along the bottom, where a thumb reaches.
const _wide = 720.0;

/// In a window lower than this (a phone on its side, a browser zoomed in
/// a lot) they are in the bar along the top however narrow it is: two bars
/// would leave half of it for the screen itself.
const _short = 480.0;

/// Names the bar of places, wherever it is, for whoever looks for it.
const _barKey = Key('places');

/// The widest a column of reading gets.
const placeColumn = 760.0;

/// From this width a list of cards is two side by side.
const twoColumnsFrom = 1000.0;

/// The widest a place with cards two side by side gets.
const _twoColumns = 1240.0;

/// One card of a list: in a wide window, two that follow one another are
/// shown side by side (the first on the left), and everything else in the
/// place keeps the width of one column.
///
/// Tab goes through all that is in one card before it goes on to the next.
/// (Left to the framework it goes by where things are drawn, line by line:
/// with two cards side by side that is a title, the title beside it, a
/// button of the second card, a button of the first.)
class PlaceCard extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => SeenStops(child: child);
}

/// What is around every screen of a reader who is signed in: the app's name,
/// the way to hoard a fic, and the four places. It holds the reader's
/// hoard for the screens inside it, from signing in to signing out.
class AppShell extends StatefulWidget {
  const new({required this.place, required this.at, super.key});

  final StatefulNavigationShell place;

  /// The address of the screen that is showing.
  final String at;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  /// A reader who looks away for less than this is not looked up again.
  static const _away = Duration(seconds: 5);

  late final Now _now;

  // When the hoard was last asked for.
  late DateTime _looked;
  late final Hoard _hoard;
  late final Discover _discover;
  late final MyAccount _mine;
  late final People _people;
  late final MyReading _reading;
  final _folds = Folds();
  final _importing = ImportDraft();

  // Where the keyboard starts on every screen: at the top, on the app's
  // name, as on any page of the web. (Left to itself it would start
  // inside the screen, and come to the places only after the whole of a
  // long list.)
  final _first = FocusNode(debugLabel: 'the app’s name');

  // What holds a selection of text takes the keyboard when something is
  // selected (to copy it), and is not a stop on the way through a screen.
  final _selecting = FocusNode(
    skipTraversal: true,
    debugLabel: 'what is selected',
  );

  KeyEventResult _fromTheTop(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.tab ||
        HardwareKeyboard.instance.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    // Only while the keyboard is on nothing yet: on the screen as a
    // whole, not on something in it.
    if (FocusManager.instance.primaryFocus is! FocusScopeNode) {
      return KeyEventResult.ignored;
    }
    _first.requestFocus();
    return KeyEventResult.handled;
  }

  final _drafts = Drafts();

  // The places the reader came through to the one that is open, oldest
  // first: where the phone's Back goes, one at a time, before it leaves
  // the app.
  final _before = <int>[];
  var _goingBack = false;

  // Told when the reader goes to a place, presses the place that is
  // open, or the app's name while at Home: the screen goes to its top.
  final _toTop = _Asked();

  @override
  void didUpdateWidget(AppShell old) {
    super.didUpdateWidget(old);
    final from = old.place.currentIndex;
    if (from == widget.place.currentIndex) return;
    // A place is gone to at its top, as in the app before this one: once
    // it is the one showing. (And the hoard with all that has arrived.)
    _hoard.catchUp();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _toTop.ask();
    });
    if (_goingBack) {
      _goingBack = false;
    } else {
      _before.add(from);
      // (Far more than anyone steps back through.)
      if (_before.length > 50) _before.removeAt(0);
    }
  }

  void _back() {
    if (_before.isEmpty) return;
    _goingBack = true;
    // As it was left, not at its first screen.
    widget.place.goBranch(_before.removeLast());
  }

  @override
  void initState() {
    super.initState();
    final session = context.read<Session>();
    _now = context.read<Now>();
    _looked = _now();
    // One server, asked by each for its own part of what it can do.
    final server = session.api!;
    _hoard = Hoard(
      fics: server,
      steering: server,
      catalogue: server,
      store: session.store,
      now: context.read<Now>(),
      onSignedOut: session.signedOutElsewhere,
      // What is suggested comes from the shelves: when they change, it is
      // fetched again at the next visit to Discover.
      onChanged: () => _discover.shelvesChanged(),
    );
    _discover = Discover(
      catalogue: server,
      steering: server,
      savedSearches: server,
      fics: server,
      hoard: _hoard,
      onSignedOut: session.signedOutElsewhere,
      lister: context.read<SiteLister?>(),
      names: server,
      store: session.store,
    );
    _mine = MyAccount(account: server, server: server.server, session: session);
    _people = People(people: server, session: session);
    _reading = MyReading(
      log: server,
      fics: server,
      session: session,
      now: context.read<Now>(),
    );
    // On a phone that keeps fics for reading offline: the Reading shelf
    // kept downloaded, where the reader chose that, each time the hoard
    // is fetched.
    if (context.read<OfflineDevice?>() case final offline?) {
      final keeper = ShelfKeeper(
        store: session.store,
        downloads: offline.downloads,
        onWifi: offline.onWifi,
        online: offline.online,
        now: context.read<Now>(),
      );
      _keeper = keeper;
      void look() => unawaited(keeper.look(_hoard.entries));
      _hoard.addListener(look);
      keeper.addListener(look);
      unawaited(keeper.load());
    }
    // On a phone that checks the reader's fics while the app is closed: what
    // they chose, and the notification they press.
    if (context.read<ReaderDevice?>()?.checks case final device?) {
      final checks = UpdateChecks(store: session.store, device: device);
      _checks = checks;
      unawaited(checks.load());
      void tapped() => unawaited(_takeTapped(device));
      device.listen(
        onTapped: tapped,
        // (Made by the app itself, being open: what it found is shown.)
        onChecked: () {
          if (!mounted) return;
          unawaited(checks.look());
          unawaited(_hoard.refresh());
        },
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => tapped());
    }
    // What was read in downloaded fics with no connection is told the
    // server once the hoard is in from it; and what the hoard says of
    // each downloaded fic is kept, for reading it with no connection.
    if ((context.read<Outbox?>(), context.read<OfflineDevice?>()) case (
      final outbox?,
      final offline?,
    )) {
      List<Entry>? told;
      var copies = 0;
      var sending = false;
      Future<void> tell() async {
        final entries = _hoard.entries;
        // (Whose hoard it is: nobody's while they are being signed out.)
        final reader = session.account?.username;
        // (Again when the hoard has changed, or a download has come.)
        final kept = offline.downloads.copies.length;
        if (entries == null ||
            reader == null ||
            (identical(entries, told) && kept == copies)) {
          return;
        }
        told = entries;
        copies = kept;
        await outbox.remember(
          reader,
          entries,
          (fic) => offline.downloads.copyOf(fic) != null,
        );
        if (!outbox.holding || sending) return;
        sending = true;
        try {
          if (await outbox.send(server)) await _hoard.refresh();
        } finally {
          sending = false;
        }
      }

      void heard() => unawaited(tell());
      _hoard.addListener(heard);
      offline.downloads.addListener(heard);
      _stopTelling = () => offline.downloads.removeListener(heard);
    }
    unawaited(_hoard.load());
    WidgetsBinding.instance.addObserver(this);
    _read = context.read<ReaderClosed>()..addListener(_afterReading);
  }

  late final ReaderClosed _read;
  ShelfKeeper? _keeper;
  UpdateChecks? _checks;

  // A notification of new chapters was pressed: the hoard, with its fics on
  // top.
  Future<void> _takeTapped(CheckDevice device) async {
    final fics = await device.takeTapped();
    if (fics == null || !mounted) return;
    _hoard.putOnTop(fics);
    context.go('/hoard');
    _toTop.ask();
    unawaited(_hoard.refresh());
  }

  void Function()? _stopTelling;

  // Back from reading a fic on its site: what was read there is fetched,
  // as it is when the reader comes back from another app.
  void _afterReading() {
    _looked = _now();
    unawaited(_hoard.refresh());
  }

  // The reader has come back to the app (another tab, another app, the
  // phone unlocked): what they read elsewhere meanwhile is fetched, and the
  // searches they saved (on another device too), without a word, and what
  // they are looking at stays until it is in.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = _now();
    if (now.difference(_looked) < _away) return;
    _looked = now;
    unawaited(_hoard.refresh());
    unawaited(context.read<Session>().refreshAccount());
    unawaited(_discover.refreshSaved());
    unawaited(_checks?.look());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _read.removeListener(_afterReading);
    _mine.dispose();
    _people.dispose();
    _reading.dispose();
    _first.dispose();
    _selecting.dispose();
    _discover.dispose();
    _stopTelling?.call();
    _keeper?.dispose();
    _checks?.dispose();
    _hoard.dispose();
    _toTop.dispose();
    super.dispose();
  }

  // Pressing the place that is open goes back to its first screen, and to
  // the top of it.
  void _open(int index) {
    final again = index == widget.place.currentIndex;
    widget.place.goBranch(index, initialLocation: again);
    if (again) {
      _hoard.catchUp();
      _toTop.ask();
    }
  }

  // The app's name is the way Home; at Home, the way to its top.
  void _home() {
    if (widget.at == '/') _toTop.ask();
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final places = [
      (words.tabHome, Icons.home_outlined),
      (words.tabDiscover, Icons.auto_awesome_outlined),
      (words.tabHoard, Icons.local_library_outlined),
      (words.tabAccount, Icons.person_outline),
    ];
    final window = MediaQuery.sizeOf(context);
    final wide = window.width >= _wide;
    final onTop = wide || window.height < _short;
    // (A wide window has no room for them side by side in large print.)
    final close =
        window.width <
        math.max(_wide, MediaQuery.textScalerOf(context).scale(16) * 40);
    final open = widget.place.currentIndex;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<Hoard>.value(value: _hoard),
        ChangeNotifierProvider<Discover>.value(value: _discover),
        ChangeNotifierProvider<MyAccount>.value(value: _mine),
        ChangeNotifierProvider<People>.value(value: _people),
        ChangeNotifierProvider<MyReading>.value(value: _reading),
        Provider<Folds>.value(value: _folds),
        if (_keeper case final keeper?)
          ChangeNotifierProvider<ShelfKeeper>.value(value: keeper),
        if (_checks case final checks?)
          ChangeNotifierProvider<UpdateChecks>.value(value: checks),
        Provider<ImportDraft>.value(value: _importing),
        Provider<Drafts>.value(value: _drafts),
      ],
      child: Builder(
        builder: (context) {
          final news = context.select<Hoard, int>((hoard) => hoard.news.length);
          // What the browser's tab (and a phone's list of open apps) says.
          final page = switch (widget.at) {
            '/discover' => words.tabDiscover,
            '/discover/browse' => words.titleBrowse,
            '/hoard' || sharePath => words.hoardTitle,
            '/account' => words.tabAccount,
            importPath => words.importTitle,
            peoplePath => words.titlePeople,
            privacyPath => words.privacyTitle,
            readingPath => words.readingTitle,
            _ => words.tabHome,
          };
          return Title(
            title: words.pageTitle(page),
            color: Theme.of(context).colorScheme.primary,
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: _fromTheTop,
              child: Scaffold(
                body: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _TopBar(
                        places: onTop ? places : null,
                        close: close,
                        open: open,
                        news: news,
                        onOpen: _open,
                        onHome: _home,
                        first: _first,
                      ),
                      Expanded(
                        // What is written can be selected and copied: a
                        // title to search for, a writer's name.
                        child: _Around(
                          mayGoBack: _before.isNotEmpty,
                          back: _back,
                          toTop: _toTop,
                          // The screen itself, as a screen reader's "main":
                          // the one landmark to jump to past the places.
                          child: MainPart(
                            child: SelectionArea(
                              focusNode: _selecting,
                              child: widget.place,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                bottomNavigationBar: onTop
                    ? null
                    : _BottomBar(
                        key: _barKey,
                        places: places,
                        open: open,
                        news: news,
                        onOpen: _open,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

typedef _Place = (String name, IconData icon);

class _BottomBar extends StatelessWidget {
  const new({
    required this.places,
    required this.open,
    required this.news,
    required this.onOpen,
    super.key,
  });

  final List<_Place> places;
  final int open;

  /// How many fics have something new: said on Home.
  final int news;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    return OnBrand(
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: colors.brand,
          indicatorColor: colors.onBrand,
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? colors.brand
                  : colors.onBrand,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: colors.onBrand,
              fontSize: 13,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w400,
            ),
          ),
        ),
        child: Semantics(
          role: SemanticsRole.navigation,
          container: true,
          explicitChildNodes: true,
          label: words.navMain,
          child: NavigationBar(
            selectedIndex: open,
            onDestinationSelected: onOpen,
            destinations: [
              for (final (index, (name, icon)) in places.indexed)
                PlaceLink(
                  _addresses[index],
                  child: NavigationDestination(
                    icon: index == 0 && news > 0
                        ? _NewsDot(news: news, words: words, child: Icon(icon))
                        : Icon(icon),
                    label: name,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Where each place is, in the order they are shown.
const _addresses = ['/', '/discover', '/hoard', '/account'];

/// The count of fics with something new, on the corner of Home.
class _NewsDot extends StatelessWidget {
  const new({required this.news, required this.words, required this.child});

  final int news;
  final AppLocalizations words;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = HoardColors.of(context);
    return Badge(
      backgroundColor: colors.warn,
      // Light on the light scheme's dark rust, dark on the dark scheme's
      // amber: readable on either (5.9:1, 8.2:1).
      textColor:
          ThemeData.estimateBrightnessForColor(colors.warn) == Brightness.dark
          ? colors.onBrand
          : colors.brand,
      label: Text('$news', semanticsLabel: words.tabHomeNews(news)),
      child: child,
    );
  }
}

class _TopBar extends StatelessWidget {
  const new({
    required this.places,
    required this.open,
    required this.news,
    required this.onOpen,
    required this.onHome,
    required this.first,
    this.close = false,
  });

  /// True where the places are up here in a narrow window (a low one),
  /// or in print too large for them in this one:
  /// each has its name under its picture, the app's name is its picture
  /// alone, and "Hoard a fic" is a plus.
  final bool close;

  /// Goes to the first screen: what pressing an app's name does on the web.
  final VoidCallback onHome;

  /// Where the keyboard starts: on the app's name.
  final FocusNode first;

  /// The places, when they are up here (a wide window, or a low one). Null
  /// on a phone held upright.
  final List<_Place>? places;
  final int open;
  final int news;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final places = this.places;
    final close = this.close && places != null;
    final name = Text(
      words.appName,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.fade,
      style: TextStyle(
        color: colors.onBrand,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
    // The app's name is the heading over every screen's own: the one of
    // the first level. The heading is a thing of its own around the link,
    // which stays one: told as both at once, a browser makes of it a
    // heading that leads nowhere.
    final home = Semantics(
      container: true,
      explicitChildNodes: true,
      headingLevel: 1,
      child: PlaceLink(
        '/',
        // One thing to a screen reader, of its own: left to itself, its
        // name and its press are taken for the whole screen's.
        child: Semantics(
          container: true,
          // What comes up over it is what pressing it does: told after
          // its name, and not as the first words of the name.
          label: close ? words.appName : null,
          hint: words.goHome,
          child: Tooltip(
            message: words.goHome,
            excludeFromSemantics: true,
            child: InkWell(
              focusNode: first,
              onTap: onHome,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/icon.png',
                        width: 34,
                        height: 34,
                        excludeFromSemantics: true,
                      ),
                    ),
                    if (!close) ...[
                      const SizedBox(width: 10),
                      Flexible(child: name),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return OnBrand(
      child: Material(
        color: colors.brand,
        child: Padding(
          padding: close
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
              : const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              if (places == null)
                // On a phone the name gives way before the button does: large
                // print, or a long translation, shortens it and breaks nothing.
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: home),
                )
              else ...[
                home,
                SizedBox(width: close ? 0 : 12),
                if (close)
                  Expanded(child: _tabs(words, places))
                else ...[
                  _tabs(words, places),
                  const Spacer(),
                ],
              ],
              SizedBox(width: close ? 4 : 12),
              if (close)
                IconButton.filled(
                  onPressed: () => showAddDialog(context),
                  tooltip: words.hoardAFic,
                  icon: const Icon(Icons.add),
                )
              else
                FilledButton.icon(
                  onPressed: () => showAddDialog(context),
                  icon: const Icon(Icons.add, size: 20),
                  label: Text(words.hoardAFic),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs(AppLocalizations words, List<_Place> places) {
    Widget tab(int index, _Place place) {
      final (name, icon) = place;
      final link = PlaceLink(
        _addresses[index],
        child: _TopTab(
          name: name,
          icon: icon,
          open: index == open,
          news: index == 0 ? news : 0,
          onOpen: () => onOpen(index),
          under: close,
        ),
      );
      return close
          ? Expanded(child: link)
          : Padding(padding: const EdgeInsets.only(left: 4), child: link);
    }

    return Semantics(
      role: SemanticsRole.navigation,
      container: true,
      explicitChildNodes: true,
      label: words.navMain,
      child: Row(
        key: _barKey,
        mainAxisSize: close ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final (index, place) in places.indexed) tab(index, place),
        ],
      ),
    );
  }
}

class _TopTab extends StatelessWidget {
  const new({
    required this.name,
    required this.icon,
    required this.open,
    required this.news,
    required this.onOpen,
    this.under = false,
  });

  /// True where the name goes under the picture, for want of width.
  final bool under;

  final String name;
  final IconData icon;
  final bool open;
  final int news;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    // (Under its name's place it is as large as in the bar along the
    // bottom: the count of news is then beside it and not over it.)
    final picture = Icon(icon, size: under ? 24 : 20, color: colors.onBrand);
    return Semantics(
      button: true,
      selected: open,
      child: Material(
        color: open ? colors.onBrand.withValues(alpha: 0.15) : null,
        type: open ? MaterialType.canvas : MaterialType.transparency,
        shape: shape,
        child: InkWell(
          onTap: onOpen,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: under ? 1 : 14),
              child: Flex(
                direction: under ? Axis.vertical : Axis.horizontal,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (news > 0)
                    _NewsDot(news: news, words: words, child: picture)
                  else
                    picture,
                  if (under)
                    // (As large as there is room for: large print does not
                    // cut the name off.)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name,
                        maxLines: 1,
                        style: TextStyle(
                          color: colors.onBrand,
                          fontSize: 13,
                          fontWeight: open ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    )
                  else ...[
                    const SizedBox(width: 8),
                    Text(
                      name,
                      style: TextStyle(
                        color: colors.onBrand,
                        fontSize: 15,
                        fontWeight: open ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which folded-away parts of the screens the reader has opened (a card's
/// "Manage", the hoard's filters). Kept here, above the screens, so that
/// scrolling a card away and back, or the card moving in its list, does not
/// fold it shut.
class Folds {
  final _open = <String>{};

  bool isOpen(String fold) => _open.contains(fold);

  // Called by the fold itself, which has already redrawn.
  void set(String fold, bool open) =>
      open ? _open.add(fold) : _open.remove(fold);
}

/// What the reader has typed and not yet saved, by what it is about. A
/// long list draws only the cards near the part showing, and a card that
/// is drawn again starts again: what was half typed into it is kept here
/// meanwhile, for as long as the reader is signed in.
class Drafts {
  final _typed = <String, String>{};

  String? of(String about) => _typed[about];

  /// Keeps [typed], or forgets it when it is null: saved, or as it was.
  void keep(String about, String? typed) =>
      typed == null ? _typed.remove(about) : _typed[about] = typed;
}

/// Something asked for by a press, which has no more to say than that it
/// was asked.
class _Asked extends ChangeNotifier {
  void ask() => notifyListeners();
}

/// What the shell gives the screens inside it: whether the phone's Back
/// has a place to go back to, and when to go back to the top.
class _Around extends InheritedWidget {
  const new({
    required this.mayGoBack,
    required this.back,
    required this.toTop,
    required super.child,
  });

  final bool mayGoBack;
  final VoidCallback back;
  final Listenable toTop;

  @override
  bool updateShouldNotify(_Around old) => mayGoBack != old.mayGoBack;
}

/// The first screen of a place. The phone's Back, with nothing more to
/// close on it, goes to the place the reader was in before, and from
/// there to the one before that: the way they came. Only from the place
/// they started in does it leave the app.
class PlaceRoot extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final around = context.dependOnInheritedWidgetOfExactType<_Around>();
    return PopScope<void>(
      canPop: !(around?.mayGoBack ?? false),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) around?.back();
      },
      child: child,
    );
  }
}

/// What a place shows: one column that scrolls, no wider than is good to
/// read, in the middle of a wide window. Only what is near the screen is
/// built: a hoard can be hundreds of fics.
class PlaceBody extends StatefulWidget {
  const new({
    required this.children,
    this.cards = false,
    this.pinned,
    super.key,
  });

  final List<Widget> children;

  /// A line that stays at the top of the place while its list scrolls
  /// under it: it tells of something the list does not show yet. How tall
  /// it is is known before it is drawn, so that when it comes or goes
  /// while the list is scrolled, nothing of the list moves on the screen.
  final PreferredSizeWidget? pinned;

  /// Sends the list of the place that [context] is in to its top.
  static void toTop(BuildContext context) =>
      context.findAncestorStateOfType<_PlaceBodyState>()?._goToTop();

  /// Whether this place lists cards ([PlaceCard]): in a wide window it is
  /// as wide as two of them side by side. Said by the place, not read off
  /// what it shows: a search that finds nothing does not change how wide
  /// it is, nor take the box being typed in from under the keys.
  final bool cards;

  @override
  State<PlaceBody> createState() => _PlaceBodyState();
}

class _PlaceBodyState extends State<PlaceBody> {
  final _scroll = ScrollController();
  Listenable? _toTop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final toTop = context.getInheritedWidgetOfExactType<_Around>()?.toTop;
    if (toTop == _toTop) return;
    _toTop?.removeListener(_top);
    _toTop = toTop?..addListener(_top);
  }

  // Asked of every place at once; only the one that is showing moves.
  void _top() {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _goToTop();
  }

  void _goToTop() {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(0);
    // A list whose rows have just changed places finds out while it is
    // drawn how far up its first row is, and moves itself by what it had
    // guessed wrong: it is at its top once that is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients && _scroll.offset != 0) {
        _scroll.jumpTo(0);
      }
    });
  }

  @override
  void didUpdateWidget(PlaceBody old) {
    super.didUpdateWidget(old);
    final by =
        (widget.pinned?.preferredSize.height ?? 0) -
        (old.pinned?.preferredSize.height ?? 0);
    if (by == 0 || !_scroll.hasClients) return;
    // The list is as much shorter (or taller) at its top as the line over
    // it is tall. Scrolled by as much, it shows what it showed, where it
    // showed it. (At its top it starts under the line.)
    final position = _scroll.position;
    if (position.pixels <= 0) return;
    position.correctBy(math.max(by, -position.pixels));
  }

  @override
  void dispose() {
    _toTop?.removeListener(_top);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // (Only a place of cards: any other keeps its one column in the
      // middle.)
      final paired = widget.cards && box.maxWidth >= twoColumnsFrom;
      final column = paired ? _twoColumns : placeColumn;
      final rows = _named(paired ? _paired(widget.children) : widget.children);
      final places = {for (final (index, row) in rows.indexed) row.key!: index};
      final double aside = math.max(16, (box.maxWidth - column) / 2);
      final pinned = widget.pinned;
      // (Always the two of them, the line and the list, though the line is
      // mostly nothing: the list is the same list when a line comes.)
      return Column(
        children: [
          if (pinned == null)
            const SizedBox.shrink()
          else
            Padding(
              padding: EdgeInsets.symmetric(horizontal: aside),
              child: SizedBox(
                width: double.infinity,
                height: pinned.preferredSize.height,
                child: pinned,
              ),
            ),
          Expanded(
            child: ScrollsWithKeys(
              controller: _scroll,
              child: ListView.builder(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  aside,
                  18,
                  aside,
                  // (And room for a notice along the bottom, while one
                  // shows to someone on a keyboard.)
                  18 + ClearOfNotice.roomIn(context),
                ),
                itemCount: rows.length,
                // A row that is still there after a change is found where
                // it now is, and goes on as it was: one added above it
                // does not take the box being typed in from under the keys.
                findChildIndexCallback: (key) => places[key],
                itemBuilder: (context, index) => rows[index],
              ),
            ),
          ),
        ],
      );
    },
  );

  /// Each row with a name of its own, which the list knows it by. Without
  /// one a row is known by where it is, and whatever comes to that place
  /// is taken for it: a row put where a button was just pressed was kept
  /// as that button is, in being though far off the screen and never laid
  /// out. A row with no key is named for what it is and which of those it
  /// is ("the second section").
  ///
  /// What a row shows is built when the row is laid out, and only then. A
  /// row can be in being without being on the screen or near it (the box
  /// being typed in, scrolled away from; a row found again far from where
  /// it was): it builds nothing new there. So the end of a list, which
  /// fetches more by being built, is not built by being moved; and no
  /// words come to be that were never laid out (what lets words be chosen
  /// and copied asks each of them where on the screen it is).
  static List<Widget> _named(List<Widget> rows) {
    final seen = <Key>{};
    final counted = <Type, int>{};
    Key nameOf(Widget row) {
      if (row.key case final key? when key is! GlobalKey && seen.add(key)) {
        return key;
      }
      final nth = counted.update(
        row.runtimeType,
        (count) => count + 1,
        ifAbsent: () => 0,
      );
      final key = ValueKey((row.runtimeType, nth));
      seen.add(key);
      return key;
    }

    return [
      for (final row in rows)
        KeyedSubtree(
          key: nameOf(row),
          child: LayoutBuilder(builder: (context, _) => row),
        ),
    ];
  }

  /// Cards two to a row; all else no wider than one column, at the start.
  static List<Widget> _paired(List<Widget> children) {
    final rows = <Widget>[];
    for (var at = 0; at < children.length; at++) {
      final one = children[at];
      if (one is! PlaceCard) {
        rows.add(
          Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: placeColumn),
              // As wide as that column, as it is where there is one.
              child: SizedBox(width: double.infinity, child: one),
            ),
          ),
        );
        continue;
      }
      final next = at + 1 < children.length ? children[at + 1] : null;
      final two = next is PlaceCard ? next : null;
      if (two != null) at++;
      rows.add(
        Row(
          key: one.key == null ? null : ValueKey(('pair', one.key)),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: one),
            const SizedBox(width: 16),
            // (The last alone keeps a card's width, not the row's.)
            Expanded(child: two ?? const SizedBox.shrink()),
          ],
        ),
      );
    }
    return rows;
  }
}

/// The name of a part of a screen, with (sometimes) the one thing to do to
/// all of it beside it.
class SectionHeading extends StatelessWidget {
  const new(this.text, {this.action, super.key});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Wrap(
      spacing: 12,
      runSpacing: 6,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ScreenHeading(
          2,
          child: Text(text, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?action,
      ],
    ),
  );
}

/// Shown in place of a screen about the hoard while the hoard is on its
/// way, or when it could not be fetched.
class HoardNotReady extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final hoard = context.watch<Hoard>();
    final problem = hoard.problem;
    if (problem == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return PlaceBody(
      children: [
        Problem('${words.loadFailed} ${failureText(words, problem)}'),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton(
            onPressed: hoard.loading ? null : hoard.load,
            child: Text(words.unreachableRetry),
          ),
        ),
      ],
    );
  }
}
