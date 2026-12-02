import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/start/start_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every address the app has. On the web these are the page's own addresses.
GoRouter buildRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [GoRoute(path: '/', builder: (context, state) => const StartPage())],
);

/// Fic Hoard: the same app on Android, on iOS and in a browser.
class FicHoardApp extends StatefulWidget {
  const new({super.key, this.router});

  /// The router to use. Tests pass their own, to start somewhere.
  final GoRouter? router;

  @override
  State<FicHoardApp> createState() => _FicHoardAppState();
}

class _FicHoardAppState extends State<FicHoardApp> {
  late final GoRouter _router = widget.router ?? buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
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
    );
  }
}
