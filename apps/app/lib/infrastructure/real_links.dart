import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:url_launcher/link.dart';

/// A link as the browser knows links: an `<a href>` under what is drawn,
/// so that the browser's own menu offers "Open in new tab" and "Copy link
/// address" for it. (`RealLink` in the presentation.)
Widget realLink(
  Uri address, {
  required bool outside,
  required Widget Function(BuildContext context, VoidCallback? follow) builder,
}) => Link(
  uri: address,
  target: outside ? LinkTarget.blank : LinkTarget.self,
  builder: (context, follow) =>
      builder(context, follow == null ? null : () => unawaited(follow())),
);
