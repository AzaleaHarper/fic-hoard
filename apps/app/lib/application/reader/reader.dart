import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/application/reader/chapter_screen.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/reading.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter/foundation.dart';

/// What the line under the page says, and what it offers to do.
sealed class ReaderLine {
  const new();
}

/// The reader is not signed in to Fic Hoard: nothing is kept.
class SignInLine extends ReaderLine {
  const new();
}

/// The hoard is being asked about what is on the page.
class LookingLine extends ReaderLine {
  const new();
}

/// The fic on the page is not in the hoard. Offers to hoard it.
class NotHoardedLine extends ReaderLine {
  const new();
}

/// The fic on the page is in the hoard.
class HoardedLine extends ReaderLine {
  const new(this.entry);

  final Entry entry;
}

/// The chapter was opened where the reader stopped in it. Offers its
/// start.
class BackWhereLine extends ReaderLine {
  const new({required this.percent, required this.chapter});

  final int percent;
  final int chapter;
}

/// The chapter was marked read. Offers to undo that.
class MarkedLine extends ReaderLine {
  const new({required this.chapter, required this.of});

  final int chapter;
  final int? of;
}

/// Marking the chapter read was undone.
class UndoneLine extends ReaderLine {
  const new({required this.chapter, required this.of});

  /// The chapter the reader is back at.
  final int chapter;
  final int? of;
}

/// The site wants something of the reader before it shows the chapter.
class SiteAsksLine extends ReaderLine {
  const new();
}

/// The page asked for has not come yet, after a good while: the reader is
/// still waiting, and is told so (with the way to everything else there
/// is to do beside it).
class SlowLine extends ReaderLine {
  const new();
}

/// The page is a list of fics.
class ListingLine extends ReaderLine {
  const new({
    required this.hoarded,
    required this.fics,
    required this.next,
    this.stopped,
  });

  /// How many of the list's fics are in the hoard.
  final int hoarded;
  final int fics;

  /// True when there is a page after this one.
  final bool next;

  /// Going through the list by itself was stopped on this page, after
  /// this much. Null: it was not.
  final Turned? stopped;
}

/// How far a list has been gone through by itself: how many fics that put
/// in the hoard, from how many pages.
class Turned {
  const new({required this.fics, required this.pages});

  final int fics;
  final int pages;
}

/// A list its reader keeps on the site is being gone through by itself, a
/// page after a page. Offers to stop.
class TurningLine extends ReaderLine {
  const new(this.soFar);

  final Turned soFar;
}

/// Every page of such a list has been gone through.
class TurnedLine extends ReaderLine {
  const new(this.all);

  final Turned all;
}

/// Going through such a list ended where its next page did not come: the
/// site asks for something first (to sign in again), or says it is being
/// asked too often ([tooOften], where that is known).
class TurnHaltedLine extends ReaderLine {
  const new(this.soFar, {this.tooOften = false});

  final Turned soFar;
  final bool tooOften;
}

/// A list being gone through by itself.
class _Turning {
  new(this.shelf);

  /// The shelf its fics go on.
  final Shelf shelf;
  int fics = 0;
  int pages = 0;

  /// The page it is on its way to. Null: it is on a page.
  Uri? awaited;

  /// When that page was asked for, and whether it has begun to come.
  DateTime? askedAt;
  bool started = false;

  Turned get soFar => Turned(fics: fics, pages: pages);
}

/// The server could not be asked. Offers to try again.
class FailedLine extends ReaderLine {
  const new(this.failure);

  final ApiFailure failure;
}

/// Reading a fic on its own site, inside the app: which of the two views
/// shows (the site's page, or the chapter drawn by the app), what the hoard
/// says of what is on the page, and the keeping of the reader's place.
///
/// It looks at the page once a second ([look]). Everything it learns from
/// the page, the page could be lying about: see `SitePage`.
class Reader extends ChangeNotifier implements SiteEvents {
  new({
    required this._site,
    required this._screen,
    required this._settings,
    required this._fics,
    required this._catalogue,
    required this._openOutside,
    this._now = DateTime.now,
    this._onSignedOut,
    this.chapterOnly = false,
    SitePacer? pacer,
    Timer Function(Duration wait, void Function() then)? timer,
    this._mostTurned = mostTurned,
  }) : _pacer = pacer ?? SitePacer(),
       _timer = timer ?? Timer.new {
    _site.events = this;
    _showsChapter = chapterOnly || _settings.prefersReaderView;
    _end = EndWatch(_now());
  }

  /// True where there is no site's page to show, only the chapter: a fic
  /// read from its copy on the phone.
  final bool chapterOnly;

  /// How long after a touch the page is taken to be doing what the reader
  /// asked for: leaving for another site, or hoarding from a list.
  static const touchLasts = Duration(seconds: 6);

