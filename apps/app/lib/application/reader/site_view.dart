import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';

/// A fic site's own page, open inside the app: the window the reader
/// signs in to a site through, and the page a chapter is read out of.
///
/// What a page says of itself comes back already checked against its
/// address (see `SitePage`): nothing here is the page's word alone.
abstract interface class SiteView {
  /// The address of the page showing. Null: nothing is open yet.
  Future<Uri?> address();

  /// What the page showing is. Null: it cannot be told yet.
  Future<SitePage?> look();

  /// The chapter on the page showing. Null: there is none to be read out
  /// of it.
  Future<Chapter?> chapter();

  /// The chapter on the page showing, as the page told it (the `answer`,
  /// to be kept on the phone and read again from there) and as it is
  /// drawn. Null: there is none to be read out of it.
  Future<KeepableChapter?> chapterToKeep();

  /// Scrolls the page to [fraction] of the way through its chapter.
  Future<void> goTo(double fraction);

  /// Draws, beside each fic of a list, whether it is hoarded ([marks], by
  /// the site's id) or a button to hoard it.
  Future<void> mark(Map<String, ListingMark> marks);

  /// Opens [address], a page of a fic site.
  Future<void> open(Uri address);

  /// Opens [address] in place of the page showing: going back does not
  /// come back to this one.
  Future<void> replace(Uri address);

  /// Goes back a page. False: there is none to go back to.
  Future<bool> back();

  /// Who is told what the page does. One at a time; null: nobody.
  SiteEvents? events;

  /// Who puts what the page wants said or asked in front of the reader.
  /// Null: nobody, and what is asked is answered "no".
  SiteDialogs? dialogs;
}

/// What a page says to the reader in a box of its own (a site asking
/// "Are you sure?" before it deletes a comment).
abstract interface class SiteDialogs {
  /// Tells the reader [message]. Completes when they have seen it.
  Future<void> say(String message);

  /// Asks the reader [message]. True: they said yes.
  Future<bool> ask(String message);
}

/// What a [SiteView] tells of.
abstract interface class SiteEvents {
  /// Another page has begun to load: nothing known of the last one holds.
  void pageStarted();

  /// The page has loaded.
  void pageFinished();

  /// The page tried to go to [address], which is not a fic site's: it was
  /// stopped. [pressed] says whether the reader pressed a link to go
  /// there, where the device can tell; null where it cannot.
  void wentOutside(Uri address, {bool? pressed});

  /// The page is gone and will not come back: the device ended what was
  /// showing it.
  void pageDied();
}

/// A chapter as a page told it (`answer`: what the page script said, with
/// every address the site's own) and as it is drawn (`chapter`: the
/// answer read, and checked, by the app).
typedef KeepableChapter = ({String answer, Chapter chapter});
