import 'dart:convert';

import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// The longest answer read: a list of 500 fics with their tags is well
/// under this.
const int _mostAnswer = 4 * 1024 * 1024;

/// The most fics taken from one list.
const mostListed = 500;

final _id = RegExp(r'^\d{1,12}$');

/// What the page script's `read` says the page at [address] is, as far
/// as it can be believed.
///
/// The page is not trusted: a site's own scripts can make the answer say
/// anything. Which site and which fic come from [address], and an answer
/// that disagrees is a story with no fic (shown, with nothing kept about
/// it) or a list without the entries that do not belong.
///
/// Null: no answer yet, or none that can be read.
SitePage? sitePageFrom(String answer, {required Uri address}) {
  if (answer.isEmpty || answer.length > _mostAnswer) return null;
  if (!isStorySite(address)) return null;
  final Object? said;
  try {
    said = jsonDecode(answer);
  } on FormatException {
    return null;
  }
  if (said is! Map<String, dynamic>) return null;
  final site = siteOf(address);
  return switch (said['kind']) {
    'story' => _story(said, site, address),
    'listing' => _listing(said, site, address),
    'fandoms' => _fandoms(said, site, address),
    'other' => OtherPage(
      ofFic: said['fic'] == true,
      forward: _address(said['forward']),
    ),
    _ => null,
  };
}

StoryPage _story(Map<String, dynamic> said, String site, Uri address) {
  const unknown = StoryPage(
    fic: null,
    meta: {},
    here: 1,
    whole: false,
    atEnd: false,
    through: null,
  );
  final fic = ficAt(address);
  final work = said['work'];
  final here = said['here'];
  if (fic == null || work is! Map<String, dynamic>) return unknown;
  if (work['site'] != site || work['siteWorkId'] != fic.siteWorkId) {
    return unknown;
  }
  if (here is! int || here < 1 || here > 100000) return unknown;
  final at = said['at'];
  return StoryPage(
    fic: fic,
    meta: work,
    here: here,
    whole: said['whole'] == true,
    atEnd: said['end'] == true,
    through: at is num && at >= 0 && at <= 1 ? at.toDouble() : null,
  );
}

ListingPage _listing(Map<String, dynamic> said, String site, Uri address) {
  final fics = <Listed>[];
  final seen = <String>{};
  if (said['works'] case final List<dynamic> works) {
    for (final work in works) {
      if (fics.length == mostListed) break;
      if (work is! Map<String, dynamic> || work['site'] != site) continue;
      final id = work['siteWorkId'];
      if (id is! String || !_id.hasMatch(id) || !seen.add(id)) continue;
      fics.add(Listed(WorkId(site: site, siteWorkId: id), work));
    }
  }
  final told = _address(said['next']);
  final next = told != null && isStorySite(told) && siteOf(told) == site
      ? told
      : null;
  return ListingPage(
    site: site,
    fics: fics,
    wanted: [
      if (said['wanted'] case final List<dynamic> wanted)
        for (final id in wanted.take(mostListed))
          if (id is String && seen.contains(id)) id,
    ],
    next: next,
    // (Whether the list is one the app goes through by itself is told from
    // where the page is, never from what the page says of itself.)
    onward: onward(address, next),
    ended: next == null && said['end'] == true,
    choices: ListChoices.fromJson(said['choices']),
  );
}

/// The most fandoms taken from one list (FanFiction.Net's Books has some
/// thousands).
const mostFandoms = 50000;

FandomsPage _fandoms(Map<String, dynamic> said, String site, Uri address) =>
    FandomsPage(
      site: site,
      fandoms: [
        if (said['fandoms'] case final List<dynamic> fandoms)
          for (final fandom in fandoms.take(mostFandoms))
            if (fandom case {'name': final String name, 'url': final String url}
                when name.isNotEmpty && name.length <= 300)
              if (_address(url) case final to?
                  // (Only a list of fics on the same site as the page's own
                  // address, at an address the reader opens: on any of the
                  // site's hosts, since the page script gives each one's on
                  // www.fanfiction.net. Never one the page sends anywhere
                  // else.)
                  when isStorySite(to) &&
                      siteOf(to) == site &&
                      to.pathSegments.where((part) => part.isNotEmpty).length ==
                          2)
                (name: name, address: to),
      ],
    );

Uri? _address(Object? given) =>
    given is String && given.length <= 2000 ? Uri.tryParse(given) : null;