  /// How long a chapter list sending the reader on is waited for.
  static const forwardLasts = Duration(seconds: 8);

  /// How long a page is waited for before the reader is told that it is
  /// slow to come.
  static const slowAfter = Duration(seconds: 8);

  /// How long a page of a list that is gone through by itself stays
  /// before the next is asked for: a site is asked slowly. (The browser
  /// script waits as long: TURN_MS in packages/content/src/main.ts.)
  static const turnGap = Duration(seconds: 5);

  /// How long the next page of such a list is waited for.
  static const turnWait = Duration(minutes: 2);

  /// The most pages of one list gone through in one go: a list that never
  /// ended would not be followed for ever. (The browser script's is the
  /// same: TURN_PAGES_MOST in packages/content/src/main.ts.)
  static const mostTurned = 1000;

  /// (Fewer in a test of it.)
  final int _mostTurned;

  /// The most fics of one list that are told to the catalogue and looked
  /// up, and how many go in one request of each.
  static const mostListed = 500;
  static const observedAtOnce = 100;
  static const lookedUpAtOnce = 200;

  final SiteView _site;
  final ChapterScreen _screen;
  final ReaderSettings _settings;

  /// The reader's hoard, or null while nobody is signed in: asked each
  /// time, so a sign-in elsewhere in the app is found.
  final HoardRepository? Function() _fics;
  final CatalogueRepository? Function() _catalogue;
  final Future<void> Function(Uri address) _openOutside;
  final DateTime Function() _now;
  final VoidCallback? _onSignedOut;

  /// What keeps the pages asked of one site apart, whoever asks for them:
  /// a list gone through by itself asks through it.
  final SitePacer _pacer;

  /// What waits before a list's next page is gone to by itself: a wait
  /// that can be called off.
  final Timer Function(Duration wait, void Function() then) _timer;
  Timer? _gap;

  /// Which page this is, counted: an answer about an earlier page is
  /// dropped.
  var _page = 0;
  var _finished = false;

  /// When the page now awaited was asked for.
  DateTime? _askedAt;
  var _disposed = false;
  var _looking = false;

  // --- what shows ---

  /// True: the chapter drawn by the app shows. False: the site's page.
  bool get showsChapter => _showsChapter;
  late bool _showsChapter;

  /// The chapter read out of the page. Null: none (yet).
  Chapter? get chapter => _chapter;
  Chapter? _chapter;

  /// True where the reader can choose between the two views: a chapter
  /// has been read out of the page, or its view shows (waiting for one).
  bool get canSwitch => !chapterOnly && (_showsChapter || _chapter != null);

  ReaderLine? get line => _line;
  ReaderLine? _line;

  /// True while the server is being asked to change something: what the
  /// line offers has to wait.
  bool get busy => _busy;
  var _busy = false;

  // --- what is known of the page ---

  var _askedChapter = false;
  var _asked = false;
  var _ready = false;
  var _marked = false;
  var _others = 0;
  var _forwarded = false;
  DateTime? _forwardUntil;
  StoryPage? _story;
  ListingPage? _listing;
  Entry? _entry;
  int? _before;
  final _marks = <String, Entry>{};
  late EndWatch _end;
  var _place = PlaceWatch();
  DateTime? _touched;

  /// The fic on the page, as the hoard has it. Null: not hoarded, or not
  /// known yet.
  Entry? get entry => _entry;

  /// How many chapters of the fic on the page are out: the most that the
  /// page and the hoard have heard of (a page read now knows of chapters
  /// the hoard has not heard of yet; the hoard, checking for updates,
  /// may know of ones a page kept from before does not show). Null:
  /// neither says. Everything on the reader's screen that says "of so
  /// many" says this number, the line over the page ("chapter 4 of 7")
  /// and the end of the chapter alike: a screen that gave two totals (how
  /// many are out, and how many its writer plans; or what the hoard last
  /// heard, and what the page says) gave one too many.
  int? get out => _most(_story?.posted, _entry?.work.chaptersPosted);

  /// The larger of two counts, or the one there is.
  static int? _most(int? one, int? other) => one == null
      ? other
      : other == null || one > other
      ? one
      : other;

  /// The language the fic on the page is written in, as its site names it
  /// ("Русский", "Russian"): what the page says, or else what the hoard
  /// holds of the fic. Null: neither says, and nothing is guessed.
  String? get language {
    final seen = _story;
    return (seen == null ? null : Details(seen.meta).language) ??
        _entry?.work.details.language;
  }

  /// The list being gone through by itself. Null: none is.
  _Turning? _turning;

  /// Where going through a list by itself was stopped, for the line of
  /// the list's page to say: of the page then showing (`at` null), or of
  /// the page it was on its way to.
  ({Turned soFar, Uri? at})? _stopped;

