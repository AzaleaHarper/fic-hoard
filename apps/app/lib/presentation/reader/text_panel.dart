import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

/// How the text looks, for the reader to change: every change is on the
/// page above at once, and kept.
///
/// It sits under the chapter, not over it, so that what is changed can be
/// seen changing: it takes no more than [share] of the screen's height,
/// and what does not fit in that is scrolled to.
class TextPanel extends StatefulWidget {
  const new({
    required this.look,
    required this.onChanged,
    required this.onClose,
    super.key,
  });

  final TextLook look;
  final ValueChanged<TextLook> onChanged;
  final VoidCallback onClose;

  /// How much of the screen's height it may take: under half, so that
  /// most of the screen is still the chapter it changes. (At 0.55 two
  /// lines of the chapter were left over a phone's panel.)
  static const share = 0.4;

  /// And with the largest print: its own heading takes that much more
  /// room, and it grows with the print up to this.
  static const shareInLargePrint = 0.55;

  /// The share of the screen's height it may take at this size of print.
  static double shareAt(double printScale) =>
      (share * printScale).clamp(share, shareInLargePrint);

  @override
  State<TextPanel> createState() => _TextPanelState();
}

class _TextPanelState extends State<TextPanel> {
  /// True while the typefaces are shown to choose from.
  var _faces = false;

