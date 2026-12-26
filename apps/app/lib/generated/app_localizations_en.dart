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
  String get authMissingUsername => 'Type your username.';

  @override
  String get authMissingPassword => 'Type your password.';

  @override
  String get authMissingNewPassword => 'Choose a password.';

  @override
  String get authMissingInvite => 'Type your invite code.';

  @override
  String get serverPage => 'Your server';

  @override
  String get unreachablePage => 'Server not answering';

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
  String get accountSignOut => 'Sign out';

  @override
  String readerUnreachable(String reason) {
    return 'Fic Hoard could not be reached: $reason';
  }

  @override
  String get readerNoAnswer => 'your server did not answer.';

  @override
  String readerAnswered(int status) {
    return 'The server answered $status.';
  }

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
  String homeArrived(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'News of $countString fics:',
      one: 'News of 1 fic:',
    );
    return '$_temp0';
  }

  @override
  String homeArrivedShowSaid(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show the news of $countString fics',
      one: 'Show the news of 1 fic',
    );
    return '$_temp0';
  }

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
  String get homeSeriesTitle => 'Next in the series';

  @override
  String homeSeriesAfter(String title) {
    return 'You finished $title. Next:';
  }

  @override
  String get homeSeriesLook =>
      'If it has been posted, it is on the series\' page.';

  @override
  String get homeSeriesOpen => 'Open the series';

  @override
  String homeSeriesStop(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Don\'t offer these',
      one: 'Don\'t offer this one',
    );
    return '$_temp0';
  }

  @override
  String seriesPart(int position, String name) {
    final intl.NumberFormat positionNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String positionString = positionNumberFormat.format(position);

    return 'Part $positionString of $name';
  }

  @override
  String seriesIn(String name) {
    return 'Part of $name';
  }

  @override
  String get seriesOpenOnSite => 'Open the series on its site';

  @override
  String get factSeries => 'Series';

  @override
  String get homeFinishedTitle => 'Just finished: want more like it?';

  @override
  String get homeFinishedText =>
      'More or less like this shapes what Discover suggests, and only you can see it.';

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
  String get siteSb => 'SpaceBattles';

  @override
  String get siteSv => 'Sufficient Velocity';

  @override
  String sitesOr(String most, String last) {
    return '$most or $last';
  }

  @override
  String sitesAnd(String most, String last) {
    return '$most and $last';
  }

  @override
  String actionFor(String action, String title) {
    return '$action: $title';
  }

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
  String get leaveKudos => 'Leave kudos on its site';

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
  String get manage =>
      'mark read, summary, shelf, chapter, rating, note, tags, unhoard';

  @override
  String get manageOnPhone =>
      'mark read, summary, shelf, chapter, download, rating, note, tags, unhoard';

  @override
  String get cardMore => 'More';

  @override
  String get cardLess => 'Less';

  @override
  String cardMoreSaid(String shown, String what) {
    return '$shown: $what';
  }

  @override
  String cardMoreSaidFor(String shown, String title, String what) {
    return '$shown for $title: $what';
  }

  @override
  String cardOnShelf(String shelf) {
    return 'Shelf: $shelf';
  }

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
  String get chapterBack => '− 1: back one chapter';

  @override
  String get chapterForward => '+ 1: forward one chapter';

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
  String get tagsShown => 'Tags:';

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
  String addLinkHelp(String sites) {
    return 'Any page of the fic on $sites.';
  }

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
  String hoardArrived(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString new fics:',
      one: '1 new fic:',
    );
    return '$_temp0';
  }

  @override
  String get hoardArrivedShow => 'Show';

  @override
  String hoardArrivedShowSaid(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show the $countString new fics',
      one: 'Show the new fic',
    );
    return '$_temp0';
  }

  @override
  String get hoardNoMatch => 'No fics match your search and filters.';

  @override
  String get hoardEmpty => 'Your hoard is empty. Every dragon starts with one.';

  @override
  String hoardShelfEmpty(String shelf) {
    return 'Nothing on the $shelf shelf.';
  }

  @override
  String addNotAFic(String sites) {
    return 'That is not the link of a fic on $sites. Check it and try again.';
  }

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
  String importLinksFrom(String name) {
    return 'Links to fics (from $name)';
  }

  @override
  String get importLinksHint => 'https://archiveofourown.org/works/…';

  @override
  String get importChooseFile => 'Choose a file';

  @override
  String get importFileNoPick =>
      'To import from a file, open your server in a browser: this app cannot open files.';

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
      'Titles and details appear as each fic\'s page is opened with the browser script or in the app, or when someone else on this server has it.';

  @override
  String get importGoToHoard => 'Go to your hoard';

  @override
  String get importAo3Title => 'From your Archive of Our Own account';

  @override
  String get importAo3Help =>
      'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script or in the Fic Hoard app. On a page, press \"Hoard all\" and choose a shelf. For the whole list, tick \"Every page after this one too\" there: the pages after it are then gone through by themselves, one every few seconds, until the list ends or you press \"Stop\". Without it, \"Go to next page\" takes you on. Fic Hoard never signs in for you and never sees your password.';

  @override
  String get importAo3HelpHere =>
      'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script or here in the app. On a page, press \"Hoard all\" and choose a shelf. For the whole list, tick \"Every page after this one too\" there: the pages after it are then gone through by themselves, one every few seconds, until the list ends or you press \"Stop\". Without it, \"Go to next page\" takes you on. Fic Hoard never signs in for you and never sees your password.';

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
  String importNoFics(int count, String sites) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'None of the $countString links in it is',
      one: 'The 1 link in it is not',
    );
    return 'No fics found. $_temp0 a fic on $sites.';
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
  String importOther(int count, String sites) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString other links are',
      one: '1 other link is',
    );
    return '$_temp0 not a fic on $sites, and will be left out.';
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
  String stateLastUpdated(String date) {
    return 'Last updated $date';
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
      'You have not said anything yet. Use \"More like this\", \"Less like this\" and \"Not interested\" on suggestions, or under \"More\" on any fic in your hoard.';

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
  String discoverMoreArrived(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString more fics.',
      one: '1 more fic.',
    );
    return '$_temp0';
  }

  @override
  String get discoverAll => 'That is all of them.';

  @override
  String get discoverEmptyNoHoard =>
      'Hoard a few fics you like first: suggestions are built from your shelves.';

  @override
  String get browseNoMatch => 'Nothing unhoarded matches.';

  @override
  String get browseClear => 'Clear search and filters';

  @override
  String get discoverGoBrowse => 'Go to Browse';

  @override
  String get browseAllHoarded =>
      'Nothing left unhoarded: you have everything this server has seen.';

  @override
  String get browseNothingSeen => 'This server has not seen any fics yet.';

  @override
  String get browseSearch => 'Search the catalogue';

  @override
  String get browseSearchEverywhere => 'Search your server and the sites';

  @override
  String get browseSearchSites => 'Search the sites';

  @override
  String get browseSearchHint => 'Title, author, fandom, pairing or tag';

  @override
  String get hideMessage => 'Hide this message';

  @override
  String get navMain => 'Main';

  @override
  String get browseTips => 'Show search tips';

  @override
  String get browseTipsHide => 'Hide search tips';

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
  String get browsePublished => 'Newest posted';

  @override
  String get browseLiked => 'Most liked (kudos, favs)';

  @override
  String get browseFollowed => 'Most followed (bookmarks, follows)';

  @override
  String get browseCommented => 'Most commented (comments, reviews)';

  @override
  String get browseRead => 'Most read (hits, views)';

  @override
  String placeDatesOnly(String place) {
    return '$place sorts a search by date only. To sort it this way, clear the search box and choose a fandom under Filters.';
  }

  @override
  String placeFandomFirst(String place) {
    return '$place sorts this way only within a fandom: choose one under Filters.';
  }

  @override
  String placeNoSuchFandom(String place) {
    return '$place has no list of its own for this fandom.';
  }

  @override
  String placeNever(String place) {
    return '$place cannot sort its fics this way.';
  }

  @override
  String get countKudos => 'Kudos';

  @override
  String get countBookmarks => 'Bookmarks';

  @override
  String get countComments => 'Comments';

  @override
  String get countHits => 'Hits';

  @override
  String get countFavs => 'Favs';

  @override
  String get countFollows => 'Follows';

  @override
  String get countReviews => 'Reviews';

  @override
  String get countLikes => 'Likes';

  @override
  String get countWatchers => 'Watchers';

  @override
  String get countReplies => 'Replies';

  @override
  String get countViews => 'Views';

  @override
  String statsCount(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name: $countString';
  }

  @override
  String get browseSeeHoard => 'See them in your hoard';

  @override
  String get browseSavedTitle => 'Saved searches';

  @override
  String get browseSaveSearch => 'Save this search';

  @override
  String get browseForgetSearch => 'Forget this saved search';

  @override
  String get browseSaveTitle => 'Save this search';

  @override
  String get browseSaveName => 'Name';

  @override
  String get browseSaveKept =>
      'Kept with your account, on every device you sign in on.';

  @override
  String get browseSaveReplaces =>
      'Takes the place of the saved search of that name.';

  @override
  String get browseSave => 'Save';

  @override
  String browseSavedAs(String name) {
    return 'Saved as “$name”.';
  }

  @override
  String browseForgetAsk(String name) {
    return 'Forget the saved search “$name”? What it searches for stays as it is.';
  }

  @override
  String get browseForget => 'Forget';

  @override
  String browseForgotten(String name) {
    return '“$name” is forgotten.';
  }

  @override
  String get browseYourFandoms => 'Your fandoms:';

  @override
  String browseFandom(String fandom) {
    return 'Browse $fandom';
  }

  @override
  String get browseSeenTitle => 'Already seen by your server';

  @override
  String get foundHoardIt => 'Hoard it';

  @override
  String get foundNotInterested => 'Not interested';

  @override
  String get foundHidden => 'You will not be shown this one again.';

  @override
  String get siteShortAo3 => 'AO3';

  @override
  String get siteShortFfn => 'FFN';

  @override
  String get siteShortSb => 'SB';

  @override
  String get siteShortSv => 'SV';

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
  String get squareComplete => 'Complete work';

  @override
  String get squareInProgress => 'Work in progress';

  @override
  String get squareInProgressSign => 'WIP';

  @override
  String squareRating(String name) {
    return 'Rating: $name';
  }

  @override
  String squareRated(String letter) {
    return 'Rated: $letter';
  }

  @override
  String squareCategory(String names) {
    return 'Category: $names';
  }

  @override
  String squareWarnings(String names) {
    return 'Archive Warnings: $names';
  }

  @override
  String get factRated => 'Rated';

  @override
  String get factArchiveWarnings => 'Archive Warnings';

  @override
  String get factCategory => 'Category';

  @override
  String get factCategories => 'Categories';

  @override
  String get factRelationship => 'Relationship';

  @override
  String get factRelationships => 'Relationships';

  @override
  String get factAdditionalTags => 'Additional Tags';

  @override
  String get factGenres => 'Genres';

  @override
  String get factForumTags => 'Tags';

  @override
  String get factWords => 'Words';

  @override
  String wordsNumber(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString';
  }

  @override
  String statsWords(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Words: $countString';
  }

  @override
  String statsChapters(String mark) {
    return 'Chapters: $mark';
  }

  @override
  String cardBy(String names) {
    return 'by $names';
  }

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
  String get browseSearchIn => 'Search in';

  @override
  String get placeServer => 'Your server';

  @override
  String get browseFoundTitle => 'Found';

  @override
  String get browseNewestTitle => 'Newest updates';

  @override
  String browseTrouble(int sites, String server) {
    String _temp0 = intl.Intl.pluralLogic(
      sites,
      locale: localeName,
      other: 'your server and $sites sites had trouble',
      one: 'your server and 1 site had trouble',
      zero: 'your server had trouble',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sites,
      locale: localeName,
      other: '$sites sites had trouble',
      one: '1 site had trouble',
    );
    String _temp2 = intl.Intl.selectLogic(server, {
      'yes': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String browseNotAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sites not asked',
      one: '1 site not asked',
    );
    return '$_temp0';
  }

  @override
  String browseFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fics',
      one: '1 fic',
      zero: 'Nothing shown yet',
    );
    return '$_temp0';
  }

  @override
  String placeLooking(String place) {
    return '$place: looking…';
  }

  @override
  String placeSoFar(String place, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fics so far',
      one: '1 fic so far',
    );
    return '$place: $_temp0';
  }

  @override
  String placeAll(String place, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fics, all it has',
      one: '1 fic, all it has',
      zero: 'nothing',
    );
    return '$place: $_temp0';
  }

  @override
  String placeListedNothing(String place) {
    return '$place listed nothing for this, or wants something first.';
  }

  @override
  String placeTooOften(String place) {
    return '$place says it is being asked too often. Try again in a few minutes.';
  }

  @override
  String placeNoAnswer(String place) {
    return '$place did not answer.';
  }

  @override
  String placeFailed(String place, String why) {
    return '$place could not be asked: $why';
  }

  @override
  String placeOpen(String place) {
    return 'Open $place’s search';
  }

  @override
  String placeRetry(String place) {
    return 'Ask $place again';
  }

  @override
  String get browseShowMore => 'Show more';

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

  @override
  String get looking => 'Looking…';

  @override
  String get accountHereOnly => 'Signed in here only.';

  @override
  String get accountSignOutElsewhere => 'Sign out everywhere else';

  @override
  String get readingTitle => 'Your reading';

  @override
  String get readingHelp =>
      'Fics finished, chapters and words: by month, fandom, pairing and tag.';

  @override
  String get readingOpen => 'See your reading in numbers';

  @override
  String readingSince(String date) {
    return 'Counted from what this server has written down since $date, when your account was made. Only you can see it.';
  }

  @override
  String readingNotLoaded(String why) {
    return 'Could not count your reading: $why';
  }

  @override
  String get readingServerTooOld =>
      'Your server cannot do this yet: it needs a newer version of Fic Hoard.';

  @override
  String get readingNothingTitle => 'Nothing read yet';

  @override
  String get readingNothing =>
      'Mark a chapter read, here, in your browser or on your e-reader, and it is counted from then on.';

  @override
  String get readingGoToHoard => 'Go to your hoard';

  @override
  String get readingInAll => 'In all';

  @override
  String readingFinished(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics finished',
      one: '1 fic finished',
      zero: 'No fic finished yet',
    );
    return '$_temp0';
  }

  @override
  String readingFinishedWords(int count, int words) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat wordsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String wordsString = wordsNumberFormat.format(words);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fics finished ($wordsString words)',
      one: '1 fic finished ($wordsString words)',
    );
    return '$_temp0';
  }

  @override
  String readingChapters(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString chapters read',
      one: '1 chapter read',
      zero: 'No chapter marked read',
    );
    return '$_temp0';
  }

  @override
  String readingWords(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString words in the fics finished';
  }

  @override
  String readingLongest(String title, int words) {
    final intl.NumberFormat wordsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String wordsString = wordsNumberFormat.format(words);

    return 'The longest: $title, $wordsString words';
  }

  @override
  String get readingByMonth => 'By month';

  @override
  String readingMonths(String first, String last) {
    return '$first to $last';
  }

  @override
  String get readingNoMonth => 'Month not known';

  @override
  String get readingNone => 'Nothing marked read';

  @override
  String get readingByFandom => 'By fandom';

  @override
  String get readingByFandomHelp =>
      'A fic with more than one is counted under each. So with pairings and tags.';

  @override
  String get readingByPairing => 'By pairing';

  @override
  String get readingByTag => 'By tag';

  @override
  String readingShowAll(String kind, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.selectLogic(kind, {
      'month': 'Show every month',
      'fandom': 'Show all $countString fandoms',
      'pairing': 'Show all $countString pairings',
      'other': 'Show all $countString tags',
    });
    return '$_temp0';
  }

  @override
  String readingShowFewer(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'month': 'months',
      'fandom': 'fandoms',
      'pairing': 'pairings',
      'other': 'tags',
    });
    return 'Show fewer $_temp0';
  }

  @override
  String get readingLeftOut => 'How it is counted';

  @override
  String get readingWhen =>
      'A chapter counts in the month it was marked read. A chapter read again counts again.';

  @override
  String get readingWordsHow =>
      'Words are those of finished fics only. While you read, chapters are written down, not words.';

  @override
  String get readingByHand =>
      'A fic you move to Finished yourself counts as finished. Chapters of it that were never marked read are not counted.';

  @override
  String get readingUnhoarded =>
      'A fic you unhoard is no longer counted. One you go back to is not counted as finished until you finish it again.';

  @override
  String readingUndated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString fics were already finished when you hoarded them. When you read them is not known, so they stand under \"Month not known\".',
      one: '1 fic was already finished when you hoarded it. When you read it is not known, so it stands under \"Month not known\".',
    );
    return '$_temp0';
  }

  @override
  String readingImported(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString chapters you had read before an import are not counted.',
      one: '1 chapter you had read before an import is not counted.',
    );
    return '$_temp0';
  }

  @override
  String readingUnmeasured(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The length of $countString finished fics is not known, so their words are missing.',
      one: 'The length of 1 finished fic is not known, so its words are missing.',
    );
    return '$_temp0';
  }

  @override
  String get runningTitle => 'Running this server';

  @override
  String get runningHelp =>
      'See who has an account, suspend or delete accounts, and withdraw access someone has given.';

  @override
  String get runningManage => 'Manage people';

  @override
  String get scriptTitle => 'Track reading in your browser';

  @override
  String scriptHelp(String sites) {
    return 'The Fic Hoard browser script marks chapters read as you finish them, and shows your shelves in the lists of fics on $sites, with a button to add any fic.';
  }

  @override
  String get scriptStep1 =>
      '1. Install a userscript manager in your browser, such as Violentmonkey or Tampermonkey. In Chrome it also needs your permission to run scripts: on Chrome\'s Extensions page, open the manager\'s Details and turn on \"Allow User Scripts\".';

  @override
  String get scriptStep2 => '2. Install the Fic Hoard script in that browser.';

  @override
  String get scriptInstall => 'Install the Fic Hoard script';

  @override
  String get scriptStep3 =>
      '3. Create a connection code here, open any fic page, choose Connect in the Fic Hoard panel, and paste it.';

  @override
  String get codeShown => 'Your connection code. It is not shown again.';

  @override
  String get codeBox => 'Connection code';

  @override
  String get codeCopy => 'Copy code';

  @override
  String get codeCopied => 'Code copied.';

  @override
  String get codeCreate => 'Create connection code';

  @override
  String get codeCreateAnother => 'Create another code';

  @override
  String get copyFailed => 'Could not copy. Select it and copy it by hand.';

  @override
  String get tokensTitle => 'Devices and bridges';

  @override
  String get tokensHelp =>
      'A device token is a long password made for one device or program, such as an e-reader bridge, so that it can report your reading. It works in your hoard only: it cannot change your account. Each can be removed without affecting the others.';

  @override
  String get tokenCopy => 'Copy token';

  @override
  String get tokenCopied => 'Token copied.';

  @override
  String get tokenName => 'Name for a new token';

  @override
  String get tokenNameHint => 'Kobo bridge';

  @override
  String get tokenNameEmpty => 'Give the token a name first.';

  @override
  String get tokenCreate => 'Create token';

  @override
  String get tokenNeverUsed => 'Never used';

  @override
  String get tokenRemove => 'Remove token';

  @override
  String get tokenRemoved => 'Token removed.';

  @override
  String get invitesTitle => 'Invite people';

  @override
  String get invitesByInvite =>
      'This server takes new accounts by invite only. Each invite works once.';

  @override
  String get invitesOpen =>
      'Invites are only needed while sign-up is by invite. Right now anyone can make an account here.';

  @override
  String get invitesClosed =>
      'Invites are only needed while sign-up is by invite. Right now this server takes no new accounts.';

  @override
  String get invitesAnswer =>
      'You answer for the people you invite: if you are removed for misuse, they can be too.';

  @override
  String get inviteShown => 'Send this link. It is not shown again.';

  @override
  String get inviteBox => 'Invite link';

  @override
  String get inviteCopy => 'Copy link';

  @override
  String get inviteCopied => 'Link copied.';

  @override
  String get inviteNote => 'Who is it for? (optional)';

  @override
  String get inviteNoteHint => 'A friend';

  @override
  String get inviteNoteHelp =>
      'A reminder for you. The people who run this server can see it too.';

  @override
  String get inviteCreate => 'Create invite';

  @override
  String get inviteNoNote => 'No note';

  @override
  String get inviteUsed => 'Used';

  @override
  String get inviteUnused => 'Not used yet';

  @override
  String get inviteWithdraw => 'Withdraw invite';

  @override
  String get inviteWithdrawAsk =>
      'Withdraw this invite? A link already sent stops working.';

  @override
  String get inviteWithdrawn => 'Invite withdrawn.';

  @override
  String get passwordTitle => 'Change password';

  @override
  String get passwordCurrent => 'Current password';

  @override
  String get passwordNew => 'New password';

  @override
  String get passwordNewHelp => '10 or more characters.';

  @override
  String get passwordNote =>
      'Every other browser or app signed in to your account is signed out.';

  @override
  String get passwordWithdrawTokens => 'Also withdraw device tokens';

  @override
  String get passwordWithdrawTokensHelp =>
      'Anything using one, such as a bridge for an e-reader, stops until you make it a new token. Untick to keep them working.';

  @override
  String passwordTokensWithdrawn(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString device tokens withdrawn: make new ones for anything that should keep reporting.',
      one: '1 device token withdrawn: make a new one for anything that should keep reporting.',
    );
    return '$_temp0';
  }

  @override
  String get passwordChange => 'Change password';

  @override
  String get passwordBothNeeded => 'Enter your current password and a new one.';

  @override
  String get passwordTooShort => 'A password needs 10 or more characters.';

  @override
  String get dataTitle => 'Your data';

  @override
  String get dataHelp => 'Everything this server holds about you, as one file.';

  @override
  String get dataHelpNoSave =>
      'Everything this server holds about you, as one file. To download it, open your server in a browser: this app cannot save files.';

  @override
  String get dataDownload => 'Download my data';

  @override
  String get dataSaved => 'Saved.';

  @override
  String get dataNotSaved =>
      'The file could not be saved there. Choose another place.';

  @override
  String get privacyRead => 'Read the privacy page';

  @override
  String get thisAppTitle => 'This app';

  @override
  String get thisAppChange => 'Use another server';

  @override
  String get thisAppChangeAsk =>
      'Disconnect this app from this server and choose another? Your account here is not affected.';

  @override
  String get thisAppChangeYes => 'Disconnect';

  @override
  String get deleteTitle => 'Delete account';

  @override
  String get deleteHelp =>
      'Removes your account, hoard and reading log from this server. This cannot be undone.';

  @override
  String get deleteAdmin =>
      'Your account helps run this server, so it cannot be deleted here: take it off the server\'s admin list first.';

  @override
  String get deleteMine => 'Delete my account';

  @override
  String get deleteAsk => 'Delete your account?';

  @override
  String get deleteAskHelp =>
      'Your account, hoard and reading log are removed from this server. This cannot be undone.';

  @override
  String get deletePassword => 'Your password';

  @override
  String get deletePasswordEmpty => 'Enter your password first.';

  @override
  String get deleted => 'Your account has been deleted.';

  @override
  String get peopleTitle => 'People on this server';

  @override
  String get personYou => 'You';

  @override
  String get personRuns => 'Runs this server';

  @override
  String get personSuspended => 'Suspended';

  @override
  String get personNotActive => 'not active yet';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privacyIntro =>
      'This page describes what this Fic Hoard server keeps about you. It keeps as little as the features need.';

  @override
  String get privacyKept => 'What is kept';

  @override
  String get privacyKeptAccount => 'Your account';

  @override
  String get privacyKeptAccountText =>
      'A username and a scrambled form of your password that cannot be turned back into the password. An email address only if you choose to give one. Who invited you, if you joined by invite.';

  @override
  String get privacyKeptInvites => 'Invites you make';

  @override
  String get privacyKeptInvitesText =>
      'When you made each one, the reminder you wrote on it if any, and who used it.';

  @override
  String get privacyKeptHoard => 'Your hoard';

  @override
  String get privacyKeptHoardText =>
      'For each fic on your shelves: its shelf, the chapter you have reached and, when an app has said, how far you are into the next one, the dates you added, started and finished it, and your own rating and note.';

  @override
  String get privacyKeptLog => 'Your reading log';

  @override
  String get privacyKeptLogText =>
      'When your position in a fic moved, and which app or device reported it.';

  @override
  String get privacyKeptSteering => 'What steers your suggestions';

  @override
  String get privacyKeptSteeringText =>
      'Each \"more like this\", \"less like this\" and \"not interested\" you have chosen, and your list of tags never to suggest.';

  @override
  String get privacyKeptSearches => 'Searches you save';

  @override
  String get privacyKeptSearchesText =>
      'Each search you save in Browse: the name you gave it, its words, filters and order, and which sites it searched.';

  @override
  String get privacyKeptTokens => 'Sign-ins and device tokens';

  @override
  String get privacyKeptTokensText =>
      'Each place you are signed in, and each device token: its name, when it was made and when it was last used. A sign-in unused for 90 days is removed. For 30 days after you sign in, a scrambled note of the network address you signed in from.';

  @override
  String get privacyNever => 'What is never kept';

  @override
  String get privacyNeverText => 'Fic text';

  @override
  String get privacyNeverTextText =>
      'No chapters and no author notes. Only what describes a fic: its title, authors, tags, counts and dates, and the author\'s own summary, with a link back to the site. A fic you download to read offline is kept on your phone alone, never sent here.';

  @override
  String get privacyNeverPasswords => 'Passwords for other sites';

  @override
  String get privacyNeverPasswordsText =>
      'This server never asks for or sees your sign-in for any fic site.';

  @override
  String get privacyNeverTracking => 'Tracking';

  @override
  String get privacyNeverTrackingText =>
      'No adverts, no analytics, no third-party scripts. Fic Hoard uses your network address to limit sign-in attempts. After you sign in, it keeps a scrambled note of that address for 30 days, so someone guessing your password cannot lock you out. The web server it runs behind may keep its own logs: that is up to whoever runs this server.';

  @override
  String get privacyWho => 'Who can see it';

  @override
  String get privacyWhoText =>
      'Only you. Your hoard, ratings and notes are private. Nothing is sold or shared. Details about fics themselves (title, tags, chapter counts) go into a catalogue shared by everyone on this server, without any link to who reads them.';

  @override
  String get privacySmallServer =>
      'On a server with only a few readers, the catalogue can give you away. The fics you open with the app or the browser script, and those you add by link, go into it whether you hoard them or not, and Discover can show them to the others. With few readers, they may guess which were yours. Those fics stay in the catalogue after you delete your account. Browse also tells this server which characters and languages a FanFiction.Net fandom\'s page offers when it reads that page, so the others may guess which fandoms you browsed there.';

  @override
  String get privacyChecks => 'When your phone checks for new chapters';

  @override
  String get privacyChecksAsks =>
      'In the Android app you can have your phone check your fics. It is off until you turn it on, on each phone. The phone then asks each fic\'s own site for its page: the unfinished fics on Reading and To read, each about once a day, or once a week after six months with nothing new. The site sees what it sees when you open the fic in the app: your phone\'s network address and, if you signed in there in the app, that it is you.';

  @override
  String get privacyChecksServer =>
      'At each check your phone asks this server for your hoard and tells it what each page says: title, tags, counts and dates, as when you open a fic. It counts as using your sign-in, so you show as active on that day.';

  @override
  String get privacyChecksPhone =>
      'What you have been told of, and when each page was asked for, is kept on your phone alone and goes when you sign out. The notification is made on your phone, passes through nobody else\'s service, and is not shown while the phone is locked.';

  @override
  String get privacyRunners =>
      'What the people running this server can see and do';

  @override
  String get privacyRunnersText =>
      'Their screen shows your username, when you joined and were last active, who invited you, and the invites you have made with the reminders you wrote on them. It does not show your hoard, ratings or notes. They can sign you out, suspend your account, or delete it with everything in it.';

  @override
  String get privacyRunnersTrust =>
      'Whoever runs a server also controls the computer it is on. Use a server run by someone you trust, or run your own.';

  @override
  String get privacyControls => 'Your controls';

  @override
  String get privacyControlsText =>
      'On the Account screen you can change your password, sign out everywhere else, download everything held about you, and delete your account, which removes your hoard and reading log from this server.';

  @override
  String get privacyContact => 'Contact';

  @override
  String get privacyContactOpen => 'Open the contact address';

  @override
  String get privacyFoot =>
      'Fic Hoard is free, open-source software. Each server is run independently.';

  @override
  String accountSignedIn(String username) {
    return 'Signed in as $username';
  }

  @override
  String accountElsewhere(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Also signed in on $countString other browsers or apps',
      one: 'Also signed in on 1 other browser or app',
    );
    return '$_temp0. A sign-in nobody uses for 90 days ends by itself.';
  }

  @override
  String accountSignedOutElsewhere(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Signed out of $countString other browsers or apps.',
      one: 'Signed out of 1 other browser or app.',
      zero: 'You are not signed in anywhere else.',
    );
    return '$_temp0';
  }

  @override
  String accountNotLoaded(String why) {
    return 'Could not load your account: $why';
  }

  @override
  String tokenShown(String name) {
    return 'Copy the token for \"$name\" now. It is not shown again.';
  }

  @override
  String tokenBox(String name) {
    return 'Token for \"$name\"';
  }

  @override
  String tokenLastUsed(String day) {
    return 'Last used $day';
  }

  @override
  String tokenRemoveFor(String name) {
    return 'Remove token: $name';
  }

  @override
  String tokenRemoveAsk(String name) {
    return 'Remove the token \"$name\"? The device using it will stop syncing.';
  }

  @override
  String invitesLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can make $countString more invites.',
      one: 'You can make 1 more invite.',
      zero: 'You have used all your invites. Withdrawing one nobody has used gives it back.',
    );
    return '$_temp0';
  }

  @override
  String inviteCodeAlone(String code) {
    return 'Or the code by itself: $code';
  }

  @override
  String inviteUsedBy(String name) {
    return 'Used by $name';
  }

  @override
  String inviteMade(String day) {
    return 'made $day';
  }

  @override
  String inviteBy(String name) {
    return 'by $name';
  }

  @override
  String inviteWithdrawFor(String note) {
    return 'Withdraw invite: $note';
  }

  @override
  String passwordChanged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Password changed. Signed out of $countString other browsers or apps.',
      one: 'Password changed. Signed out of 1 other browser or app.',
      zero: 'Password changed.',
    );
    return '$_temp0';
  }

  @override
  String thisAppVersionAndroid(String version, String server) {
    return 'Fic Hoard for Android $version, connected to $server.';
  }

  @override
  String thisAppVersion(String version, String server) {
    return 'Fic Hoard $version, connected to $server.';
  }

  @override
  String get thisAppReader =>
      'Fics open inside the app as their text alone, in colours and type you choose, and your place is kept as you read. The text goes from its site to your screen and nowhere else; a fic you download to read offline is kept on this phone alone. Your sign-in for a fic site stays between you and that site: Fic Hoard never sees it. Fic Hoard is unofficial: it is not connected to Archive of Our Own, FanFiction.Net, SpaceBattles or Sufficient Velocity.';

  @override
  String get homeEmptyShare =>
      'From a browser or another app: use Share on any fic page, and choose \"Add to Fic Hoard\".';

  @override
  String thisAppConnected(String server) {
    return 'Connected to $server.';
  }

  @override
  String peopleCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString accounts',
      one: '1 account',
    );
    return '$_temp0. You see account facts only: never anyone\'s hoard, ratings or notes.';
  }

  @override
  String peopleNotLoaded(String why) {
    return 'Could not load the list: $why';
  }

  @override
  String personJoined(String day) {
    return 'Joined $day';
  }

  @override
  String personLastActive(String day) {
    return 'last active $day';
  }

  @override
  String personInvitedBy(String name) {
    return 'invited by $name';
  }

  @override
  String personInvited(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'has invited $countString people',
      one: 'has invited 1 person',
    );
    return '$_temp0, directly or through them';
  }

  @override
  String personManage(String name) {
    return 'Manage $name';
  }

  @override
  String personSignOut(String name) {
    return 'Sign $name out everywhere';
  }

  @override
  String personSignOutAsk(String name) {
    return 'Sign $name out of every browser and device? They can sign in again with their password.';
  }

  @override
  String personSignOutYes(String name) {
    return 'Sign $name out';
  }

  @override
  String personSignedOut(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Signed $name out of $countString places.',
      one: 'Signed $name out of 1 place.',
    );
    return '$_temp0';
  }

  @override
  String personSuspend(String name) {
    return 'Suspend $name';
  }

  @override
  String personSuspendAsk(String name) {
    return 'Suspend $name? They are signed out everywhere and cannot sign in until you lift it. Invites they have not handed out are withdrawn. Nothing else of theirs is deleted.';
  }

  @override
  String personSuspendedSaid(String name) {
    return '$name is suspended.';
  }

  @override
  String personLift(String name) {
    return 'Lift $name\'s suspension';
  }

  @override
  String personLifted(String name) {
    return '$name can sign in again.';
  }

  @override
  String personDelete(String name) {
    return 'Delete $name\'s account';
  }

  @override
  String personDeleteAsk(String name) {
    return 'Delete $name\'s account? Their hoard, reading log and unused invites are erased. This cannot be undone.';
  }

  @override
  String personDeleted(String name) {
    return '$name has been deleted.';
  }

  @override
  String personDeleteAll(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString people',
      one: '1 person',
    );
    return 'Delete $name and the $_temp0 they invited';
  }

  @override
  String personDeleteAllAsk(String name, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString people',
      one: '1 person',
    );
    return 'Delete $name AND the $_temp0 they invited (directly or through others)? All of their data is erased. This cannot be undone.';
  }

  @override
  String privacyContactText(String contact) {
    return 'The person running this server can be reached at: $contact';
  }

  @override
  String get privacyBackToSignIn => 'Go back to sign in';

  @override
  String get shareNothing => 'There was no fic link in what was shared.';

  @override
  String get noticeSignedOut => 'Signed out.';

  @override
  String get noticeSignedOutUntoldBrowser =>
      'Signed out of this browser. The server could not be told: use \"Sign out everywhere else\" from another sign-in to be sure.';

  @override
  String get noticeSignedOutUntoldApp =>
      'Signed out of this app. The server could not be told: use \"Sign out everywhere else\" from another sign-in to be sure.';

  @override
  String get unreachableSignOutBrowser => 'Sign out of this browser instead';

  @override
  String get unreachableSignOutApp => 'Sign out of this app instead';

  @override
  String get unreachableSignOutAsk => 'Sign out without the server?';

  @override
  String unreachableSignOutDownloads(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count fics downloaded to this phone are deleted.',
      one: 'The fic downloaded to this phone is deleted.',
    );
    return '$_temp0';
  }

  @override
  String get unreachableSignOutUntold =>
      'Reading done here that the server has not heard of yet is lost.';

  @override
  String get unreachableSignOutYes => 'Sign out anyway';

  @override
  String get accountSignOutAsk => 'Sign out?';

  @override
  String get noticeUntoldKept =>
      'What you read on this phone without the server is still here. It is told to the server when you sign in again.';

  @override
  String pageTitle(String page) {
    return '$page · Fic Hoard';
  }

  @override
  String get titleBrowse => 'Browse · Discover';

  @override
  String get titlePeople => 'People';

  @override
  String get homeEmptyInstall =>
      'On a phone: install this app from your browser menu, then use Share on any fic page.';

  @override
  String get goHome => 'Go to Home';

  @override
  String get problemServer =>
      'The server had a problem. Try again in a moment.';

  @override
  String problemRequest(int status) {
    return 'Request failed ($status).';
  }

  @override
  String get serverChecking => 'Checking…';

  @override
  String unreachableAnswered(String server) {
    return '$server answered, but not with what Fic Hoard asked for. Nothing is lost: try again in a moment.';
  }

  @override
  String personDeletedNames(String names) {
    return 'Deleted $names.';
  }

  @override
  String get downloadTitle => 'On this phone';

  @override
  String get downloadNone =>
      'Not downloaded. Download it to read it where there is no connection.';

  @override
  String get downloadStart => 'Download for offline reading';

  @override
  String get downloadAgain => 'Try the download again';

  @override
  String downloadRunning(int got, int of) {
    return 'Downloading: $got of $of chapters';
  }

  @override
  String get downloadWaiting => 'Waiting to download, after the fics before it';

  @override
  String get downloadLeftAlone =>
      'The site says it is being asked too often. The download goes on by itself in a few minutes.';

  @override
  String downloadKept(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Downloaded: $count chapters, $day',
      one: 'Downloaded: 1 chapter, $day',
    );
    return '$_temp0';
  }

  @override
  String get downloadSiteAsks =>
      'The site asked something first (to sign in, or to say you are old enough). Open the fic once in the reader and answer it, then try again.';

  @override
  String get downloadNoAnswer =>
      'The site did not answer. Try again when you have a connection.';

  @override
  String get downloadNotTheChapter =>
      'The site showed something other than the next chapter, so the download stopped.';

  @override
  String get downloadNotKept => 'Your phone had no room to keep it.';

  @override
  String get downloadStop => 'Stop the download';

  @override
  String get downloadRead => 'Read the downloaded copy';

  @override
  String get downloadUpdate => 'Check for new chapters';

  @override
  String downloadNothingNew(String time) {
    return 'Checked at $time: no new chapters.';
  }

  @override
  String downloadNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Download the $count new chapters',
      one: 'Download the new chapter',
    );
    return '$_temp0';
  }

  @override
  String get downloadExport => 'Export as EPUB';

  @override
  String get downloadRemove => 'Remove the download';

  @override
  String get exportSaved => 'Saved as an EPUB.';

  @override
  String get exportNotSaved => 'The EPUB could not be saved there.';

  @override
  String get exportBroken =>
      'A chapter of the download could not be read. Remove the download and download it again.';

  @override
  String get unreachableDownloaded => 'Downloaded to this phone';

  @override
  String get unreachableDownloadedHelp =>
      'These open without the server. What you read is told to it when it answers again.';

  @override
  String unreachableRead(String title) {
    return 'Read $title';
  }

  @override
  String get offlineTitle => 'Offline reading';

  @override
  String get offlineHelp =>
      'A fic downloaded to this phone can be read where there is no connection: open it from your hoard as usual. Download one under More on its card. The text is kept only on this phone, never on the server.';

  @override
  String get offlineKeepReading => 'Keep my Reading shelf downloaded';

  @override
  String get offlineKeepReadingHelp =>
      'Every fic on Reading is downloaded, and its new chapters as they are posted.';

  @override
  String get offlineMobile => 'Download over mobile data';

  @override
  String get offlineMobileHelp =>
      'When this is off, your Reading shelf is downloaded on Wi-Fi only. A download you start yourself goes ahead on any connection.';

  @override
  String get checksTitle => 'New chapters';

  @override
  String get checksOn => 'Check my fics for new chapters';

  @override
  String get checksOnHelp =>
      'Your phone looks by itself, with the app closed, and notifies you of what is new. It reads the page of each unfinished fic on Reading and To read about once a day, or once a week for a fic with nothing new in six months.';

  @override
  String get checksMobile => 'Check for new chapters over mobile data';

  @override
  String get checksMobileHelp =>
      'When this is off, fics are checked on Wi-Fi only.';

  @override
  String get checksNone =>
      'No check yet. Android chooses the moment, usually within a day.';

  @override
  String checksLast(String date, String time, int read, int news) {
    String _temp0 = intl.Intl.pluralLogic(
      read,
      locale: localeName,
      other: '$read fics read',
      one: '1 fic read',
      zero: 'No fic was read',
    );
    String _temp1 = intl.Intl.pluralLogic(
      news,
      locale: localeName,
      other: '; $news fics have news',
      one: '; 1 fic has news',
      zero: ', nothing new',
    );
    return 'Last check: $date, $time. $_temp0$_temp1.';
  }

  @override
  String checksLastNothingDue(String date, String time, int news) {
    String _temp0 = intl.Intl.pluralLogic(
      news,
      locale: localeName,
      other: '; $news fics have news',
      one: '; 1 fic has news',
      zero: ', nothing new',
    );
    return 'Last check: $date, $time. Nothing had to be read$_temp0.';
  }

  @override
  String checksOldWebView(int has, int needs) {
    return 'Fic Hoard cannot read your fics\' pages on this phone as it is. It reads a fic site\'s pages with a part of Android called Android System WebView, and this phone has version $has of it. Version $needs or newer is needed. Update it, and the next check reads them.';
  }

  @override
  String checksOldChrome(int has, int needs) {
    return 'Fic Hoard cannot read your fics\' pages on this phone as it is. On this phone it reads a fic site\'s pages with Chrome, and this phone has version $has of it. Version $needs or newer is needed. Update Chrome, and the next check reads them.';
  }

  @override
  String checksUnread(int fics) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics fics',
      one: '1 fic',
    );
    return '$_temp0 could not be read: the page is gone, or its site did not answer.';
  }

  @override
  String get checksMuted =>
      'Notifications are off for Fic Hoard on this phone. Your fics are still checked: what is new is on Home.';

  @override
  String get checksMutedOpen => 'Open notification settings';

  @override
  String checksAsks(String site, int fics) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics fics',
      one: '1 fic',
    );
    return '$site asks something only you can answer, such as signing in or showing you are a person. $_temp0 could not be checked.';
  }

  @override
  String checksAsksOpen(String site) {
    return 'Answer on $site';
  }

  @override
  String noticeTitle(int fics) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics fics have news',
      one: '1 fic has news',
    );
    return '$_temp0';
  }

  @override
  String noticeChapters(String title, int chapters) {
    String _temp0 = intl.Intl.pluralLogic(
      chapters,
      locale: localeName,
      other: '$chapters new chapters',
      one: '1 new chapter',
    );
    return '$title: $_temp0';
  }

  @override
  String noticeChaptersComplete(String title, int chapters) {
    String _temp0 = intl.Intl.pluralLogic(
      chapters,
      locale: localeName,
      other: '$chapters new chapters',
      one: '1 new chapter',
    );
    return '$title: $_temp0, now complete';
  }

  @override
  String noticeComplete(String title) {
    return '$title: now complete';
  }

  @override
  String noticeMore(int fics) {
    return 'and $fics more';
  }

  @override
  String hoardOnTop(int fics) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: 'New in $fics fics',
      one: 'New in 1 fic',
    );
    return '$_temp0';
  }

  @override
  String get hoardPutBack => 'Show my usual list';

  @override
  String get hoardTheRest => 'The rest of your hoard';

  @override
  String get readerCopyNoSitePage =>
      'This is the copy downloaded to your phone. The fic\'s own page on its site needs a connection.';

  @override
  String get readerNext => 'Go to next chapter';

  @override
  String get readerPrevious => 'Go to previous chapter';

  @override
  String get readerUnknownCount => '?';

  @override
  String get readerNoteSummary => 'Chapter summary';

  @override
  String get readerNoteNotes => 'Author\'s notes';

  @override
  String get readerFold => 'Details';

  @override
  String get readerPictureMissing => 'A picture that could not be shown';

  @override
  String get readerPictureUndescribed => 'Picture without a description';

  @override
  String get readerLookTitle => 'How the text looks';

  @override
  String get readerLookClose => 'Close';

  @override
  String get readerLookColours => 'Colours';

  @override
  String get readerPaperPhone => 'Match phone';

  @override
  String get readerPaperPaper => 'Paper';

  @override
  String get readerPaperSepia => 'Sepia';

  @override
  String get readerPaperDusk => 'Dusk';

  @override
  String get readerPaperBlack => 'Black';

  @override
  String get readerLookFace => 'Typeface';

  @override
  String get readerLookChooseFace => 'Choose typeface';

  @override
  String get readerLookSize => 'Size';

  @override
  String get readerLookSmaller => 'Make text smaller';

  @override
  String get readerLookLarger => 'Make text larger';

  @override
  String get readerLookWeight => 'Weight';

  @override
  String get readerWeightLight => 'Light';

  @override
  String get readerWeightRegular => 'Regular';

  @override
  String get readerWeightMedium => 'Medium';

  @override
  String get readerWeightBold => 'Bold';

  @override
  String get readerLookSpacing => 'Line spacing';

  @override
  String get readerSpacingTight => 'Tight';

  @override
  String get readerSpacingNormal => 'Normal';

  @override
  String get readerSpacingRoomy => 'Roomy';

  @override
  String get readerSpacingWide => 'Wide';

  @override
  String get readerLookMargins => 'Margins';

  @override
  String get readerMarginNarrow => 'Narrow';

  @override
  String get readerMarginNormal => 'Normal';

  @override
  String get readerMarginWide => 'Wide';

  @override
  String get readerLookLineEnds => 'Line ends';

  @override
  String get readerLineEndsRagged => 'Ragged';

  @override
  String get readerLineEndsJustified => 'Justified';

  @override
  String get readerLookColoured => 'Coloured text';

  @override
  String get readerColouredAsWritten => 'As written';

  @override
  String get readerColouredPlain => 'Plain';

  @override
  String get readerFaceBack => 'Go back';

  @override
  String get readerKindSerif => 'Serif';

  @override
  String get readerKindSans => 'Sans serif';

  @override
  String get readerKindClear => 'Letters that are hard to mix up';

  @override
  String get readerKindFixed => 'Fixed width';

  @override
  String get readerKindPhone => 'Your phone\'s own';

  @override
  String get readerFacePhone => 'Phone\'s typeface';

  @override
  String get readerFaceSample => 'The rain had not let up since morning.';

  @override
  String get readerFaceLiterata => 'Made for reading books on a screen.';

  @override
  String get readerFaceLora => 'Brushed curves; a little warmer.';

  @override
  String get readerFaceLibreBaskerville =>
      'A classic book face, wide and open.';

  @override
  String get readerFaceInter => 'Plain and even; made for screens.';

  @override
  String get readerFaceAtkinson =>
      'Every letter drawn to be told from the others.';

  @override
  String get readerFaceOpenDyslexic =>
      'Heavy at the bottom; some dyslexic readers find it easier.';

  @override
  String get readerFaceAtkinsonMono => 'Every letter the same width.';

  @override
  String get readerFacePhoneAbout =>
      'Whatever your phone uses everywhere else.';

  @override
  String readerBy(String names) {
    return 'by $names';
  }

  @override
  String readerEnd(int here, String of) {
    return 'End of chapter $here of $of';
  }

  @override
  String readerEndNewest(int here, String of) {
    return 'End of chapter $here of $of. That is the newest one.';
  }

  @override
  String readerElsewhere(String site) {
    return 'Open $site';
  }

  @override
  String get readerClose => 'Close reader';

  @override
  String get readerAdjust => 'Adjust text';

  @override
  String get readerViewSite => 'View site page';

  @override
  String get readerUseReader => 'Use reader view';

  @override
  String get readerGoBack => 'Go back';

  @override
  String get readerMenuHint =>
      'Touch the page for the menu: text, the site\'s page, closing the reader and more.';

  @override
  String get readerMenuHintKeys =>
      'Press M for the menu: text, the site\'s page, closing the reader and more.';

  @override
  String get readerOpenBrowser => 'Open in browser';

  @override
  String get readerMenuOpen => 'Open menu';

  @override
  String get readerMenuClose => 'Close menu';

  @override
  String get readerLoading => 'Loading…';

  @override
  String get readerSlow => 'Still waiting for the site’s page.';

  @override
  String get readerSitePage => 'The page as its site shows it';

  @override
  String get readerSignIn => 'Sign in to Fic Hoard to keep your place here.';

  @override
  String get readerBackToApp => 'Sign in';

  @override
  String get readerLooking => 'Looking in your hoard…';

  @override
  String get readerNotHoarded => 'Unhoarded: this fic is not in your hoard.';

  @override
  String get readerHoardIt => 'Hoard it';

  @override
  String readerHoarded(String shelf, int chapter, String of) {
    return 'Hoarded: $shelf · chapter $chapter of $of';
  }

  @override
  String readerBackWhere(int percent, int chapter) {
    return 'Back where you stopped: $percent% through chapter $chapter.';
  }

  @override
  String get readerStartAgain => 'Start chapter again';

  @override
  String readerMarked(int chapter, String of) {
    return 'Chapter $chapter of $of marked read.';
  }

  @override
  String get readerUndo => 'Undo';

  @override
  String readerUndone(int chapter, String of) {
    return 'Undone: back at chapter $chapter of $of.';
  }

  @override
  String get readerSiteAsks =>
      'The site is asking for something before it shows the chapter. Answer it here; the reader view comes back by itself.';

  @override
  String readerListing(int hoarded, int fics) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics fics',
      one: '1 fic',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hoarded,
      locale: localeName,
      other: 'are',
      one: 'is',
    );
    return '$hoarded of the $_temp0 on this page $_temp1 hoarded.';
  }

  @override
  String get readerNextPage => 'Go to next page';

  @override
  String get readerListingNone => 'There is no fic on this page.';

  @override
  String get readerEveryPage => 'Every page after this one too';

  @override
  String get readerTurningFirst => 'Hoarding every page…';

  @override
  String readerTurning(int fics, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics new fics',
      one: '1 new fic',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return 'Hoarding every page: $_temp0 from $_temp1 so far.';
  }

  @override
  String get readerStop => 'Stop';

  @override
  String readerTurned(int fics, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics new fics',
      one: '1 new fic',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return 'Every page is hoarded: $_temp0 from $_temp1.';
  }

  @override
  String get readerStopped => 'Stopped.';

  @override
  String readerStoppedAfter(int fics, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    String _temp1 = intl.Intl.pluralLogic(
      fics,
      locale: localeName,
      other: '$fics new fics',
      one: '1 new fic',
    );
    return 'Stopped after $_temp0: $_temp1.';
  }

  @override
  String get readerTurnDidNotCome =>
      'The next page of the list did not come: open it again to go on from it.';

  @override
  String get readerTurnTooOften =>
      'The site says it is being asked too often: go on from the next page in a few minutes.';

  @override
  String readerHoardAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hoard all $count',
      one: 'Hoard it',
    );
    return '$_temp0';
  }

  @override
  String readerHoardOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hoard the other $count',
      one: 'Hoard the other one',
    );
    return '$_temp0';
  }

  @override
  String readerWhichShelf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Put these $count fics on which shelf?',
      one: 'Put this fic on which shelf?',
    );
    return '$_temp0';
  }

  @override
  String readerPutOn(String shelf) {
    return 'Put on $shelf';
  }

  @override
  String get readerTryAgain => 'Try again';

  @override
  String readerOldWebView(int has, int needs) {
    return 'Fic Hoard cannot open a fic on this phone as it is. It shows a fic site\'s pages with a part of Android called Android System WebView, and this phone has version $has of it. Version $needs or newer is needed. Update it, then try again.';
  }

  @override
  String get readerOldWebViewUpdate => 'Update Android System WebView';

  @override
  String readerOldChrome(int has, int needs) {
    return 'Fic Hoard cannot open a fic on this phone as it is. On this phone it shows a fic site\'s pages with Chrome, and this phone has version $has of it. Version $needs or newer is needed. Update Chrome, then try again.';
  }

  @override
  String get readerOldChromeUpdate => 'Update Chrome';

  @override
  String get readerPageYes => 'Yes, go ahead';

  @override
  String get readerPageOk => 'OK';

  @override
  String get readerNoBrowser => 'No app on this device can open that link.';

  @override
  String get licencesRead => 'Read the licences';

  @override
  String browseFilters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filters ($count chosen)',
      zero: 'Filters',
    );
    return '$_temp0';
  }

  @override
  String get filterLine => 'Filter string';

  @override
  String get filterLineHint => 'rating:teen genre:romance';

  @override
  String get filterLineHelp =>
      'What the filters below write. Type here too: what the form has no place for is kept.';

  @override
  String get filterRating => 'Rating';

  @override
  String ratingName(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'general': 'General',
      'teen': 'Teen',
      'mature': 'Mature',
      'explicit': 'Explicit',
      'unrated': 'Not rated',
      'other': '$rating',
    });
    return '$_temp0';
  }

  @override
  String get filterGenres => 'Genres';

  @override
  String get filterAllGenres => 'Show all genres';

  @override
  String get filterFewerGenres => 'Show fewer genres';

  @override
  String get filterClearFandom => 'Clear the fandom';

  @override
  String get filterYourFandoms => 'Your fandoms';

  @override
  String filterOffered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggestions',
      one: '1 suggestion',
    );
    return '$_temp0';
  }

  @override
  String filterOfferedLit(String option, int at, int count) {
    return '$option, $at of $count';
  }

  @override
  String get filterOfferedNone => 'No suggestions';

  @override
  String get filterOfferedKeys =>
      'Down arrow goes through the suggestions, Enter takes one';

  @override
  String get filterCharacters => 'Characters';

  @override
  String get filterRelationships => 'Relationships';

  @override
  String get filterTagsIn => 'Tags to include';

  @override
  String get filterTagsOut => 'Tags to leave out';

  @override
  String get filterTypeName => 'Type a name';

  @override
  String filterRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get filterCategories => 'Categories (Archive of Our Own)';

  @override
  String get filterWarningsOut => 'Warnings to leave out (Archive of Our Own)';

  @override
  String get filterWords => 'Words';

  @override
  String get filterWordsFrom => 'From';

  @override
  String get filterWordsTo => 'To';

  @override
  String get filterWordsHint => '50k';

  @override
  String get filterLanguage => 'Language';

  @override
  String get filterAnyLanguage => 'Any language';

  @override
  String languageName(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'english': 'English',
      'spanish': 'Spanish',
      'french': 'French',
      'german': 'German',
      'portuguese': 'Portuguese',
      'italian': 'Italian',
      'russian': 'Russian',
      'chinese': 'Chinese',
      'japanese': 'Japanese',
      'polish': 'Polish',
      'indonesian': 'Indonesian',
      'vietnamese': 'Vietnamese',
      'other': '$language',
    });
    return '$_temp0';
  }

  @override
  String get filterClear => 'Clear filters';

  @override
  String get tipRating => 'teen or mature, a romance (the filters write these)';

  @override
  String filterKeyNote(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'fandom': 'a fandom',
      'rating': 'teen, mature, …; several: teen,mature',
      'genre': 'a genre',
      'character': 'a character',
      'pairing': 'a relationship: a/b, either way round',
      'tag': 'a tag',
      'category': 'f/f, f/m, gen, m/m, multi or other',
      'warning': 'an Archive Warning; -warning: leaves it out',
      'wordsOver': 'at least this long: 10k',
      'wordsUnder': 'at most this long',
      'complete': 'yes or no',
      'language': 'a language',
      'author': 'a writer',
      'site': 'ao3 or ffn',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String filterFics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fics',
      one: '1 fic',
    );
    return '$_temp0';
  }
}
