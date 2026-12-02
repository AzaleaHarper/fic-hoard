import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/core/discover.dart';
import 'package:fic_hoard/core/hoard.dart';
import 'package:fic_hoard/core/session.dart';
import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// From this width the places join the bar along the top; under it they are
/// along the bottom, where a thumb reaches.
const _wide = 720.0;

/// Names the bar of places, wherever it is, for whoever looks for it.
const _barKey = Key('places');

/// The widest a column of reading gets.
const _column = 760.0;

/// What is around every screen of a reader who is signed in: the app's name,
/// the way to hoard a fic, and the four places. It holds the reader's
/// hoard for the screens inside it, from signing in to signing out.
class AppShell extends StatefulWidget {
  const new({required this.place, super.key});

  final StatefulNavigationShell place;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final Hoard _hoard;
  late final Discover _discover;
  final _folds = Folds();

  @override
  void initState() {
    super.initState();
    final session = context.read<Session>();
    _hoard = Hoard(
      api: session.api!,
      store: session.store,
      now: context.read<Now>(),
      onSignedOut: session.signedOutElsewhere,
      // What is suggested comes from the shelves: when they change, it is
      // fetched again at the next visit to Discover.
      onChanged: () => _discover.shelvesChanged(),
    );
    _discover = Discover(
      api: session.api!,
      hoard: _hoard,
      onSignedOut: session.signedOutElsewhere,
    );
    unawaited(_hoard.load());
  }

  @override
  void dispose() {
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
        Provider<Folds>.value(value: _folds),
      ],
      child: Builder(
        builder: (context) {
          final news = context.select<Hoard, int>((hoard) => hoard.news.length);
          return Scaffold(
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _TopBar(
                    places: wide ? places : null,
                    open: open,
                    news: news,
                    onOpen: _open,
                  ),
                  Expanded(child: widget.place),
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
  });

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
    return Material(
      color: colors.brand,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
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
            if (places == null)
              // On a phone the name gives way before the button does: large
              // print, or a long translation, shortens it and breaks nothing.
              Expanded(child: name)
            else ...[
              name,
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
        horizontal: math.max(16, (box.maxWidth - _column) / 2),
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

/// A place whose screen has not been built in this app yet.
class ComingPage extends StatelessWidget {
  const new({required this.title, this.children = const [], super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return PlaceBody(
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        ),
        const SizedBox(height: 8),
        Text(words.comingSoon),
        ...children,
      ],
    );
  }
}
