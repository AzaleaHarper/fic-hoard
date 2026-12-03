import 'dart:async';

import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// What a screen asks to have behind the phone's own bars (the clock and
/// battery above, the way home below) instead of the app's colour. Null:
/// the app's colour, as everywhere but in a chapter being read.
class BarsGround extends ChangeNotifier {
  Color? get asked => _asked;
  Color? _asked;
  var _over = false;

  /// Asks for [ground] behind the bars. (Nothing, once the app is over.)
  void ask(Color? ground) {
    if (_over || ground == _asked) return;
    _asked = ground;
    notifyListeners();
  }

  /// True while the bars are put away: a chapter is being read, and
  /// nothing else is on the screen. A swipe in from the edge of the
  /// screen brings them back for a moment.
  bool get hidden => _hidden;
  var _hidden = false;

  /// Puts the bars away, or has them back.
  void hide(bool hidden) {
    if (_over || hidden == _hidden) return;
    _hidden = hidden;
    // (A browser has no such bars.)
    if (!kIsWeb) {
      unawaited(
        hidden
            ? SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)
            : SystemChrome.setEnabledSystemUIMode(
                SystemUiMode.manual,
                overlays: SystemUiOverlay.values,
              ),
      );
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _over = true;
    super.dispose();
  }
}

/// The app between the phone's own bars: behind them is the app's dark
/// purple, with light marks on it, in the light and in the dark, as the
/// app has always had them. A chapter being read asks for its paper
/// instead ([BarsGround]).
///
/// The app is drawn from under the top bar to above the bottom one;
/// nothing of it is under either.
class SystemBars extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ground =
        context.watch<BarsGround>().asked ?? HoardColors.of(context).brand;
    final dark =
        ThemeData.estimateBrightnessForColor(ground) == Brightness.dark;
    final marks = dark ? Brightness.light : Brightness.dark;
    final bars = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: ground,
        statusBarIconBrightness: marks,
        // (iOS says how bright the bar is, not its marks.)
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: ground,
        systemNavigationBarIconBrightness: marks,
      ),
      child: ColoredBox(
        color: ground,
        child: Padding(
          padding: EdgeInsets.only(top: bars.top, bottom: bars.bottom),
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: true,
            child: child,
          ),
        ),
      ),
    );
  }
}
