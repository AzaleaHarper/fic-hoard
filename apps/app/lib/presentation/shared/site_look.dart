import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/told_in_turn.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:material_ui/material_ui.dart';

// A fic shown as its site lists it: on Archive of Our Own, four squares
// (rating, category, warnings, complete), its tags in the site's order and
// by the site's names, and "Chapters: 9/?"; on FanFiction.Net, its rating
// letter and its genres. The squares are drawn here, in the app's own
// way: the sites' own pictures are theirs.

/// What a site's listing shows of a fic, whether it is in the hoard or
/// was found in the catalogue.
typedef ListedFic = ({
  String site,
  bool complete,
  int? chaptersPosted,
  int? chaptersPlanned,
  int? words,

  /// False while only its address is known.
  bool known,
  Details details,
});

extension WorkListed on Work {
  ListedFic get listed => (
    site: site,
    complete: complete,
    chaptersPosted: chaptersPosted,
    chaptersPlanned: chaptersPlanned,
    words: words,
    known: known,
    details: details,
  );
}

extension FoundListed on Found {
  ListedFic get listed => (
    site: site,
    complete: complete,
    chaptersPosted: chaptersPosted,
    chaptersPlanned: chaptersPlanned,
    words: words,
    known: true,
    details: details,
  );
}

/// One square: what it shows, its colours, and what it says to someone
/// who cannot see it.
typedef SiteSquare = ({
  String sign,
  IconData? icon,
  Color fill,
  Color ink,
  String said,
});

// Colours of the squares, the same in the light and the dark: each ink is
// at least 4.5:1 on its fill.
const _green = Color(0xFF2E7D32);
const _yellow = Color(0xFFF9A825);
const _lime = Color(0xFF7CB342);
const _orange = Color(0xFFEF6C00);
const _red = Color(0xFFC62828);
const _grey = Color(0xFFE0E0E0);
const _dark = Color(0xFF1B1B1B);
const _white = Color(0xFFFFFFFF);

/// Archive of Our Own's warnings that are warnings of something (not "none
/// apply", not "chose not to say").
const _majorWarnings = {
  'Graphic Depictions Of Violence',
  'Major Character Death',
  'Rape/Non-Con',
  'Underage',
  'Underage Sex',
};
const _choseNot = 'Creator Chose Not To Use Archive Warnings';

/// The squares at the head of a fic, as its site's listings have them.
class SiteSquares extends StatelessWidget {
  const new(this.work, {this.inOneRow = false, super.key});

  final ListedFic work;

  /// All in one row, and not two to a row as the site has them: where
  /// they are over the title (see [SiteHead]).
  final bool inOneRow;

  /// How wide and high one square is, at the usual size of print.
  static const double size = 30;

  /// How far apart two squares are.
  static const double gap = 3;

  /// How much larger than at the usual print the squares are drawn: as
  /// much as the reader's print is (a letter in a square is read like any
  /// other), twice at most, and never smaller.
  static double larger(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(size) / size).clamp(1.0, 2.0);

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final squares = siteSquares(words, work);
    final larger = SiteSquares.larger(context);
    final side = size * larger;
    Widget square(SiteSquare it) => Tooltip(
      message: it.said,
      child: Container(
        width: side,
        height: side,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: it.fill,
          borderRadius: BorderRadius.circular(4),
          // (A pale square is drawn round, to be seen on a pale card.)
          border: it.fill == _grey
              ? Border.all(color: HoardColors.of(context).edge)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: it.icon != null
                ? Icon(it.icon, size: 18 * larger, color: it.ink)
                : Text(
                    it.sign,
                    // (With the square, by as much: not by the print's
                    // own measure a second time.)
                    textScaler: TextScaler.linear(larger),
                    style: TextStyle(
                      color: it.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
          ),
        ),
      ),
    );
    final drawn = _drawn(squares, square);
    if (squares.isEmpty) return drawn;
    // To a screen reader the squares are one thing: what each shows, in
    // words, in the order they are drawn in. (Each a thing of its own,
    // they were told down the left of them and then down the right, the
    // one that is alone on its row between the two above it.) Told after
    // the fic's name ([SiteHead]).
    return Semantics(
      container: true,
      label: [for (final it in squares) it.said].join('; '),
      excludeSemantics: true,
      sortKey: ToldInTurn.at(1),
      child: drawn,
    );
  }

  Widget _drawn(List<SiteSquare> squares, Widget Function(SiteSquare) square) {
    if (inOneRow) {
      return Wrap(
        spacing: SiteSquares.gap,
        runSpacing: SiteSquares.gap,
        children: [for (final it in squares) square(it)],
      );
    }
    const gap = SizedBox.square(dimension: SiteSquares.gap);
    // Two to a row, as the site has them; one over the other where there
    // are two or fewer.
    return squares.length > 2
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var at = 0; at < squares.length; at += 2) ...[
                if (at > 0) gap,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    square(squares[at]),
                    if (at + 1 < squares.length) ...[
                      gap,
                      square(squares[at + 1]),
                    ],
                  ],
                ),
              ],
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (n, it) in squares.indexed) ...[
                if (n > 0) gap,
                square(it),
              ],
            ],
          );
  }
}