  /// True where the list on the page goes on by itself if its reader
  /// says so: it is one a reader keeps on the site, and this is not its
  /// last page.
  bool get goesOn => _turning == null && _listing?.onward != null;

  /// How many of the list's fics are not hoarded.
  int get unhoarded {
    final listing = _listing;
    if (listing == null) return 0;
    return listing.fics
        .where((listed) => !_marks.containsKey(listed.fic.siteWorkId))
        .length;
  }

  // --- the page ---

  /// Where the page was at the last look.
  Uri? _lookedAt;

  @override
  void pageStarted() {
    _page++;
    _lookedAt = null;
    _finished = false;
    _askedAt = _now();
    _askedChapter = false;
    _asked = false;
    _ready = false;
    _marked = false;
    _others = 0;
    _forwarded = false;
    _story = null;
    _listing = null;
    _entry = null;
    _before = null;
    _marks.clear();
    _busy = false;
    _laidOut = false;
    _leftAt = null;
    _end = EndWatch(_now());
    _place = PlaceWatch();
    // (A chapter list sending the reader on is still being waited for
    // on the page it sends them to.)
    _chapter = null;
    // A list gone through by itself: a page the reader went to themselves
    // ends that, and if it is a list too, it says where the other stopped.
    // The page it went to itself is waited for, with the way to stop it
    // still there.
    if (_stopped?.at == null) _stopped = null;
    final turning = _turning;
    if (turning != null && turning.awaited == null) {
      _over();
      _stopped = (soFar: turning.soFar, at: null);
    }
    _turning?.started = true;
    _line = switch (_turning) {
      final turning? => TurningLine(turning.soFar),
      null => null,
    };
    _changed();
  }

  @override
  void pageFinished() {
    _finished = true;
    // It came: nothing is waited for any more.
    if (_line is SlowLine) {
      _line = null;
      _changed();
    }
  }

  /// The chapter has been drawn: the time it has to be there to count as
  /// read runs from now. From the first time it is drawn, that is: drawn
  /// again because the reader changed how the text looks, or looked at the
  /// site's page and came back, it has been there to read all along.
  void laidOut() {
    if (_laidOut) return;
    _laidOut = true;
    _end.restart(_now());
  }

  var _laidOut = false;

  /// True once the site's page is gone for good (the phone ended what
  /// was showing it): there is nothing here to read any more.
  bool get died => _died;
  var _died = false;

  @override
  void pageDied() {
    if (_died || _disposed) return;
    _died = true;
    _changed();
  }

  @override
  void wentOutside(Uri address, {bool? pressed}) {
    // Only where the reader was going themselves: a page cannot send them
    // to a browser. The device says whether a link was pressed for it;
    // where it cannot, a touch of the page just before is taken for one
    // (and is good for one going).
    if (pressed == null) {
      if (!_touchedLately) return;
      _touched = null;
    } else if (!pressed) {
      return;
    }
    if (address.isScheme('https') ||
        address.isScheme('http') ||
        address.isScheme('mailto')) {
      unawaited(_openOutside(address));
    }
  }

  /// The reader touched the site's page.
  void touched() => _touched = _now();

  bool get _touchedLately {
    final touched = _touched;
    return touched != null && _now().difference(touched) <= touchLasts;
  }

  /// Opens [address] to read.
  Future<void> open(Uri address) async {
    if (!isStorySite(address)) return;
    // A page that is no fic's (a site's search, a list of fics, its front
    // page) has no chapter to wait for: it shows as its site has it from
    // the start, however long it takes to come.
    // So does a fic's page gone to for its kudos button, which is the
    // site's own.
    _forKudos = !chapterOnly && isKudosAddress(address) ? ficAt(address) : null;
    if (!chapterOnly &&
        _showsChapter &&
        (ficAt(address) == null || _forKudos != null)) {
      _showsChapter = false;
      _changed();
    }
    _askedAt = _now();
    await _site.open(address);
  }

  /// The fic whose page was gone to for its kudos button, until that page
  /// has come.
  WorkId? _forKudos;

  /// True at the end of a whole fic on a site that has kudos: the moment
  /// to offer the way to its button.
  bool get offersKudos {
    final seen = _story;
    final fic = seen?.fic;
    final chapter = _chapter;
    return !chapterOnly &&
        seen != null &&
        fic != null &&
        kudosAddress(fic) != null &&
        seen.meta['complete'] == true &&
        chapter != null &&
        chapter.next == null;
  }

