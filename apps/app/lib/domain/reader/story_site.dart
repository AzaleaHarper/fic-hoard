import 'package:fic_hoard/domain/work/work.dart';

/// A fic site the reader opens inside the app: the names its pages are
/// on, where a fic's id sits in an address there, and a fic's first page.
final class StorySite {
  const new({
    required this.id,
    required this.hosts,
    required this.fic,
    required this.first,
    this.kudos,
  });

  /// The site's short name, as the server knows it: `ao3`, `ffn`, `sb`...
  final String id;

  /// Every host name its pages are on. The first is the one the app goes to.
  final List<String> hosts;

  /// Where the fic's id is in a page's path (its first group).
  final RegExp fic;

  /// A fic's first page, from its id alone.
  final String Function(String id) first;

  /// The part of a fic's page that its kudos button is in (what follows
  /// the "#" in an address). Null: the site has no kudos, or no address
  /// leads to where a reader says as much there.
  final String? kudos;

  String get host => hosts.first;
}

/// The forums' threads: `/threads/some-title.123/` or `/threads/123/`,
/// then anything (a page, the reader, a threadmark).
final _thread = RegExp(r'^/threads/(?:[^/]*\.)?(\d{1,12})(?:/|$)');

/// Every site the reader opens. Adding one here (with its adapter in the
/// page script) is all the reader needs to know of it.
final storySites = <StorySite>[
  StorySite(
    id: 'ao3',
    hosts: ['archiveofourown.org'],
    fic: RegExp(r'/works/(\d{1,12})(?:/|$)'),
    first: (id) => '/works/$id',
    kudos: 'feedback',
  ),
  StorySite(
    id: 'ffn',
    hosts: ['www.fanfiction.net', 'm.fanfiction.net', 'fanfiction.net'],
    fic: RegExp(r'^/s/(\d{1,12})(?:/|$)'),
    first: (id) => '/s/$id/1/',
  ),
  // A forum fic is read in the forum's reader mode: its threadmarks alone.
  StorySite(
    id: 'sb',
    hosts: ['forums.spacebattles.com', 'forum.spacebattles.com'],
    fic: _thread,
    first: (id) => '/threads/$id/reader/',
  ),
  StorySite(
    id: 'sv',
    hosts: ['forums.sufficientvelocity.com'],
    fic: _thread,
    first: (id) => '/threads/$id/reader/',
  ),
];

/// Every host name the reader opens pages of.
final Set<String> storyHosts = {for (final site in storySites) ...site.hosts};

/// The site [address] is on, or null when it is on none of them.
StorySite? _siteAt(Uri address) {
  for (final site in storySites) {
    if (site.hosts.contains(address.host)) return site;
  }
  return null;
}

/// The site with the short name [id], or null.
StorySite? storySite(String id) {
  for (final site in storySites) {
    if (site.id == id) return site;
  }
  return null;
}

/// The addresses the reader opens inside the app: a fic site's own, over
/// `https`, and nothing else. Everything else belongs in a browser.
bool isStorySite(Uri address) =>
    address.isScheme('https') &&
    storyHosts.contains(address.host) &&
    address.userInfo.isEmpty &&
    (!address.hasPort || address.port == 443);

/// Which site [address] is on (`ao3`, `ffn`, `sb`...). Only for an
/// address that [isStorySite].
String siteOf(Uri address) => _siteAt(address)!.id;

/// The fic [address] is of, told from the address alone: a page can say
/// anything about itself, its address cannot. Null: not a fic's address.
WorkId? ficAt(Uri address) {
  if (!isStorySite(address)) return null;
  final site = _siteAt(address)!;
  final id = site.fic.firstMatch(address.path)?.group(1);
  return id == null ? null : WorkId(site: site.id, siteWorkId: id);
}

/// [fic]'s first page on its site, made from its site and its id alone:
/// not from what a page says it is. (A site this app does not know yet,
/// told of by a newer server, has no address here: the first site's is
/// made, and the reader's own checks then find no such fic there.)
Uri ficAddress(WorkId fic) {
  final site = storySite(fic.site) ?? storySites.first;
  return Uri.https(site.host, site.first(fic.siteWorkId));
}

/// Where [fic]'s page has its kudos button, for the reader to press it
/// themselves: the app opens the page there and never presses anything on
/// it. Null on a site with no such place.
Uri? kudosAddress(WorkId fic) {
  final site = storySite(fic.site);
  final kudos = site?.kudos;
  return kudos == null ? null : ficAddress(fic).replace(fragment: kudos);
}

/// True when [address] is that of a fic's kudos button ([kudosAddress]):
/// its site's own page is what the reader wants to see there.
bool isKudosAddress(Uri address) {
  final kudos = ficAt(address) == null ? null : _siteAt(address)?.kudos;
  return kudos != null && address.fragment == kudos;
}

/// A list a reader keeps on Archive of Our Own: what they have read there
/// (History, and what they marked for later, under `readings`) and what
/// they bookmarked, also under one of their names.
final _readersList = RegExp(
  r'^/users/[^/]+/(?:readings|bookmarks|pseuds/[^/]+/bookmarks)/?$',
);

/// True when [address] is a list a reader keeps on its site: the only
/// lists the app goes through by itself, a page after a page, once their
/// reader has asked for that. (A list of everything in a fandom has no end
/// worth reaching.) Told from the address alone, and only on Archive of
/// Our Own so far.
///
/// The page script keeps this rule too, for the browser (`readersList` of
/// a site's adapter): both are checked against
/// packages/core/test/fixtures/lists.json.
bool readersList(Uri address) =>
    isStorySite(address) &&
    address.host == 'archiveofourown.org' &&
    _readersList.hasMatch(address.path);

/// Where the list at [address] goes on for the app to go there by itself,
/// when its page says its next page is at [next]: that page, if it is
/// another page of the same list. Null on a list's last page, and on every
/// list that is not a reader's own.
Uri? onward(Uri address, Uri? next) {
  if (next == null || !readersList(address) || !readersList(next)) return null;
  final there = next.removeFragment();
  // (A page that led to itself would never end.)
  return there.path == address.path && there.query != address.query
      ? there
      : null;
}

/// True when [target] is a chapter of [fic] on Archive of Our Own: the only
/// place a chapter list there may send the reader on to.
bool leadsOn(Uri target, WorkId fic) =>
    fic.site == 'ao3' &&
    isStorySite(target) &&
    target.host == 'archiveofourown.org' &&
    !target.hasQuery &&
    RegExp('^/works/${fic.siteWorkId}/chapters/\\d{1,12}\$')
        .hasMatch(target.path);