  /// Completes when every typeface can be drawn, each to be shown in
  /// itself.
  late final Future<void> _loaded = ReaderFonts.loadAll();

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final theme = Theme.of(context);
    final look = widget.look;
    void change(TextLook to) => widget.onChanged(to);
    return Material(
      color: colors.brand,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.onBrand),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height *
                TextPanel.shareAt(MediaQuery.textScalerOf(context).scale(1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: ScreenHeading(
                        2,
                        child: Text(
                          _faces ? words.readerLookFace : words.readerLookTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.onBrand,
                          ),
                        ),
                      ),
                    ),
                    if (_faces)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onBrand,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () => setState(() => _faces = false),
                        child: Text(words.readerFaceBack),
                      )
                    else
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onBrand,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: widget.onClose,
                        child: Text(words.readerLookClose),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _faces
                      ? _Faces(
                          chosen: look.font,
                          loaded: _loaded,
                          onChosen: (font) => change(look.but(font: font)),
                        )
                      : _settings(words, look, change),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settings(
    AppLocalizations words,
    TextLook look,
    ValueChanged<TextLook> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Row(
        label: words.readerLookColours,
        children: [
          for (final paper in Paper.values)
            _Pick(
              label: switch (paper) {
                Paper.phone => words.readerPaperPhone,
                Paper.paper => words.readerPaperPaper,
                Paper.sepia => words.readerPaperSepia,
                Paper.dusk => words.readerPaperDusk,
                Paper.black => words.readerPaperBlack,
              },
              // (What a name like "Dusk" looks like, before it is chosen.)
              swatch: PaperColours.of(
                paper,
                phoneIsDark:
                    MediaQuery.platformBrightnessOf(context) == Brightness.dark,
              ),
              chosen: look.paper == paper,
              onTap: () => change(look.but(paper: paper)),
            ),
        ],
      ),
      _Row(
        label: words.readerLookFace,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(
              widthFactor: 1,
              alignment: AlignmentDirectional.centerStart,
              child: FutureBuilder(
                future: ReaderFonts.load(look.font),
                builder: (context, loaded) => Text(
                  faceName(words, look.font),
                  style: TextStyle(fontFamily: look.font.family, fontSize: 17),
                ),
              ),
            ),
          ),
          _Pick(
            label: words.readerLookChooseFace,
            chosen: false,
            choice: false,
            onTap: () => setState(() => _faces = true),
          ),
        ],
      ),
      _Row(
        label: words.readerLookSize,
        children: [
          _Pick(
            label: '−',
            says: words.readerLookSmaller,
            chosen: false,
            choice: false,
            onTap: look.size > TextLook.smallest
                ? () => change(look.but(size: look.size - 1))
                : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40, minHeight: 48),
            child: Center(
              widthFactor: 1,
              // (Said as it changes, and with the setting's name: these
              // words are the name of the row they are in, "Size, 18".)
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${look.size}',
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ),
          ),
          _Pick(
            label: '+',
            says: words.readerLookLarger,
            chosen: false,
            choice: false,
            onTap: look.size < TextLook.largest
                ? () => change(look.but(size: look.size + 1))
                : null,
          ),
        ],
      ),
      _Row(
        label: words.readerLookWeight,
        children: [
          // Only the weights this typeface is drawn in.
          for (final weight in look.font.weights)
            _Pick(
              label: switch (weight) {
                300 => words.readerWeightLight,
                500 => words.readerWeightMedium,
                700 => words.readerWeightBold,
                _ => words.readerWeightRegular,
              },
              chosen: look.weight == weight,
              onTap: () => change(look.but(weight: weight)),
            ),
        ],
      ),
      _Row(
        label: words.readerLookSpacing,
        children: [
          for (final (spacing, name) in [
            (TextLook.spacings[0], words.readerSpacingTight),
            (TextLook.spacings[1], words.readerSpacingNormal),
            (TextLook.spacings[2], words.readerSpacingRoomy),
            (TextLook.spacings[3], words.readerSpacingWide),
          ])
            _Pick(
              label: name,
              chosen: look.spacing == spacing,
              onTap: () => change(look.but(spacing: spacing)),
            ),
        ],
      ),
      _Row(
        label: words.readerLookMargins,
        children: [
          for (final (margin, name) in [
            (TextLook.margins[0], words.readerMarginNarrow),
            (TextLook.margins[1], words.readerMarginNormal),
            (TextLook.margins[2], words.readerMarginWide),
          ])
            _Pick(
              label: name,
              chosen: look.margin == margin,
              onTap: () => change(look.but(margin: margin)),
            ),
        ],
      ),
      _Row(
        label: words.readerLookLineEnds,
        children: [
          _Pick(
            label: words.readerLineEndsRagged,
            chosen: !look.justified,
            onTap: () => change(look.but(justified: false)),
          ),
          _Pick(
            label: words.readerLineEndsJustified,
            chosen: look.justified,
            onTap: () => change(look.but(justified: true)),
          ),
        ],
      ),
      _Row(
        label: words.readerLookColoured,
        children: [
          _Pick(
            label: words.readerColouredAsWritten,
            chosen: look.colours,
            onTap: () => change(look.but(colours: true)),
          ),
          _Pick(
            label: words.readerColouredPlain,
            chosen: !look.colours,
            onTap: () => change(look.but(colours: false)),
          ),
        ],
      ),
    ],
  );
}

/// What a typeface is called: its own name, which is the same in every
/// language, or the words for the phone's own.
String faceName(AppLocalizations words, ReaderFont font) =>
    font.family ?? words.readerFacePhone;

/// A setting: its name, and under it what it can be.
class _Row extends StatelessWidget {
  const new({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Semantics(
      container: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          ),
        ],
      ),
    ),
  );
}

/// One thing a setting can be, or one thing to do to it.
class _Pick extends StatelessWidget {
  const new({
    required this.label,
    required this.chosen,
    required this.onTap,
    this.says,
    this.choice = true,
    this.swatch,
  });

  final String label;

  /// The colours it stands for, drawn before its name; null where it is
  /// not a choice of colours.
  final PaperColours? swatch;

  /// What it is read out as, where [label] is a sign.
  final String? says;
  final bool chosen;

  /// True for one of several a setting can be; false for something to do.
  final bool choice;

  /// Null: it cannot be done now.
  final VoidCallback? onTap;

