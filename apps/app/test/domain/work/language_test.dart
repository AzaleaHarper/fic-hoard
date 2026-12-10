// The language a fic is written in, as its site names it, told as the tag
// that a screen reader and an e-reader know a language by.

import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/work/language.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ao3_languages.dart';

// A site's own short name for a language, as the tag for it, where the two
// are not the same: a tag is the shortest name a language has, and says a
// country the way tags do.
const _asTag = {
  'afr': 'af',
  'amh': 'am',
  'azj': 'az',
  'bod': 'bo',
  'bos': 'bs',
  'cha': 'ch',
  'chv': 'cv',
  'cor': 'kw',
  'div': 'dv',
  'fry': 'fy',
  'hau': 'ha',
  'kal': 'kl',
  'kan': 'kn',
  'kat': 'ka',
  'kaz': 'kk',
  'khm': 'km',
  'kir': 'ky',
  'mon': 'mn',
  'mri': 'mi',
  // (The site's Dutch as written in Flanders.)
  'nld': 'nl-BE',
  'oji': 'oj',
  'ptBR': 'pt-BR',
  'ptPT': 'pt-PT',
  'slv': 'sl',
  'sun': 'su',
  'tat': 'tt',
  'tel': 'te',
  'tir': 'ti',
  'uig': 'ug',
  'urd': 'ur',
  'uzb': 'uz',
  'vol': 'vo',
  'wln': 'wa',
};

// What the site lists that is no one language to tell words in.
const _noneToTell = {
  // Signed, not written: what is written of it is in another language.
  'ase', 'bfi', 'fcs',
  // Made up for a story, and with no tag of its own.
  'qkz', 'qlq', 'qmd', 'qnv', 'tqx',
  // A family of languages.
  'gem', 'nah', 'sla', 'smi',
};

