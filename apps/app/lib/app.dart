import 'dart:async';

import 'package:fic_hoard/application/account/old_shell.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/application/opened_links.dart';
import 'package:fic_hoard/application/shared_links.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/account/account_page.dart';
import 'package:fic_hoard/presentation/account/import_page.dart';
import 'package:fic_hoard/presentation/account/people_page.dart';
import 'package:fic_hoard/presentation/account/privacy_page.dart';
import 'package:fic_hoard/presentation/account/reading_page.dart';
import 'package:fic_hoard/presentation/discover/discover_page.dart';
import 'package:fic_hoard/presentation/hoard/hoard_page.dart';
import 'package:fic_hoard/presentation/hoard/share_page.dart';
import 'package:fic_hoard/presentation/home/home_page.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:fic_hoard/presentation/reader/reader_page.dart';
import 'package:fic_hoard/presentation/shared/about_app.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/clear_of_notice.dart';
import 'package:fic_hoard/presentation/shared/focus_kept.dart';
import 'package:fic_hoard/presentation/shared/focus_ring.dart';
import 'package:fic_hoard/presentation/shared/focus_tip.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/seen_stops.dart';
import 'package:fic_hoard/presentation/shared/system_bars.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:fic_hoard/presentation/start/server_page.dart';
import 'package:fic_hoard/presentation/start/sign_in_page.dart';
import 'package:fic_hoard/presentation/start/start_page.dart';
import 'package:fic_hoard/presentation/start/unreachable_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The addresses of the screens shown before the reader is in.
abstract final class Front {
  static const start = '/start';
  static const server = '/server';
  static const signIn = '/sign-in';
  static const unreachable = '/unreachable';

  /// The privacy page, for someone not signed in. Signed in, it is a part
  /// of Account.
  static const privacy = '/privacy';

  static const Set<String> all = {start, server, signIn, unreachable};

  /// The one of them [stage] calls for, or null once the reader is in.
  static String? forStage(SessionStage stage) => switch (stage) {
    SessionStage.starting => start,
    SessionStage.needsServer => server,
    SessionStage.signedOut => signIn,
    SessionStage.unreachable => unreachable,
    SessionStage.signedIn => null,
  };
}

