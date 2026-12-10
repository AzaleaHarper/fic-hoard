import 'package:fic_hoard/domain/work/work.dart';

/// What a page of a fic site turned out to be, looked at from inside it.
///
/// A page is never taken at its word: which fic it is of comes from its
/// address, and what it says about itself has to agree.
sealed class SitePage {
  const new();
}

/// A chapter of a fic, or a whole fic.
class StoryPage extends SitePage {
  const new({
    required this.fic,
    required this.meta,
    required this.here,
    required this.whole,
    required this.atEnd,
    required this.through,
  });

  /// Which fic, by the page's address. Null: the address does not say,
  /// or the page says something else than its address does. Nothing is
  /// kept about such a page.
  final WorkId? fic;

  /// What the page says of the fic, as the server takes it.
  final Map<String, dynamic> meta;

  /// The chapter on screen, from 1; the last one for a whole fic.
  final int here;

  /// True when the page shows every chapter at once.
  final bool whole;

  /// True when the end of the chapter's text is on screen.
  final bool atEnd;

  /// How far through the chapter's text the page is scrolled, 0 to 1.
  /// Null where that cannot be told.
  final double? through;

  /// How many chapters are out, where the page says.
  int? get posted => switch (meta['chaptersPosted']) {
    final int posted => posted,
    _ => null,
  };
}

/// A list of fics: a search, a tag, a writer's works, a bookmark list.
class ListingPage extends SitePage {
  const new({
    required this.site,
    required this.fics,
    this.wanted = const [],
    this.next,
    this.onward,
    this.ended = false,
  });

  final String site;
  final List<Listed> fics;

  /// The fics whose "+ Hoard" the reader pressed in the page since it was
  /// last looked at, by the site's id.
  final List<String> wanted;

  /// The next page of the list.
  final Uri? next;

  /// Where the list goes on for the app to go there by itself, once its
  /// reader has asked for that: [next], on a list a reader keeps on the
  /// site (see `onward` in story_site.dart). Null on every other list.
  final Uri? onward;

  /// True where the page says the site's own way to the next page is
  /// there and leads no further: the last page of a list of several.
  final bool ended;
}

class Listed {
  const new(this.fic, this.meta);

  final WorkId fic;
  final Map<String, dynamic> meta;
}

/// A site's list of its fandoms (one of FanFiction.Net's sections, such as
/// its Cartoons): each fandom's whole name, and its own list of fics.
class FandomsPage extends SitePage {
  const new({required this.site, required this.fandoms});

  final String site;
  final List<({String name, Uri address})> fandoms;
}

/// Anything else: the site's front page, a sign-in, a question it asks
/// before showing a fic, an error.
class OtherPage extends SitePage {
  const new({this.ofFic = false, this.forward});

  /// True when the address is a fic's and the page still is not one: the
  /// site wants something first.
  final bool ofFic;

  /// A chapter list that names the chapter meant: where to go on to.
  final Uri? forward;
}

/// No page of the site's at all: the site would not give it, and says it
/// is being asked too often (it answered "429 Too Many Requests"). What
/// such an answer shows is not read.
class TooOften extends SitePage {
  const new();
}

/// What is drawn beside a fic on a list for one that is hoarded.
class ListingMark {
  const new({
    required this.status,
    required this.lastChapter,
    required this.newChapters,
    this.chaptersPosted,
  });

  /// The shelf, as the server names it.
  final String status;
  final int lastChapter;
  final int? chaptersPosted;
  final int newChapters;

  Map<String, dynamic> toJson() => {
    'status': status,
    'lastChapter': lastChapter,
    'chaptersPosted': chaptersPosted,
    'newChapters': newChapters,
  };
}