void main() {
  test('Archive of Our Own names a language in its own words', () {
    const written = {
      'English': 'en',
      'Español': 'es',
      'Français': 'fr',
      'Deutsch': 'de',
      'Русский': 'ru',
      'Українська': 'uk',
      'العربية': 'ar',
      'עברית': 'he',
      '日本語': 'ja',
      '한국어': 'ko',
      'Bahasa Indonesia': 'id',
      'Tiếng Việt': 'vi',
      'Polski': 'pl',
      'Türkçe': 'tr',
      'Ελληνικά': 'el',
      'हिन्दी': 'hi',
      'ไทย': 'th',
    };
    for (final MapEntry(key: name, value: tag) in written.entries) {
      expect(languageTag(name), tag, reason: name);
    }
  });

  test('every language Archive of Our Own lists (as it did on 2026-12-10) '
      'is known by the name the site gives it, under the tag that is the '
      'site’s own short name for it; what is no one written language is '
      'none', () {
    expect(ao3Languages, hasLength(168));
    for (final MapEntry(key: name, value: code) in ao3Languages.entries) {
      expect(
        languageTag(name),
        _noneToTell.contains(code) ? isNull : _asTag[code] ?? code,
        reason: '$name ($code)',
      );
    }
  });

  test('where one language is written in more than one way, each way is '
      'its own', () {
    expect(languageTag('Português brasileiro'), 'pt-BR');
    expect(languageTag('Português europeu'), 'pt-PT');
    expect(languageTag('中文-普通话 國語'), 'zh');
    expect(languageTag('中文-广东话 粵語'), 'yue');
  });

  test('FanFiction.Net names a language in English', () {
    const written = {
      'English': 'en',
      'Spanish': 'es',
      'French': 'fr',
      'German': 'de',
      'Russian': 'ru',
      'Chinese': 'zh',
      'Japanese': 'ja',
      'Portuguese': 'pt',
      'Indonesian': 'id',
      'Dutch': 'nl',
      'Hebrew': 'he',
      'Farsi': 'fa',
      'Filipino': 'fil',
    };
    for (final MapEntry(key: name, value: tag) in written.entries) {
      expect(languageTag(name), tag, reason: name);
    }
  });

  test('every language the filters offer is known, under each name a site '
      'gives it', () {
    for (final names in languageNames.values) {
      for (final name in names) {
        expect(languageTag(name), isNotNull, reason: name);
      }
    }
  });

  test('a name written a little differently is the same language', () {
    expect(languageTag('español'), 'es');
    expect(languageTag('  Español '), 'es');
    expect(languageTag('ESPANOL'), 'es');
    expect(languageTag('русский'), 'ru');
  });

  test('what is not known as a language is none: nothing is guessed', () {
    expect(languageTag(null), isNull);
    expect(languageTag(''), isNull);
    // (FanFiction.Net offers these: neither is one language.)
    expect(languageTag('Scandinavian'), isNull);
    expect(languageTag('Devanagari'), isNull);
    expect(languageTag('Engl'), isNull);
  });

  test('words with none of the letters a language is written in are not '
      'in it: a title in English over a fic in Russian. A language written '
      'in letters it shares with others could always be', () {
    const own = {
      'ru': 'Письма из ниоткуда',
      'uk': 'Листи нізвідки',
      'be': 'Лісты',
      'bg': 'Писма',
      'mk': 'Писма',
      'el': 'Γράμματα',
      'ar': 'رسائل لم تُرسل',
      'fa': 'نامه‌ها',
      'he': 'מכתבים',
      'hi': 'पत्र',
      'bn': 'চিঠি',
      'th': 'จดหมาย',
      'ko': '편지',
      'ja': 'てがみ',
      'zh': '信件',
      'yue': '信件',
      'wuu': '信件',
      'ba': 'Хаттар',
      'ky': 'Каттар',
      'cv': 'Ҫырусем',
      'myv': 'Сёрмат',
      'ce': 'Кехаташ',
      'sah': 'Суруктар',
      'grc': 'ἐπιστολαί',
      'tsd': 'γράμματα',
      'hy': 'նամակներ',
      'ka': 'წერილები',
      'ur': 'خطوط',
      'ps': 'لیکونه',
      'yi': 'בריוו',
      'dv': 'ސިޓީ',
      'mr': 'पत्रे',
      'ml': 'കത്തുകൾ',
      'te': 'లేఖలు',
      'ta': 'கடிதங்கள்',
      'kn': 'ಪತ್ರಗಳು',
      'si': 'ලිපි',
      'km': 'សំបុត្រ',
      'my': 'စာများ',
      'bo': 'ཡི་གེ',
      'am': 'ደብዳቤዎች',
      'ti': 'ደብዳቤታት',
    };
    for (final MapEntry(key: tag, value: words) in own.entries) {
      expect(languageTags, contains(tag));
      expect(couldBeIn(tag, words), isTrue, reason: '$tag: $words');
      expect(couldBeIn(tag, 'Letters from Nowhere'), isFalse, reason: tag);
      // (Some of its letters are enough.)
      expect(couldBeIn(tag, 'Letters ($words)'), isTrue, reason: tag);
      expect(couldBeIn(tag, '1984'), isFalse, reason: tag);
    }
    // Japanese is written in three kinds of letters.
    expect(couldBeIn('ja', 'レモン'), isTrue);
    expect(couldBeIn('ja', '檸檬'), isTrue);

    for (final tag in ['fr', 'es', 'pt-BR', 'vi', 'en']) {
      expect(couldBeIn(tag, 'Letters from Nowhere'), isTrue, reason: tag);
    }
    // (Written in either of two: nothing can be said from its letters.)
    expect(couldBeIn('sr', 'Pisma'), isTrue);
    expect(couldBeIn('sr', 'Писма'), isTrue);
    expect(couldBeIn('pa', 'Letters'), isTrue);
    // (As are these, each named by the site in both.)
    for (final tag in ['kk', 'ku', 'az']) {
      expect(couldBeIn(tag, 'Letters'), isTrue, reason: tag);
    }
    // (And Taiwanese and Hakka, in characters and in the letters English
    // has.)
    for (final tag in ['nan', 'hak']) {
      expect(couldBeIn(tag, 'Letters'), isTrue, reason: tag);
    }
  });

  test('every tag is one a browser or a phone can take: a language, and '
      'where it matters the country it is written in', () {
    for (final tag in languageTags) {
      expect(tag, matches(RegExp(r'^[a-z]{2,3}(-[A-Z]{2})?$')), reason: tag);
    }
  });
}
