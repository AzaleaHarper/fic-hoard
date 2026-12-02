import 'package:freezed_annotation/freezed_annotation.dart';

/// What the reader view's page is made of. [phone] follows the phone
/// between [paper] and [dusk].
enum Paper {
  phone('system'),
  paper('light'),
  sepia('sepia'),
  dusk('dark'),
  black('black');

  new(this.key);

  /// The name it is kept under.
  final String key;
}

/// The colours of a [Paper], each as 0xRRGGBB.
class PaperColours {
  const new({
    required this.paper,
    required this.ink,
    required this.quiet,
    required this.rule,
    required this.link,
    required this.dark,
  });

  final int paper;
  final int ink;

  /// Text that says less: who it is by, a note, the end line.
  final int quiet;

  /// A line: beside a quote, around a note, between scenes.
  final int rule;
  final int link;

  /// True where the ink is lighter than the paper.
  final bool dark;

  static const _paper = PaperColours(
    paper: 0xFBF7EF,
    ink: 0x1D1830,
    quiet: 0x5A5470,
    rule: 0xDDD5C4,
    link: 0x1F6B48,
    dark: false,
  );
  static const _sepia = PaperColours(
    paper: 0xF4ECD8,
    ink: 0x43341F,
    quiet: 0x6B5A41,
    rule: 0xD9CBAA,
    link: 0x7A4A12,
    dark: false,
  );
  static const _dusk = PaperColours(
    paper: 0x1B1730,
    ink: 0xE8E4F0,
    quiet: 0xB4AEC6,
    rule: 0x3A3358,
    link: 0x9FD8B8,
    dark: true,
  );
  static const _black = PaperColours(
    paper: 0x000000,
    ink: 0xD0D0D0,
    quiet: 0x9A9A9A,
    rule: 0x2A2A2A,
    link: 0x8FCBA8,
    dark: true,
  );

  /// The colours of [paper], on a phone that [phoneIsDark] or is not.
  static PaperColours of(Paper paper, {required bool phoneIsDark}) =>
      switch (paper) {
        Paper.phone => phoneIsDark ? _dusk : _paper,
        Paper.paper => _paper,
        Paper.sepia => _sepia,
        Paper.dusk => _dusk,
        Paper.black => _black,
      };
}

/// What kind of typeface a [ReaderFont] is: how the choice of them is laid
/// out.
enum FontKind {
  /// With serifs: the faces of printed books.
  serif,

  /// Without.
  sans,

  /// Drawn so that one letter is hard to take for another.
  clear,

  /// Every letter the same width.
  fixed,

  /// Whatever the phone itself uses.
  phone,
}

/// The typefaces the reader view can set a fic in. Each one but
/// [ReaderFont.phone] comes with the app, under an open licence, so a fic
/// looks the same on every phone.
enum ReaderFont {
  literata('literata', 'Literata', FontKind.serif, [300, 400, 500, 700]),
  lora('lora', 'Lora', FontKind.serif, [400, 500, 700]),
  libreBaskerville('libre-baskerville', 'Libre Baskerville', FontKind.serif, [
    400,
    500,
    700,
  ]),
  inter('inter', 'Inter', FontKind.sans, [300, 400, 500, 700]),
  atkinson(
    'atkinson-hyperlegible-next',
    'Atkinson Hyperlegible Next',
    FontKind.clear,
    [300, 400, 500, 700],
  ),
  openDyslexic('opendyslexic', 'OpenDyslexic', FontKind.clear, [400, 700]),
  atkinsonMono(
    'atkinson-hyperlegible-mono',
    'Atkinson Hyperlegible Mono',
    FontKind.fixed,
    [300, 400, 500, 700],
  ),
  phone('phone', null, FontKind.phone, [300, 400, 500, 700]);

  new(this.key, this.family, this.kind, this.weights);

  /// The name it is kept under, and the folder its files are in.
  final String key;

  /// Its own name: what it is called wherever type is talked about, in
  /// any language. Null for the phone's own.
  final String? family;
  final FontKind kind;