/// Every address the app has. On the web these are the page's own
/// addresses. Where the reader is sent follows [session]: nobody reaches
/// the hoard without being signed in, and nobody signed in is left on the
/// sign-in screen.
GoRouter buildRouter(
  Session session, {
  String initialLocation = '/',
  bool canRead = false,
  Future<void> Function()? backOutside,
}) {
  // The last address a reader was in at. When they stop being in (they
  // signed out, or were signed out), that address is where they were, not
  // one that was asked for: whoever signs in next starts at the first
  // screen, not on the last reader's page. Kept as an address and not as
  // "someone has just left": the router asks about the same address more
  // than once, and in no promised order.
  String? lastInside;
  return GoRouter(
    // Where the reader was in the app is kept by the phone while the app
    // is out of its memory, and they come back to it.
    restorationScopeId: 'places',
    initialLocation: initialLocation,
    refreshListenable: session,
    // An address the app does not have (an old bookmark, a mistyped one)
    // is not a dead end: the first screen, as for anyone arriving.
    onException: (_, _, router) => router.go('/'),
    redirect: (context, state) {
      final here = state.uri.path;
      // The reader is for whoever has a fic's page to read, signed in or
      // not (it says so when nothing is kept): where the device has one,
      // and for a fic site's pages only.
      if (here == readPath) {
        return canRead && readTarget(state.uri) != null ? null : '/';
      }
      // A reader who is signed in and whose server does not answer is not
      // turned away from where they are: they are told so there (see
      // [_Places]), and a chapter open over it stays open.
      final front = _waitsWhereTheyAre(session)
          ? null
          : Front.forStage(session.stage);
      if (front == null) {
        if (!Front.all.contains(here)) lastInside = '${state.uri}';
        // The addresses these had before they were parts of Account.
        if (here == '/library') return '/hoard';
        if (here == '/import') return importPath;
        if (here == '/people') return peoplePath;
        if (here == Front.privacy) return privacyPath;
        if (!Front.all.contains(here)) return null;
        // In: on to the address that was asked for before the way in.
        final asked = state.uri.queryParameters['from'];
        if (asked == Front.privacy) return privacyPath;
        return _inside(asked) ?? '/';
      }
      if (here == front) return null;
      // The privacy page, asked for by its own address (a link to it, a
      // bookmark): remembered while the app finds out whether anyone is
      // signed in.
      final privacyAsked =
          here == Front.privacy ||
          (Front.all.contains(here) &&
              state.uri.queryParameters['from'] == Front.privacy);
      // Someone deciding whether to make an account can read what is kept
      // about them first: also while the server does not answer, when it
      // is not a server's answer that is waited for but a decision.
      final mayReadFirst =
          session.stage == SessionStage.signedOut ||
          (session.stage == SessionStage.unreachable && !session.holdsSignIn);
      if (privacyAsked && mayReadFirst) {
        return here == Front.privacy ? null : Front.privacy;
      }
      // Kept on the way through the screens before the reader is in: an
      // invite link's code (/?invite=CODE), and the address that was asked
      // for (a bookmark, a link shared to the app).
      final invite = state.uri.queryParameters['invite'];
      final from = privacyAsked
          ? Front.privacy
          : Front.all.contains(here)
          ? _inside(state.uri.queryParameters['from'])
          : '${state.uri}' == lastInside
          ? null
          : _inside('${state.uri}');
      return Uri(
        path: front,
        queryParameters: {'invite': ?invite, 'from': ?from}.orNull,
      ).toString();
    },
    routes: [
      GoRoute(path: Front.start, builder: (_, _) => const StartPage()),
      GoRoute(path: Front.server, builder: (_, _) => const ServerPage()),
      GoRoute(
        path: Front.signIn,
        builder: (_, state) =>
            SignInPage(invite: state.uri.queryParameters['invite']),
      ),
      GoRoute(
        path: Front.unreachable,
        builder: (_, _) => const UnreachablePage(),
      ),
      GoRoute(path: Front.privacy, builder: (_, _) => const FrontPrivacyPage()),
      GoRoute(
        path: readPath,
        builder: (_, state) => ReaderPage(
          // A page for each address asked for: a second fic opened is a
          // second reader, not the first one told to go elsewhere.
          key: ValueKey(state.uri),
          address: readTarget(state.uri)!,
          copy: state.uri.queryParameters['copy'] == '1',
          // Opened from another app, leaving it is going back to that
          // app: the reader was sent here, and goes back where they were.
          onLeft: state.uri.queryParameters['from'] == _fromOutside
              ? backOutside
              : null,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, state, place) => _Places(
          child: AppShell(place: place, at: state.uri.path),
        ),
        branches: [
          _place('/', (_) => const HomePage()),
          _place(
            '/discover',
            (_) => const DiscoverPage(view: DiscoverView.forYou),
            within: [
              GoRoute(
                path: 'browse',
                builder: (_, _) =>
                    const DiscoverPage(view: DiscoverView.browse),
              ),
            ],
          ),
          _place(
            '/hoard',
            (_) => const HoardPage(),
            beside: [
              // Where a link shared to the app arrives (the web app's
              // share target; a phone's share sheet).
              GoRoute(
                path: sharePath,
                builder: (_, state) =>
                    SharePage(shared: state.uri.queryParameters),
              ),
            ],
          ),
          _place(
            '/account',
            (_) => const AccountPage(),
            within: [
              GoRoute(path: 'import', builder: (_, _) => const ImportPage()),
              GoRoute(path: 'people', builder: (_, _) => const PeoplePage()),
              GoRoute(path: 'privacy', builder: (_, _) => const PrivacyPage()),
              GoRoute(path: 'reading', builder: (_, _) => const ReadingPage()),
            ],
          ),
        ],
      ),
    ],
  );
}

