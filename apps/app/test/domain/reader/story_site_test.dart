// Which addresses the reader opens inside the app, and which fic an
// address is of: told from the address alone, never from the page.

import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('an address the reader opens in the app', () {
    test("is a fic site's own, over https", () {
      for (final address in [
        'https://archiveofourown.org/works/1',
        'https://archiveofourown.org/',
        'https://www.fanfiction.net/s/1/2/',
        'https://m.fanfiction.net/s/1',
        'https://fanfiction.net/s/1',
        'HTTPS://ArchiveOfOurOwn.org/works/1',
        'https://archiveofourown.org:443/works/1',
      ]) {
        expect(isStorySite(Uri.parse(address)), isTrue, reason: address);
      }
    });

    test('is nothing else', () {
      for (final address in [
        'http://archiveofourown.org/works/1',
        'https://www.archiveofourown.org/works/1',
        'https://archiveofourown.org.evil.example/works/1',
        'https://evil.example/archiveofourown.org/works/1',
        'https://archiveofourown.gay/works/1',
        'https://ao3.org/works/1',
        'https://user@archiveofourown.org/works/1',
        'https://archiveofourown.org@evil.example/works/1',
        'https://archiveofourown.org:8443/works/1',
        'https://example.org/',
        'javascript:alert(1)',
        'intent://archiveofourown.org/works/1#Intent;scheme=https;end',
        'file:///archiveofourown.org',
        'archiveofourown.org/works/1',
        '',
      ]) {
        expect(isStorySite(Uri.parse(address)), isFalse, reason: address);
      }
    });
  });

  group('the fic an address is of', () {
    test('on Archive of Our Own is the number after /works/, wherever in '
        'the address that is', () {
      for (final (address, id) in [
        ('https://archiveofourown.org/works/123', '123'),
        ('https://archiveofourown.org/works/123/', '123'),
        ('https://archiveofourown.org/works/123/chapters/456', '123'),
        ('https://archiveofourown.org/works/123/navigate#chapter-3', '123'),
        ('https://archiveofourown.org/works/123?view_full_work=true', '123'),
        ('https://archiveofourown.org/collections/x/works/123', '123'),
      ]) {
        expect(
          ficAt(Uri.parse(address)),
          WorkId(site: 'ao3', siteWorkId: id),
          reason: address,
        );
      }
    });

    test('on FanFiction.Net is the number after /s/ at its start', () {
      for (final address in [
        'https://www.fanfiction.net/s/987',
        'https://www.fanfiction.net/s/987/4/',
        'https://m.fanfiction.net/s/987/4/A-Title',
        'https://fanfiction.net/s/987/',
      ]) {
        expect(
          ficAt(Uri.parse(address)),
          const WorkId(site: 'ffn', siteWorkId: '987'),
          reason: address,
        );
      }
    });

    test('is none where the address is not of a fic', () {
      for (final address in [
        'https://archiveofourown.org/',
        'https://archiveofourown.org/works',
        'https://archiveofourown.org/works/search?q=rain',
        'https://archiveofourown.org/works/12x',
        'https://archiveofourown.org/works/1234567890123',
        'https://archiveofourown.org/users/someone/works',
        'https://www.fanfiction.net/u/987/',
        'https://www.fanfiction.net/x/s/987/',
        'https://evil.example/works/123',
        'http://archiveofourown.org/works/123',
      ]) {
        expect(ficAt(Uri.parse(address)), isNull, reason: address);
      }
    });
  });

  group('where a chapter list may send the reader on to', () {
    const fic = WorkId(site: 'ao3', siteWorkId: '123');

    test('is a chapter of the same fic', () {
      expect(
        leadsOn(
          Uri.parse('https://archiveofourown.org/works/123/chapters/456'),
          fic,
        ),
        isTrue,
      );
    });

    test('is nowhere else', () {
      for (final address in [
        'https://archiveofourown.org/works/124/chapters/456',
        'https://archiveofourown.org/works/123/chapters/456/comments',
        'https://archiveofourown.org/works/123/chapters/',
        'https://archiveofourown.org/works/123',
        'https://archiveofourown.org/works/123/chapters/456?x=1',
        'https://archiveofourown.org/users/login',
        'https://evil.example/works/123/chapters/456',
        'http://archiveofourown.org/works/123/chapters/456',
        'javascript:alert(1)',
      ]) {
        expect(leadsOn(Uri.parse(address), fic), isFalse, reason: address);
      }
      expect(
        leadsOn(
          Uri.parse('https://www.fanfiction.net/s/123/2/'),
          const WorkId(site: 'ffn', siteWorkId: '123'),
        ),
        isFalse,
      );
    });
  });

  test('a fic’s kudos button is on its page on Archive of Our Own, in the '
      'part called "feedback"; the other sites have no address for theirs', () {
    expect(
      '${kudosAddress(const WorkId(site: 'ao3', siteWorkId: '777'))}',
      'https://archiveofourown.org/works/777#feedback',
    );
    for (final site in ['ffn', 'sb', 'sv', 'elsewhere']) {
      expect(
        kudosAddress(WorkId(site: site, siteWorkId: '777')),
        isNull,
        reason: site,
      );
    }
    for (final (address, isOne) in [
      ('https://archiveofourown.org/works/777#feedback', true),
      ('https://archiveofourown.org/works/777/chapters/9#feedback', true),
      ('https://archiveofourown.org/works/777#comments', false),
      ('https://archiveofourown.org/works/777', false),
      ('https://archiveofourown.org/works/search#feedback', false),
      ('https://www.fanfiction.net/s/777/1/#feedback', false),
      ('https://example.org/works/777#feedback', false),
    ]) {
      expect(isKudosAddress(Uri.parse(address)), isOne, reason: address);
    }
  });
}
