import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/my_account.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// From this width the places join the bar along the top; under it they are
/// along the bottom, where a thumb reaches.
const _wide = 720.0;

/// Names the bar of places, wherever it is, for whoever looks for it.
const _barKey = Key('places');

/// The widest a column of reading gets.
const placeColumn = 760.0;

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
  final _folds = Folds();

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
      fics: server,
      hoard: _hoard,
      onSignedOut: session.signedOutElsewhere,
    );
    _mine = MyAccount(account: server, server: server.server, session: session);
    unawaited(_hoard.load());
    WidgetsBinding.instance.addObserver(this);
    _read = context.read<ReaderClosed>()..addListener(_afterReading);
  }

  late final ReaderClosed _read;

  // Back from reading a fic on its site: what was read there is fetched,
  // as it is when the reader comes back from another app.
  void _afterReading() {
    _looked = _now();
    unawaited(_hoard.refresh());
  }

  // The reader has come back to the app (another tab, another app, the
  // phone unlocked): what they read elsewhere meanwhile is fetched, without
  // a word, and what they are looking at stays until it is in.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = _now();
    if (now.difference(_looked) < _away) return;
    _looked = now;
    unawaited(_hoard.refresh());
    unawaited(context.read<Session>().refreshAccount());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _read.removeListener(_afterReading);
    _mine.dispose();
    _discover.dispose();
    _hoard.dispose();
    super.dispose();
  }

  // Pressing the place that is open goes back to its first screen.
  void _open(int index) => widget.place.goBranch(
    index,
    initialLocation: index == widget.place.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final places = [
      (words.tabHome, Icons.home_outlined),
      (words.tabDiscover, Icons.auto_awesome_outlined),
      (words.tabHoard, Icons.local_library_outlined),
      (words.tabAccount, Icons.person_outline),
    ];
    final wide = MediaQuery.sizeOf(context).width >= _wide;
    final open = widget.place.currentIndex;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<Hoard>.value(value: _hoard),
        ChangeNotifierProvider<Discover>.value(value: _discover),
        ChangeNotifierProvider<MyAccount>.value(value: _mine),
        Provider<Folds>.value(value: _folds),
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
            _ => words.tabHome,
          };
          return Title(
            title: words.pageTitle(page),
            color: Theme.of(context).colorScheme.primary,
            child: Scaffold(
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _TopBar(
                      places: wide ? places : null,
                      open: open,
                      news: news,
                      onOpen: _open,
                      onHome: () => context.go('/'),
                    ),
                    Expanded(
                      // On a page, what is written can be selected and
                      // copied: a title to search for, a writer's name.
                      child: context.read<Session>().choosesServer
                          ? widget.place
                          : SelectionArea(child: widget.place),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: wide
                  ? null
                  : _BottomBar(
                      key: _barKey,
                      places: places,
                      open: open,
                      news: news,
                      onOpen: _open,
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
    return NavigationBarTheme(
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
      child: NavigationBar(
        selectedIndex: open,
        onDestinationSelected: onOpen,
        destinations: [
          for (final (index, (name, icon)) in places.indexed)
            NavigationDestination(
              icon: index == 0 && news > 0
                  ? _NewsDot(news: news, words: words, child: Icon(icon))
                  : Icon(icon),
              label: name,
            ),
        ],
      ),
    );
  }
}

/// The count of fics with something new, on the corner of Home.
class _NewsDot extends StatelessWidget {
  const new({required this.news, required this.words, required this.child});

  final int news;
  final AppLocalizations words;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge(
    backgroundColor: HoardColors.of(context).warn,
    textColor: HoardColors.of(context).brand,
    label: Text('$news', semanticsLabel: words.tabHomeNews(news)),
    child: child,
  );
}

class _TopBar extends StatelessWidget {
  const new({
    required this.places,
    required this.open,
    required this.news,
    required this.onOpen,
    required this.onHome,
  });

  /// Goes to the first screen: what pressing an app's name does on the web.
  final VoidCallback onHome;

  /// The places, when they are up here (a wide window). Null on a phone.
  final List<_Place>? places;
  final int open;
  final int news;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final places = this.places;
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
    final home = Tooltip(
      message: words.goHome,
      child: InkWell(
        onTap: onHome,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(width: 10),
              Flexible(child: name),
            ],
          ),
        ),
      ),
    );
    return Material(
      color: colors.brand,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
              const SizedBox(width: 12),
              Row(
                key: _barKey,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (index, (name, icon)) in places.indexed)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: _TopTab(
                        name: name,
                        icon: icon,
                        open: index == open,
                        news: index == 0 ? news : 0,
                        onOpen: () => onOpen(index),
                      ),
                    ),
                ],
              ),
              const Spacer(),
            ],
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => showAddDialog(context),
              icon: const Icon(Icons.add, size: 20),
              label: Text(words.hoardAFic),
            ),
          ],
        ),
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
  });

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
    final picture = Icon(icon, size: 20, color: colors.onBrand);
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
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (news > 0)
                    _NewsDot(news: news, words: words, child: picture)
                  else
                    picture,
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

/// What a place shows: one column that scrolls, no wider than is good to
/// read, in the middle of a wide window. Only what is near the screen is
/// built: a hoard can be hundreds of fics.
class PlaceBody extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: math.max(16, (box.maxWidth - placeColumn) / 2),
        vertical: 18,
      ),
      itemCount: children.length,
      itemBuilder: (context, index) => children[index],
    ),
  );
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
        Semantics(
          header: true,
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
