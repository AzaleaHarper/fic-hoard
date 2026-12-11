import 'package:fic_hoard/domain/reader/site_page.dart';

/// What the server keeps of what the fic sites call things, as the devices
/// signed in to it came across them: for now FanFiction.Net's fandoms, the
/// page that lists each one's fics, and what each one's own form offers to
/// narrow that list by. Kept for every device signed in to it (and every
/// reader on it), so that each is read on the site once, by any of them.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class SiteNamesRepository {
  /// [fandom]'s page on FanFiction.Net ([fandom] named as any site names
  /// it), looked for in the site's lists of [sections] in turn, the
  /// likeliest first.
  Future<FfnFandomFound> ffnFandom(String fandom, List<String> sections);

  /// Keeps [fandoms], the whole of [section]'s list as it was read on the
  /// site: from then on, what it does not have is known not to be there.
  Future<void> ffnListed(
    String section,
    List<({String name, Uri address})> fandoms,
  );

  /// Keeps what [page], a fandom's page on FanFiction.Net, offered in its
  /// form: in the place of what it offered before, unless it offered none.
  Future<void> ffnOffered(Uri page, ListChoices choices);
}

/// What the server knows of a fandom's page on FanFiction.Net.
sealed class FfnFandomFound {
  const new();
}

/// Its page, and what its form offered when last read: null when no
/// device has read it yet.
final class FfnFandomAt extends FfnFandomFound {
  const new(this.page, {this.choices});

  final Uri page;
  final ListChoices? choices;
}

/// Not known until [section]'s list of fandoms is read on the site: no
/// device has read it, or none for a while (the site adds fandoms).
final class FfnSectionToRead extends FfnFandomFound {
  const new(this.section);

  final String section;
}

/// In none of the sections asked about.
final class FfnFandomNowhere extends FfnFandomFound {
  const new();
}
