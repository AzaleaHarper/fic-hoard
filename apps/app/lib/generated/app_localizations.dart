import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The name of the app. Not translated.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard'**
  String get appName;

  /// One line under the name on the first screens.
  ///
  /// In en, this message translates to:
  /// **'Keep track of the fics you are reading.'**
  String get startTagline;

  /// No description provided for @serverIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of your Fic Hoard server. It is the address you open Fic Hoard at in a browser.'**
  String get serverIntro;

  /// No description provided for @serverLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverLabel;

  /// No description provided for @serverConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get serverConnect;

  /// No description provided for @serverEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the address first.'**
  String get serverEmpty;

  /// No description provided for @serverNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No Fic Hoard server answered at that address. Check it and try again.'**
  String get serverNoAnswer;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Password (10 or more characters)'**
  String get authNewPassword;

  /// No description provided for @authInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get authInvite;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authCreate.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreate;

  /// No description provided for @authToCreate.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get authToCreate;

  /// No description provided for @authToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Have an account? Sign in'**
  String get authToSignIn;

  /// No description provided for @authInvited.
  ///
  /// In en, this message translates to:
  /// **'You have been invited. Choose a username and password to start.'**
  String get authInvited;

  /// No description provided for @authInviteOnly.
  ///
  /// In en, this message translates to:
  /// **'This server is invite-only for now.'**
  String get authInviteOnly;

  /// No description provided for @authClosed.
  ///
  /// In en, this message translates to:
  /// **'This server is not taking new accounts. To get one, ask the person who runs it.'**
  String get authClosed;

  /// No description provided for @authOtherServer.
  ///
  /// In en, this message translates to:
  /// **'Use another server'**
  String get authOtherServer;

  /// No description provided for @authServer.
  ///
  /// In en, this message translates to:
  /// **'Connected to {server}.'**
  String authServer(String server);

  /// No description provided for @authFillIn.
  ///
  /// In en, this message translates to:
  /// **'Fill in every box first.'**
  String get authFillIn;

  /// No description provided for @unreachableTitle.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard could not reach your server'**
  String get unreachableTitle;

  /// No description provided for @unreachableText.
  ///
  /// In en, this message translates to:
  /// **'{server} did not answer. Nothing is lost: try again in a moment.'**
  String unreachableText(String server);

  /// No description provided for @unreachableRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get unreachableRetry;

  /// No description provided for @problemUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer. Check your connection and try again.'**
  String get problemUnreachable;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get tabDiscover;

  /// No description provided for @tabHoard.
  ///
  /// In en, this message translates to:
  /// **'Hoard'**
  String get tabHoard;

  /// No description provided for @tabAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get tabAccount;

  /// No description provided for @accountSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {username}.'**
  String accountSignedInAs(String username);

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'This screen is being rebuilt.'**
  String get comingSoon;

  /// No description provided for @didNotWork.
  ///
  /// In en, this message translates to:
  /// **'That did not work: {message}'**
  String didNotWork(String message);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @hoardAFic.
  ///
  /// In en, this message translates to:
  /// **'Hoard a fic'**
  String get hoardAFic;

  /// No description provided for @tabHomeNews.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic} other{{count} fics}} with something new'**
  String tabHomeNews(int count);

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your hoard could not be fetched.'**
  String get loadFailed;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your hoard is empty'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Hoard a fic you are reading or want to read. Fic Hoard remembers where you are and tells you when it updates.'**
  String get homeEmptyText;

  /// No description provided for @homeEmptyButton.
  ///
  /// In en, this message translates to:
  /// **'Hoard your first fic'**
  String get homeEmptyButton;

  /// No description provided for @homeNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New since you last looked'**
  String get homeNewTitle;

  /// No description provided for @homeMarkAllSeen.
  ///
  /// In en, this message translates to:
  /// **'Mark all as seen'**
  String get homeMarkAllSeen;

  /// No description provided for @homeAllSeen.
  ///
  /// In en, this message translates to:
  /// **'All marked as seen. The fics stay in your hoard.'**
  String get homeAllSeen;

  /// No description provided for @homeNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Nothing new. Fics on your shelves appear here when they get new chapters or are completed.'**
  String get homeNothingNew;

  /// No description provided for @homeContinueTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get homeContinueTitle;

  /// No description provided for @homeNothingElse.
  ///
  /// In en, this message translates to:
  /// **'Nothing else in progress: what you are reading is above, with its new chapters.'**
  String get homeNothingElse;

  /// No description provided for @homeCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You are caught up on everything you are reading.'**
  String get homeCaughtUp;

  /// No description provided for @homePickToRead.
  ///
  /// In en, this message translates to:
  /// **'Pick something from To read'**
  String get homePickToRead;

  /// No description provided for @homeFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Just finished: want more like it?'**
  String get homeFinishedTitle;

  /// No description provided for @homeFinishedText.
  ///
  /// In en, this message translates to:
  /// **'Your answer shapes what Discover suggests. Only you can see it.'**
  String get homeFinishedText;

  /// No description provided for @homeStopAsking.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Don\'t ask about this one} other{Don\'t ask about these}}'**
  String homeStopAsking(int count);

  /// No description provided for @shelfAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get shelfAll;

  /// No description provided for @shelfReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get shelfReading;

  /// No description provided for @shelfToRead.
  ///
  /// In en, this message translates to:
  /// **'To read'**
  String get shelfToRead;

  /// No description provided for @shelfWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get shelfWaiting;

  /// No description provided for @shelfWaitingLong.
  ///
  /// In en, this message translates to:
  /// **'Waiting until it is finished'**
  String get shelfWaitingLong;

  /// No description provided for @shelfFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get shelfFinished;

  /// No description provided for @shelfDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get shelfDropped;

  /// No description provided for @siteAo3.
  ///
  /// In en, this message translates to:
  /// **'Archive of Our Own'**
  String get siteAo3;

  /// No description provided for @siteFfn.
  ///
  /// In en, this message translates to:
  /// **'FanFiction.Net'**
  String get siteFfn;

  /// No description provided for @wordCount.
  ///
  /// In en, this message translates to:
  /// **'{count} words'**
  String wordCount(int count);

  /// No description provided for @chapters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String chapters(int count);

  /// No description provided for @chaptersSoFar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter so far} other{{count} chapters so far}}'**
  String chaptersSoFar(int count);

  /// No description provided for @chaptersAddedSince.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter added since} other{{count} chapters added since}}'**
  String chaptersAddedSince(int count);

  /// No description provided for @chaptersToRead.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter to read} other{{count} chapters to read}}'**
  String chaptersToRead(int count);

  /// No description provided for @chaptersToReadWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter to read ({words} words)} other{{count} chapters to read ({words} words)}}'**
  String chaptersToReadWords(int count, int words);

  /// No description provided for @cardNewChapters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new chapter} other{{count} new chapters}}'**
  String cardNewChapters(int count);

  /// No description provided for @cardNowComplete.
  ///
  /// In en, this message translates to:
  /// **'Now complete'**
  String get cardNowComplete;

  /// No description provided for @cardMarkSeen.
  ///
  /// In en, this message translates to:
  /// **'Mark as seen'**
  String get cardMarkSeen;

  /// No description provided for @cardMarkSeenHint.
  ///
  /// In en, this message translates to:
  /// **'Stop showing this as new. The fic stays in your hoard.'**
  String get cardMarkSeenHint;

  /// No description provided for @cardOpenOnSite.
  ///
  /// In en, this message translates to:
  /// **'Open the fic on its site'**
  String get cardOpenOnSite;

  /// No description provided for @cardUnknown.
  ///
  /// In en, this message translates to:
  /// **'Its title and details will appear once its page has been opened with the Fic Hoard browser script, or a bridge has reported it.'**
  String get cardUnknown;

  /// No description provided for @cardAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get cardAnonymous;

  /// No description provided for @stateComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get stateComplete;

  /// No description provided for @stateLastChapter.
  ///
  /// In en, this message translates to:
  /// **'last chapter {date}'**
  String stateLastChapter(String date);

  /// No description provided for @stateInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get stateInProgress;

  /// No description provided for @stateUpdated.
  ///
  /// In en, this message translates to:
  /// **'updated {ago} ({date})'**
  String stateUpdated(String ago, String date);

  /// No description provided for @stateUpdateUnknown.
  ///
  /// In en, this message translates to:
  /// **'last update unknown'**
  String get stateUpdateUnknown;

  /// No description provided for @stateAbandoned.
  ///
  /// In en, this message translates to:
  /// **'may be abandoned'**
  String get stateAbandoned;

  /// No description provided for @agoToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get agoToday;

  /// No description provided for @agoYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get agoYesterday;

  /// No description provided for @agoDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days ago'**
  String agoDays(int count);

  /// No description provided for @agoWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count} weeks ago'**
  String agoWeeks(int count);

  /// No description provided for @agoMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month ago} other{{count} months ago}}'**
  String agoMonths(int count);

  /// No description provided for @agoYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year ago} other{{count} years ago}}'**
  String agoYears(int count);

  /// No description provided for @posFinished.
  ///
  /// In en, this message translates to:
  /// **'You finished it'**
  String get posFinished;

  /// No description provided for @posFinishedOn.
  ///
  /// In en, this message translates to:
  /// **'You finished it {date}'**
  String posFinishedOn(String date);

  /// No description provided for @posDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped at chapter {chapter} of {posted}'**
  String posDropped(int chapter, int posted);

  /// No description provided for @posNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get posNotStarted;

  /// No description provided for @posCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'Caught up'**
  String get posCaughtUp;

  /// No description provided for @posChapterOfLower.
  ///
  /// In en, this message translates to:
  /// **'chapter {chapter} of {posted}'**
  String posChapterOfLower(int chapter, int posted);

  /// No description provided for @posChapterOf.
  ///
  /// In en, this message translates to:
  /// **'Chapter {chapter} of {posted}'**
  String posChapterOf(int chapter, int posted);

  /// No description provided for @posStopped.
  ///
  /// In en, this message translates to:
  /// **'{percent}% through chapter {chapter}'**
  String posStopped(int percent, int chapter);

  /// No description provided for @cardProgress.
  ///
  /// In en, this message translates to:
  /// **'Reading progress'**
  String get cardProgress;

  /// No description provided for @cardOpen.
  ///
  /// In en, this message translates to:
  /// **'Open fic'**
  String get cardOpen;

  /// No description provided for @cardStart.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get cardStart;

  /// No description provided for @cardContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue at chapter {chapter}'**
  String cardContinue(int chapter);

  /// No description provided for @cardMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark chapter {chapter} read'**
  String cardMarkRead(int chapter);

  /// No description provided for @steerGroup.
  ///
  /// In en, this message translates to:
  /// **'Steer your suggestions'**
  String get steerGroup;

  /// No description provided for @steerMore.
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get steerMore;

  /// No description provided for @steerLess.
  ///
  /// In en, this message translates to:
  /// **'Less like this'**
  String get steerLess;

  /// No description provided for @steerExclude.
  ///
  /// In en, this message translates to:
  /// **'Do not learn from this one'**
  String get steerExclude;

  /// No description provided for @steerUsual.
  ///
  /// In en, this message translates to:
  /// **'Learn from this fic as usual'**
  String get steerUsual;

  /// No description provided for @steerNotedMore.
  ///
  /// In en, this message translates to:
  /// **'Noted: more like this.'**
  String get steerNotedMore;

  /// No description provided for @steerNotedLess.
  ///
  /// In en, this message translates to:
  /// **'Noted: less like this.'**
  String get steerNotedLess;

  /// No description provided for @steerNotedExclude.
  ///
  /// In en, this message translates to:
  /// **'Noted: do not learn from this one.'**
  String get steerNotedExclude;

  /// No description provided for @steerNotedUsual.
  ///
  /// In en, this message translates to:
  /// **'Noted: back to learning from it as usual.'**
  String get steerNotedUsual;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage: shelf, chapter, rating, note, unhoard'**
  String get manage;

  /// No description provided for @manageShelf.
  ///
  /// In en, this message translates to:
  /// **'Shelf'**
  String get manageShelf;

  /// No description provided for @movedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {shelf}.'**
  String movedTo(String shelf);

  /// No description provided for @confirmFinish.
  ///
  /// In en, this message translates to:
  /// **'Move to Finished? That counts all {count, plural, =1{1 chapter} other{{count} chapters}} as read.'**
  String confirmFinish(int count);

  /// No description provided for @confirmFinishYes.
  ///
  /// In en, this message translates to:
  /// **'Move to Finished'**
  String get confirmFinishYes;

  /// No description provided for @manageChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter reached'**
  String get manageChapter;

  /// No description provided for @chapterBack.
  ///
  /// In en, this message translates to:
  /// **'Back one chapter'**
  String get chapterBack;

  /// No description provided for @chapterForward.
  ///
  /// In en, this message translates to:
  /// **'Forward one chapter'**
  String get chapterForward;

  /// No description provided for @chapterReached.
  ///
  /// In en, this message translates to:
  /// **'{chapter} of {posted}'**
  String chapterReached(int chapter, int posted);

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @confirmAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all {count, plural, =1{1 chapter} other{{count} chapters}} read?'**
  String confirmAllRead(int count);

  /// No description provided for @manageRating.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get manageRating;

  /// No description provided for @stars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String stars(int count);

  /// No description provided for @manageNote.
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get manageNote;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'A note only you can see'**
  String get noteHint;

  /// No description provided for @notePrivate.
  ///
  /// In en, this message translates to:
  /// **'Your rating and note are seen by you alone.'**
  String get notePrivate;

  /// No description provided for @noteSave.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get noteSave;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved.'**
  String get noteSaved;

  /// No description provided for @manageSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Use for suggestions'**
  String get manageSuggestions;

  /// No description provided for @aspectsLegend.
  ///
  /// In en, this message translates to:
  /// **'{signal} because of its… (tick none for all of it)'**
  String aspectsLegend(String signal);

  /// No description provided for @aspectPairing.
  ///
  /// In en, this message translates to:
  /// **'pairing'**
  String get aspectPairing;

  /// No description provided for @aspectTropes.
  ///
  /// In en, this message translates to:
  /// **'tropes and tags'**
  String get aspectTropes;

  /// No description provided for @aspectFandom.
  ///
  /// In en, this message translates to:
  /// **'fandom'**
  String get aspectFandom;

  /// No description provided for @aspectAuthor.
  ///
  /// In en, this message translates to:
  /// **'author'**
  String get aspectAuthor;

  /// No description provided for @aspectLength.
  ///
  /// In en, this message translates to:
  /// **'length'**
  String get aspectLength;

  /// No description provided for @factBy.
  ///
  /// In en, this message translates to:
  /// **'By {names}.'**
  String factBy(String names);

  /// No description provided for @factFandoms.
  ///
  /// In en, this message translates to:
  /// **'Fandoms: {names}.'**
  String factFandoms(String names);

  /// No description provided for @tagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsLabel;

  /// No description provided for @tagsMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more on its site'**
  String tagsMore(int count);

  /// No description provided for @unhoard.
  ///
  /// In en, this message translates to:
  /// **'Unhoard'**
  String get unhoard;

  /// No description provided for @confirmUnhoard.
  ///
  /// In en, this message translates to:
  /// **'Unhoard this fic? It leaves your hoard, and its reading log goes with it.'**
  String get confirmUnhoard;

  /// No description provided for @unhoarded.
  ///
  /// In en, this message translates to:
  /// **'Unhoarded.'**
  String get unhoarded;

  /// No description provided for @addLink.
  ///
  /// In en, this message translates to:
  /// **'Link to the fic'**
  String get addLink;

  /// No description provided for @addLinkHint.
  ///
  /// In en, this message translates to:
  /// **'https://archiveofourown.org/works/…'**
  String get addLinkHint;

  /// No description provided for @addLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Any page of the fic on Archive of Our Own or FanFiction.Net.'**
  String get addLinkHelp;

  /// No description provided for @addShelf.
  ///
  /// In en, this message translates to:
  /// **'Put it on'**
  String get addShelf;

  /// No description provided for @addSubmit.
  ///
  /// In en, this message translates to:
  /// **'Hoard it'**
  String get addSubmit;

  /// No description provided for @addEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the link first.'**
  String get addEmpty;

  /// No description provided for @addHoarded.
  ///
  /// In en, this message translates to:
  /// **'Hoarded: {shelf}.'**
  String addHoarded(String shelf);

  /// No description provided for @addAlready.
  ///
  /// In en, this message translates to:
  /// **'Already in your hoard, on {shelf}. Nothing was changed.'**
  String addAlready(String shelf);

  /// No description provided for @hoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Your hoard'**
  String get hoardTitle;

  /// No description provided for @hoardShelves.
  ///
  /// In en, this message translates to:
  /// **'Shelf'**
  String get hoardShelves;

  /// No description provided for @shelfCount.
  ///
  /// In en, this message translates to:
  /// **'{shelf}, {count, plural, =1{1 fic} other{{count} fics}}'**
  String shelfCount(int count, String shelf);

  /// No description provided for @hoardSearch.
  ///
  /// In en, this message translates to:
  /// **'Search your hoard'**
  String get hoardSearch;

  /// No description provided for @hoardSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Title, author, fandom, pairing or tag'**
  String get hoardSearchHint;

  /// No description provided for @hoardFilter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Filter and sort} other{Filter and sort ({count} on)}}'**
  String hoardFilter(int count);

  /// No description provided for @filterCompletion.
  ///
  /// In en, this message translates to:
  /// **'Completion'**
  String get filterCompletion;

  /// No description provided for @completionAny.
  ///
  /// In en, this message translates to:
  /// **'Complete or not'**
  String get completionAny;

  /// No description provided for @completionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete only'**
  String get completionComplete;

  /// No description provided for @completionWip.
  ///
  /// In en, this message translates to:
  /// **'In progress only'**
  String get completionWip;

  /// No description provided for @filterFandom.
  ///
  /// In en, this message translates to:
  /// **'Fandom'**
  String get filterFandom;

  /// No description provided for @fandomAll.
  ///
  /// In en, this message translates to:
  /// **'All fandoms'**
  String get fandomAll;

  /// No description provided for @filterSite.
  ///
  /// In en, this message translates to:
  /// **'Site'**
  String get filterSite;

  /// No description provided for @siteAll.
  ///
  /// In en, this message translates to:
  /// **'All sites'**
  String get siteAll;

  /// No description provided for @filterSort.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get filterSort;

  /// No description provided for @sortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently read'**
  String get sortRecent;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest update'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest update'**
  String get sortOldest;

  /// No description provided for @sortUnread.
  ///
  /// In en, this message translates to:
  /// **'Most unread'**
  String get sortUnread;

  /// No description provided for @sortShortest.
  ///
  /// In en, this message translates to:
  /// **'Shortest'**
  String get sortShortest;

  /// No description provided for @sortLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get sortLongest;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sortTitle;

  /// No description provided for @hoardShowing.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {count, plural, =1{1 fic} other{{count} fics}}'**
  String hoardShowing(int shown, int count);

  /// No description provided for @hoardClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search and filters'**
  String get hoardClear;

  /// No description provided for @hoardNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No fics match your search and filters.'**
  String get hoardNoMatch;

  /// No description provided for @hoardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your hoard is empty. Every dragon starts with one.'**
  String get hoardEmpty;

  /// No description provided for @hoardShelfEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the {shelf} shelf.'**
  String hoardShelfEmpty(String shelf);

  /// No description provided for @addNotAFic.
  ///
  /// In en, this message translates to:
  /// **'That is not the link of a fic on Archive of Our Own or FanFiction.Net. Check it and try again.'**
  String get addNotAFic;

  /// No description provided for @signedOutElsewhere.
  ///
  /// In en, this message translates to:
  /// **'You were signed out. Sign in again.'**
  String get signedOutElsewhere;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import fics'**
  String get importTitle;

  /// No description provided for @importBack.
  ///
  /// In en, this message translates to:
  /// **'Go back to Account'**
  String get importBack;

  /// No description provided for @importIntro.
  ///
  /// In en, this message translates to:
  /// **'Bring the fics you keep track of somewhere else into your hoard. An import only adds: a fic already in your hoard is left exactly as it is.'**
  String get importIntro;

  /// No description provided for @importListTitle.
  ///
  /// In en, this message translates to:
  /// **'From a list or a file'**
  String get importListTitle;

  /// No description provided for @importListHelp.
  ///
  /// In en, this message translates to:
  /// **'Paste anything with links to fics in it: a list, rows from a spreadsheet, a page of bookmarks. Or choose a file: bookmarks exported from a browser, a spreadsheet saved as CSV, another tracker\'s backup, or a Fic Hoard export. Fic Hoard picks the fic links out of it here, on this device. Only those links are sent to your server.'**
  String get importListHelp;

  /// No description provided for @importLinks.
  ///
  /// In en, this message translates to:
  /// **'Links to fics'**
  String get importLinks;

  /// No description provided for @importLinksHint.
  ///
  /// In en, this message translates to:
  /// **'https://archiveofourown.org/works/…'**
  String get importLinksHint;

  /// No description provided for @importChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get importChooseFile;

  /// No description provided for @importFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large to look through here (over 30 MB).'**
  String get importFileTooLarge;

  /// No description provided for @importFileUnread.
  ///
  /// In en, this message translates to:
  /// **'That file could not be opened.'**
  String get importFileUnread;

  /// No description provided for @importCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the list'**
  String get importCheck;

  /// No description provided for @importNothingTyped.
  ///
  /// In en, this message translates to:
  /// **'Paste some links first, or choose a file.'**
  String get importNothingTyped;

  /// No description provided for @importNoLinks.
  ///
  /// In en, this message translates to:
  /// **'No links found in that.'**
  String get importNoLinks;

  /// No description provided for @importIsExport.
  ///
  /// In en, this message translates to:
  /// **'This is a Fic Hoard export: each fic comes with its shelf, the chapter you reached, your rating and your note.'**
  String get importIsExport;

  /// No description provided for @importPutOn.
  ///
  /// In en, this message translates to:
  /// **'Put them on'**
  String get importPutOn;

  /// No description provided for @importDoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Titles and details appear as each fic\'s page is opened with the Fic Hoard browser script, or when someone else on this server has it.'**
  String get importDoneHelp;

  /// No description provided for @importGoToHoard.
  ///
  /// In en, this message translates to:
  /// **'Go to your hoard'**
  String get importGoToHoard;

  /// No description provided for @importAo3Title.
  ///
  /// In en, this message translates to:
  /// **'From your Archive of Our Own account'**
  String get importAo3Title;

  /// No description provided for @importAo3Help.
  ///
  /// In en, this message translates to:
  /// **'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script. On each page, press \"Hoard all\" and choose a shelf, then press \"Go to next page\". Fic Hoard never signs in for you and never sees your password.'**
  String get importAo3Help;

  /// No description provided for @importAo3Name.
  ///
  /// In en, this message translates to:
  /// **'Your name on Archive of Our Own'**
  String get importAo3Name;

  /// No description provided for @importAo3NameHelp.
  ///
  /// In en, this message translates to:
  /// **'Only used to make the links below. It is kept on this device, not on the server.'**
  String get importAo3NameHelp;

  /// No description provided for @importAo3NoName.
  ///
  /// In en, this message translates to:
  /// **'Type your name there to get the links to your lists.'**
  String get importAo3NoName;

  /// No description provided for @importAo3Later.
  ///
  /// In en, this message translates to:
  /// **'Open your Marked for Later'**
  String get importAo3Later;

  /// No description provided for @importAo3LaterHelp.
  ///
  /// In en, this message translates to:
  /// **'Fics you set aside. \"To read\" is the shelf for these.'**
  String get importAo3LaterHelp;

  /// No description provided for @importAo3History.
  ///
  /// In en, this message translates to:
  /// **'Open your History'**
  String get importAo3History;

  /// No description provided for @importAo3HistoryHelp.
  ///
  /// In en, this message translates to:
  /// **'Every fic you have opened there. Archive of Our Own does not record how far you read, so choose the shelf that fits most of a page.'**
  String get importAo3HistoryHelp;

  /// No description provided for @importAo3Bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Open your Bookmarks'**
  String get importAo3Bookmarks;

  /// No description provided for @importAo3BookmarksHelp.
  ///
  /// In en, this message translates to:
  /// **'Fics you bookmarked, private bookmarks included.'**
  String get importAo3BookmarksHelp;

  /// No description provided for @accountImport.
  ///
  /// In en, this message translates to:
  /// **'Import fics'**
  String get accountImport;

  /// No description provided for @addImportHint.
  ///
  /// In en, this message translates to:
  /// **'Many fics to bring from somewhere else?'**
  String get addImportHint;

  /// No description provided for @importAList.
  ///
  /// In en, this message translates to:
  /// **'Import a list'**
  String get importAList;

  /// No description provided for @importFromFile.
  ///
  /// In en, this message translates to:
  /// **'Looked through {name}.'**
  String importFromFile(String name);

  /// No description provided for @importNoFics.
  ///
  /// In en, this message translates to:
  /// **'No fics found. {count, plural, =1{The 1 link in it is not} other{None of the {count} links in it is}} a fic on Archive of Our Own or FanFiction.Net.'**
  String importNoFics(int count);

  /// No description provided for @importToImport.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic} other{{count} fics}} to import.'**
  String importToImport(int count);

  /// No description provided for @importHave.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more is} other{{count} more are}} already in your hoard and will not be touched.'**
  String importHave(int count);

  /// No description provided for @importAllHave.
  ///
  /// In en, this message translates to:
  /// **'Nothing to import: {count, plural, =1{the 1 fic in it is} other{all {count} fics in it are}} already in your hoard.'**
  String importAllHave(int count);

  /// No description provided for @importOther.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 other link is} other{{count} other links are}} not a fic on Archive of Our Own or FanFiction.Net, and will be left out.'**
  String importOther(int count);

  /// No description provided for @importOver.
  ///
  /// In en, this message translates to:
  /// **'Only the first {most} links were looked at.'**
  String importOver(int most);

  /// No description provided for @importBring.
  ///
  /// In en, this message translates to:
  /// **'Import {count, plural, =1{1 fic} other{{count} fics}}'**
  String importBring(int count);

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic} other{{count} fics}} imported.'**
  String importDone(int count);

  /// No description provided for @importDoneOnto.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic} other{{count} fics}} imported onto {shelf}.'**
  String importDoneOnto(int count, String shelf);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