/// True for a reader who is signed in as far as the app knows, and whose
/// server does not answer.
bool _waitsWhereTheyAre(Session session) =>
    session.stage == SessionStage.unreachable && session.holdsSignIn;

/// The app's places; in their stead, while the server of someone signed
/// in does not answer, that it does not, with a way forward. The places
/// come, as they were, when it answers. This is said where the reader is
/// and not at an address of its own: sent elsewhere, what they had open
/// over the places (a chapter, which needs no server to be read) would
/// be closed.
class _Places extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      context.select<Session, bool>(_waitsWhereTheyAre)
      ? const UnreachablePage()
      : child;
}

/// [address] if it is one of the app's own screens for a reader who is
/// in, and worth going back to: never an address outside the app, a
/// screen from before the reader is in, or the first screen (where they
/// are taken anyway).
String? _inside(String? address) {
  if (address == null || !address.startsWith('/')) return null;
  if (address.startsWith('//') || address.contains(r'\')) return null;
  final to = Uri.tryParse(address);
  if (to == null || to.hasAuthority || to.path == '/') return null;
  if (Front.all.contains(to.path) || to.path == Front.privacy) return null;
  return address;
}

extension on Map<String, String> {
  /// Nothing to say is no question mark at the end of the address.
  Map<String, String>? get orNull => isEmpty ? null : this;
}

StatefulShellBranch _place(
  String path,
  Widget Function(AppLocalizations words) screen, {
  List<RouteBase> within = const [],
  List<RouteBase> beside = const [],
}) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      builder: (context, _) =>
          PlaceRoot(child: screen(AppLocalizations.of(context))),
      routes: within,
    ),
    ...beside,
  ],
);

/// Where a fic is read on its own site, inside the app: `/read?url=…`.
const readPath = '/read';

const _fromOutside = 'outside';

/// The address of the reader, opened on [page]. [fromOutside]: by a link
/// pressed in another app, which is where leaving the reader goes back to.
/// [copy]: on the fic's copy downloaded to the phone, not on its site.
String readAddress(Uri page, {bool fromOutside = false, bool copy = false}) =>
    Uri(
      path: readPath,
      queryParameters: {
        'url': '$page',
        if (fromOutside) 'from': _fromOutside,
        if (copy) 'copy': '1',
      },
    ).toString();

/// The page [address] asks the reader for, if it is a fic site's.
Uri? readTarget(Uri address) {
  final to = Uri.tryParse(address.queryParameters['url'] ?? '');
  return to != null && isStorySite(to) ? to : null;
}

/// Where a reading list kept somewhere else is brought in.
const importPath = '/account/import';

/// Where a link shared to the app arrives: `/share?url=…`, or with the
/// link somewhere in `text` or `title`.
const sharePath = '/share';
const peoplePath = '/account/people';
const privacyPath = '/account/privacy';

/// The reader's reading in numbers.
const readingPath = '/account/reading';

/// Fic Hoard: the same app on Android, on iOS and in a browser.
class FicHoardApp extends StatefulWidget {
  const new({
    required this.session,
    required this.openLink,
    required this.pickFile,
    this.links,
    this.saveFile,
    this.sharedLinks,
    this.openedLinks,
    this.reader,
    this.version,
    this.oldShell,
    this.now = DateTime.now,
    this.initialLocation = '/',
    super.key,
  });

  /// The app's version, where it has one of its own (not in a browser).
  final String? version;

  /// Which server, and who is signed in. Started by whoever made it.
  final Session session;

  /// Opens a fic on its site.
  final OpenLink openLink;

  /// Makes links real ones, where there are such things: in a browser.
  final RealLink? links;

