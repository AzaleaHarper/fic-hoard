import 'package:fic_hoard/domain/work/names.dart';

/// The language a fic is written in, as the tag a screen reader and an
/// e-reader know a language by ("ru", "pt-BR"), from what its site calls
/// it ([written]): Archive of Our Own names a language in its own words
/// ("Русский"), FanFiction.Net in English ("Russian").
///
/// Null where the site says nothing, or names what is not known here:
/// nothing is guessed, and the words are then told as the app's own are.
String? languageTag(String? written) =>
    written == null ? null : _tags[fold(written)];

/// Every tag a fic can be told in.
Iterable<String> get languageTags => _named.keys;

/// Whether [words] can be in the language [tag]. They cannot where the
/// language is written in letters of its own (Russian, Japanese, Arabic)
/// and [words] have none of them: a title in English over a fic in
/// Russian. In a language written in letters it shares with others
/// (French), or in either of two kinds (Serbian), they always could be.
bool couldBeIn(String tag, String words) =>
    _letters[tag.split('-').first]?.hasMatch(words) ?? true;

// The letters of each language that is written in letters of its own: one
// of them among some words, and the words could be in it. (Not here:
// Serbian, written in two kinds of letters, and Punjabi likewise.)
final Map<String, RegExp> _letters = {
  for (final tag in ['ru', 'uk', 'be', 'bg', 'mk'])
    tag: RegExp('[\u0400-\u052F]'),
  'el': RegExp('[\u0370-\u03FF\u1F00-\u1FFF]'),
  for (final tag in ['ar', 'fa'])
    tag: RegExp('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFC]'),
  'he': RegExp('[\u0590-\u05FF]'),
  'hi': RegExp('[\u0900-\u097F]'),
  'bn': RegExp('[\u0980-\u09FF]'),
  'th': RegExp('[\u0E00-\u0E7F]'),
  'ko': RegExp('[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7AF]'),
  // (Japanese in its own two, and in the characters it shares with
  // Chinese.)
  'ja': RegExp('[\u3040-\u30FF$_han]'),
  for (final tag in ['zh', 'yue']) tag: RegExp('[$_han]'),
};
const _han = '\u3400-\u4DBF\u4E00-\u9FFF';

final Map<String, String> _tags = {
  for (final MapEntry(key: tag, value: names) in _named.entries)
    for (final name in names) fold(name): tag,
};

// Each language by the names it goes by: its own, and the English one.
// (A name that no site uses does no harm here; a wrong tag for a name
// would, so only what is certain is listed.)
const _named = {
  'af': ['Afrikaans'],
  'ar': ['العربية', 'Arabic'],
  'be': ['Беларуская', 'Belarusian'],
  'bg': ['Български', 'Bulgarian'],
  'bn': ['বাংলা', 'Bengali'],
  'bs': ['Bosanski', 'Bosnian'],
  'ca': ['Català', 'Catalan'],
  'cs': ['Čeština', 'Czech'],
  'cy': ['Cymraeg', 'Welsh'],
  'da': ['Dansk', 'Danish'],
  'de': ['Deutsch', 'German'],
  'el': ['Ελληνικά', 'Greek'],
  'en': ['English'],
  'eo': ['Esperanto'],
  'es': ['Español', 'Spanish'],
  'et': ['Eesti', 'Estonian'],
  'eu': ['Euskara', 'Basque'],
  'fa': ['فارسی', 'Persian', 'Farsi'],
  'fi': ['Suomi', 'Finnish'],
  'fil': ['Filipino', 'Tagalog'],
  'fr': ['Français', 'French'],
  'ga': ['Gaeilge', 'Irish'],
  'gl': ['Galego', 'Galician'],
  'he': ['עברית', 'Hebrew'],
  'hi': ['हिन्दी', 'Hindi'],
  'hr': ['Hrvatski', 'Croatian'],
  'hu': ['Magyar', 'Hungarian'],
  'id': ['Bahasa Indonesia', 'Indonesian'],
  'is': ['Íslenska', 'Icelandic'],
  'it': ['Italiano', 'Italian'],
  'ja': ['日本語', 'Japanese'],
  'ko': ['한국어', 'Korean'],
  'la': ['Lingua latina', 'Latin'],
  'lt': ['Lietuvių kalba', 'Lietuvių', 'Lithuanian'],
  'lv': ['Latviešu valoda', 'Latviešu', 'Latvian'],
  'mk': ['Македонски', 'Macedonian'],
  'ms': ['Bahasa Malaysia', 'Bahasa Melayu', 'Malay'],
  'nl': ['Nederlands', 'Dutch'],
  'no': ['Norsk', 'Norwegian'],
  'pa': ['ਪੰਜਾਬੀ', 'Punjabi'],
  'pl': ['Polski', 'Polish'],
  'pt': ['Português', 'Portuguese'],
  'pt-BR': ['Português brasileiro'],
  'pt-PT': ['Português europeu'],
  'ro': ['Română', 'Romanian'],
  'ru': ['Русский', 'Russian'],
  'sk': ['Slovenčina', 'Slovak'],
  'sl': ['Slovenščina', 'Slovenian', 'Slovene'],
  'sq': ['Shqip', 'Albanian'],
  'sr': ['Српски', 'Srpski', 'Serbian'],
  'sv': ['Svenska', 'Swedish'],
  'sw': ['Kiswahili', 'Swahili'],
  'th': ['ไทย', 'Thai'],
  'tr': ['Türkçe', 'Turkish'],
  'uk': ['Українська', 'Ukrainian'],
  'vi': ['Tiếng Việt', 'Vietnamese'],
  'yue': ['中文-广东话 粵語', 'Cantonese'],
  'zh': ['中文-普通话 國語', '中文', 'Chinese'],
};
