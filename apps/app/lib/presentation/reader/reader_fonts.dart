import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The files of the typefaces that come with the app, and the loading of
/// them: each is read the first time the reader view wants it.
abstract final class ReaderFonts {
  static const _folder = 'assets/reader-fonts';

  /// The files of each face, in its folder.
  static const files = <ReaderFont, List<String>>{
    ReaderFont.literata: ['Literata.ttf', 'Literata-Italic.ttf'],
    ReaderFont.lora: ['Lora.ttf', 'Lora-Italic.ttf'],
    ReaderFont.libreBaskerville: [
      'LibreBaskerville.ttf',
      'LibreBaskerville-Italic.ttf',
    ],
    ReaderFont.inter: ['Inter.ttf', 'Inter-Italic.ttf'],
    ReaderFont.atkinson: [
      'AtkinsonHyperlegibleNext.ttf',
      'AtkinsonHyperlegibleNext-Italic.ttf',
    ],
    ReaderFont.openDyslexic: [
      'OpenDyslexic-Regular.otf',
      'OpenDyslexic-Italic.otf',
      'OpenDyslexic-Bold.otf',
      'OpenDyslexic-Bold-Italic.otf',
    ],
    ReaderFont.atkinsonMono: [
      'AtkinsonHyperlegibleMono.ttf',
      'AtkinsonHyperlegibleMono-Italic.ttf',
    ],
    ReaderFont.phone: [],
  };

  /// The face that text typed as code, and text kept as typed, is set in.
  static const ReaderFont code = ReaderFont.atkinsonMono;

  /// Where a file of [font] is among the app's assets.
  static String asset(ReaderFont font, String file) =>
      '$_folder/${font.key}/$file';

  /// Where the licence [font] comes under is.
  static String licence(ReaderFont font) => asset(font, 'OFL.txt');

  static final _loading = <ReaderFont, Future<void>>{};
  static var _licensed = false;

  static final _ready = <ReaderFont>{};

  /// True once [font] can be drawn.
  static bool ready(ReaderFont font) =>
      font.family == null || _ready.contains(font);

  /// Completes when [font] can be drawn: at once when it already can.
  static Future<void> load(ReaderFont font, {AssetBundle? from}) => ready(font)
      ? SynchronousFuture(null)
      : _loading[font] ??= _load(font, from ?? rootBundle);

  /// Completes when every face can be drawn: for showing them all, each in
  /// itself.
  static Future<void> loadAll({AssetBundle? from}) => Future.wait([
    for (final font in ReaderFont.values) load(font, from: from),
  ]);

  static Future<void> _load(ReaderFont font, AssetBundle bundle) async {
    final family = font.family;
    if (family == null) return;
    final loader = FontLoader(family);
    for (final file in files[font]!) {
      loader.addFont(bundle.load(asset(font, file)));
    }
    await loader.load();
    _ready.add(font);
  }

  /// Puts the typefaces' licences among the app's own, where "licences"
  /// shows them. Once is enough; more changes nothing.
  static void license({AssetBundle? from}) {
    if (_licensed) return;
    _licensed = true;
    final bundle = from ?? rootBundle;
    LicenseRegistry.addLicense(() async* {
      for (final font in ReaderFont.values) {
        final family = font.family;
        if (family == null) continue;
        yield LicenseEntryWithLineBreaks([
          family,
        ], await bundle.loadString(licence(font)));
      }
    });
  }
}