  /// Shows the site's own page of the fic, at its kudos button: the reader
  /// presses it themselves, and nothing here ever does. (The choice of
  /// view is as it was, for the next page.)
  Future<void> goToKudos() async {
    final fic = _story?.fic;
    final button = fic == null ? null : kudosAddress(fic);
    if (button == null) return;
    // The page that is open has the button too, after its chapter.
    final at = await _site.address();
    final to = at != null && ficAt(at) == fic
        ? at.replace(fragment: button.fragment)
        : button;
    if (to != at) {
      await open(to);
      return;
    }
    // (Its address already, from the last time: the page is as it was
    // left, and is put where the chapter ends, which the button follows.)
    _showsChapter = false;
    _changed();
    await _site.goTo(1);
  }

  /// Looks at the page, and does what follows from what it is now. Once a
  /// second while the reader is here; a look that is still going when the
  /// next is due is not doubled.
  Future<void> look() async {
    if (_looking || _disposed) return;
    _looking = true;
    try {
      await _look();
    } finally {
      _looking = false;
    }
  }

  Future<void> _look() async {
    _slow();
    var page = _page;
    final address = await _site.address();
    if (_gone(page)) return;
    final turning = _turning;
    final awaited = turning?.awaited;
    if (turning != null && awaited != null) {
      // A list gone through by itself is on its way to its next page.
      // Nothing is made of what shows until that page has loaded: until
      // then it can be the page before, or half of the next.
      final late = _now().difference(turning.askedAt ?? _now()) > turnWait;
      if (!turning.started || !_finished) {
        if (late) _halt(turning, awaited: awaited);
        return;
      }
      final seen = address != null && isStorySite(address)
          ? await _site.look()
          : const OtherPage();
      if (_gone(page) || _turning != turning) return;
      if (seen == null) {
        // (What it is cannot be told yet: asked again at the next look.)
        if (late) _halt(turning, awaited: awaited);
        return;
      }
      turning.awaited = null;
      if (seen is ListingPage && address?.removeFragment() == awaited) {
        _lookedAt = address;
        await _turn(seen, page);
        return;
      }
      // Another page came. A fic's, or another list: where the reader
      // went themselves meanwhile, with its own line (a list's says where
      // this stopped). Anything else is where the site sent them instead:
      // to sign in again, or to wait.
      _over();
      if (seen is TooOften) {
        _pacer.tooOften(siteOf(awaited), wait: seen.wait);
      }
      if (seen is! StoryPage && seen is! ListingPage) {
        _say(TurnHaltedLine(turning.soFar, tooOften: seen is TooOften));
        return;
      }
      if (seen is ListingPage) _stopped = (soFar: turning.soFar, at: null);
    }
    if (address == null || !isStorySite(address)) return;
    // Another chapter on the same page (a forum's reader: only the "#"
    // changes) loads nothing, so nothing says a page started: it is a new
    // page all the same, and already loaded.
    final before = _lookedAt;
    if (before != null &&
        before != address &&
        before.removeFragment() == address.removeFragment()) {
      pageStarted();
      _finished = true;
      page = _page;
    }
    _lookedAt = address;
    final seen = await _site.look();
    if (_gone(page) || seen == null) return;
    switch (seen) {
      case OtherPage():
        await _other(seen, address, page);
      case StoryPage():
        await _onStory(seen, page);
      case ListingPage():
        _notAChapter(ofFic: false);
        await _onListing(seen, page);
      // (A site's list of its fandoms is, to the reader, a page like any
      // other.)
      case FandomsPage():
        await _other(const OtherPage(), address, page);
      // (The site saying it is asked too often: its own page says so.)
      case TooOften():
        _notAChapter(ofFic: false);
    }
  }

  bool _gone(int page) => _disposed || page != _page;

  /// A chapter awaited for [slowAfter] with nothing shown yet is said to
  /// be slow, once. (Over a site's own page nothing is said: the page
  /// itself shows how far it has come.)
  void _slow() {
    final asked = _askedAt;
    if (asked == null || chapterOnly || _finished || !_showsChapter) return;
    if (_chapter != null || _line != null) return;
    if (_now().difference(asked) >= slowAfter) _say(const SlowLine());
  }

  Future<void> _other(OtherPage seen, Uri address, int page) async {
    final forward = seen.forward;
    final fic = ficAt(address);
    if (forward != null &&
        !_forwarded &&
        fic != null &&
        leadsOn(forward, fic)) {
      // A chapter list that names the chapter meant: on to it, and the
      // reader never sees the list.
      _forwarded = true;
      _forwardUntil = _now().add(forwardLasts);
      await _site.replace(forward);
      return;
    }
    final until = _forwardUntil;
    if (until != null && _now().isBefore(until)) return;
    _notAChapter(ofFic: seen.ofFic);
  }

