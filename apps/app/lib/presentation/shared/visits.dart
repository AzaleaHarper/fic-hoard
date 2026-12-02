import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// For a screen that fetches when the reader comes to it. Every screen of
/// the app stays in being behind the one shown, so being built happens
/// once: coming back is seen as the address becoming this screen's own.
mixin Visits<T extends StatefulWidget> on State<T> {
  /// The address this screen is at.
  String get path;

  /// The reader has come to this screen: now, or again.
  void visited();

  /// The reader has gone from this screen to another of the app's.
  void left() {}

  bool _here = false;

  late final GoRouterDelegate _route = GoRouter.of(context).routerDelegate;

  /// True when this screen is the one the reader is looking at.
  bool get current => _route.currentConfiguration.uri.path == path;

  @override
  void initState() {
    super.initState();
    _route.addListener(_check);
    _check();
  }

  @override
  void dispose() {
    _route.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final here = current;
    if (here) {
      visited();
    } else if (_here) {
      left();
    }
    _here = here;
  }
}
