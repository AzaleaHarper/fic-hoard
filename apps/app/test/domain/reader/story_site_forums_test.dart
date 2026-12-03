// The story forums (SpaceBattles, Sufficient Velocity): a thread is a fic,
// read in the forum's reader mode.

import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a thread is a fic, whatever its address says around the number', () {
    for (final (address, site) in [
      ('https://forums.spacebattles.com/threads/a-title.4242/', 'sb'),
      ('https://forums.spacebattles.com/threads/4242/', 'sb'),
      ('https://forum.spacebattles.com/threads/a-title.4242/page-7', 'sb'),
      (
        'https://forums.spacebattles.com/threads/a-title.4242/reader/'
            'page-2#chapter-14',
        'sb',
      ),
      ('https://forums.sufficientvelocity.com/threads/a-quest.4242/', 'sv'),
    ]) {
      expect(
        ficAt(Uri.parse(address)),
        WorkId(site: site, siteWorkId: '4242'),
        reason: address,
      );
    }
  });

  test('the rest of a forum opens in the reader, but is no fic', () {
    for (final address in [
      'https://forums.spacebattles.com/forums/creative-writing.18/',
      'https://forums.spacebattles.com/posts/9002/',
      'https://forums.spacebattles.com/search/1/?q=x',
    ]) {
      final at = Uri.parse(address);
      expect(isStorySite(at), isTrue, reason: address);
      expect(ficAt(at), isNull, reason: address);
    }
    for (final address in [
      'http://forums.spacebattles.com/threads/4242/',
      'https://spacebattles.com/threads/4242/',
      'https://forums.spacebattles.com.evil.example/threads/4242/',
      'https://sufficientvelocity.com/threads/4242/',
    ]) {
      expect(isStorySite(Uri.parse(address)), isFalse, reason: address);
    }
  });

  test("a forum fic's first page is its reader's first page", () {
    expect(
      ficAddress(const WorkId(site: 'sb', siteWorkId: '4242')),
      Uri.parse('https://forums.spacebattles.com/threads/4242/reader/'),
    );
    expect(
      ficAddress(const WorkId(site: 'sv', siteWorkId: '7')),
      Uri.parse('https://forums.sufficientvelocity.com/threads/7/reader/'),
    );
    expect(siteOf(Uri.parse('https://forum.spacebattles.com/')), 'sb');
  });

  test('a chapter list sends the reader on only on Archive of Our Own', () {
    expect(
      leadsOn(
        Uri.parse('https://forums.spacebattles.com/threads/4242/reader/'),
        const WorkId(site: 'sb', siteWorkId: '4242'),
      ),
      isFalse,
    );
  });
}
