import 'dart:async';

import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Makes what [builder] draws a real link to [address], where there are
/// such things: in a browser, where a link can be opened in another tab,
/// or its address copied, from the browser's own menu.
///
/// [outside] is an address that is not one of the app's own screens: it
/// opens in a tab of its own. What [builder] is handed follows the link
/// the browser's way; it is null when the link cannot be followed.
typedef RealLink = Widget Function(
  Uri address, {
  required bool outside,
  required Widget Function(BuildContext context, VoidCallback? follow) builder,
});

/// Something to press that opens [address] outside the app: a fic on its
/// site. [builder] draws it, and is handed what its press does.
///
/// In a browser it is a link like any other on the web. Anywhere else
/// the app opens the address itself.
class OutsideLink extends StatelessWidget {
  const new(this.address, {required this.builder, super.key});

  final Uri address;
  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  Widget build(BuildContext context) {
    final real = context.read<RealLink?>();
    void open() => unawaited(context.read<OpenLink>()(address));
    if (real == null) return builder(context, open);
    return real(
      address,
      outside: true,
      builder: (context, follow) => builder(context, follow ?? open),
    );
  }
}

/// Wraps something that goes to the app's own screen at [path]. What its
/// press does is its own business, as before: in a browser it is also a
/// link to that screen, for the browser's menu.
class PlaceLink extends StatelessWidget {
  const new(this.path, {required this.child, super.key});

  final String path;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final real = context.read<RealLink?>();
    if (real == null) return child;
    return real(
      Uri(path: path),
      outside: false,
      builder: (context, _) => child,
    );
  }
}