  /// The weights of [TextLook.weights] it is drawn in. Offering a weight
  /// a face does not have would change nothing on the page, or have the
  /// phone smear one up.
  final List<int> weights;

  /// The weight it has that is nearest [wanted], the heavier of two as
  /// near.
  int nearest(int wanted) => weights.reduce(
    (best, weight) =>
        (weight - wanted).abs() <= (best - wanted).abs() ? weight : best,
  );
}

/// How the reader has the text set.
@immutable
class TextLook {
  const new({
    this.paper = Paper.phone,
    this.font = ReaderFont.atkinson,
    this.size = 18,
    this.weight = 400,
    this.spacing = 1.55,
    this.margin = 22,
    this.justified = false,
    this.colours = true,
  });

  /// As it was kept by [toJson]. Anything in it that is not one of the
  /// choices (an older app's, a newer one's, a damaged one) is the usual.
  factory fromJson(Map<String, dynamic> kept) {
    const usual = TextLook();
    T among<T>(Object? value, List<T> choices, T otherwise) =>
        choices.contains(value) ? value as T : otherwise;
    final font = ReaderFont.values.firstWhere(
      (font) => font.key == kept['font'],
      orElse: () => usual.font,
    );
    return TextLook(
      paper: Paper.values.firstWhere(
        (paper) => paper.key == kept['theme'],
        orElse: () => usual.paper,
      ),
      font: font,
      size: switch (kept['size']) {
        final int size => size.clamp(smallest, largest),
        _ => usual.size,
      },
      weight: font.nearest(among(kept['weight'], weights, usual.weight)),
      spacing: among(
        (kept['spacing'] as Object?) is num
            ? (kept['spacing'] as num).toDouble()
            : null,
        spacings,
        usual.spacing,
      ),
      margin: among(kept['margin'], margins, usual.margin),
      justified: kept['justify'] == true,
      colours: kept['colours'] != false,
    );
  }

  static const smallest = 13;
  static const largest = 32;

  /// Light, regular, medium, bold.
  static const weights = [300, 400, 500, 700];

  /// Tight, normal, roomy, wide: the height of a line against its letters.
  static const spacings = [1.35, 1.55, 1.75, 2.0];

  /// Narrow, normal, wide: the space each side of the text.
  static const margins = [12, 22, 40];

  final Paper paper;
  final ReaderFont font;

  /// The height of the letters.
  final int size;
  final int weight;
  final double spacing;
  final int margin;

  /// True: every line runs to the right edge. False: lines end where
  /// their words do.
  final bool justified;

  /// True: the colours a writer gave their text are shown. False: all of
  /// it is in the page's ink.
  final bool colours;

  /// This, changed. A face that does not have the weight is set in the
  /// nearest it has.
  TextLook but({
    Paper? paper,
    ReaderFont? font,
    int? size,
    int? weight,
    double? spacing,
    int? margin,
    bool? justified,
    bool? colours,
  }) {
    final face = font ?? this.font;
    return TextLook(
      paper: paper ?? this.paper,
      font: face,
      size: (size ?? this.size).clamp(smallest, largest),
      weight: face.nearest(weight ?? this.weight),
      spacing: spacing ?? this.spacing,
      margin: margin ?? this.margin,
      justified: justified ?? this.justified,
      colours: colours ?? this.colours,
    );
  }

  Map<String, dynamic> toJson() => {
    'theme': paper.key,
    'font': font.key,
    'size': size,
    'weight': weight,
    'spacing': spacing,
    'margin': margin,
    'justify': justified,
    'colours': colours,
  };

  @override
  String toString() => 'TextLook(${toJson()})';

  @override
  bool operator ==(Object other) =>
      other is TextLook &&
      other.paper == paper &&
      other.font == font &&
      other.size == size &&
      other.weight == weight &&
      other.spacing == spacing &&
      other.margin == margin &&
      other.justified == justified &&
      other.colours == colours;

  @override
  int get hashCode => Object.hash(
    paper,
    font,
    size,
    weight,
    spacing,
    margin,
    justified,
    colours,
  );
}