  /// The page is not a chapter. Twice running, once it has loaded, and the
  /// site's own page is what the reader needs to see.
  void _notAChapter({required bool ofFic}) {
    if (!_finished || !_showsChapter) return;
    if (++_others < 2) return;
    _showsChapter = false;
    if (ofFic) _line = const SiteAsksLine();
    _changed();
  }

  Future<void> _onStory(StoryPage seen, int page) async {
    _others = 0;
    _forwardUntil = null;
    _story = seen;
    if (!_askedChapter) {
      _askedChapter = true;
      final chapter = await _site.chapter();
      if (_gone(page)) return;
      final forKudos = _forKudos != null && _forKudos == seen.fic;
      _forKudos = null;
      if (chapter == null) {
        // A fic's page with no chapter to be read out of it: as its site
        // shows it. Its place and its end are still kept from there.
        _showsChapter = false;
      } else {
        _chapter = chapter;
        _showsChapter =
            chapterOnly || (_settings.prefersReaderView && !forKudos);
        // The time a chapter has to be there to count as read runs from
        // when it can be read.
        _end.restart(_now());
      }
      _changed();
      // The site asked something first (is the reader old enough, say) and
      // led on without the "#": down to where the chapter ends, which the
      // button follows.
      if (forKudos && !(_lookedAt?.hasFragment ?? false)) {
        await _site.goTo(1);
        if (_gone(page)) return;
      }
    }
    // (Nobody signed in is told so on any fic's page, whatever it is.)
    final fics = _fics();
    if (fics == null) {
      _say(const SignInLine());
      return;
    }
    // Which fic it is cannot be told from where it is: shown, and nothing
    // kept about it.
    final fic = seen.fic;
    if (fic == null) return;
    if (!_asked) {
      _asked = true;
      _say(const LookingLine());
      await _asking(page, () async {
        await _catalogue()?.observe([seen.meta]);
        final found = await fics.lookup([fic]);
        if (_gone(page)) return;
        _entry = found.firstOrNull;
        _ready = true;
        _sayHoarded();
      });
      return;
    }
    final entry = _entry;
    if (!_ready || _busy || entry == null || _marked) return;
    final onScreen = _showsChapter;
    if (onScreen && !_screen.ready) return;
    final atEnd = onScreen ? _screen.atEnd : seen.atEnd;
    if (_end.look(atEnd: atEnd, now: _now())) {
      _marked = true;
      if (seen.here > entry.lastChapter) await _mark(seen, fic, fics, page);
      return;
    }
    if (seen.whole || seen.here <= entry.lastChapter) return;
    final through = onScreen ? _screen.through : seen.through;
    if (through == null) return;
    if (!_place.begun) {
      final to = _place.begin(
        through: through,
        here: seen.here,
        kept: entry.place,
        now: _now(),
      );
      if (to != null) {
        await _goTo(to);
        if (_gone(page)) return;
        _say(
          BackWhereLine(
            percent: math.max(1, (to * 100).round()),
            chapter: seen.here,
          ),
        );
      }
      return;
    }
    final before = _place.told;
    final place = _place.look(through: through, now: _now());
    if (place != null) {
      unawaited(_tellPlace(fics, fic, seen.here, place, before));
    }
  }

  Future<void> _goTo(double fraction) async {
    if (_showsChapter) {
      _screen.goTo(fraction);
    } else {
      await _site.goTo(fraction);
    }
    _place.moved(fraction, _now());
  }

  /// Tells the server where the reader is. Nothing waits for it, and a
  /// place that does not arrive is told again at the next rest.
  Future<void> _tellPlace(
    HoardRepository fics,
    WorkId fic,
    int chapter,
    double place,
    double before,
  ) async {
    final watch = _place;
    try {
      await fics.keepPlace(fic, chapter: chapter, fraction: place);
    } on ApiFailure {
      watch.untold(place, before);
    }
  }

  Future<void> _mark(
    StoryPage seen,
    WorkId fic,
    HoardRepository fics,
    int page,
  ) => _asking(page, () async {
    final before = _entry!.lastChapter;
    final entry = await fics.progress(fic, chapter: seen.here, meta: seen.meta);
    if (_gone(page)) return;
    _entry = entry;
    _before = before;
    _say(MarkedLine(chapter: seen.here, of: _posted(entry, seen)));
  });

  int? _posted(Entry entry, StoryPage seen) =>
      _most(seen.posted, entry.work.chaptersPosted);

  void _sayHoarded() {
    final entry = _entry;
    _say(entry == null ? const NotHoardedLine() : HoardedLine(entry));
  }

  // --- what the line offers ---

