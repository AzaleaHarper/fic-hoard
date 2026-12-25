import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/presentation/shared/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps what the keyboard is on clear of a notice along the bottom of the
/// screen ("Moved to Finished"): while one shows, a list that ends under it
/// has as much more room at its end, and what the keyboard is on, where the
/// notice would lie over it, is scrolled up from under it.
///
/// Only for someone using a keyboard. A finger is not on anything, and
/// nothing moves under it.
class ClearOfNotice extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  /// How much room a list leaves at its end for the notice that shows: 0
  /// while none does. Whoever asks is built again when that changes.
  static double roomIn(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Room>()?.room ?? 0;

  @override
  State<ClearOfNotice> createState() => _ClearOfNoticeState();
}

class _ClearOfNoticeState extends State<ClearOfNotice> {
  /// The notices on the screen, the one that came last at the end.
  final _notices = <BuildContext>[];
  double _room = 0;

  /// What was last cleared, and of which notice: done once for each, so
  /// that someone who then scrolls is not pulled back.
  (FocusNode, BuildContext)? _cleared;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_look);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_look);
    super.dispose();
  }

  void _came(BuildContext notice) {
    _notices.add(notice);
    _look();
  }

  void _went(BuildContext notice) {
    _notices.remove(notice);
    _look();
  }

  // Looked at once the frame is drawn, when it is known where all is.
  void _look() {
    if (_asked || !mounted) return;
    _asked = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _asked = false;
        if (mounted) _clear();
      })
      ..scheduleFrame();
  }

  static Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  void _clear() {
    final notice = _notices.lastOrNull;
    final keyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (notice == null || !notice.mounted || !keyboard) {
      _cleared = null;
      if (_room != 0) setState(() => _room = 0);
      return;
    }
    // (The whole of the message, not the words in it.)
    Rect? over;
    notice.visitAncestorElements((above) {
      if (above.widget is! Material) return true;
      over = _rectOf(above);
      return false;
    });
    final lies = over;
    if (lies == null) return;
    final room = lies.height + _gap;
    if (room != _room) {
      setState(() => _room = room);
      // (And again once the lists have that room, and the notice, which
      // comes up over some frames, is as tall as it gets.)
      return _look();
    }
    final on = FocusManager.instance.primaryFocus;
    final where = on?.context;
    if (on == null || where == null || on is FocusScopeNode) return;
    if (_cleared == (on, notice)) return;
    final at = on.rect.inflate(FocusRing.gap + FocusRing.width);
    if (!at.overlaps(lies)) return;
    final position = Scrollable.maybeOf(where)?.position;
    // (Something along the edge of the screen that no list holds, or the
    // notice's own button.)
    if (position == null || position.axis != Axis.vertical) return;
    _cleared = (on, notice);
    // Up from under it, but no further than to where the list begins:
    // something taller than what is left shows its head.
    final list = _rectOf(position.context.notificationContext!);
    final by = math.min(
      at.bottom - lies.top,
      math.max(0, at.top - (list?.top ?? 0)),
    );
    unawaited(
      position.moveTo(
        (position.pixels + by).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      ),
    );
  }

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) => _Room(room: _room, child: widget.child);
}

class _Room extends InheritedWidget {
  const new({required this.room, required super.child});

  final double room;

  @override
  bool updateShouldNotify(_Room old) => room != old.room;
}

/// Goes round what a notice says: the screen makes room for it while it
/// is there ([ClearOfNotice]).
class NoticeSays extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<NoticeSays> createState() => _NoticeSaysState();
}

class _NoticeSaysState extends State<NoticeSays> {
  _ClearOfNoticeState? _screen;

  @override
  void initState() {
    super.initState();
    _screen = context.findAncestorStateOfType<_ClearOfNoticeState>()
      ?.._came(context);
  }

  @override
  void dispose() {
    _screen?._went(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
