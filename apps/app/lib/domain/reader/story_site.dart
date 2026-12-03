import 'package:fic_hoard/domain/work/work.dart';

/// The addresses the reader opens inside the app: a fic site's own, over
/// `https`, and nothing else. Everything else belongs in a browser.
const storyHosts = {
  'archiveofourown.org',
  'www.fanfiction.net',
  'm.fanfiction.net',
  'fanfiction.net',
};

bool isStorySite(Uri address) =>
    address.isScheme('https') &&
    storyHosts.contains(address.host) &&
    address.userInfo.isEmpty &&
    (!address.hasPort || address.port == 443);

/// `ao3` or `ffn`: which site [address] is on. Only for an address that
/// [isStorySite].
String siteOf(Uri address) =>
    address.host == 'archiveofourown.org' ? 'ao3' : 'ffn';

final _ao3Fic = RegExp(r'/works/(\d{1,12})(?:/|$)');
final _ffnFic = RegExp(r'^/s/(\d{1,12})(?:/|$)');

/// The fic [address] is of, told from the address alone: a page can say
/// anything about itself, its address cannot. Null: not a fic's address.
WorkId? ficAt(Uri address) {
  if (!isStorySite(address)) return null;
  final site = siteOf(address);
  final id = (site == 'ao3' ? _ao3Fic : _ffnFic)
      .firstMatch(address.path)
      ?.group(1);
  return id == null ? null : WorkId(site: site, siteWorkId: id);
}

/// [fic]'s first page on its site, made from its site and its id alone:
/// not from what a page says it is.
Uri ficAddress(WorkId fic) => fic.site == 'ao3'
    ? Uri.https('archiveofourown.org', '/works/${fic.siteWorkId}')
    : Uri.https('www.fanfiction.net', '/s/${fic.siteWorkId}/1/');

/// True when [target] is a chapter of [fic] on Archive of Our Own: the only
/// place a chapter list there may send the reader on to.
bool leadsOn(Uri target, WorkId fic) =>
    fic.site == 'ao3' &&
    isStorySite(target) &&
    target.host == 'archiveofourown.org' &&
    !target.hasQuery &&
    RegExp('^/works/${fic.siteWorkId}/chapters/\\d{1,12}\$')
        .hasMatch(target.path);
