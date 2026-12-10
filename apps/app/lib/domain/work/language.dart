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
// of them among some words, and the words could be in it. (Not here: a
// language written in two kinds of letters, as Serbian, Punjabi, Kazakh,
// Kurdish and Azerbaijani are, and Taiwanese and Hakka in characters or
// in the letters English has.)
final Map<String, RegExp> _letters = {
  for (final tag in ['ru', 'uk', 'be', 'bg', 'mk']) tag: _cyrillic,
  for (final tag in ['ba', 'ky', 'cv', 'ce', 'myv', 'sah']) tag: _cyrillic,
  for (final tag in ['el', 'grc', 'tsd'])
    tag: RegExp('[\u0370-\u03FF\u1F00-\u1FFF]'),
  'hy': RegExp('[\u0530-\u058F\uFB13-\uFB17]'),
  'ka': RegExp('[\u10A0-\u10FF\u1C90-\u1CBF\u2D00-\u2D2F]'),
  for (final tag in ['ar', 'fa', 'ur', 'ps'])
    tag: RegExp('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFC]'),
  for (final tag in ['he', 'yi']) tag: RegExp('[\u0590-\u05FF]'),
  'dv': RegExp('[\u0780-\u07BF]'),
  for (final tag in ['hi', 'mr']) tag: RegExp('[\u0900-\u097F]'),
  'bn': RegExp('[\u0980-\u09FF]'),
  'ta': RegExp('[\u0B80-\u0BFF]'),
  'te': RegExp('[\u0C00-\u0C7F]'),
  'kn': RegExp('[\u0C80-\u0CFF]'),
  'ml': RegExp('[\u0D00-\u0D7F]'),
  'si': RegExp('[\u0D80-\u0DFF]'),
  'th': RegExp('[\u0E00-\u0E7F]'),
  'bo': RegExp('[\u0F00-\u0FFF]'),
  'my': RegExp('[\u1000-\u109F]'),
  for (final tag in ['am', 'ti']) tag: RegExp('[\u1200-\u139F]'),
  'km': RegExp('[\u1780-\u17FF]'),
  'ko': RegExp('[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7AF]'),
  // (Japanese in its own two, and in the characters it shares with
  // Chinese.)
  'ja': RegExp('[\u3040-\u30FF$_han]'),
  for (final tag in ['zh', 'yue', 'wuu']) tag: RegExp('[$_han]'),
};
const _han = '\u3400-\u4DBF\u4E00-\u9FFF';
final _cyrillic = RegExp('[\u0400-\u052F]');

final Map<String, String> _tags = {
  for (final MapEntry(key: tag, value: names) in _named.entries)
    for (final name in names) fold(name): tag,
};

