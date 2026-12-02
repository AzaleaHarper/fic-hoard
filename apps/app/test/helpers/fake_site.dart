import 'package:fic_hoard/application/reader/chapter_screen.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';

import 'fics.dart';

/// Where [fic]'s chapter [chapter] is on Archive of Our Own (the chapter
/// ids there are made up: ten times the chapter).
Uri ao3Chapter(Map<String, dynamic> fic, int chapter) => Uri.parse(
  'https://archiveofourown.org/works/${fic['siteWorkId']}'
  '/chapters/${chapter * 10}',
);

/// What the page script says of [fic]'s chapter [here], open at its top.
StoryPage storyPage(
  Map<String, dynamic> fic, {
  required int here,
  bool whole = false,
  bool atEnd = false,
  double? through = 0,
}) => StoryPage(
  fic: idOf(fic),
  meta: fic,
  here: here,
  whole: whole,
  atEnd: atEnd,
  through: through,
);

/// A chapter of two lines, as read out of a page.
Chapter chapterOf(Map<String, dynamic> fic, int here, {bool whole = false}) {
  final posted = fic['chaptersPosted'] as int;
  ChapterPart part(int number) => ChapterPart(
    title: 'Chapter $number',
    text: [
      Paragraph([Words('The rain had not let up, in chapter $number.')]),
      const Paragraph([Words('Nobody minded.')]),
    ],
  );
  return Chapter(
    site: fic['site'] as String,
    title: fic['title'] as String,
    authors: const ['quillfeather'],
    here: here,
    of: posted,
    parts: whole ? [for (var at = 1; at <= here; at++) part(at)] : [part(here)],
    previous: !whole && here > 1 ? ao3Chapter(fic, here - 1) : null,
    next: !whole && here < posted ? ao3Chapter(fic, here + 1) : null,
  );
}

/// A fic site standing in for the web view: pages put at addresses by the
/// test, opened and gone back from as a browser would.
class FakeSite implements SiteView {
  /// What is at each address. An address with nothing at it is a page
  /// that is not a fic's.
  final pages = <Uri, SitePage>{};
  final chapters = <Uri, Chapter>{};

  /// The pages opened, the one showing last.
  final history = <Uri>[];

  /// True: pages opened from now on do not finish loading until
  /// [finish].
  bool slow = false;

  /// True: the page cannot be looked at yet (its script is not in).
  bool blank = false;

  /// What was last drawn beside the fics of a list.
  Map<String, ListingMark>? marks;

  /// How often marks were drawn.
  int drawn = 0;

  /// Where the page was last scrolled to by the app.
  double? wentTo;

  @override
  SiteEvents? events;

  Uri? get showing => history.lastOrNull;

  /// Puts [page] at [address].
  void put(Uri address, SitePage page, {Chapter? chapter}) {
    pages[address] = page;
    if (chapter != null) chapters[address] = chapter;
  }

  /// The reader scrolls the page showing, a chapter's.
  void scroll({double? through, bool atEnd = false}) {
    final at = showing!;
    final page = pages[at]! as StoryPage;
    pages[at] = StoryPage(
      fic: page.fic,
      meta: page.meta,
      here: page.here,
      whole: page.whole,
      atEnd: atEnd,
      through: through,
    );
  }

  /// The reader presses "+ Hoard" beside [ids] in the list showing.
  void want(List<String> ids) {
    final at = showing!;
    final page = pages[at]! as ListingPage;
    pages[at] = ListingPage(
      site: page.site,
      fics: page.fics,
      wanted: ids,
      next: page.next,
    );
  }

  /// The page showing finishes loading.
  void finish() => events?.pageFinished();

  /// The page showing tries to go to [address] by itself.
  void leaveFor(Uri address) {
    if (isStorySite(address)) {
      _show(address);
    } else {
      events?.wentOutside(address);
    }
  }

  @override
  Future<Uri?> address() async => showing;

  @override
  Future<SitePage?> look() async {
    if (blank) return null;
    final page = pages[showing] ?? const OtherPage();
    if (page case ListingPage(wanted: [_, ...])) {
      // Each look takes what was pressed since the last.
      pages[showing!] = ListingPage(
        site: page.site,
        fics: page.fics,
        next: page.next,
      );
    }
    return page;
  }

  @override
  Future<Chapter?> chapter() async => chapters[showing];

  @override
  Future<void> goTo(double fraction) async {
    wentTo = fraction;
    if (pages[showing] is StoryPage) scroll(through: fraction);
  }

  @override
  Future<void> mark(Map<String, ListingMark> marks) async {
    this.marks = marks;
    drawn++;
  }

  @override
  Future<void> open(Uri address) async => _show(address);

  @override
  Future<void> replace(Uri address) async {
    history.removeLast();
    _show(address);
  }

  @override
  Future<bool> back() async {
    if (history.length < 2) return false;
    history.removeLast();
    _show(history.removeLast());
    return true;
  }

  void _show(Uri address) {
    history.add(address);
    wentTo = null;
    events?.pageStarted();
    if (!slow) events?.pageFinished();
  }
}

/// The chapter drawn by the app, standing in for the view that draws it.
class FakeScreen implements ChapterScreen {
  @override
  bool ready = true;

  @override
  double? through = 0;

  @override
  bool atEnd = false;

  final went = <double>[];

  @override
  void goTo(double fraction) {
    went.add(fraction);
    through = fraction;
  }
}
