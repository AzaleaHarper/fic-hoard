import 'package:fic_hoard/core/discover.dart';
import 'package:fic_hoard/core/pick_file.dart';
import 'package:fic_hoard/core/save_file.dart';
import 'package:fic_hoard/core/session.dart';
import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/account/account_page.dart';
import 'package:fic_hoard/presentation/account/import_page.dart';
import 'package:fic_hoard/presentation/account/people_page.dart';
import 'package:fic_hoard/presentation/account/privacy_page.dart';
import 'package:fic_hoard/presentation/discover/discover_page.dart';
import 'package:fic_hoard/presentation/hoard/hoard_page.dart';
import 'package:fic_hoard/presentation/home/home_page.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:fic_hoard/presentation/start/server_page.dart';
import 'package:fic_hoard/presentation/start/sign_in_page.dart';
import 'package:fic_hoard/presentation/start/start_page.dart';
import 'package:fic_hoard/presentation/start/unreachable_page.dart';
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
GoRouter buildRouter(Session session, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: session,
    redirect: (context, state) {
      final here = state.uri.path;
      final front = Front.forStage(session.stage);
      if (front == null) {
        // The addresses these had before they were parts of Account.
        if (here == '/import') return importPath;
        if (here == '/people') return peoplePath;
        if (here == Front.privacy) return privacyPath;
        return Front.all.contains(here) ? '/' : null;
      }
      if (here == front) return null;
      // Someone deciding whether to make an account can read what is kept
      // about them first.
      if (here == Front.privacy && session.stage == SessionStage.signedOut) {
        return null;
      }
      // An invite link (/?invite=CODE) keeps its code on the way to the
      // sign-in screen.
      final invite = state.uri.queryParameters['invite'];
      return Uri(
        path: front,
        queryParameters: invite == null ? null : {'invite': invite},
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
      StatefulShellRoute.indexedStack(
        builder: (_, _, place) => AppShell(place: place),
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
          _place('/hoard', (_) => const HoardPage()),
          _place(
            '/account',
            (_) => const AccountPage(),
            within: [
              GoRoute(path: 'import', builder: (_, _) => const ImportPage()),
              GoRoute(path: 'people', builder: (_, _) => const PeoplePage()),
              GoRoute(path: 'privacy', builder: (_, _) => const PrivacyPage()),
            ],
          ),
        ],
      ),
    ],
  );
}

StatefulShellBranch _place(
  String path,
  Widget Function(AppLocalizations words) screen, {
  List<RouteBase> within = const [],
}) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      builder: (context, _) => screen(AppLocalizations.of(context)),
      routes: within,
    ),
  ],
);

/// Where a reading list kept somewhere else is brought in.
const importPath = '/account/import';
const peoplePath = '/account/people';
const privacyPath = '/account/privacy';

/// Fic Hoard: the same app on Android, on iOS and in a browser.
class FicHoardApp extends StatefulWidget {
  const new({
    required this.session,
    required this.openLink,
    required this.pickFile,
    this.saveFile,
    this.now = DateTime.now,
    this.initialLocation = '/',
    super.key,
  });

  /// Which server, and who is signed in. Started by whoever made it.
  final Session session;

  /// Opens a fic on its site.
  final OpenLink openLink;

  /// Lets the reader choose a file of theirs.
  final PickFile pickFile;

  /// Saves a file where the reader will find it. Null on a device where
  /// the app cannot.
  final SaveFile? saveFile;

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
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<Session>.value(value: widget.session),
        Provider<OpenLink>.value(value: widget.openLink),
        Provider<PickFile>.value(value: widget.pickFile),
        Provider<SaveFile?>.value(value: widget.saveFile),
        Provider<Now>.value(value: widget.now),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        routerConfig: _router,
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
