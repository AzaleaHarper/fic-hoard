import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a fandom is written as Archive of Our Own writes a tag in an '
      'address', () {
    for (final (fandom, address) in [
      (
        'Harry Potter - J. K. Rowling',
        'Harry%20Potter%20-%20J*d*%20K*d*%20Rowling',
      ),
      ('Fate/stay night', 'Fate*s*stay%20night'),
      ('Dungeons & Dragons', 'Dungeons%20*a*%20Dragons'),
      ('Who? #1', 'Who*q*%20*h*1'),
      ('Avatar: The Last Airbender', 'Avatar:%20The%20Last%20Airbender'),
      ('100%', '100%25'),
    ]) {
      expect(
        '${ao3Fandom(fandom)}',
        'https://archiveofourown.org/tags/$address/works',
        reason: fandom,
      );
    }
  });

  test("the sites' own search: with the words typed, or the page to type "
      'them in', () {
    expect(
      '${siteSearch('ao3', ' slow burn ')}',
      'https://archiveofourown.org/works/search'
          '?work_search%5Bquery%5D=slow+burn',
    );
    expect(
      '${siteSearch('ffn', 'slow burn')}',
      'https://www.fanfiction.net/search/?keywords=slow+burn&type=fic',
    );
    expect(
      '${siteSearch('ao3', '  ')}',
      'https://archiveofourown.org/works/search',
    );
    expect('${siteSearch('ffn', '')}', 'https://www.fanfiction.net/search/');
  });
}
