import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

/// Fic Hoard's own colours, beyond what a Material colour scheme names.
@immutable
class HoardColors extends ThemeExtension<HoardColors> {
  const new({
    required this.muted,
    required this.line,
    required this.edge,
    required this.warn,
    required this.brand,
    required this.onBrand,
    required this.chosen,
    required this.onChosen,
  });

  /// Text that says less: a second line, a hint.
  final Color muted;

  /// A line between two things on a card.
  final Color line;

  /// The edge of something to press or type in. It has to be seen against
  /// the card and the page (3:1).
  final Color edge;

  /// Something to notice that is not an error.
  final Color warn;

  /// The bar at the top and the tabs along the bottom.
  final Color brand;
  final Color onBrand;

  /// What is chosen (a shelf, a tab, a filter, a place to search): filled
  /// with the scheme's own green, the colour of its main buttons, so that
  /// it belongs to the scheme it is in and still stands out from all
  /// around it (3:1 at least, against the page and the cards).
  final Color chosen;
  final Color onChosen;

  static const light = HoardColors(
    muted: Color(0xFF5F5975),
    line: Color(0xFFE6DFD0),
    edge: Color(0xFF8A8399),
    warn: Color(0xFFA44A17),
    brand: Color(0xFF2A1F45),
    onBrand: Color(0xFFFFFFFF),
    chosen: Color(0xFF237A52),
    onChosen: Color(0xFFFFFFFF),
  );

  static const dark = HoardColors(
    muted: Color(0xFFB0A8C8),
    line: Color(0xFF3A2E57),
    edge: Color(0xFF7D7299),
    warn: Color(0xFFF2B441),
    brand: Color(0xFF2A1F45),
    onBrand: Color(0xFFFFFFFF),
    chosen: Color(0xFF48BD88),
    onChosen: Color(0xFF10261B),
  );

  /// The colours for wherever [context] is.
  static HoardColors of(BuildContext context) =>
      Theme.of(context).extension<HoardColors>()!;

  @override
  HoardColors copyWith({
    Color? muted,
    Color? line,
    Color? edge,
    Color? warn,
    Color? brand,
    Color? onBrand,
    Color? chosen,
    Color? onChosen,
  }) => HoardColors(
    muted: muted ?? this.muted,
    line: line ?? this.line,
    edge: edge ?? this.edge,
    warn: warn ?? this.warn,
    brand: brand ?? this.brand,
    onBrand: onBrand ?? this.onBrand,
    chosen: chosen ?? this.chosen,
    onChosen: onChosen ?? this.onChosen,
  );

  @override
  HoardColors lerp(HoardColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return HoardColors(
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      edge: mix(edge, other.edge),
      warn: mix(warn, other.warn),
      brand: mix(brand, other.brand),
      onBrand: mix(onBrand, other.onBrand),
      chosen: mix(chosen, other.chosen),
      onChosen: mix(onChosen, other.onChosen),
    );
  }
}

/// The look of the app, light and dark: the same colours the project has
/// always used, so a reader moving from the old app finds the same place.
abstract final class AppTheme {
  static ThemeData light() => _theme(
    brightness: Brightness.light,
    page: const Color(0xFFFBF7EF),
    card: const Color(0xFFFFFFFF),
    ink: const Color(0xFF1F1A2E),
    accent: const Color(0xFF237A52),
    onAccent: const Color(0xFFFFFFFF),
    danger: const Color(0xFFB3261E),
    colors: HoardColors.light,
  );

  static ThemeData dark() => _theme(
    brightness: Brightness.dark,
    page: const Color(0xFF171226),
    card: const Color(0xFF221A38),
    ink: const Color(0xFFF1ECFF),
    accent: const Color(0xFF48BD88),
    onAccent: const Color(0xFF10261B),
    danger: const Color(0xFFFF8A80),
    colors: HoardColors.dark,
  );

  static ThemeData _theme({
    required Brightness brightness,
    required Color page,
    required Color card,
    required Color ink,
    required Color accent,
    required Color onAccent,
    required Color danger,
    required HoardColors colors,
  }) {
    assert(
      colors.chosen == accent && colors.onChosen == onAccent,
      "what is chosen is drawn in the scheme's own green",
    );
    final scheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: colors.brand,
      onSecondary: colors.onBrand,
      error: danger,
      onError: brightness == Brightness.light ? card : page,
      surface: page,
      onSurface: ink,
      surfaceContainer: card,
      surfaceContainerLow: card,
      onSurfaceVariant: colors.muted,
      outline: colors.edge,
      outlineVariant: colors.line,
    );
    final edge = BorderSide(color: colors.edge);
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    );
    // Everything to press is at least 48 high: a finger, not a mouse.
    const pressable = Size(48, 48);
    bool picked(Set<WidgetState> states) =>
        states.contains(WidgetState.selected);
    // A chip's words as the framework has them for English, the app's one
    // language (lib/l10n), which is what Theme.of gives every other word:
    // a chip style set here takes the place of the framework's own whole,
    // so it is given whole (its size and weight, not its colour alone).
    final type = Typography.material2021(platform: defaultTargetPlatform);
    final chipWords = type.englishLike.labelLarge!.merge(
      (brightness == Brightness.dark ? type.white : type.black).labelLarge,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: page,
      extensions: [colors],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      // What comes up over something pointed at stays while the pointer
      // is on it, and a moment after it has left: someone reading under a
      // magnifier moves onto the words to read them. (For the keyboard
      // it comes up too: see FocusTip.)
      tooltipTheme: const TooltipThemeData(
        ignorePointer: false,
        exitDuration: Duration(milliseconds: 400),
      ),
      // Every chip, one way: one that is chosen is filled with the
      // scheme's green and its words are in the ink that goes on it (a tick
      // too, where the chip has one); one that is not is a card with an
      // edge that can be seen (3:1). Chosen and not chosen is never told by
      // the edge alone, nor by a colour of the other scheme.
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: colors.chosen,
        checkmarkColor: colors.onChosen,
        side: WidgetStateBorderSide.resolveWith(
          (states) =>
              BorderSide(color: picked(states) ? colors.chosen : colors.edge),
        ),
        labelStyle: chipWords.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => picked(states)
                ? colors.onChosen
                : states.contains(WidgetState.disabled)
                ? colors.muted
                : ink,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.brand,
        foregroundColor: colors.onBrand,
      ),
      // A question asked over the page stands apart from it. (In the dark
      // scheme the default surface is near the page's own colour, darker
      // than the cards behind it, with no edge: the question read as if
      // printed on the page.)
      dialogTheme: DialogThemeData(
        backgroundColor: brightness == Brightness.light
            ? card
            : const Color(0xFF2E2549),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(28)),
          side: brightness == Brightness.light ? BorderSide.none : edge,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: colors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: pressable, shape: shape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: pressable,
          shape: shape,
          side: edge,
          foregroundColor: ink,
          backgroundColor: card,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: pressable, shape: shape),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: edge,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: edge,
        ),
      ),
    );
  }
}

/// For a reader who has asked their device for less motion: screens
/// change at once, and what unfolds is simply open. (The app before this
/// one moved nothing at all.)
class StillWhenAsked extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!MediaQuery.disableAnimationsOf(context)) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values)
              platform: const _AtOnce(),
          },
        ),
        expansionTileTheme: theme.expansionTileTheme.copyWith(
          expansionAnimationStyle: AnimationStyle.noAnimation,
        ),
      ),
      child: child,
    );
  }
}

class _AtOnce extends PageTransitionsBuilder {
  const new();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
