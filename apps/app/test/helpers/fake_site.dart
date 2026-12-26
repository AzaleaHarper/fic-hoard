import 'dart:async';

import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/reader/chapter_screen.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'fake_checks.dart';
import 'fake_offline.dart';
import 'fics.dart';

/// A phone that can show a fic site's page inside the app: the site is
/// [site], and what the reader opens outside the app is kept.
class FakePhone {
  final site = FakeSite();

  /// What was opened outside the app, in whatever opens it.
  final outside = <Uri>[];

  /// What was opened in the phone's browser.
  final inBrowser = <Uri>[];

  /// True: the phone has no browser.
  bool noBrowser = false;

  /// True: nothing on the phone opens a link that leaves the app.
  bool opensNothing = false;

  /// The links nothing on the phone opens, though it opens others (a
  /// phone with no store, asked for a page of the store).
  bool Function(Uri address)? refuses;

  /// How many windows on the site have been made.
  int windows = 0;

  /// What shows a site's page on this phone, where it is a part of the
  /// phone with a version of its own. Null: it is not. (To be set before
  /// [reader] is first asked for; changed after, it is what the phone
  /// then says.)
  WebViewPart? webView;

  /// What reads the sites' searches out of sight on this phone. Null: it
  /// does not (to be set before [reader] is first asked for).
  FakeLister? lister;

  /// Where this phone keeps fics for reading offline. Null: it keeps none
  /// (to be set before [reader] is first asked for).
  FakeKeeping? keeping;

  /// What keeps the pages asked of one site apart on this phone, for a
  /// list gone through by itself to ask through. Null: one of the
  /// reader's own, by the device's clock (to be set before [reader] is
  /// first asked for).
  SitePacer? pacer;

  /// What checks the reader's fics while the app is closed. Null: this
  /// phone cannot (to be set before [reader] is first asked for).
  FakeChecks? checks;

  late final ReaderDevice reader = ReaderDevice(
    openSite: () {
      windows++;
      return (view: site, window: FakeWindow(site));
    },
    openOutside: (address) async {
      if (opensNothing || (refuses?.call(address) ?? false)) {
        throw PlatformException(code: 'nothing_opens');
      }
      outside.add(address);
    },
    openInBrowser: (address) async {
      if (noBrowser) throw PlatformException(code: 'no browser');
      inBrowser.add(address);
    },
    // (Asked each time; a phone that has no such part is not asked.)
    webView: webView == null ? null : () async => webView,
    lister: lister,
    offline: keeping?.device,
    pacer: pacer,
    checks: checks,
  );
}

/// The site's own page, as far as a test needs to see one: which page it
/// is.
class FakeWindow extends StatelessWidget {
  const new(this.site, {super.key});

  final FakeSite site;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFFFFFFF),
    child: ValueListenableBuilder(
      valueListenable: site.shown,
      builder: (context, address, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          address == null ? '' : 'The site’s page at $address',
          style: const TextStyle(color: Color(0xFF222222), fontSize: 16),
        ),
      ),
    ),
  );
}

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