  /// Hoards the fic on the page, as being read, up to the chapter before
  /// this one.
  Future<void> hoardIt() async {
    final seen = _story;
    final fic = seen?.fic;
    final fics = _fics();
    if (seen == null || fic == null || fics == null || _busy) return;
    final page = _page;
    await _asking(page, () async {
      var entry = await fics.hoard(fic, shelf: Shelf.reading, meta: seen.meta);
      if (seen.here > 1) {
        entry = await fics.progress(fic, chapter: seen.here - 1);
      }
      if (_gone(page)) return;
      _entry = entry;
      _end.restart(_now());
      _sayHoarded();
    });
  }

  /// Takes the fic on the page out of the hoard, its reading log with it.
  /// The page stays as it is, to read on with nothing kept.
  Future<void> unhoard() async {
    final fic = _story?.fic;
    final fics = _fics();
    if (fic == null || fics == null || _entry == null || _busy) return;
    final page = _page;
    await _asking(page, () async {
      await fics.unhoard(fic);
      if (_gone(page)) return;
      _entry = null;
      _before = null;
      _say(const NotHoardedLine());
    });
  }

  /// Takes back the marking of this chapter as read.
  Future<void> undo() async {
    final seen = _story;
    final fic = seen?.fic;
    final before = _before;
    final fics = _fics();
    if (seen == null || fic == null || before == null || fics == null) return;
    if (_busy) return;
    final page = _page;
    await _asking(page, () async {
      final entry = await fics.progress(fic, chapter: before, reread: true);
      if (_gone(page)) return;
      _entry = entry;
      _before = null;
      _say(UndoneLine(chapter: before, of: _posted(entry, seen)));
    });
  }

  /// Goes to the start of the chapter the reader was taken into.
  Future<void> startAgain() async {
    await _goTo(0);
    _sayHoarded();
  }

  /// Asks the server again, after it could not be asked.
  void tryAgain() {
    _asked = false;
    _ready = false;
    _marked = false;
    _marks.clear();
    _say(const LookingLine());
  }

  /// Puts every fic of the list that is not hoarded on [shelf]. With
  /// [everyPage], on a list that goes on by itself ([goesOn]), the same
  /// is then done on every page after this one: see [_turn].
  Future<void> hoardAll(Shelf shelf, {bool everyPage = false}) async {
    final listing = _listing;
    final fics = _fics();
    if (listing == null || fics == null || _busy || _turning != null) return;
    if (everyPage && listing.onward != null) {
      _turning = _Turning(shelf);
      await _turn(listing, _page);
      return;
    }
    final wanted = [
      for (final listed in listing.fics)
        if (!_marks.containsKey(listed.fic.siteWorkId)) listed.fic,
    ];
    if (wanted.isEmpty) return;
    final page = _page;
    await _asking(page, () async {
      await fics.importWorks([
        for (final fic in wanted) ImportWork(work: fic),
      ], shelf: shelf);
      await _lookUp(listing, fics, page);
    });
  }

  /// Opens the next page of the list.
  Future<void> nextPage() async {
    final next = _listing?.next;
    if (next != null) await open(next);
  }

  /// A list its reader keeps on the site, gone through by itself: the
  /// fics on its page showing, [listing], go on the shelf the reader
  /// chose; after a while its next page is gone to, where the same is
  /// done (see [_look]); to its last page, or until the reader stops it
  /// ([stopTurning]) or goes somewhere themselves.
  Future<void> _turn(ListingPage listing, int page) async {
    final turning = _turning;
    if (turning == null) return;
    final fics = _fics();
    if (fics == null) {
      _over();
      _say(const SignInLine());
      return;
    }
    // (A page with no fic on it that neither goes on nor says the list
    // ends there is no page of the list.)
    if (listing.fics.isEmpty && listing.onward == null && !listing.ended) {
      _halt(turning);
      return;
    }
    _listing = listing;
    _say(TurningLine(turning.soFar));
    var added = 0;
    final asked = await _asking(page, () async {
      // What the page says of its fics, and which of them are hoarded
      // already: on a page come to by itself nothing has been asked yet.
      if (!_ready) {
        _asked = true;
        await _learn(listing, fics, page);
      }
      if (_gone(page) || _turning != turning) return;
      final wanted = [
        for (final listed in listing.fics)
          if (!_marks.containsKey(listed.fic.siteWorkId)) listed.fic,
      ];
      if (wanted.isEmpty) return;
      await fics.importWorks([
        for (final fic in wanted) ImportWork(work: fic),
      ], shelf: turning.shelf);
      await _lookUp(listing, fics, page);
      added = wanted.where((fic) => _marks.containsKey(fic.siteWorkId)).length;
    });
    // Stopped meanwhile, or the reader went elsewhere: nothing more.
    if (_gone(page) || _turning != turning) return;
    if (!asked) {
      // (What went wrong is in the line.)
      _over();
      return;
    }
    turning
      ..fics += added
      ..pages += 1;
    final onward = listing.onward;
    if (onward == null) {
      _over();
      _say(TurnedLine(turning.soFar));
      return;
    }
    if (turning.pages >= _mostTurned) {
      stopTurning();
      return;
    }
    _say(TurningLine(turning.soFar));
    // After a while (and not at all, once the reader has stopped it or
    // gone somewhere themselves): on to the list's next page.
    _gap?.cancel();
    _gap = _timer(
      turnGap,
      () => unawaited(_goOn(turning, listing.site, onward, page)),
    );
  }

