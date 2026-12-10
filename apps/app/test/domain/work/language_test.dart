// The language a fic is written in, as its site names it, told as the tag
// that a screen reader and an e-reader know a language by.

import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/work/language.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('every tag is one a browser or a phone can take: a language, and '
      'where it matters the country it is written in', () {
    for (final tag in languageTags) {
      expect(tag, matches(RegExp(r'^[a-z]{2,3}(-[A-Z]{2})?$')), reason: tag);
    }
  });
}
