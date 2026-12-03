import 'package:fic_hoard/domain/discover/filters.dart';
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
      'https://www.fanfiction.net/search/?keywords=slow+burn&ready=1&type=story',
    );
    expect(
      '${siteSearch('ao3', '  ')}',
      'https://archiveofourown.org/works/search',
    );
    expect('${siteSearch('ffn', '')}', 'https://www.fanfiction.net/search/');
  });

  test('the sites searched with the catalogue: newest update first, as '
      'each site writes it', () {
    expect(
      '${siteListing('ao3', ' slow burn ')}',
      'https://archiveofourown.org/works/search'
          '?work_search%5Bquery%5D=slow+burn'
          '&work_search%5Bsort_column%5D=revised_at'
          '&work_search%5Bsort_direction%5D=desc',
    );
    expect(
      '${siteListing('ao3', 'heist', filters: _leverage)}',
      'https://archiveofourown.org/works/search'
          '?work_search%5Bquery%5D=heist'
          '&work_search%5Bsort_column%5D=revised_at'
          '&work_search%5Bsort_direction%5D=desc'
          '&work_search%5Bcomplete%5D=T'
          '&work_search%5Bfandom_names%5D=Leverage'
          '&work_search%5Bcharacter_names%5D=Parker%2CEliot+Spencer'
          '&work_search%5Brelationship_names%5D=Parker%2FEliot'
          '&work_search%5Bfreeform_names%5D=Romance%2CHeist'
          '&work_search%5Bword_count%5D=10000-50000',
    );
    // (What its form cannot be asked for is not asked: the app keeps to
    // it after.)
    expect(
      '${siteListing('ao3', 'heist', filters: _notAsked)}',
      'https://archiveofourown.org/works/search'
          '?work_search%5Bquery%5D=heist'
          '&work_search%5Bsort_column%5D=revised_at'
          '&work_search%5Bsort_direction%5D=desc'
          '&work_search%5Bword_count%5D=%3E5000',
    );
    // (FanFiction.Net's search knows none of them.)
    expect(
      '${siteListing('ffn', 'slow burn', filters: _leverage)}',
      'https://www.fanfiction.net/search/'
          '?keywords=slow+burn&ready=1&type=story&sort=dateupdate',
    );
  });
}

final Filters _leverage = Filters.parse(
  'fandom:Leverage complete:yes character:Parker character:"Eliot Spencer" '
  'pairing:Parker/Eliot genre:romance tag:Heist words>10k words<50k',
);

final Filters _notAsked = Filters.parse('rating:teen -tag:angst words>5k');
