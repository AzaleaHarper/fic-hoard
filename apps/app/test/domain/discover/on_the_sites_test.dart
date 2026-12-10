import 'package:fic_hoard/domain/discover/catalogue.dart';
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

  ffnTests();
}

void ffnTests() {
  final house = Uri.parse('https://www.fanfiction.net/cartoon/Owl-House/');
  const languages = {'English': '1', 'Español': '2', 'Русский': '10'};
  const characters = {
    'Luz N.': '176858',
    'Amity B.': '176860',
    'Creepy Luz': '185877',
    'Eda': '176862',
    'Hunter': '191201',
    'Willow P.': '176891',
  };
  String asked(
    String filters, {
    BrowseOrder order = BrowseOrder.updated,
    bool own = true,
  }) {
    final ask = listingIn(
      'ffn',
      '',
      filters: Filters.parse(filters),
      order: order,
      ffnFandom: house,
      ffnLanguages: own ? languages : const {},
      ffnCharacters: own ? characters : const {},
    );
    return '${ask.address}'.replaceFirst('$house', '');
  }

  test("a fandom's own page on FanFiction.Net is asked for what of the "
      'filters its form takes, its own languages and characters by their '
      'codes there', () {
    const lumity =
        'fandom:"The Owl House (Cartoon)" genre:romance '
        'genre:hurt/comfort pairing:"Amity Blight/Luz Noceda" '
        'language:english';
    // Nothing to narrow it by: every rating (by itself it leaves out M).
    expect(asked(''), '?&srt=1&r=10');
    expect(asked('', order: BrowseOrder.liked), '?&srt=4&r=10');
    // Two genres, English, and the two of the pairing. (Not its "Pairing"
    // box: that leaves out the two in a pairing of three, which the app
    // keeps.)
    expect(asked(lumity), '?&srt=1&g1=2&g2=20&lan=1&r=10&c1=176860&c2=176858');
    // Before its page is read, it is asked for what every fandom's form
    // takes alike.
    expect(asked(lumity, own: false), '?&srt=1&g1=2&g2=20&r=10');
    expect(ffnWantsOwnCodes(Filters.parse(lumity)), isTrue);
    expect(ffnWantsOwnCodes(Filters.parse('genre:romance words>5k')), isFalse);
    for (final own in ['language:spanish', 'character:Eda', 'pairing:A/B']) {
      expect(ffnWantsOwnCodes(Filters.parse(own)), isTrue, reason: own);
    }
  });

  test("FanFiction.Net's genres, ratings, lengths and finished fics are "
      'asked for as every fandom’s form does, and only where none the app '
      'keeps is left out', () {
    // A fic there has two genres at most.
    expect(
      asked('genre:angst genre:humor genre:family'),
      '?&srt=1&g1=10&g2=3&r=10',
    );
    // Each by its code in the form (as read there on 10 December 2026).
    // Western, which its search still knows, is not in it.
    const codes = {
      'Adventure': 6,
      'Angst': 10,
      'Crime': 18,
      'Drama': 4,
      'Family': 19,
      'Fantasy': 14,
      'Friendship': 21,
      'General': 1,
      'Horror': 8,
      'Humor': 3,
      'Hurt/Comfort': 20,
      'Mystery': 7,
      'Parody': 9,
      'Poetry': 5,
      'Romance': 2,
      'Sci-Fi': 13,
      'Spiritual': 15,
      'Supernatural': 11,
      'Suspense': 12,
      'Tragedy': 16,
    };
    for (final genre in genreNames) {
      expect(asked('genre:"$genre"'), switch (codes[genre]) {
        final code? => '?&srt=1&g1=$code&r=10',
        null => '?&srt=1&r=10',
      }, reason: genre);
    }
    expect(genreNames.where((genre) => codes[genre] == null), ['Western']);
    // K and K+ are general, T teen, M mature.
    for (final (ratings, r) in [
      ('general', 102),
      ('general,teen', 103),
      ('teen', 3),
      ('mature', 4),
      ('mature,explicit', 4),
      ('teen,mature', 10),
      ('general,mature', 10),
      ('general,teen,mature', 10),
      ('explicit', 10),
    ]) {
      expect(asked('rating:$ratings'), '?&srt=1&r=$r', reason: ratings);
    }
    // More than a length below the least asked for ("words>10k" keeps a
    // fic of just 10,000 words, which "more than 10,000" leaves out); fewer
    // than one above the most. (Its own are 1,000 to 100,000 words.)
    for (final (words, len) in [
      ('words>150k', '&len=100'),
      ('words>100001', '&len=100'),
      ('words>100k', '&len=60'),
      ('words>60001', '&len=60'),
      ('words>60k', '&len=40'),
      ('words>40001', '&len=40'),
      ('words>40k', '&len=20'),
      ('words>20001', '&len=20'),
      ('words>20k', '&len=10'),
      ('words>12k', '&len=10'),
      ('words>10001', '&len=10'),
      ('words>10k', '&len=5'),
      ('words>5001', '&len=5'),
      ('words>5k', '&len=1'),
      ('words>1001', '&len=1'),
      ('words>1k', ''),
      ('words>500', ''),
      ('words<800', '&len=11'),
      ('words<999', '&len=11'),
      ('words<1k', '&len=51'),
      ('words<3k', '&len=51'),
      ('words<4999', '&len=51'),
      ('words<5k', ''),
      ('words>12k words<50k', '&len=10'),
    ]) {
      expect(asked(words), '?&srt=1&r=10$len', reason: words);
    }
    expect(asked('complete:yes'), '?&srt=1&r=10&s=2');
  });

  test("FanFiction.Net's characters and languages are a fandom's own: the "
      'one character the app keeps to for a name asked for, and the '
      'language named either way', () {
    // Characters, not a pairing.
    expect(
      asked('character:"Luz Noceda" character:"Willow Park"'),
      '?&srt=1&r=10&c1=176858&c2=176891',
    );
    // Two pairings, or a pairing and a character: the people.
    expect(
      asked('pairing:"Luz Noceda/Amity Blight" pairing:"Hunter/Willow Park"'),
      '?&srt=1&r=10&c1=176858&c2=176860&c3=191201&c4=176891',
    );
    expect(
      asked('pairing:"Luz Noceda/Amity Blight" character:Eda'),
      '?&srt=1&r=10&c1=176858&c2=176860&c3=176862',
    );
    // A friendship, the same; spaces round the names, or a name of nothing,
    // no matter.
    expect(
      asked('pairing:"Luz Noceda & Amity Blight"'),
      '?&srt=1&r=10&c1=176858&c2=176860',
    );
    expect(
      asked('pairing:" Luz Noceda / Amity Blight "'),
      '?&srt=1&r=10&c1=176858&c2=176860',
    );
    expect(asked('pairing:"Luz Noceda/ /"'), '?&srt=1&r=10&c1=176858');
    // One of the two not there: the other alone. Nobody there: no one.
    expect(asked('pairing:"Luz Noceda/Belos"'), '?&srt=1&r=10&c1=176858');
    expect(asked('character:Belos'), '?&srt=1&r=10');
    // A name that is more than one of them there is none of them: the app
    // keeps to each.
    expect(asked('character:Luz'), '?&srt=1&r=10');
    expect(asked('character:Luz character:Eda'), '?&srt=1&r=10&c1=176862');
    // Each once (as the fandom names her, and in full); four at most.
    expect(
      asked(
        'character:"Luz Noceda" character:"Luz N." character:Eda '
        'character:Hunter character:"Willow Park" character:"Amity Blight"',
      ),
      '?&srt=1&r=10&c1=176858&c2=176862&c3=191201&c4=176891',
    );
    // A language named either way; one its fics are not in is not asked.
    expect(asked('language:Español'), '?&srt=1&lan=2&r=10');
    expect(asked('language:russian'), '?&srt=1&lan=10&r=10');
    expect(asked('language:french'), '?&srt=1&r=10');
    // A fandom whose form named one language two ways: neither, for asking
    // for one would leave out the fics of the other.
    final twice = listingIn(
      'ffn',
      '',
      filters: Filters.parse('language:russian'),
      ffnFandom: house,
      ffnLanguages: const {'Русский': '10', 'Russian': '99'},
    );
    expect('${twice.address}', '$house?&srt=1&r=10');
  });
}

final Filters _leverage = Filters.parse(
  'fandom:Leverage complete:yes character:Parker character:"Eliot Spencer" '
  'pairing:Parker/Eliot genre:romance tag:Heist words>10k words<50k',
);

final Filters _notAsked = Filters.parse('rating:teen -tag:angst words>5k');