// Each language by the names it goes by: its own, and the English one.
// Its own is the one Archive of Our Own gives it, for every language that
// site lists (as it did on 2026-12-10) that is one written language: not
// its signed ones, nor those made up for a story that have no tag, nor a
// family of languages. (A name that no site uses does no harm here; a
// wrong tag for a name would, so only what is certain is listed.)
const _named = {
  'af': ['Afrikaans'],
  'ain': ['Aynu itak | アイヌ イタㇰ'],
  'akk': ['𒀝𒅗𒁺𒌑'],
  'ale': ['Unangam Tunuu'],
  'am': ['አማርኛ'],
  'ang': ['Eald Englisċ'],
  'ar': ['العربية', 'Arabic'],
  'arc': ['ܐܪܡܝܐ | ארמיא'],
  'ast': ['asturianu'],
  'az': ['Azərbaycan dili | آذربایجان دیلی'],
  'ba': ['Башҡорт теле'],
  'bar': ['Boarisch'],
  'be': ['Беларуская', 'Belarusian'],
  'bg': ['Български', 'Bulgarian'],
  'bn': ['বাংলা', 'Bengali'],
  'bo': ['བོད་སྐད་'],
  'br': ['Brezhoneg'],
  'bs': ['Bosanski', 'Bosnian'],
  'bua': ['Буряад хэлэн | ᠪᠤᠷᠢᠶᠠᠳ ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ'],
  'ca': ['Català', 'Catalan'],
  'ce': ['Нохчийн мотт'],
  'ceb': ['Cebuano'],
  'ch': ['Finuʼ Chamorro'],
  'chn': ['Chinuk Wawa'],
  'chr': ['ᏣᎳᎩ ᎦᏬᏂᎯᏍᏗ'],
  'cop': ['ϯⲙⲉⲧⲣⲉⲙⲛ̀ⲭⲏⲙⲓ'],
  'crh': ['къырымтатар тили | qırımtatar tili'],
  'cs': ['Čeština', 'Czech'],
  'cv': ['Чӑваш чӗлхи'],
  'cy': ['Cymraeg', 'Welsh'],
  'da': ['Dansk', 'Danish'],
  'de': ['Deutsch', 'German'],
  'dv': ['ދިވެހި,'],
  'egy': ['𓂋𓏺𓈖 𓆎𓅓𓏏𓊖'],
  'el': ['Ελληνικά', 'Greek'],
  'en': ['English'],
  'enm': ['Middel Englisch'],
  'eo': ['Esperanto'],
  'es': ['Español', 'Spanish'],
  'et': ['eesti keel', 'Eesti', 'Estonian'],
  'eu': ['Euskara', 'Basque'],
  'fa': ['فارسی', 'Persian', 'Farsi'],
  'fi': ['Suomi', 'Finnish'],
  'fil': ['Filipino', 'Tagalog'],
  'fr': ['Français', 'French'],
  'frr': ['Friisk'],
  'fuc': ['Pulaar'],
  'fur': ['Furlan'],
  'fy': ['Frysk'],
  'ga': ['Gaeilge', 'Irish'],
  'gd': ['Gàidhlig'],
  'gl': ['Galego', 'Galician'],
  'got': ['𐌲𐌿𐍄𐌹𐍃𐌺𐌰'],
  'grc': ['Ἑλληνικὴ φωνή'],
  'gyn': ['Creolese'],
  'ha': ['Hausa | هَرْشَن هَوْسَ'],
  'hak': ['中文-客家话'],
  'haw': ['ʻŌlelo Hawaiʻi'],
  'he': ['עברית', 'Hebrew'],
  'hi': ['हिन्दी', 'Hindi'],
  'hnj': ['Moob leeg'],
  'hr': ['Hrvatski', 'Croatian'],
  'ht': ['kreyòl ayisyen'],
  'hu': ['Magyar', 'Hungarian'],
  'hy': ['հայերեն'],
  'ia': ['Interlingua'],
  'id': ['Bahasa Indonesia', 'Indonesian'],
  'is': ['Íslenska', 'Icelandic'],
  'it': ['Italiano', 'Italian'],
  'ja': ['日本語', 'Japanese'],
  'jv': ['Basa Jawa'],
  'ka': ['ქართული'],
  'kk': ['qazaqşa | қазақша'],
  'kl': ['Kalaallisut'],
  'km': ['ភាសាខ្មែរ'],
  'kn': ['ಕನ್ನಡ'],
  'ko': ['한국어', 'Korean'],
  'ku': ['Kurdî | کوردی'],
  'kw': ['Kernewek'],
  'ky': ['Кыргызча'],
  'la': ['Lingua latina', 'Latin'],
  'lad': ['Ladino / לאדינו'],
  'lb': ['Lëtzebuergesch'],
  'lt': ['Lietuvių kalba', 'Lietuvių', 'Lithuanian'],
  'lv': ['Latviešu valoda', 'Latviešu', 'Latvian'],
  'mi': ['te reo Māori'],
  'mic': ["Mi'kmaq"],
  'mik': ['Mikisúkî'],
  'mk': ['Македонски', 'Macedonian'],
  'ml': ['മലയാളം'],
  'mn': ['ᠮᠣᠩᠭᠣᠯ ᠪᠢᠴᠢᠭ᠌ | Монгол Кирилл үсэг'],
  'mnc': ['ᠮᠠᠨᠵᡠ ᡤᡳᠰᡠᠨ'],
  'moh': ['Kanienʼkéha'],
  'mr': ['मराठी'],
  'ms': ['Bahasa Malaysia', 'Bahasa Melayu', 'Malay'],
  'mt': ['Malti'],
  'mww': ['Hmoob dawb'],
  'my': ['မြန်မာဘာသာ'],
  'myv': ['Эрзянь кель'],
  'nan': ['中文-闽南话 臺語'],
  'nds': ['Plattdüütsch'],
  'nl': ['Nederlands', 'Dutch'],
  'nl-BE': ['Vlaams Nederlands'],
  'no': ['Norsk', 'Norwegian'],
  'oj': ['Anishinaabemowin'],
  'ood': ['O’odham Ñiok'],
  'ota': ['لسان عثمانى'],
  'pa': ['ਪੰਜਾਬੀ', 'Punjabi'],
  'pdc': ['Pennsilfaanisch Deitsch'],
  'pl': ['Polski', 'Polish'],
  'ppl': ['Nawat'],
  'ps': ['پښتو'],
  'pt': ['Português', 'Portuguese'],
  'pt-BR': ['Português brasileiro'],
  'pt-PT': ['Português europeu'],
  'qya': ['Quenya'],
  'ro': ['Română', 'Romanian'],
  'rom': ['RRomani Ćhib'],
  'ru': ['Русский', 'Russian'],
  'sah': ['саха тыла'],
  'sco': ['Scots'],
  'si': ['සිංහල'],
  'sjn': ['Sindarin'],
  'sk': ['Slovenčina', 'Slovak'],
  'sl': ['Slovenščina', 'Slovenian', 'Slovene'],
  'so': ['af Soomaali'],
  'sq': ['Shqip', 'Albanian'],
  'sr': ['Српски', 'Srpski', 'Serbian'],
  'su': ['ᮘᮞ ᮞᮥᮔ᮪ᮓ | Basa Sunda'],
  'sux': ['𒅴𒂠'],
  'sv': ['Svenska', 'Swedish'],
  'sw': ['Kiswahili', 'Swahili'],
  'ta': ['தமிழ்'],
  'te': ['తెలుగు'],
  'th': ['ไทย', 'Thai'],
  'ti': ['ትግርኛ'],
  'tlh': ['tlhIngan-Hol'],
  'tok': ['toki pona'],
  'tpi': ['Tok Pisin'],
  'tr': ['Türkçe', 'Turkish'],
  'trf': ['Trinidadian Creole'],
  'tsd': ['τσακώνικα'],
  'tt': ['татар теле'],
  'ug': ['ئۇيغۇر تىلى'],
  'uk': ['Українська', 'Ukrainian'],
  'ur': ['اُردُو'],
  'uz': ["O'zbekcha"],
  'vi': ['Tiếng Việt', 'Vietnamese'],
  'vo': ['Volapük'],
  'wa': ['Walon'],
  'wuu': ['中文-吴语'],
  'xal': ['Хальмг Өөрдин келн'],
  'yi': ['יידיש'],
  'yua': ['maayaʼ tʼàan'],
  'yue': ['中文-广东话 粵語', 'Cantonese'],
  'zh': ['中文-普通话 國語', '中文', 'Chinese'],
  'zu': ['isiZulu'],
};
