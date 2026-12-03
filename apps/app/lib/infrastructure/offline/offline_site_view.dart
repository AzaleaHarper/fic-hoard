import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';

/// A downloaded fic, in place of its site: the reader reads the copy kept
/// on the phone as it would the site's pages, a chapter at a time, and
/// keeps the reader's place as it always does. Nothing is fetched.
class OfflineSiteView implements SiteView {
  /// The copy kept in the store. An address that does not say which
  /// chapter (a fic's own page; "go on reading" on its site) opens chapter
  /// [start].
  new(this._store, this._copy, {this.start = 1});

  final CopyStore _store;
  final KeptCopy _copy;

  /// The chapter an address that does not say which opens.
  final int start;

  /// The chapters opened, the one showing last.
  final _history = <KeptChapter>[];
  KeptCopy get copy => _copy;
  KeepableChapter? _shown;

  @override
  SiteEvents? events;

  @override
  SiteDialogs? dialogs;

  KeptChapter? get _here => _history.isEmpty ? null : _history.last;

  @override
  Future<Uri?> address() async => _here?.address;

  @override
  Future<SitePage?> look() async {
    final here = _here;
    if (here == null || _shown == null) return const OtherPage();
    return StoryPage(
      fic: _copy.fic,
      meta: _copy.meta,
      here: here.here,
      whole: false,
      atEnd: false,
      through: null,
    );
  }

  @override
  Future<Chapter?> chapter() async => _shown?.chapter;

  @override
  Future<KeepableChapter?> chapterToKeep() async => _shown;

  // (There is no site's page to scroll, or to mark fics on.)
  @override
  Future<void> goTo(double fraction) async {}

  @override
  Future<void> mark(Map<String, ListingMark> marks) async {}

  @override
  Future<void> open(Uri address) async {
    final to = _chapterAt(address);
    if (to != null) await _show(to);
  }

  @override
  Future<void> replace(Uri address) async {
    final to = _chapterAt(address);
    if (to == null) return;
    if (_history.isNotEmpty) _history.removeLast();
    await _show(to);
  }

  @override
  Future<bool> back() async {
    if (_history.length < 2) return false;
    _history.removeLast();
    await _show(_history.removeLast());
    return true;
  }

  /// The kept chapter [address] means, if it is one of this copy's.
  KeptChapter? _chapterAt(Uri address) {
    final exact = _copy.at(address);
    if (exact != null) return exact;
    final here = _here;
    final shown = _shown?.chapter;
    if (here != null && shown != null) {
      // The chapters either side, as the chapter showing names them.
      if (shown.next == address) return _copy.chapter(here.here + 1);
      if (shown.previous == address) return _copy.chapter(here.here - 1);
    }
    if (ficAt(address) != _copy.fic) return null;
    // "Go on at chapter 6", as the server writes it for a site whose
    // chapters cannot be told by number (`…/navigate#chapter-6`): that one,
    // or the last kept where it is not kept yet.
    final named = RegExp(r'^chapter-(\d{1,6})$').firstMatch(address.fragment);
    if (named != null && _copy.count > 0) {
      return _copy.chapter(int.parse(named.group(1)!).clamp(1, _copy.count));
    }
    // A page of the fic that does not say which chapter.
    return _copy.chapter(start.clamp(1, _copy.count));
  }

  Future<void> _show(KeptChapter chapter) async {
    _history.add(chapter);
    _shown = null;
    events?.pageStarted();
    final answer = await _store.chapter(_copy.fic, chapter.here);
    if (_here != chapter) return;
    final drawn = answer == null
        ? null
        : chapterFrom(answer, address: chapter.address);
    _shown = drawn == null || answer == null
        ? null
        : (answer: answer, chapter: drawn);
    events?.pageFinished();
  }
}

/// Chapter [here] of [copy], as kept in [store] and as the app draws it.
/// Null: it is not kept, or what is kept cannot be read.
Future<Chapter?> readKept(CopyStore store, KeptCopy copy, int here) async {
  final chapter = copy.chapter(here);
  if (chapter == null) return null;
  final answer = await store.chapter(copy.fic, here);
  return answer == null ? null : chapterFrom(answer, address: chapter.address);
}