/// The squares for [work]: rating, category, warnings and complete on
/// Archive of Our Own; rating and complete on FanFiction.Net. Only the
/// squares the site gives: where it says nothing (no rating, no category,
/// no warnings read), there is no square, not a blank one.
List<SiteSquare> siteSquares(AppLocalizations words, ListedFic work) {
  final details = work.details;
  final complete = work.complete
      ? (
          sign: '',
          icon: Icons.check,
          fill: _green,
          ink: _white,
          said: words.squareComplete,
        )
      // (In letters, as a rating is: three dots in a square are what a
      // menu's button looks like, and this is nothing to press.)
      : (
          sign: words.squareInProgressSign,
          icon: null,
          fill: _orange,
          ink: _dark,
          said: words.squareInProgress,
        );
  // The story forums rate nothing and say only of some fics that they are
  // finished: a square for that, and none for what is not known.
  if (isStoryForum(work.site)) return [if (work.complete) complete];
  if (work.site != 'ao3') {
    return [?_ffnRating(words, details.rating), complete];
  }
  return [
    ?_ao3Rating(words, details.rating),
    ?_category(words, details.categories),
    ?_warnings(words, details.warnings),
    complete,
  ];
}

SiteSquare? _ao3Rating(AppLocalizations words, String? rating) {
  if (rating == null) return null;
  final said = words.squareRating(rating);
  return switch (rating) {
    'General Audiences' => (
      sign: 'G',
      icon: null,
      fill: _green,
      ink: _white,
      said: said,
    ),
    'Teen And Up Audiences' => (
      sign: 'T',
      icon: null,
      fill: _yellow,
      ink: _dark,
      said: said,
    ),
    'Mature' => (sign: 'M', icon: null, fill: _orange, ink: _dark, said: said),
    'Explicit' => (sign: 'E', icon: null, fill: _red, ink: _white, said: said),
    _ => (sign: '', icon: null, fill: _grey, ink: _dark, said: said),
  };
}

SiteSquare? _ffnRating(AppLocalizations words, String? rating) {
  final letter = rating?.trim();
  if (letter == null || letter.isEmpty) return null;
  final said = words.squareRated(letter);
  return switch (letter) {
    'K' => (sign: 'K', icon: null, fill: _green, ink: _white, said: said),
    'K+' => (sign: 'K+', icon: null, fill: _lime, ink: _dark, said: said),
    'T' => (sign: 'T', icon: null, fill: _yellow, ink: _dark, said: said),
    'M' => (sign: 'M', icon: null, fill: _red, ink: _white, said: said),
    _ => (sign: letter, icon: null, fill: _grey, ink: _dark, said: said),
  };
}

