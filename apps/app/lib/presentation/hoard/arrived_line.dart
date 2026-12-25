import 'dart:math' as math;

import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The line over a place's list that says fics have arrived (hoarded on
/// another device, say) which the list does not show yet, and shows them
/// when asked: the list goes to its top, where they are.
class ArrivedLine extends StatelessWidget implements PreferredSizeWidget {
  const new(
    this.says, {
    required this.showSaid,
    required this.height,
    super.key,
  });

  /// What has arrived ("1 new fic:").
  final String says;

  /// What a screen reader is told "Show" shows.
  final String showSaid;
  final double height;

  /// How tall the line is in the print the reader has set.
  static double heightIn(BuildContext context) =>
      math.max(48, MediaQuery.textScalerOf(context).scale(20) + 20);

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: HoardColors.of(context).edge)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: SaidAsItChanges(
              child: Text(says, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          TextButton(
            onPressed: () {
              context.read<Hoard>().catchUp();
              PlaceBody.toTop(context);
            },
            child: Text(
              AppLocalizations.of(context).hoardArrivedShow,
              semanticsLabel: showSaid,
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether the reader is part-way down a place's list, from what the list
/// [told] as it scrolled, grew or shrank; null when it was told something
/// else, or by something else (a box in the list).
bool? partWayDownIn(Notification told) {
  final list = switch (told) {
    ScrollUpdateNotification(depth: 0, :final metrics) => metrics,
    ScrollMetricsNotification(depth: 0, :final metrics) => metrics,
    _ => null,
  };
  if (list == null || list.axis != Axis.vertical) return null;
  return list.pixels > 0;
}
