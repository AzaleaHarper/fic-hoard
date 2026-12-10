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