  /// On to [onward], the next page of the list: no sooner after the last
  /// page asked of the site than [turnGap], whoever asked for that one.
  Future<void> _goOn(
    _Turning turning,
    String site,
    Uri onward,
    int page,
  ) async {
    bool still() => _turning == turning && !_gone(page);
    if (!still()) return;
    final go = await _pacer.turn(site, turnGap, still: still);
    if (!still()) return;
    if (!go) {
      // The site said it is being asked too often, whatever asked it: it
      // is left alone.
      _over();
      _say(TurnHaltedLine(turning.soFar, tooOften: true));
      return;
    }
    turning
      ..awaited = onward
      ..askedAt = _now()
      ..started = false;
    await _site.replace(onward);
  }

  /// Stops going through the list by itself. What was hoarded stays
  /// hoarded; the page showing, or the one on its way, is a page like any
  /// other from here.
  void stopTurning() {
    final turning = _turning;
    if (turning == null) return;
    _over();
    _stopped = (soFar: turning.soFar, at: turning.awaited);
    final listing = _listing;
    if (turning.awaited != null || listing == null) {
      _say(const LookingLine());
    } else if (!_busy) {
      // (While the server is being asked, what it answers draws the line.)
      _say(_listLine(listing));
    }
  }

  /// Going through a list by itself is over, however it ended.
  void _over() {
    _turning = null;
    _gap?.cancel();
    _gap = null;
  }

  /// Going through the list ends: its next page did not come. (Waited
  /// for too long, it may come yet, at [awaited]: a page like any other
  /// then, whose line says where the list stopped.)
  void _halt(_Turning turning, {Uri? awaited}) {
    _over();
    if (awaited != null) _stopped = (soFar: turning.soFar, at: awaited);
    _say(TurnHaltedLine(turning.soFar));
  }

  /// Tells the catalogue what the page says of its fics, and asks the
  /// hoard which of them it has.
  Future<void> _learn(ListingPage seen, HoardRepository fics, int page) async {
    final catalogue = _catalogue();
    final metas = [for (final listed in seen.fics) listed.meta];
    for (var at = 0; at < metas.length; at += observedAtOnce) {
      await catalogue?.observe(
        metas.sublist(at, math.min(at + observedAtOnce, metas.length)),
      );
    }
    await _lookUp(seen, fics, page);
    if (!_gone(page)) _ready = true;
  }

  Future<void> _onListing(ListingPage seen, int page) async {
    _listing = seen;
    final fics = _fics();
    if (fics == null) {
      _say(const SignInLine());
      return;
    }
    // A list with no fic on it (a search that found nothing, or nothing
    // of it that can be believed): there is nothing to say of it, and
    // nothing is asked until it has one.
    if (!_asked && seen.fics.isEmpty) return;
    if (!_asked) {
      _asked = true;
      _say(const LookingLine());
      await _asking(page, () => _learn(seen, fics, page));
      return;
    }
    if (!_ready || _busy || seen.wanted.isEmpty) return;
    // "+ Hoard" pressed in the page: only where the reader has just
    // touched it (a page can say anything was pressed), and a few at a
    // time.
    final wanted = _touchedLately
        ? seen.fics
              .where((listed) => seen.wanted.contains(listed.fic.siteWorkId))
              .where((listed) => !_marks.containsKey(listed.fic.siteWorkId))
              .take(3)
              .toList()
        : const <Listed>[];
    await _asking(page, () async {
      for (final listed in wanted) {
        final entry = await fics.hoard(listed.fic, meta: listed.meta);
        if (_gone(page)) return;
        _marks[listed.fic.siteWorkId] = entry;
      }
      // Drawn again either way: a button pressed and not honoured goes
      // back to being a button.
      await _draw(seen, page);
    });
  }

  Future<void> _lookUp(
    ListingPage listing,
    HoardRepository fics,
    int page,
  ) async {
    final all = [for (final listed in listing.fics) listed.fic];
    final found = <Entry>[];
    for (var at = 0; at < all.length; at += lookedUpAtOnce) {
      found.addAll(
        await fics.lookup(
          all.sublist(at, math.min(at + lookedUpAtOnce, all.length)),
        ),
      );
    }
    if (_gone(page)) return;
    _marks
      ..clear()
      ..addEntries([
        for (final entry in found)
          if (entry.work.site == listing.site)
            MapEntry(entry.work.siteWorkId, entry),
      ]);
    await _draw(listing, page);
  }