/// A chapter as read out of a page: two lines, or [paragraphs] of them
/// for one longer than a screen. The chapters either side are [at] their
/// addresses (Archive of Our Own's, unless said).
Chapter chapterOf(
  Map<String, dynamic> fic,
  int here, {
  bool whole = false,
  int paragraphs = 2,
  Uri Function(int chapter)? at,
}) {
  final posted = fic['chaptersPosted'] as int;
  final address = at ?? (int chapter) => ao3Chapter(fic, chapter);
  ChapterPart part(int number) => ChapterPart(
    title: 'Chapter $number',
    text: [
      Paragraph([Words('The rain had not let up, in chapter $number.')]),
      for (var at = 2; at < paragraphs; at++)
        Paragraph([
          Words(
            'Paragraph $at. It went on raining over the harbour, and the '
            'ledger stayed open on the desk where it had been left.',
          ),
        ]),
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
    previous: !whole && here > 1 ? address(here - 1) : null,
    next: !whole && here < posted ? address(here + 1) : null,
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

  /// What the site was asked for: each page opened that loaded. (One
  /// where only the "#" changed asks the site for nothing.)
  final asked = <Uri>[];

  /// The page showing, for what draws it.
  final shown = ValueNotifier<Uri?>(null);

  /// True: pages opened from now on do not finish loading until
  /// [finish].
  bool slow = false;

  /// A page that, once it has been looked at, goes on by itself to
  /// another: a site's check before its list.
  final goesOn = <Uri, Uri>{};

  /// True: the page cannot be looked at yet (its script is not in).
  bool blank = false;

  /// What the page never answers, named as asked ('address', 'open',
  /// 'look', 'chapterToKeep'): its script hangs, or the device never
  /// calls back.
  final hangs = <String>{};

  Future<T> _answer<T>(String asked, Future<T> Function() answer) =>
      hangs.contains(asked) ? Completer<T>().future : answer();

  /// What was last drawn beside the fics of a list.
  Map<String, ListingMark>? marks;

  /// How often marks were drawn.
  int drawn = 0;

  /// Where the page was last scrolled to by the app.
  double? wentTo;

  @override
  SiteEvents? events;

  @override
  SiteDialogs? dialogs;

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
      onward: page.onward,
      ended: page.ended,
    );
  }

  /// The page showing finishes loading.
  void finish() => events?.pageFinished();

  /// The page showing tries to go to [address]. [pressed] is what the
  /// device says of whether the reader pressed a link for it (null: it
  /// does not say).
  void leaveFor(Uri address, {bool? pressed}) {
    if (isStorySite(address)) {
      _show(address);
    } else {
      events?.wentOutside(address, pressed: pressed);
    }
  }

  /// The phone ends what was showing the page.
  void die() => events?.pageDied();

  @override
  Future<Uri?> address() => _answer('address', () async => showing);

  @override
  Future<SitePage?> look() => _answer('look', _look);

  Future<SitePage?> _look() async {
    looks++;
    if (blank) return null;
    // At another "#" of a page that was no chapter's when the site was
    // asked for it, there is what there was: nothing was asked again.
    final stale = switch (asked.lastOrNull) {
      final loaded? when loaded != showing => switch (pages[loaded]) {
        StoryPage() || null => null,
        final was => was,
      },
      _ => null,
    };
    if (stale != null) return stale;
    final page = pages[showing] ?? const OtherPage();
    if (page case ListingPage(wanted: [_, ...])) {
      // Each look takes what was pressed since the last.
      pages[showing!] = ListingPage(
        site: page.site,
        fics: page.fics,
        next: page.next,
        onward: page.onward,
        ended: page.ended,
      );
    }
    final next = goesOn.remove(showing);
    if (next != null) scheduleMicrotask(() => leaveFor(next));
    return page;
  }

  /// How often the page was looked at.
  int looks = 0;

  @override
  Future<Chapter?> chapter() async => chapters[showing];

  /// What a page's script tells of its chapter, where a test says; else
  /// words that name the page, for a test to know it by.
  final answers = <Uri, String>{};

  @override
  Future<KeepableChapter?> chapterToKeep() =>
      _answer('chapterToKeep', _chapterToKeep);

  Future<KeepableChapter?> _chapterToKeep() async {
    final chapter = chapters[showing];
    if (chapter == null) return null;
    return (answer: answers[showing] ?? 'told at $showing', chapter: chapter);
  }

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
  Future<void> open(Uri address) => _answer('open', () async => _show(address));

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
    final before = showing;
    history.add(address);
    shown.value = address;
    wentTo = null;
    // Only the "#" changing is the same page: as on a phone, nothing
    // loads and nothing says a page started; that it finished is said
    // (Android's web view: "fragment navigations do not have a matching
    // onPageStarted", and tells onPageFinished).
    if (before != null &&
        before != address &&
        before.removeFragment() == address.removeFragment()) {
      events?.pageFinished();
      return;
    }
    asked.add(address);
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

/// A FanFiction.Net section's list with a fandom of its own in it (a
/// section is never without some), none of those the tests look for.
FandomsPage otherFandoms(String section) => FandomsPage(
  site: 'ffn',
  fandoms: [
    (
      name: 'Elsewhere Show',
      address: Uri.https('www.fanfiction.net', '/$section/Elsewhere-Show/'),
    ),
  ],
);

/// The sites' searches, as read out of sight: what each address lists is
/// put by the test. An address with nothing put at it lists nothing.
class FakeLister implements SiteLister {
  final _pages = <Uri, SitePage?>{};

  /// The addresses read, in order.
  final asked = <Uri>[];

  /// While set, every read waits for it.
  Completer<void>? hold;

  /// False: what reads a page on this phone is too old to.
  bool readable = true;

  @override
  Future<bool> usable() async => readable;

  /// Puts [page] at [address]; null: the site does not answer there.
  void put(Uri address, SitePage? page) => _pages[address] = page;

  @override
  Future<SitePage?> read(Uri address) async {
    asked.add(address);
    await hold?.future;
    return _pages.containsKey(address) ? _pages[address] : const OtherPage();
  }
}

/// A reader's History on Archive of Our Own, and the address of each of
/// its pages.
final Uri historyList = Uri.parse(
  'https://archiveofourown.org/users/wren/readings',
);
Uri historyPage(int page) => page == 1
    ? historyList
    : historyList.replace(queryParameters: {'page': '$page'});

/// The fic at [place] on [page] of that History: none of them is in the
/// hoard.
Map<String, dynamic> historyFic(int page, int place) =>
    fic(id: '${7000 + page * 100 + place}', title: 'Read Before $page.$place');

/// Puts the History on [site]: [pages] pages, on the first a fic of the
/// hoard (being read) and two that are not hoarded, then two on each. A
/// page in [without] is not put: the site shows something else there.
void putHistory(FakeSite site, {int pages = 3, Set<int> without = const {}}) {
  for (var page = 1; page <= pages; page++) {
    if (without.contains(page)) continue;
    final next = page < pages ? historyPage(page + 1) : null;
    site.put(
      historyPage(page),
      ListingPage(
        site: 'ao3',
        fics: [
          for (final fic in [
            if (page == 1) longWayNow,
            historyFic(page, 1),
            historyFic(page, 2),
          ])
            Listed(idOf(fic), fic),
        ],
        next: next,
        // (As the app has it of a page at that address.)
        onward: onward(historyPage(page), next),
        ended: next == null,
      ),
    );
  }
}

/// A site's search page listing [fics] (made with `fic`), going on at
/// [next] if it does.
ListingPage listingOf(List<Map<String, dynamic>> fics, {Uri? next}) =>
    ListingPage(
      site: fics.isEmpty ? 'ao3' : fics.first['site'] as String,
      fics: [for (final fic in fics) Listed(idOf(fic), fic)],
      next: next,
    );
