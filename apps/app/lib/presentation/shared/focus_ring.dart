import 'package:fic_hoard/presentation/shared/contrast.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Marks what is drawn on the app's own dark colour (its top bar, the
/// row of places on a phone): what shows where the keyboard is has to be
/// light there.
class OnBrand extends InheritedWidget {
  const new({required super.child, super.key});

  /// True when [context] is somewhere drawn on the app's dark colour.
  static bool around(BuildContext context) =>
      context.getElementForInheritedWidgetOfExactType<OnBrand>() != null;

  @override
  bool updateShouldNotify(OnBrand old) => false;
}

/// Draws a ring round whatever the keyboard is on: a button, a link.
/// Material's own sign of it is a faint wash, which is hard to see and on
/// the dark top bar cannot be seen at all.
///
/// Not round a box to type into: its own edge turns to the theme's colour
/// when the keyboard is in it, as it does under a finger, and a ring
/// inside that edge would be a second sign of one thing ([showsItself]).
///
/// It is drawn for someone using a keyboard, not for a finger on glass
/// (who knows what they touched). It follows what it is round as the
/// screen scrolls, and is cut where a scrolling list is.
class FocusRing extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  /// How thick the ring is, and how far from what it is round.
  static const width = 3.0;
  static const gap = 2.0;

  /// Whether what the keyboard is on at [where] shows that by itself: a
  /// box to type into that has an edge of its own, which is drawn in the
  /// theme's colour while the keyboard is in it. Not a box with no edge
  /// (one that only shows something to copy), and not one that says what
  /// was typed is wrong: its edge is in the colour of a problem whether
  /// the keyboard is in it or not. The ring is their sign.
  static bool showsItself(BuildContext where) {
    if (where.findAncestorWidgetOfExactType<EditableText>() == null) {
      return false;
    }
    final box = where.findAncestorWidgetOfExactType<InputDecorator>();
    if (box == null) return false;
    if (box.decoration.errorText != null || box.decoration.error != null) {
      return false;
    }
    final edge = box.decoration.focusedBorder ?? box.decoration.border;
    // (No edge named: the theme's, or Material's line under the box.)
    return edge == null || edge.borderSide != BorderSide.none;
  }

  @override
  State<FocusRing> createState() => FocusRingState();
}

/// (Open to tests: where the ring is drawn says where the keyboard is.)
class FocusRingState extends State<FocusRing> {
  /// Where the ring is, in the coordinates of the whole screen; null
  /// while there is none.
  Rect? get at => _at?.shift(_origin);

  /// What the ring is drawn on, where that is known: the colour of what
  /// the keyboard is on sits on. (Open to tests, with [colour].)
  Color? get ground => _ground;

  /// The colour the ring is drawn in.
  Color get colour => _colour(context);

  // (Both as this widget sees them: from its own top left corner.)
  Rect? _at;
  Rect? _within;
  Offset _origin = Offset.zero;
  bool _light = false;
  Color? _ground;
  bool _watching = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_look);
    FocusManager.instance.addHighlightModeListener(_mode);
    _watch();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_look);
    FocusManager.instance.removeHighlightModeListener(_mode);
    super.dispose();
  }

  void _mode(FocusHighlightMode _) => _look();

  // What the keyboard is on has changed: looked at once this frame is
  // drawn, when it is known where everything is.
  void _look() {
    if (!mounted) return;
    WidgetsBinding.instance.scheduleFrame();
    _watch();
  }

  // After every frame that is drawn anyway (a scroll, a screen arriving),
  // the ring is put where what it is round now is. Nothing is drawn for
  // its sake while nothing moves.
  void _watch() {
    if (_watching) return;
    _watching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _watching = false;
      if (!mounted) return;
      _measure();
      _watch();
    });
  }

  void _measure() {
    Rect? at;
    Rect? within;
    var light = false;
    Color? ground;
    final me = context.findRenderObject();
    final origin = me is RenderBox && me.attached
        ? me.localToGlobal(Offset.zero)
        : Offset.zero;
    final on = FocusManager.instance.primaryFocus;
    final where = on?.context;
    if (on != null &&
        where != null &&
        on is! FocusScopeNode &&
        // (Not a stop for the keyboard: a whole screen of text that can
        // be selected, which holds what is selected.)
        !on.skipTraversal &&
        on.hasPrimaryFocus &&
        !FocusRing.showsItself(where) &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      final box = where.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        at = on.rect
            .inflate(FocusRing.gap + FocusRing.width / 2)
            .shift(-origin);
        ground = _groundOf(where, at.shift(origin));
        light = OnBrand.around(where);
        final list = Scrollable.maybeOf(where)?.context.findRenderObject();
        if (list is RenderBox && list.attached && list.hasSize) {
          within = (list.localToGlobal(Offset.zero) - origin) & list.size;
        }
      }
    }
    if (at == _at &&
        within == _within &&
        light == _light &&
        ground == _ground &&
        origin == _origin) {
      return;
    }
    setState(() {
      _origin = origin;
      _at = at;
      _within = within;
      _light = light;
      _ground = ground;
    });
  }

  /// The colour of the surface nearest round [where] that has one and
  /// that a [ring] round it lies on: what the ring is seen against. (Not
  /// the green of a button: the ring goes round that, on the page.)
  static Color? _groundOf(BuildContext where, Rect ring) {
    Color? found;
    where.visitAncestorElements((element) {
      final widget = element.widget;
      final color = switch (widget) {
        Material(type: != MaterialType.transparency, :final color?) => color,
        ColoredBox(:final color) => color,
        _ => null,
      };
      if (color != null && color.a == 1) {
        final box = element.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize) return true;
        final lies = box.localToGlobal(Offset.zero) & box.size;
        if (!lies.contains(ring.center) ||
            lies.width < ring.width ||
            lies.height < ring.height) {
          return true;
        }
        found = color;
        return false;
      }
      return true;
    });
    return found;
  }

  /// The theme's colour for the ring where it shows (3:1 against what it
  /// is drawn on, as the guidelines ask); where it would not (the app's
  /// dark bars, a message along the bottom, in the light scheme), light
  /// or dark, whichever shows more.
  Color _colour(BuildContext context) {
    final colors = HoardColors.of(context);
    if (_light) return colors.onBrand;
    final usual = Theme.of(context).colorScheme.primary;
    final ground = _ground;
    if (ground == null || contrast(usual, ground) >= 3) return usual;
    return contrast(colors.onBrand, ground) >= contrast(colors.brand, ground)
        ? colors.onBrand
        : colors.brand;
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _Ring(at: _at, within: _within, color: _colour(context)),
    child: widget.child,
  );
}

class _Ring extends CustomPainter {
  const new({required this.at, required this.within, required this.color});

  final Rect? at;
  final Rect? within;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final at = this.at;
    if (at == null) return;
    final within = this.within;
    if (within != null) canvas.clipRect(within);
    canvas.drawRRect(
      RRect.fromRectAndRadius(at, const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = FocusRing.width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_Ring old) =>
      old.at != at || old.within != within || old.color != color;
}