  static const _on = Color(0xFF237A52);
  static const _off = Color(0xFF413566);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    inMutuallyExclusiveGroup: choice ? true : null,
    checked: choice ? chosen : null,
    child: Tooltip(
      message: says ?? '',
      // (Said by the words on it, below: its name once, with its press.)
      excludeFromSemantics: true,
      child: Material(
        color: chosen ? _on : _off,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                widthFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The one chosen has a check mark before its name, as
                    // a chosen filter has in Browse: its colour alone
                    // says nothing to someone who does not tell the two
                    // colours apart. (Said to a screen reader as chosen,
                    // above.)
                    if (choice && chosen) ...[
                      const ExcludeSemantics(
                        child: Icon(Icons.check, size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (swatch case final colours?) ...[
                      _Swatch(colours),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        semanticsLabel: says,
                        style: TextStyle(
                          color: Colors.white.withValues(
                            alpha: onTap == null ? 0.45 : 1,
                          ),
                          fontSize: 14,
                          fontWeight: chosen
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// What a page in some colours looks like, small: a letter in its ink on a
/// disc of its paper.
class _Swatch extends StatelessWidget {
  const new(this.colours);

  final PaperColours colours;

  /// How wide and high it is.
  static const double size = 22;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(0xFF000000 | colours.paper),
        shape: BoxShape.circle,
        // (An edge: a dark paper on the panel's own dark is seen by it.)
        border: Border.all(color: Colors.white.withValues(alpha: 0.75)),
      ),
      child: Text(
        'A',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: Color(0xFF000000 | colours.ink),
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    ),
  );
}

/// The typefaces, each shown in itself, by kind.
class _Faces extends StatelessWidget {
  const new({
    required this.chosen,
    required this.loaded,
    required this.onChosen,
  });

  final ReaderFont chosen;
  final Future<void> loaded;
  final ValueChanged<ReaderFont> onChosen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return FutureBuilder(
      future: loaded,
      builder: (context, loading) {
        if (loading.connectionState != ConnectionState.done) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(words.looking),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final kind in FontKind.values) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: ScreenHeading(
                  3,
                  child: Text(
                    switch (kind) {
                      FontKind.serif => words.readerKindSerif,
                      FontKind.sans => words.readerKindSans,
                      FontKind.clear => words.readerKindClear,
                      FontKind.fixed => words.readerKindFixed,
                      FontKind.phone => words.readerKindPhone,
                    },
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              for (final font in ReaderFont.values)
                if (font.kind == kind)
                  _Face(
                    font: font,
                    chosen: font == chosen,
                    onTap: () => onChosen(font),
                  ),
            ],
          ],
        );
      },
    );
  }
}

/// One typeface to choose: its name and a line of reading in it, and a
/// few words on what it is for.
class _Face extends StatelessWidget {
  const new({required this.font, required this.chosen, required this.onTap});

  final ReaderFont font;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final name = faceName(words, font);
    final about = switch (font) {
      ReaderFont.literata => words.readerFaceLiterata,
      ReaderFont.lora => words.readerFaceLora,
      ReaderFont.libreBaskerville => words.readerFaceLibreBaskerville,
      ReaderFont.inter => words.readerFaceInter,
      ReaderFont.atkinson => words.readerFaceAtkinson,
      ReaderFont.openDyslexic => words.readerFaceOpenDyslexic,
      ReaderFont.atkinsonMono => words.readerFaceAtkinsonMono,
      ReaderFont.phone => words.readerFacePhoneAbout,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: chosen,
        label: '$name. $about',
        child: Material(
          color: chosen ? _Pick._on : _Pick._off,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            // (Its name is said above, without the line of reading; what
            // is drawn is kept from a screen reader, and only that: its
            // press and its place for the keyboard are told.)
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      chosen
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontFamily: font.family,
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                          Text(
                            words.readerFaceSample,
                            style: TextStyle(
                              fontFamily: font.family,
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            about,
                            style: const TextStyle(
                              color: Color(0xFFD9D2EE),
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