SiteSquare? _category(AppLocalizations words, List<String> categories) {
  if (categories.isEmpty) return null;
  final said = words.squareCategory(categories.join(', '));
  if (categories.length > 1) {
    return (
      sign: 'Multi',
      icon: null,
      fill: const Color(0xFF455A64),
      ink: _white,
      said: said,
    );
  }
  final (fill, sign) = switch (categories.single) {
    'F/F' => (const Color(0xFFAD1457), 'F/F'),
    'F/M' => (const Color(0xFF6A1B9A), 'F/M'),
    'M/M' => (const Color(0xFF1565C0), 'M/M'),
    'Gen' => (_green, 'Gen'),
    'Multi' => (const Color(0xFF455A64), 'Multi'),
    _ => (const Color(0xFF424242), 'Other'),
  };
  return (sign: sign, icon: null, fill: fill, ink: _white, said: said);
}

SiteSquare? _warnings(AppLocalizations words, List<String> warnings) {
  if (warnings.isEmpty) return null;
  final said = words.squareWarnings(warnings.join(', '));
  if (warnings.any(_majorWarnings.contains)) {
    return (sign: '!', icon: null, fill: _red, ink: _white, said: said);
  }
  if (warnings.contains(_choseNot)) {
    return (sign: '?', icon: null, fill: _orange, ink: _dark, said: said);
  }
  return (sign: '', icon: null, fill: _grey, ink: _dark, said: said);
}

/// "9/?", "9/12", "12/12" on Archive of Our Own; "12" elsewhere, where
/// the site does not say how many there will be.
String chaptersMark(ListedFic work) {
  final posted = work.chaptersPosted ?? 0;
  if (work.site != 'ao3') return '$posted';
  final planned = work.chaptersPlanned ?? (work.complete ? posted : null);
  return '$posted/${planned ?? '?'}';
}

/// What a fic's tags are called on its site: "Additional Tags" on Archive
/// of Our Own, "Genres" on FanFiction.Net.
String tagsName(AppLocalizations words, String site) => site == 'ao3'
    ? words.factAdditionalTags
    : isStoryForum(site)
    ? words.factForumTags
    : words.factGenres;

/// SpaceBattles and Sufficient Velocity: forums, whose fics are threads.
bool isStoryForum(String site) => site == 'sb' || site == 'sv';

/// "AO3 · English · Words: 48,200 · Chapters: 9/? · Kudos: 300": the line
/// a site's listing ends with, and how many readers liked it, by its
/// site's own name for that.
String statsLine(AppLocalizations words, ListedFic work) {
  final language = work.details.language;
  final length = work.words;
  final likes = work.details.likes;
  return [
    siteShortName(words, work.site),
    ?language,
    if (length != null) words.statsWords(length),
    if (work.known) words.statsChapters(chaptersMark(work)),
    if (likes != null)
      words.statsCount(countNames(words, work.site).likes, likes),
  ].join(' · ');
}

/// A site's own names for the counts of a fic's readers: kudos, bookmarks,
/// comments and hits on Archive of Our Own; favs, follows and reviews on
/// FanFiction.Net; likes, watchers, replies and views on a forum.
({String likes, String follows, String comments, String hits}) countNames(
  AppLocalizations words,
  String site,
) => switch (site) {
  'ao3' => (
    likes: words.countKudos,
    follows: words.countBookmarks,
    comments: words.countComments,
    hits: words.countHits,
  ),
  'ffn' => (
    likes: words.countFavs,
    follows: words.countFollows,
    comments: words.countReviews,
    hits: words.countHits,
  ),
  _ => (
    likes: words.countLikes,
    follows: words.countWatchers,
    comments: words.countReplies,
    hits: words.countViews,
  ),
};

/// The counts of [details]' readers its site shows, by the site's names
/// for them and in its order: "Comments", "Kudos", "Bookmarks", "Hits" on
/// Archive of Our Own; "Reviews", "Favs", "Follows" on FanFiction.Net.
List<(String, int)> readerCounts(
  AppLocalizations words,
  String site,
  Details details,
) {
  final names = countNames(words, site);
  final comments = (names.comments, details.comments);
  final likes = (names.likes, details.likes);
  final follows = (names.follows, details.follows);
  final hits = (names.hits, details.hits);
  return [
    for (final (name, count) in switch (site) {
      'ao3' => [comments, likes, follows, hits],
      'ffn' => [comments, likes, follows],
      _ => [follows, comments, hits, likes],
    })
      if (count != null) (name, count),
  ];
}