  /// Lets the reader choose a file of theirs.
  final PickFile pickFile;

  /// Saves a file where the reader will find it. Null on a device where
  /// the app cannot.
  final SaveFile? saveFile;

  /// What other apps share to this one. Null on a device that delivers a
  /// shared link another way (a browser: as the address `/share`).
  final SharedLinks? sharedLinks;

  /// The links the reader opens with this app instead of a browser. Null
  /// on a device that hands it none.
  final OpenedLinks? openedLinks;

  /// What shows a fic site's page inside the app. Null on a device that
  /// cannot (a browser): a fic opens outside the app there.
  final ReaderDevice? reader;

  /// The Android app before this one, when this app is a page shown
  /// inside it.
  final OldShell? oldShell;

  /// The moment it is.
  final Now now;

  /// Where to open. Tests start somewhere; a device starts at `/`, and a
  /// browser at the address it was given.
  final String initialLocation;

  @override
  State<FicHoardApp> createState() => _FicHoardAppState();
}

class _FicHoardAppState extends State<FicHoardApp> {
  late final GoRouter _router = buildRouter(
    widget.session,
    initialLocation: widget.initialLocation,
    canRead: widget.reader != null,
    backOutside: widget.openedLinks?.goBack,
  );

  /// What was read offline and not yet told the server is one reader's
  /// own: it goes when they sign out, as the rest of what is theirs does
  /// (downloads are forgotten by the session itself, see main). Signed
  /// out by the server, they keep it: the session leaves it on the phone,
  /// and it is read from there again.
  late final VoidCallback _unforget;
  late final VoidCallback _unreread;

  final _read = ReaderClosed();

  /// What was read in downloaded fics with no connection, to tell the
  /// server: on a phone that keeps downloads.
  late final Outbox? _outbox = widget.reader?.offline == null
      ? null
      : Outbox(widget.session.store);
  final _bars = BarsGround();