  Future<void> _draw(ListingPage listing, int page) async {
    await _site.mark({
      for (final MapEntry(key: id, value: entry) in _marks.entries)
        id: ListingMark(
          status: _statusName(entry.status),
          lastChapter: entry.lastChapter,
          chaptersPosted: entry.work.chaptersPosted,
          newChapters: entry.newChapters,
        ),
    });
    if (_gone(page)) return;
    _say(_listLine(listing));
  }

  /// What the line says of [listing], the list on the page.
  ReaderLine _listLine(ListingPage listing) {
    final turning = _turning;
    if (turning != null) return TurningLine(turning.soFar);
    // Where going through it by itself stopped, if that was here: said
    // once.
    final stopped = _stopped;
    _stopped = null;
    final here =
        stopped == null ||
        stopped.at == null ||
        stopped.at == _lookedAt?.removeFragment();
    return ListingLine(
      hoarded: listing.fics.length - unhoarded,
      fics: listing.fics.length,
      next: listing.next != null,
      stopped: here ? stopped?.soFar : null,
    );
  }

  static String _statusName(Shelf shelf) => switch (shelf) {
    Shelf.toRead => 'to_read',
    Shelf.reading => 'reading',
    Shelf.waiting => 'waiting',
    Shelf.finished => 'finished',
    Shelf.dropped => 'dropped',
  };

  /// Asks the server for something, with the line's offer held back
  /// meanwhile, and what went wrong said in the line.
  /// True: it was asked, and the page is still the one it was asked for.
  Future<bool> _asking(int page, Future<void> Function() ask) async {
    _busy = true;
    _changed();
    try {
      await ask();
      return !_gone(page);
    } on ApiFailure catch (failure) {
      if (_gone(page)) return false;
      if (failure is ApiError && failure.signedOut) {
        _onSignedOut?.call();
        _say(const SignInLine());
      } else {
        _say(FailedLine(failure));
      }
      return false;
    } finally {
      if (!_gone(page)) {
        _busy = false;
        _changed();
      }
    }
  }

  // --- the two views ---

  /// Shows the other view: the site's page for the chapter, or the
  /// chapter for the site's page. The choice is kept for next time.
  ///
  /// The view shown is put where the one left was in the chapter, so the
  /// reader's place is not lost (or told wrong) by looking at the other.
  Future<void> switchView() async {
    if (chapterOnly) return;
    final seen = _story;
    final from = _showsChapter ? _screen.through : seen?.through;
    if (_showsChapter) _leftAt = from;
    _showsChapter = !_showsChapter;
    _settings.prefersReaderView = _showsChapter;
    _others = 0;
    _changed();
    if (_chapter == null) return;
    if (seen == null || seen.whole || from == null) {
      // The site's page does not say where it is in what the app draws
      // (a whole fic on one page): back to the chapter drawn is back to
      // where it was left.
      final left = _leftAt;
      if (_showsChapter && left != null) _screen.goTo(left);
      return;
    }
    await _goTo(from);
  }

  /// How far through the chapter drawn the reader was when they last went
  /// from it to the site's page.
  double? _leftAt;

  /// The reader pressed a link in the chapter.
  Future<void> follow(Uri link) async {
    if (isStorySite(link)) {
      await _site.open(link);
    } else if (link.isScheme('https') || link.isScheme('http')) {
      await _openOutside(link);
    }
  }

  /// Goes to the chapter after this one, or before it.
  Future<void> next() => _beside(_chapter?.next);
  Future<void> previous() => _beside(_chapter?.previous);

  Future<void> _beside(Uri? address) async {
    if (address != null && isStorySite(address)) await _site.open(address);
  }

  /// Goes back a page of the site. False: there is none, and back means
  /// leaving the reader.
  Future<bool> back() => _site.back();

  /// The reader is leaving (the app, or the reader): where they are in
  /// the chapter is told now, without waiting for the page to rest.
  void leaving() {
    final seen = _story;
    final fic = seen?.fic;
    final entry = _entry;
    final fics = _fics();
    if (seen == null || fic == null || entry == null || fics == null) return;
    if (_marked || seen.whole || !_place.begun) return;
    final through = _showsChapter ? _screen.through : seen.through;
    if (through == null) return;
    final before = _place.told;
    final place = _place.leave(through);
    if (place != null) {
      unawaited(_tellPlace(fics, fic, seen.here, place, before));
    }
  }

  void _say(ReaderLine line) {
    if (identical(line, _line)) return;
    _line = line;
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _over();
    if (identical(_site.events, this)) _site.events = null;
    super.dispose();
  }
}