/// The tags in the order its site lists them: warnings (in bold), then
/// relationships, characters and the rest; as many as fit in about
/// [room] letters. With how many were left out.
({List<InlineSpan> spans, int left}) tagLine(
  Details details, {
  int room = 120,
}) {
  final warnings = [
    for (final warning in details.warnings)
      if (warning != 'No Archive Warnings Apply') warning,
  ];
  final all = [
    for (final warning in warnings) (warning, true),
    for (final tag in [
      ...details.relationships,
      ...details.characters,
      ...details.tags,
    ])
      (tag, false),
  ];
  final spans = <InlineSpan>[];
  var used = 0;
  var shown = 0;
  for (final (tag, loud) in all) {
    if (shown > 0 && used + tag.length > room) break;
    if (shown > 0) spans.add(const TextSpan(text: ' · '));
    spans.add(
      TextSpan(
        text: tag,
        style: loud ? const TextStyle(fontWeight: FontWeight.w700) : null,
      ),
    );
    used += tag.length + 3;
    shown++;
  }
  return (spans: spans, left: all.length - shown);
}

/// A fic's head, as its site's listing starts: the squares, then its
/// title (with [beside] it, where it fits), who wrote it and its fandoms.
class SiteHead extends StatelessWidget {
  const new({
    required this.work,
    required this.title,
    this.beside,
    this.compact = false,
    super.key,
  });

  final ListedFic work;

  /// The title, already made (it is also the way to the fic's page).
  final Widget title;

  /// What goes at the far edge of the title where it fits beside it, and
  /// under the title where it does not: a few words about the fic (that
  /// it is hoarded). Nothing to press: a button that moved with the
  /// length of the title was in a different place on every other card.
  final Widget? beside;

  /// Whether who wrote it and its fandoms share one line, cut where the
  /// line ends: the hoard's card, which is for finding a fic kept, among
  /// as many as fit on the screen. (All of both is under its "More".)
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted);
    final details = work.details;
    final authors = details.authors;
    final fandoms = details.fandoms;
    final by = authors.isEmpty
        ? words.cardAnonymous
        : words.cardBy(_some(words, authors, 3));
    // To a screen reader the fic's name comes first, and what is said
    // with it: then the squares, which are drawn before it.
    final named = ToldInTurn(
      0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [title, ?beside],
            ),
          ),
          if (work.known && compact)
            Text(
              [
                by,
                if (fandoms.isNotEmpty) _some(words, fandoms, 2),
              ].join(' · '),
              style: muted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          else if (work.known) ...[
            Text(by, style: muted),
            if (fandoms.isNotEmpty)
              Text(_some(words, fandoms, 2), style: muted),
          ],
        ],
      ),
    );
    // (The head is one part of its card, the first told of it: see where
    // a card has something over its head.)
    if (!work.known) return ToldInTurn(0, child: named);
    // In large print the squares, grown with it, would leave the title a
    // word to a line on a phone. From [overFrom] times the usual print
    // they go over it, in one row, and the title has the card's width.
    //
    // (By the print alone, not by the room there is: asking the layout
    // for the room, with a LayoutBuilder here, makes Flutter 3.50.1 throw
    // while it works out what a screen reader is told, when the card is
    // drawn again as a list on it closes.)
    if (SiteSquares.larger(context) >= overFrom) {
      return ToldInTurn(
        0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SiteSquares(work, inOneRow: true),
            const SizedBox(height: 8),
            named,
          ],
        ),
      );
    }
    return ToldInTurn(
      0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SiteSquares(work),
          ),
          const SizedBox(width: 12),
          Expanded(child: named),
        ],
      ),
    );
  }

  /// How many times the usual print it takes for the squares to go over
  /// the title.
  static const double overFrom = 1.5;
}

/// The first [most] of [names], and how many more there are.
String _some(AppLocalizations words, List<String> names, int most) =>
    names.length <= most
    ? names.join(', ')
    : '${names.take(most).join(', ')} ${words.foundMore(names.length - most)}';