  /// Opens [address]: a fic site's page in the reader, where the device
  /// has one, and anything else where the device opens such things.
  Future<void> _open(Uri address) async {
    if (widget.reader != null && isStorySite(address)) {
      // Where there is no connection, a fic downloaded to the phone is
      // read from there.
      final offline = widget.reader?.offline;
      final fic = ficAt(address);
      final copy =
          offline != null &&
          fic != null &&
          !isKudosAddress(address) &&
          (offline.downloads.copyOf(fic)?.count ?? 0) > 0 &&
          !await offline.online();
      unawaited(_router.push<void>(readAddress(address, copy: copy)));
      return;
    }
    // (The words for it, looked up before the wait.)
    final messenger = _messenger.currentState;
    final at = _messenger.currentContext;
    final words = at == null ? null : AppLocalizations.of(at);
    try {
      await widget.openLink(address);
    } on PlatformException {
      // Nothing on the device opens such a link: said, not left as a
      // press that did nothing.
      if (messenger == null || words == null) return;
      say(messenger, words.readerNoBrowser, bad: true);
    }
  }

  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // What was shared to open the app, and whatever is shared while it is
    // open, goes where a shared link goes: it is hoarded.
    // The typefaces the reader view carries are others' work, under their
    // licences: shown with the rest, under Account.
    ReaderFonts.license();
    widget.sharedLinks?.listen(_takeShared);
    unawaited(_takeShared());
    // A confirmation belongs to the screen it was earned on: it goes when
    // the reader goes elsewhere.
    _router.routeInformationProvider.addListener(_went);
    _unforget = widget.session.alsoForget(({required byServer}) async {
      if (byServer) {
        _outbox?.reread();
      } else {
        await _outbox?.clear();
      }
    });
    _unreread = widget.session.alsoReread(() => _outbox?.reread());
    // A link to a fic's page opened with the app, to start it or while it
    // is open, is read in it.
    widget.openedLinks?.listen(_takeOpened);
    unawaited(_takeOpened());
  }

  /// Completes once the app's places are on the screen. Until then
  /// nothing goes anywhere: what would be gone to would be put on nothing,
  /// and be gone again when the places come.
  Future<void> _placesThere() async {
    final session = widget.session;
    bool waiting() => session.stage == SessionStage.starting;
    if (waiting()) {
      final known = Completer<void>();
      void look() {
        if (!waiting() && !known.isCompleted) known.complete();
      }

      session.addListener(look);
      await known.future;
      session.removeListener(look);
    }
    // (The places come with the next picture drawn, or the one after:
    // not waited for without end.)
    for (var frames = 0; frames < 120; frames++) {
      if (!mounted) return;
      if (_router.routerDelegate.currentConfiguration.isNotEmpty) return;
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  Future<void> _takeOpened() async {
    await _placesThere();
    if (!mounted) return;
    final link = Uri.tryParse(await widget.openedLinks?.take() ?? '');
    if (link == null || !mounted) return;
    // Only a fic site's page, and only where there is a reader for it:
    // anything else the device handed over is left alone.
    if (widget.reader == null || !isStorySite(link)) return;
    unawaited(_router.push<void>(readAddress(link, fromOutside: true)));
  }

  Future<void> _takeShared() async {
    await _placesThere();
    if (!mounted) return;
    final text = await widget.sharedLinks?.take();
    if (text == null || !mounted) return;
    _router.go(
      Uri(path: sharePath, queryParameters: {'text': text}).toString(),
    );
  }

  void _went() => _messenger.currentState?.clearSnackBars();

  @override
  void dispose() {
    _router.routeInformationProvider.removeListener(_went);
    _unforget();
    _unreread();
    _read.dispose();
    _bars.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<Session>.value(value: widget.session),
        Provider<OpenLink>.value(value: _open),
        Provider<RealLink?>.value(value: widget.links),
        ChangeNotifierProvider<ReaderClosed>.value(value: _read),
        ChangeNotifierProvider<BarsGround>.value(value: _bars),
        if (widget.reader case final reader?)
          Provider<ReaderDevice>.value(value: reader),
        Provider<SiteLister?>.value(value: widget.reader?.lister),
        Provider<OfflineDevice?>.value(value: widget.reader?.offline),
        Provider<Outbox?>.value(value: _outbox),
        if (widget.reader?.offline case final offline?)
          ChangeNotifierProvider<Downloads>.value(value: offline.downloads),
        Provider<PickFile>.value(value: widget.pickFile),
        Provider<SaveFile?>.value(value: widget.saveFile),
        Provider<Now>.value(value: widget.now),
        Provider<AboutApp>.value(
          value: switch (widget.oldShell) {
            // Inside the Android app before this one, what is said of the
            // app is said of that one: it is what the reader has.
            final shell? => AboutApp(
              version: shell.version,
              android: true,
              takesShares: true,
              reads: shell.reads,
              shell: shell,
            ),
            null => AboutApp(
              version: widget.version,
              android:
                  !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
              takesShares: widget.sharedLinks != null,
              reads: widget.reader != null,
            ),
          },
        ),
      ],
      child: MaterialApp.router(
        restorationScopeId: 'app',
        scaffoldMessengerKey: _messenger,
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        routerConfig: _router,
        builder: (context, child) {
          // While the app finds out who is signed in, it shows its name
          // and none of its places. They come once that is known, where
          // the reader was (the phone keeps that while the app is out of
          // its memory): come sooner, they would be turned away at the
          // door, and what was open over them (a chapter) be lost.
          final starting = context.select<Session, bool>(
            (session) => session.stage == SessionStage.starting,
          );
          return SystemBars(
            child: StillWhenAsked(
              child: FocusRing(
                child: FocusTip(
                  child: FocusKept(
                    child: ClearOfNotice(
                      child: SeenStops(
                        child: KeyScroll(
                          child: starting ? const StartPage() : child!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
      ),
    );
  }
}
