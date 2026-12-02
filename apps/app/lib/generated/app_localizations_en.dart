// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Fic Hoard';

  @override
  String get startTagline => 'Keep track of the fics you are reading.';

  @override
  String get serverIntro =>
      'Enter the address of your Fic Hoard server. It is the address you open Fic Hoard at in a browser.';

  @override
  String get serverLabel => 'Server address';

  @override
  String get serverConnect => 'Connect';

  @override
  String get serverEmpty => 'Enter the address first.';

  @override
  String get serverNoAnswer =>
      'No Fic Hoard server answered at that address. Check it and try again.';

  @override
  String get authUsername => 'Username';

  @override
  String get authPassword => 'Password';

  @override
  String get authNewPassword => 'Password (10 or more characters)';

  @override
  String get authInvite => 'Invite code';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authCreate => 'Create account';

  @override
  String get authToCreate => 'New here? Create an account';

  @override
  String get authToSignIn => 'Have an account? Sign in';

  @override
  String get authInvited =>
      'You have been invited. Choose a username and password to start.';

  @override
  String get authInviteOnly => 'This server is invite-only for now.';

  @override
  String get authClosed =>
      'This server is not taking new accounts. To get one, ask the person who runs it.';

  @override
  String get authOtherServer => 'Use another server';

  @override
  String authServer(String server) {
    return 'Connected to $server.';
  }

  @override
  String get authFillIn => 'Fill in every box first.';

  @override
  String get unreachableTitle => 'Fic Hoard could not reach your server';

  @override
  String unreachableText(String server) {
    return '$server did not answer. Nothing is lost: try again in a moment.';
  }

  @override
  String get unreachableRetry => 'Try again';

  @override
  String get problemUnreachable =>
      'The server did not answer. Check your connection and try again.';

  @override
  String get tabHome => 'Home';

  @override
  String get tabDiscover => 'Discover';

  @override
  String get tabHoard => 'Hoard';

  @override
  String get tabAccount => 'Account';

  @override
  String accountSignedInAs(String username) {
    return 'Signed in as $username.';
  }

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get comingSoon => 'This screen is being rebuilt.';

  @override
  String didNotWork(String message) {
    return 'That did not work: $message';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get hoardAFic => 'Hoard a fic';

  @override
  String tabHomeNews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return '$_temp0 with something new';
  }

  @override
  String get loadFailed => 'Your hoard could not be fetched.';

  @override
  String get homeEmptyTitle => 'Your hoard is empty';

  @override
  String get homeEmptyText =>
      'Hoard a fic you are reading or want to read. Fic Hoard remembers where you are and tells you when it updates.';

  @override
  String get homeEmptyButton => 'Hoard your first fic';

  @override
  String get homeNewTitle => 'New since you last looked';

  @override
  String get homeMarkAllSeen => 'Mark all as seen';

  @override
  String get homeAllSeen => 'All marked as seen. The fics stay in your hoard.';

  @override
  String get homeNothingNew =>
      'Nothing new. Fics on your shelves appear here when they get new chapters or are completed.';

  @override
  String get homeContinueTitle => 'Continue reading';

  @override
  String get homeNothingElse =>
      'Nothing else in progress: what you are reading is above, with its new chapters.';

  @override
  String get homeCaughtUp => 'You are caught up on everything you are reading.';

  @override
  String get homePickToRead => 'Pick something from To read';

  @override
  String get homeFinishedTitle => 'Just finished: want more like it?';

  @override
  String get homeFinishedText =>
      'Your answer shapes what Discover suggests. Only you can see it.';

  @override
  String homeStopAsking(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Don\'t ask about these',
      one: 'Don\'t ask about this one',
    );
    return '$_temp0';
  }

  @override
  String get shelfAll => 'All';

  @override
  String get shelfReading => 'Reading';

  @override
  String get shelfToRead => 'To read';

  @override
  String get shelfWaiting => 'Waiting';

  @override
  String get shelfWaitingLong => 'Waiting until it is finished';

  @override
  String get shelfFinished => 'Finished';

  @override
  String get shelfDropped => 'Dropped';

  @override
  String get siteAo3 => 'Archive of Our Own';

  @override
  String get siteFfn => 'FanFiction.Net';

  @override
  String wordCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString words';
  }

  @override
  String chapters(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters',
      one: '1 chapter',
    );
    return '$_temp0';
  }

  @override
  String chaptersSoFar(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters so far',
      one: '1 chapter so far',
    );
    return '$_temp0';
  }

  @override
  String chaptersAddedSince(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters added since',
      one: '1 chapter added since',
    );
    return '$_temp0';
  }

  @override
  String chaptersToRead(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters to read',
      one: '1 chapter to read',
    );
    return '$_temp0';
  }

  @override
  String chaptersToReadWords(int count, int words) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat wordsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String wordsString = wordsNumberFormat.format(words);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters to read ($wordsString words)',
      one: '1 chapter to read ($wordsString words)',
    );
    return '$_temp0';
  }

  @override
  String cardNewChapters(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString new chapters',
      one: '1 new chapter',
    );
    return '$_temp0';
  }

  @override
  String get cardNowComplete => 'Now complete';

  @override
  String get cardMarkSeen => 'Mark as seen';

  @override
  String get cardMarkSeenHint =>
      'Stop showing this as new. The fic stays in your hoard.';

  @override
  String get cardOpenOnSite => 'Open the fic on its site';

  @override
  String get cardUnknown =>
      'Its title and details will appear once its page has been opened with the Fic Hoard browser script, or a bridge has reported it.';

  @override
  String get cardAnonymous => 'Anonymous';

  @override
  String get stateComplete => 'Complete';

  @override
  String stateLastChapter(String date) {
    return 'last chapter $date';
  }

  @override
  String get stateInProgress => 'In progress';

  @override
  String stateUpdated(String ago, String date) {
    return 'updated $ago ($date)';
  }

  @override
  String get stateUpdateUnknown => 'last update unknown';

  @override
  String get stateAbandoned => 'may be abandoned';

  @override
  String get agoToday => 'today';

  @override
  String get agoYesterday => 'yesterday';

  @override
  String agoDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString days ago';
  }

  @override
  String agoWeeks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString weeks ago';
  }

  @override
  String agoMonths(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString months ago',
      one: '1 month ago',
    );
    return '$_temp0';
  }

  @override
  String agoYears(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get posFinished => 'You finished it';

  @override
  String posFinishedOn(String date) {
    return 'You finished it $date';
  }

  @override
  String posDropped(int chapter, int posted) {
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);
    final intl.NumberFormat postedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String postedString = postedNumberFormat.format(posted);

    return 'Dropped at chapter $chapterString of $postedString';
  }

  @override
  String get posNotStarted => 'Not started';

  @override
  String get posCaughtUp => 'Caught up';

  @override
  String posChapterOfLower(int chapter, int posted) {
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);
    final intl.NumberFormat postedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String postedString = postedNumberFormat.format(posted);

    return 'chapter $chapterString of $postedString';
  }

  @override
  String posChapterOf(int chapter, int posted) {
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);
    final intl.NumberFormat postedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String postedString = postedNumberFormat.format(posted);

    return 'Chapter $chapterString of $postedString';
  }

  @override
  String posStopped(int percent, int chapter) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);

    return '$percentString% through chapter $chapterString';
  }

  @override
  String get cardProgress => 'Reading progress';

  @override
  String get cardOpen => 'Open fic';

  @override
  String get cardStart => 'Start reading';

  @override
  String cardContinue(int chapter) {
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);

    return 'Continue at chapter $chapterString';
  }

  @override
  String cardMarkRead(int chapter) {
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);

    return 'Mark chapter $chapterString read';
  }

  @override
  String get steerGroup => 'Steer your suggestions';

  @override
  String get steerMore => 'More like this';

  @override
  String get steerLess => 'Less like this';

  @override
  String get steerExclude => 'Do not learn from this one';

  @override
  String get steerUsual => 'Learn from this fic as usual';

  @override
  String get steerNotedMore => 'Noted: more like this.';

  @override
  String get steerNotedLess => 'Noted: less like this.';

  @override
  String get steerNotedExclude => 'Noted: do not learn from this one.';

  @override
  String get steerNotedUsual => 'Noted: back to learning from it as usual.';

  @override
  String get manage => 'Manage: shelf, chapter, rating, note, unhoard';

  @override
  String get manageShelf => 'Shelf';

  @override
  String movedTo(String shelf) {
    return 'Moved to $shelf.';
  }

  @override
  String confirmFinish(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters',
      one: '1 chapter',
    );
    return 'Move to Finished? That counts all $_temp0 as read.';
  }

  @override
  String get confirmFinishYes => 'Move to Finished';

  @override
  String get manageChapter => 'Chapter reached';

  @override
  String get chapterBack => 'Back one chapter';

  @override
  String get chapterForward => 'Forward one chapter';

  @override
  String chapterReached(int chapter, int posted) {
    final intl.NumberFormat chapterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chapterString = chapterNumberFormat.format(chapter);
    final intl.NumberFormat postedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String postedString = postedNumberFormat.format(posted);

    return '$chapterString of $postedString';
  }

  @override
  String get markAllRead => 'Mark all read';

  @override
  String confirmAllRead(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters',
      one: '1 chapter',
    );
    return 'Mark all $_temp0 read?';
  }

  @override
  String get manageRating => 'Your rating';

  @override
  String stars(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get manageNote => 'Your note';

  @override
  String get noteHint => 'A note only you can see';

  @override
  String get notePrivate => 'Your rating and note are seen by you alone.';

  @override
  String get noteSave => 'Save note';

  @override
  String get noteSaved => 'Note saved.';

  @override
  String get manageSuggestions => 'Use for suggestions';

  @override
  String aspectsLegend(String signal) {
    return '$signal because of its… (tick none for all of it)';
  }

  @override
  String get aspectPairing => 'pairing';

  @override
  String get aspectTropes => 'tropes and tags';

  @override
  String get aspectFandom => 'fandom';

  @override
  String get aspectAuthor => 'author';

  @override
  String get aspectLength => 'length';

  @override
  String factBy(String names) {
    return 'By $names.';
  }

  @override
  String factFandoms(String names) {
    return 'Fandoms: $names.';
  }

  @override
  String get tagsLabel => 'Tags';

  @override
  String tagsMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString more on its site';
  }

  @override
  String get unhoard => 'Unhoard';

  @override
  String get confirmUnhoard =>
      'Unhoard this fic? It leaves your hoard, and its reading log goes with it.';

  @override
  String get unhoarded => 'Unhoarded.';

  @override
  String get addLink => 'Link to the fic';

  @override
  String get addLinkHint => 'https://archiveofourown.org/works/…';

  @override
  String get addLinkHelp =>
      'Any page of the fic on Archive of Our Own or FanFiction.Net.';

  @override
  String get addShelf => 'Put it on';

  @override
  String get addSubmit => 'Hoard it';

  @override
  String get addEmpty => 'Enter the link first.';

  @override
  String addHoarded(String shelf) {
    return 'Hoarded: $shelf.';
  }

  @override
  String addAlready(String shelf) {
    return 'Already in your hoard, on $shelf. Nothing was changed.';
  }

  @override
  String get hoardTitle => 'Your hoard';

  @override
  String get hoardShelves => 'Shelf';

  @override
  String shelfCount(int count, String shelf) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return '$shelf, $_temp0';
  }

  @override
  String get hoardSearch => 'Search your hoard';

  @override
  String get hoardSearchHint => 'Title, author, fandom, pairing or tag';

  @override
  String hoardFilter(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filter and sort ($countString on)',
      zero: 'Filter and sort',
    );
    return '$_temp0';
  }

  @override
  String get filterCompletion => 'Completion';

  @override
  String get completionAny => 'Complete or not';

  @override
  String get completionComplete => 'Complete only';

  @override
  String get completionWip => 'In progress only';

  @override
  String get filterFandom => 'Fandom';

  @override
  String get fandomAll => 'All fandoms';

  @override
  String get filterSite => 'Site';

  @override
  String get siteAll => 'All sites';

  @override
  String get filterSort => 'Sort by';

  @override
  String get sortRecent => 'Recently read';

  @override
  String get sortNewest => 'Newest update';

  @override
  String get sortOldest => 'Oldest update';

  @override
  String get sortUnread => 'Most unread';

  @override
  String get sortShortest => 'Shortest';

  @override
  String get sortLongest => 'Longest';

  @override
  String get sortTitle => 'Title';

  @override
  String hoardShowing(int shown, int count) {
    final intl.NumberFormat shownNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String shownString = shownNumberFormat.format(shown);
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return 'Showing $shownString of $_temp0';
  }

  @override
  String get hoardClear => 'Clear search and filters';

  @override
  String get hoardNoMatch => 'No fics match your search and filters.';

  @override
  String get hoardEmpty => 'Your hoard is empty. Every dragon starts with one.';

  @override
  String hoardShelfEmpty(String shelf) {
    return 'Nothing on the $shelf shelf.';
  }

  @override
  String get addNotAFic =>
      'That is not the link of a fic on Archive of Our Own or FanFiction.Net. Check it and try again.';

  @override
  String get signedOutElsewhere => 'You were signed out. Sign in again.';

  @override
  String get importTitle => 'Import fics';

  @override
  String get importBack => 'Go back to Account';

  @override
  String get importIntro =>
      'Bring the fics you keep track of somewhere else into your hoard. An import only adds: a fic already in your hoard is left exactly as it is.';

  @override
  String get importListTitle => 'From a list or a file';

  @override
  String get importListHelp =>
      'Paste anything with links to fics in it: a list, rows from a spreadsheet, a page of bookmarks. Or choose a file: bookmarks exported from a browser, a spreadsheet saved as CSV, another tracker\'s backup, or a Fic Hoard export. Fic Hoard picks the fic links out of it here, on this device. Only those links are sent to your server.';

  @override
  String get importLinks => 'Links to fics';

  @override
  String get importLinksHint => 'https://archiveofourown.org/works/…';

  @override
  String get importChooseFile => 'Choose a file';

  @override
  String get importFileTooLarge =>
      'That file is too large to look through here (over 30 MB).';

  @override
  String get importFileUnread => 'That file could not be opened.';

  @override
  String get importCheck => 'Check the list';

  @override
  String get importNothingTyped => 'Paste some links first, or choose a file.';

  @override
  String get importNoLinks => 'No links found in that.';

  @override
  String get importIsExport =>
      'This is a Fic Hoard export: each fic comes with its shelf, the chapter you reached, your rating and your note.';

  @override
  String get importPutOn => 'Put them on';

  @override
  String get importDoneHelp =>
      'Titles and details appear as each fic\'s page is opened with the Fic Hoard browser script, or when someone else on this server has it.';

  @override
  String get importGoToHoard => 'Go to your hoard';

  @override
  String get importAo3Title => 'From your Archive of Our Own account';

  @override
  String get importAo3Help =>
      'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script. On each page, press \"Hoard all\" and choose a shelf, then press \"Go to next page\". Fic Hoard never signs in for you and never sees your password.';

  @override
  String get importAo3Name => 'Your name on Archive of Our Own';

  @override
  String get importAo3NameHelp =>
      'Only used to make the links below. It is kept on this device, not on the server.';

  @override
  String get importAo3NoName =>
      'Type your name there to get the links to your lists.';

  @override
  String get importAo3Later => 'Open your Marked for Later';

  @override
  String get importAo3LaterHelp =>
      'Fics you set aside. \"To read\" is the shelf for these.';

  @override
  String get importAo3History => 'Open your History';

  @override
  String get importAo3HistoryHelp =>
      'Every fic you have opened there. Archive of Our Own does not record how far you read, so choose the shelf that fits most of a page.';

  @override
  String get importAo3Bookmarks => 'Open your Bookmarks';

  @override
  String get importAo3BookmarksHelp =>
      'Fics you bookmarked, private bookmarks included.';

  @override
  String get accountImport => 'Import fics';

  @override
  String get addImportHint => 'Many fics to bring from somewhere else?';

  @override
  String get importAList => 'Import a list';

  @override
  String importFromFile(String name) {
    return 'Looked through $name.';
  }

  @override
  String importNoFics(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'None of the $countString links in it is',
      one: 'The 1 link in it is not',
    );
    return 'No fics found. $_temp0 a fic on Archive of Our Own or FanFiction.Net.';
  }

  @override
  String importToImport(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return '$_temp0 to import.';
  }

  @override
  String importHave(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString more are',
      one: '1 more is',
    );
    return '$_temp0 already in your hoard and will not be touched.';
  }

  @override
  String importAllHave(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'all $countString fics in it are',
      one: 'the 1 fic in it is',
    );
    return 'Nothing to import: $_temp0 already in your hoard.';
  }

  @override
  String importOther(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString other links are',
      one: '1 other link is',
    );
    return '$_temp0 not a fic on Archive of Our Own or FanFiction.Net, and will be left out.';
  }

  @override
  String importOver(int most) {
    final intl.NumberFormat mostNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String mostString = mostNumberFormat.format(most);

    return 'Only the first $mostString links were looked at.';
  }

  @override
  String importBring(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return 'Import $_temp0';
  }

  @override
  String importDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return '$_temp0 imported.';
  }

  @override
  String importDoneOnto(int count, String shelf) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return '$_temp0 imported onto $shelf.';
  }

  @override
  String stateUpdatedBrief(String ago) {
    return 'updated $ago';
  }

  @override
  String get discoverForYou => 'For you';

  @override
  String get discoverBrowse => 'Browse';

  @override
  String get discoverViews => 'Discover\'s lists';

  @override
  String get steeringHelp =>
      'Your shelves and private ratings, plus anything you say here. It only affects what you are shown, never anyone else.';

  @override
  String get steeringNever => 'Never suggest fics with these tags';

  @override
  String get steeringNeverHelp => 'Separate tags with commas.';

  @override
  String get steeringNeverHint => 'Major Character Death, Unhappy Ending';

  @override
  String get steeringSave => 'Save tags';

  @override
  String get steeringSaved => 'Saved.';

  @override
  String get steeringNothing =>
      'You have not said anything yet. Use \"More like this\", \"Less like this\" and \"Not interested\" on suggestions, or under \"Manage\" on any fic in your hoard.';

  @override
  String get steeringNotInterested => 'Not interested';

  @override
  String get steeringClear => 'Clear choice';

  @override
  String get steeringCleared => 'Cleared.';

  @override
  String get discoverRefresh => 'Refresh suggestions';

  @override
  String get discoverLooking => 'Looking…';

  @override
  String get discoverLoadingMore => 'Loading more…';

  @override
  String get discoverAll => 'That is all of them.';

  @override
  String get discoverEmptyNoHoard =>
      'Hoard a few fics you like first: suggestions are built from your shelves.';

  @override
  String get browseNoMatch => 'Nothing unhoarded matches.';

  @override
  String get browseAllHoarded =>
      'Nothing left unhoarded: you have everything this server has seen.';

  @override
  String get browseNothingSeen => 'This server has not seen any fics yet.';

  @override
  String get browseSearch => 'Search the catalogue';

  @override
  String get browseSearchHint => 'Title, author, fandom, pairing or tag';

  @override
  String get browseTips => 'Search tips';

  @override
  String get browseTipsIntro =>
      'Words are looked for in titles, tags, authors and summaries, on every site at once. A fandom, character or pairing is found however its site writes it. To aim a word:';

  @override
  String get tipPairing => 'a pairing, in either order';

  @override
  String get tipCharacter => 'a character; quotes keep words together';

  @override
  String get tipFandom => 'a fandom';

  @override
  String get tipTag => 'with one tag and without another';

  @override
  String get tipAuthor => 'an author';

  @override
  String get tipWords => 'by length';

  @override
  String get tipComplete => 'finished fics, from one site';

  @override
  String get browseAnyFandom => 'Any fandom';

  @override
  String get browseLongest => 'Longest first';

  @override
  String get browseShortest => 'Shortest first';

  @override
  String get browseTitle => 'Title, A to Z';

  @override
  String get browseSeeHoard => 'See them in your hoard';

  @override
  String get browseElsewhere => 'Not here? Look for it where it is posted:';

  @override
  String get foundHoardIt => 'Hoard it';

  @override
  String get foundNotInterested => 'Not interested';

  @override
  String get foundHidden => 'You will not be shown this one again.';

  @override
  String get siteShortAo3 => 'AO3';

  @override
  String get foundShowDetails => 'Show details';

  @override
  String get foundHideDetails => 'Hide details';

  @override
  String get factFandom => 'Fandom';

  @override
  String get factFandomsLabel => 'Fandoms';

  @override
  String get factPairing => 'Pairing';

  @override
  String get factPairings => 'Pairings';

  @override
  String get factAuthor => 'Author';

  @override
  String get factAuthors => 'Authors';

  @override
  String get factCharacters => 'Characters';

  @override
  String get factRating => 'Rating';

  @override
  String get factWarnings => 'Warnings';

  @override
  String get factLanguage => 'Language';

  @override
  String get factChapters => 'Chapters';

  @override
  String get factFirstPosted => 'First posted';

  @override
  String get factLastUpdated => 'Last updated';

  @override
  String get foundAlsoBecause => 'Also suggested because';

  @override
  String get foundSummaryOwn => 'The summary is the author\'s own, as posted.';

  @override
  String get foundNoSummary => 'No summary seen yet.';

  @override
  String steeringTitle(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' ($countString choices)',
      one: ' (1 choice)',
      zero: '',
    );
    return 'What steers your suggestions$_temp0';
  }

  @override
  String steeringOnly(String signal, String aspects) {
    return '$signal (only its $aspects)';
  }

  @override
  String discoverSuggestions(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString suggestions',
      one: '1 suggestion',
    );
    return '$_temp0';
  }

  @override
  String discoverUnhoarded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString unhoarded fics',
      one: '1 unhoarded fic',
    );
    return '$_temp0';
  }

  @override
  String discoverFailed(String why) {
    return 'Could not load this list: $why';
  }

  @override
  String discoverFailedMore(String why) {
    return 'Could not load more: $why';
  }

  @override
  String discoverEmptyYou(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics',
      one: '1 fic',
    );
    return 'Nothing to suggest yet. Suggestions are chosen from fics this server has seen ($_temp0 so far) that share something with your shelves. It learns about more fics as you browse with the browser script.';
  }

  @override
  String browseFandomCount(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name ($countString)';
  }

  @override
  String browseHave(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString matches are',
      one: '1 match is',
    );
    return '$_temp0 already in your hoard.';
  }

  @override
  String browseSearchOn(String site) {
    return 'Search on $site';
  }

  @override
  String foundHoardItFor(String title) {
    return 'Hoard it: $title';
  }

  @override
  String foundHoarded(String shelf) {
    return 'Hoarded: $shelf';
  }

  @override
  String foundMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString more';
  }

  @override
  String foundWhy(String shared, String because) {
    return 'Shares $shared with $because.';
  }

  @override
  String foundWhyExplicit(String because, String shared) {
    return 'You chose \"more like this\" on $because: this shares $shared.';
  }

  @override
  String whyPairing(String tag) {
    return 'the pairing $tag';
  }

  @override
  String whyFandom(String tag) {
    return 'the fandom $tag';
  }

  @override
  String whyAuthor(String tag) {
    return 'the author $tag';
  }

  @override
  String whyTag(String tag) {
    return 'the tag $tag';
  }

  @override
  String whyCharacter(String tag) {
    return 'the character $tag';
  }

  @override
  String listAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String foundDetailsMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Show details, +$countString more';
  }

  @override
  String chaptersOf(int posted, int planned) {
    final intl.NumberFormat postedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String postedString = postedNumberFormat.format(posted);
    final intl.NumberFormat plannedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String plannedString = plannedNumberFormat.format(planned);

    return '$postedString of $plannedString';
  }

  @override
  String chaptersNotAnnounced(int posted) {
    final intl.NumberFormat postedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String postedString = postedNumberFormat.format(posted);

    return '$postedString so far, total not announced';
  }

  @override
  String foundOpenOn(String site) {
    return 'Open the fic on $site';
  }
}
