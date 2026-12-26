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

  /// No description provided for @authMissingUsername.
  ///
  /// In en, this message translates to:
  /// **'Type your username.'**
  String get authMissingUsername;

  /// No description provided for @authMissingPassword.
  ///
  /// In en, this message translates to:
  /// **'Type your password.'**
  String get authMissingPassword;

  /// No description provided for @authMissingNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password.'**
  String get authMissingNewPassword;

  /// No description provided for @authMissingInvite.
  ///
  /// In en, this message translates to:
  /// **'Type your invite code.'**
  String get authMissingInvite;

  /// No description provided for @serverPage.
  ///
  /// In en, this message translates to:
  /// **'Your server'**
  String get serverPage;

  /// No description provided for @unreachablePage.
  ///
  /// In en, this message translates to:
  /// **'Server not answering'**
  String get unreachablePage;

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

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @readerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard could not be reached: {reason}'**
  String readerUnreachable(String reason);

  /// No description provided for @readerNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'your server did not answer.'**
  String get readerNoAnswer;

  /// No description provided for @readerAnswered.
  ///
  /// In en, this message translates to:
  /// **'The server answered {status}.'**
  String readerAnswered(int status);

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

  /// No description provided for @homeArrived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{News of 1 fic:} other{News of {count} fics:}}'**
  String homeArrived(int count);

  /// No description provided for @homeArrivedShowSaid.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show the news of 1 fic} other{Show the news of {count} fics}}'**
  String homeArrivedShowSaid(int count);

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

  /// No description provided for @homeSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Next in the series'**
  String get homeSeriesTitle;

  /// No description provided for @homeSeriesAfter.
  ///
  /// In en, this message translates to:
  /// **'You finished {title}. Next:'**
  String homeSeriesAfter(String title);

  /// No description provided for @homeSeriesLook.
  ///
  /// In en, this message translates to:
  /// **'If it has been posted, it is on the series\' page.'**
  String get homeSeriesLook;

  /// No description provided for @homeSeriesOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the series'**
  String get homeSeriesOpen;

  /// No description provided for @homeSeriesStop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Don\'t offer this one} other{Don\'t offer these}}'**
  String homeSeriesStop(int count);

  /// No description provided for @seriesPart.
  ///
  /// In en, this message translates to:
  /// **'Part {position} of {name}'**
  String seriesPart(int position, String name);

  /// No description provided for @seriesIn.
  ///
  /// In en, this message translates to:
  /// **'Part of {name}'**
  String seriesIn(String name);

  /// No description provided for @seriesOpenOnSite.
  ///
  /// In en, this message translates to:
  /// **'Open the series on its site'**
  String get seriesOpenOnSite;

  /// No description provided for @factSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get factSeries;

  /// No description provided for @homeFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Just finished: want more like it?'**
  String get homeFinishedTitle;

  /// No description provided for @homeFinishedText.
  ///
  /// In en, this message translates to:
  /// **'More or less like this shapes what Discover suggests, and only you can see it.'**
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

  /// No description provided for @siteSb.
  ///
  /// In en, this message translates to:
  /// **'SpaceBattles'**
  String get siteSb;

  /// No description provided for @siteSv.
  ///
  /// In en, this message translates to:
  /// **'Sufficient Velocity'**
  String get siteSv;

  /// No description provided for @sitesOr.
  ///
  /// In en, this message translates to:
  /// **'{most} or {last}'**
  String sitesOr(String most, String last);

  /// No description provided for @sitesAnd.
  ///
  /// In en, this message translates to:
  /// **'{most} and {last}'**
  String sitesAnd(String most, String last);

  /// No description provided for @actionFor.
  ///
  /// In en, this message translates to:
  /// **'{action}: {title}'**
  String actionFor(String action, String title);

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

  /// No description provided for @leaveKudos.
  ///
  /// In en, this message translates to:
  /// **'Leave kudos on its site'**
  String get leaveKudos;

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
  /// **'mark read, summary, shelf, chapter, rating, note, tags, unhoard'**
  String get manage;

  /// No description provided for @manageOnPhone.
  ///
  /// In en, this message translates to:
  /// **'mark read, summary, shelf, chapter, download, rating, note, tags, unhoard'**
  String get manageOnPhone;

  /// No description provided for @cardMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get cardMore;

  /// No description provided for @cardLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get cardLess;

  /// No description provided for @cardMoreSaid.
  ///
  /// In en, this message translates to:
  /// **'{shown}: {what}'**
  String cardMoreSaid(String shown, String what);

  /// No description provided for @cardMoreSaidFor.
  ///
  /// In en, this message translates to:
  /// **'{shown} for {title}: {what}'**
  String cardMoreSaidFor(String shown, String title, String what);

  /// No description provided for @cardOnShelf.
  ///
  /// In en, this message translates to:
  /// **'Shelf: {shelf}'**
  String cardOnShelf(String shelf);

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
  /// **'− 1: back one chapter'**
  String get chapterBack;

  /// No description provided for @chapterForward.
  ///
  /// In en, this message translates to:
  /// **'+ 1: forward one chapter'**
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

  /// No description provided for @tagsShown.
  ///
  /// In en, this message translates to:
  /// **'Tags:'**
  String get tagsShown;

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
  /// **'Any page of the fic on {sites}.'**
  String addLinkHelp(String sites);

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

  /// No description provided for @hoardArrived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new fic:} other{{count} new fics:}}'**
  String hoardArrived(int count);

  /// No description provided for @hoardArrivedShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get hoardArrivedShow;

  /// No description provided for @hoardArrivedShowSaid.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show the new fic} other{Show the {count} new fics}}'**
  String hoardArrivedShowSaid(int count);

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
  /// **'That is not the link of a fic on {sites}. Check it and try again.'**
  String addNotAFic(String sites);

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

  /// No description provided for @importLinksFrom.
  ///
  /// In en, this message translates to:
  /// **'Links to fics (from {name})'**
  String importLinksFrom(String name);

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

  /// No description provided for @importFileNoPick.
  ///
  /// In en, this message translates to:
  /// **'To import from a file, open your server in a browser: this app cannot open files.'**
  String get importFileNoPick;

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
  /// **'Titles and details appear as each fic\'s page is opened with the browser script or in the app, or when someone else on this server has it.'**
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
  /// **'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script or in the Fic Hoard app. On a page, press \"Hoard all\" and choose a shelf. For the whole list, tick \"Every page after this one too\" there: the pages after it are then gone through by themselves, one every few seconds, until the list ends or you press \"Stop\". Without it, \"Go to next page\" takes you on. Fic Hoard never signs in for you and never sees your password.'**
  String get importAo3Help;

  /// No description provided for @importAo3HelpHere.
  ///
  /// In en, this message translates to:
  /// **'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script or here in the app. On a page, press \"Hoard all\" and choose a shelf. For the whole list, tick \"Every page after this one too\" there: the pages after it are then gone through by themselves, one every few seconds, until the list ends or you press \"Stop\". Without it, \"Go to next page\" takes you on. Fic Hoard never signs in for you and never sees your password.'**
  String get importAo3HelpHere;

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
  /// **'No fics found. {count, plural, =1{The 1 link in it is not} other{None of the {count} links in it is}} a fic on {sites}.'**
  String importNoFics(int count, String sites);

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
  /// **'{count, plural, =1{1 other link is} other{{count} other links are}} not a fic on {sites}, and will be left out.'**
  String importOther(int count, String sites);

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

  /// No description provided for @stateLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated {date}'**
  String stateLastUpdated(String date);

  /// No description provided for @stateUpdatedBrief.
  ///
  /// In en, this message translates to:
  /// **'updated {ago}'**
  String stateUpdatedBrief(String ago);

  /// No description provided for @discoverForYou.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get discoverForYou;

  /// No description provided for @discoverBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get discoverBrowse;

  /// No description provided for @discoverViews.
  ///
  /// In en, this message translates to:
  /// **'Discover\'s lists'**
  String get discoverViews;

  /// No description provided for @steeringHelp.
  ///
  /// In en, this message translates to:
  /// **'Your shelves and private ratings, plus anything you say here. It only affects what you are shown, never anyone else.'**
  String get steeringHelp;

  /// No description provided for @steeringNever.
  ///
  /// In en, this message translates to:
  /// **'Never suggest fics with these tags'**
  String get steeringNever;

  /// No description provided for @steeringNeverHelp.
  ///
  /// In en, this message translates to:
  /// **'Separate tags with commas.'**
  String get steeringNeverHelp;

  /// No description provided for @steeringNeverHint.
  ///
  /// In en, this message translates to:
  /// **'Major Character Death, Unhappy Ending'**
  String get steeringNeverHint;

  /// No description provided for @steeringSave.
  ///
  /// In en, this message translates to:
  /// **'Save tags'**
  String get steeringSave;

  /// No description provided for @steeringSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get steeringSaved;

  /// No description provided for @steeringNothing.
  ///
  /// In en, this message translates to:
  /// **'You have not said anything yet. Use \"More like this\", \"Less like this\" and \"Not interested\" on suggestions, or under \"More\" on any fic in your hoard.'**
  String get steeringNothing;

  /// No description provided for @steeringNotInterested.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get steeringNotInterested;

  /// No description provided for @steeringClear.
  ///
  /// In en, this message translates to:
  /// **'Clear choice'**
  String get steeringClear;

  /// No description provided for @steeringCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared.'**
  String get steeringCleared;

  /// No description provided for @discoverRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh suggestions'**
  String get discoverRefresh;

  /// No description provided for @discoverLooking.
  ///
  /// In en, this message translates to:
  /// **'Looking…'**
  String get discoverLooking;

  /// No description provided for @discoverLoadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more…'**
  String get discoverLoadingMore;

  /// No description provided for @discoverMoreArrived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more fic.} other{{count} more fics.}}'**
  String discoverMoreArrived(int count);

  /// No description provided for @discoverAll.
  ///
  /// In en, this message translates to:
  /// **'That is all of them.'**
  String get discoverAll;

  /// No description provided for @discoverEmptyNoHoard.
  ///
  /// In en, this message translates to:
  /// **'Hoard a few fics you like first: suggestions are built from your shelves.'**
  String get discoverEmptyNoHoard;

  /// No description provided for @browseNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing unhoarded matches.'**
  String get browseNoMatch;

  /// Button under 'Nothing unhoarded matches.' in Browse: empties the search box and takes every filter off. The same words as the hoard's own button for the same thing.
  ///
  /// In en, this message translates to:
  /// **'Clear search and filters'**
  String get browseClear;

  /// Button under the words of an empty 'For you': goes to the Browse tab of Discover, where the reader looks for fics themselves. 'Browse' is that tab's name.
  ///
  /// In en, this message translates to:
  /// **'Go to Browse'**
  String get discoverGoBrowse;

  /// No description provided for @browseAllHoarded.
  ///
  /// In en, this message translates to:
  /// **'Nothing left unhoarded: you have everything this server has seen.'**
  String get browseAllHoarded;

  /// No description provided for @browseNothingSeen.
  ///
  /// In en, this message translates to:
  /// **'This server has not seen any fics yet.'**
  String get browseNothingSeen;

  /// No description provided for @browseSearch.
  ///
  /// In en, this message translates to:
  /// **'Search the catalogue'**
  String get browseSearch;

  /// No description provided for @browseSearchEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Search your server and the sites'**
  String get browseSearchEverywhere;

  /// No description provided for @browseSearchSites.
  ///
  /// In en, this message translates to:
  /// **'Search the sites'**
  String get browseSearchSites;

  /// No description provided for @browseSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Title, author, fandom, pairing or tag'**
  String get browseSearchHint;

  /// No description provided for @hideMessage.
  ///
  /// In en, this message translates to:
  /// **'Hide this message'**
  String get hideMessage;

  /// No description provided for @navMain.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get navMain;

  /// No description provided for @browseTips.
  ///
  /// In en, this message translates to:
  /// **'Show search tips'**
  String get browseTips;

  /// No description provided for @browseTipsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide search tips'**
  String get browseTipsHide;

  /// No description provided for @browseTipsIntro.
  ///
  /// In en, this message translates to:
  /// **'Words are looked for in titles, tags, authors and summaries, on every site at once. A fandom, character or pairing is found however its site writes it. To aim a word:'**
  String get browseTipsIntro;

  /// No description provided for @tipPairing.
  ///
  /// In en, this message translates to:
  /// **'a pairing, in either order'**
  String get tipPairing;

  /// No description provided for @tipCharacter.
  ///
  /// In en, this message translates to:
  /// **'a character; quotes keep words together'**
  String get tipCharacter;

  /// No description provided for @tipFandom.
  ///
  /// In en, this message translates to:
  /// **'a fandom'**
  String get tipFandom;

  /// No description provided for @tipTag.
  ///
  /// In en, this message translates to:
  /// **'with one tag and without another'**
  String get tipTag;

  /// No description provided for @tipAuthor.
  ///
  /// In en, this message translates to:
  /// **'an author'**
  String get tipAuthor;

  /// No description provided for @tipWords.
  ///
  /// In en, this message translates to:
  /// **'by length'**
  String get tipWords;

  /// No description provided for @tipComplete.
  ///
  /// In en, this message translates to:
  /// **'finished fics, from one site'**
  String get tipComplete;

  /// No description provided for @browseAnyFandom.
  ///
  /// In en, this message translates to:
  /// **'Any fandom'**
  String get browseAnyFandom;

  /// No description provided for @browseLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest first'**
  String get browseLongest;

  /// No description provided for @browseShortest.
  ///
  /// In en, this message translates to:
  /// **'Shortest first'**
  String get browseShortest;

  /// No description provided for @browseTitle.
  ///
  /// In en, this message translates to:
  /// **'Title, A to Z'**
  String get browseTitle;

  /// No description provided for @browsePublished.
  ///
  /// In en, this message translates to:
  /// **'Newest posted'**
  String get browsePublished;

  /// No description provided for @browseLiked.
  ///
  /// In en, this message translates to:
  /// **'Most liked (kudos, favs)'**
  String get browseLiked;

  /// No description provided for @browseFollowed.
  ///
  /// In en, this message translates to:
  /// **'Most followed (bookmarks, follows)'**
  String get browseFollowed;

  /// No description provided for @browseCommented.
  ///
  /// In en, this message translates to:
  /// **'Most commented (comments, reviews)'**
  String get browseCommented;

  /// No description provided for @browseRead.
  ///
  /// In en, this message translates to:
  /// **'Most read (hits, views)'**
  String get browseRead;

  /// No description provided for @placeDatesOnly.
  ///
  /// In en, this message translates to:
  /// **'{place} sorts a search by date only. To sort it this way, clear the search box and choose a fandom under Filters.'**
  String placeDatesOnly(String place);

  /// No description provided for @placeFandomFirst.
  ///
  /// In en, this message translates to:
  /// **'{place} sorts this way only within a fandom: choose one under Filters.'**
  String placeFandomFirst(String place);

  /// No description provided for @placeNoSuchFandom.
  ///
  /// In en, this message translates to:
  /// **'{place} has no list of its own for this fandom.'**
  String placeNoSuchFandom(String place);

  /// No description provided for @placeNever.
  ///
  /// In en, this message translates to:
  /// **'{place} cannot sort its fics this way.'**
  String placeNever(String place);

  /// No description provided for @countKudos.
  ///
  /// In en, this message translates to:
  /// **'Kudos'**
  String get countKudos;

  /// No description provided for @countBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get countBookmarks;

  /// No description provided for @countComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get countComments;

  /// No description provided for @countHits.
  ///
  /// In en, this message translates to:
  /// **'Hits'**
  String get countHits;

  /// No description provided for @countFavs.
  ///
  /// In en, this message translates to:
  /// **'Favs'**
  String get countFavs;

  /// No description provided for @countFollows.
  ///
  /// In en, this message translates to:
  /// **'Follows'**
  String get countFollows;

  /// No description provided for @countReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get countReviews;

  /// No description provided for @countLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get countLikes;

  /// No description provided for @countWatchers.
  ///
  /// In en, this message translates to:
  /// **'Watchers'**
  String get countWatchers;

  /// No description provided for @countReplies.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get countReplies;

  /// No description provided for @countViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get countViews;

  /// No description provided for @statsCount.
  ///
  /// In en, this message translates to:
  /// **'{name}: {count}'**
  String statsCount(String name, int count);

  /// No description provided for @browseSeeHoard.
  ///
  /// In en, this message translates to:
  /// **'See them in your hoard'**
  String get browseSeeHoard;

  /// No description provided for @browseSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get browseSavedTitle;

  /// No description provided for @browseSaveSearch.
  ///
  /// In en, this message translates to:
  /// **'Save this search'**
  String get browseSaveSearch;

  /// No description provided for @browseForgetSearch.
  ///
  /// In en, this message translates to:
  /// **'Forget this saved search'**
  String get browseForgetSearch;

  /// No description provided for @browseSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save this search'**
  String get browseSaveTitle;

  /// No description provided for @browseSaveName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get browseSaveName;

  /// No description provided for @browseSaveKept.
  ///
  /// In en, this message translates to:
  /// **'Kept with your account, on every device you sign in on.'**
  String get browseSaveKept;

  /// No description provided for @browseSaveReplaces.
  ///
  /// In en, this message translates to:
  /// **'Takes the place of the saved search of that name.'**
  String get browseSaveReplaces;

  /// No description provided for @browseSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get browseSave;

  /// No description provided for @browseSavedAs.
  ///
  /// In en, this message translates to:
  /// **'Saved as “{name}”.'**
  String browseSavedAs(String name);

  /// No description provided for @browseForgetAsk.
  ///
  /// In en, this message translates to:
  /// **'Forget the saved search “{name}”? What it searches for stays as it is.'**
  String browseForgetAsk(String name);

  /// No description provided for @browseForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get browseForget;

  /// No description provided for @browseForgotten.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is forgotten.'**
  String browseForgotten(String name);

  /// No description provided for @browseYourFandoms.
  ///
  /// In en, this message translates to:
  /// **'Your fandoms:'**
  String get browseYourFandoms;

  /// No description provided for @browseFandom.
  ///
  /// In en, this message translates to:
  /// **'Browse {fandom}'**
  String browseFandom(String fandom);

  /// No description provided for @browseSeenTitle.
  ///
  /// In en, this message translates to:
  /// **'Already seen by your server'**
  String get browseSeenTitle;

  /// No description provided for @foundHoardIt.
  ///
  /// In en, this message translates to:
  /// **'Hoard it'**
  String get foundHoardIt;

  /// No description provided for @foundNotInterested.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get foundNotInterested;

  /// No description provided for @foundHidden.
  ///
  /// In en, this message translates to:
  /// **'You will not be shown this one again.'**
  String get foundHidden;

  /// No description provided for @siteShortAo3.
  ///
  /// In en, this message translates to:
  /// **'AO3'**
  String get siteShortAo3;

  /// No description provided for @siteShortFfn.
  ///
  /// In en, this message translates to:
  /// **'FFN'**
  String get siteShortFfn;

  /// No description provided for @siteShortSb.
  ///
  /// In en, this message translates to:
  /// **'SB'**
  String get siteShortSb;

  /// No description provided for @siteShortSv.
  ///
  /// In en, this message translates to:
  /// **'SV'**
  String get siteShortSv;

  /// No description provided for @foundShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show details'**
  String get foundShowDetails;

  /// No description provided for @foundHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get foundHideDetails;

  /// No description provided for @factFandom.
  ///
  /// In en, this message translates to:
  /// **'Fandom'**
  String get factFandom;

  /// No description provided for @factFandomsLabel.
  ///
  /// In en, this message translates to:
  /// **'Fandoms'**
  String get factFandomsLabel;

  /// No description provided for @factPairing.
  ///
  /// In en, this message translates to:
  /// **'Pairing'**
  String get factPairing;

  /// No description provided for @factPairings.
  ///
  /// In en, this message translates to:
  /// **'Pairings'**
  String get factPairings;

  /// No description provided for @factAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get factAuthor;

  /// No description provided for @factAuthors.
  ///
  /// In en, this message translates to:
  /// **'Authors'**
  String get factAuthors;

  /// No description provided for @factCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get factCharacters;

  /// No description provided for @factRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get factRating;

  /// No description provided for @squareComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete work'**
  String get squareComplete;

  /// No description provided for @squareInProgress.
  ///
  /// In en, this message translates to:
  /// **'Work in progress'**
  String get squareInProgress;

  /// The letters on the square at the head of a fic that is still being written: short for 'work in progress', as readers of fanfiction write it. Three letters at most: it is drawn in a small square.
  ///
  /// In en, this message translates to:
  /// **'WIP'**
  String get squareInProgressSign;

  /// No description provided for @squareRating.
  ///
  /// In en, this message translates to:
  /// **'Rating: {name}'**
  String squareRating(String name);

  /// No description provided for @squareRated.
  ///
  /// In en, this message translates to:
  /// **'Rated: {letter}'**
  String squareRated(String letter);

  /// No description provided for @squareCategory.
  ///
  /// In en, this message translates to:
  /// **'Category: {names}'**
  String squareCategory(String names);

  /// No description provided for @squareWarnings.
  ///
  /// In en, this message translates to:
  /// **'Archive Warnings: {names}'**
  String squareWarnings(String names);

  /// No description provided for @factRated.
  ///
  /// In en, this message translates to:
  /// **'Rated'**
  String get factRated;

  /// No description provided for @factArchiveWarnings.
  ///
  /// In en, this message translates to:
  /// **'Archive Warnings'**
  String get factArchiveWarnings;

  /// No description provided for @factCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get factCategory;

  /// No description provided for @factCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get factCategories;

  /// No description provided for @factRelationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get factRelationship;

  /// No description provided for @factRelationships.
  ///
  /// In en, this message translates to:
  /// **'Relationships'**
  String get factRelationships;

  /// No description provided for @factAdditionalTags.
  ///
  /// In en, this message translates to:
  /// **'Additional Tags'**
  String get factAdditionalTags;

  /// No description provided for @factGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get factGenres;

  /// No description provided for @factForumTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get factForumTags;

  /// No description provided for @factWords.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get factWords;

  /// No description provided for @wordsNumber.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String wordsNumber(int count);

  /// No description provided for @statsWords.
  ///
  /// In en, this message translates to:
  /// **'Words: {count}'**
  String statsWords(int count);

  /// No description provided for @statsChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters: {mark}'**
  String statsChapters(String mark);

  /// No description provided for @cardBy.
  ///
  /// In en, this message translates to:
  /// **'by {names}'**
  String cardBy(String names);

  /// No description provided for @factWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get factWarnings;

  /// No description provided for @factLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get factLanguage;

  /// No description provided for @factChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get factChapters;

  /// No description provided for @factFirstPosted.
  ///
  /// In en, this message translates to:
  /// **'First posted'**
  String get factFirstPosted;

  /// No description provided for @factLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get factLastUpdated;

  /// No description provided for @foundAlsoBecause.
  ///
  /// In en, this message translates to:
  /// **'Also suggested because'**
  String get foundAlsoBecause;

  /// No description provided for @foundSummaryOwn.
  ///
  /// In en, this message translates to:
  /// **'The summary is the author\'s own, as posted.'**
  String get foundSummaryOwn;

  /// No description provided for @foundNoSummary.
  ///
  /// In en, this message translates to:
  /// **'No summary seen yet.'**
  String get foundNoSummary;

  /// No description provided for @steeringTitle.
  ///
  /// In en, this message translates to:
  /// **'What steers your suggestions{count, plural, =0{} =1{ (1 choice)} other{ ({count} choices)}}'**
  String steeringTitle(int count);

  /// No description provided for @steeringOnly.
  ///
  /// In en, this message translates to:
  /// **'{signal} (only its {aspects})'**
  String steeringOnly(String signal, String aspects);

  /// No description provided for @discoverSuggestions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 suggestion} other{{count} suggestions}}'**
  String discoverSuggestions(int count);

  /// No description provided for @discoverUnhoarded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unhoarded fic} other{{count} unhoarded fics}}'**
  String discoverUnhoarded(int count);

  /// No description provided for @discoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this list: {why}'**
  String discoverFailed(String why);

  /// No description provided for @discoverFailedMore.
  ///
  /// In en, this message translates to:
  /// **'Could not load more: {why}'**
  String discoverFailedMore(String why);

  /// No description provided for @discoverEmptyYou.
  ///
  /// In en, this message translates to:
  /// **'Nothing to suggest yet. Suggestions are chosen from fics this server has seen ({count, plural, =1{1 fic} other{{count} fics}} so far) that share something with your shelves. It learns about more fics as you browse with the browser script.'**
  String discoverEmptyYou(int count);

  /// No description provided for @browseFandomCount.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count})'**
  String browseFandomCount(String name, int count);

  /// No description provided for @browseHave.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 match is} other{{count} matches are}} already in your hoard.'**
  String browseHave(int count);

  /// No description provided for @browseSearchIn.
  ///
  /// In en, this message translates to:
  /// **'Search in'**
  String get browseSearchIn;

  /// No description provided for @placeServer.
  ///
  /// In en, this message translates to:
  /// **'Your server'**
  String get placeServer;

  /// No description provided for @browseFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get browseFoundTitle;

  /// No description provided for @browseNewestTitle.
  ///
  /// In en, this message translates to:
  /// **'Newest updates'**
  String get browseNewestTitle;

  /// No description provided for @browseTrouble.
  ///
  /// In en, this message translates to:
  /// **'{server, select, yes{{sites, plural, =0{your server had trouble} =1{your server and 1 site had trouble} other{your server and {sites} sites had trouble}}} other{{sites, plural, =1{1 site had trouble} other{{sites} sites had trouble}}}}'**
  String browseTrouble(int sites, String server);

  /// No description provided for @browseNotAsked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 site not asked} other{{count} sites not asked}}'**
  String browseNotAsked(int count);

  /// No description provided for @browseFoundCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing shown yet} =1{1 fic} other{{count} fics}}'**
  String browseFoundCount(int count);

  /// No description provided for @placeLooking.
  ///
  /// In en, this message translates to:
  /// **'{place}: looking…'**
  String placeLooking(String place);

  /// No description provided for @placeSoFar.
  ///
  /// In en, this message translates to:
  /// **'{place}: {count, plural, =1{1 fic so far} other{{count} fics so far}}'**
  String placeSoFar(String place, int count);

  /// No description provided for @placeAll.
  ///
  /// In en, this message translates to:
  /// **'{place}: {count, plural, =0{nothing} =1{1 fic, all it has} other{{count} fics, all it has}}'**
  String placeAll(String place, int count);

  /// No description provided for @placeListedNothing.
  ///
  /// In en, this message translates to:
  /// **'{place} listed nothing for this, or wants something first.'**
  String placeListedNothing(String place);

  /// No description provided for @placeTooOften.
  ///
  /// In en, this message translates to:
  /// **'{place} says it is being asked too often. Try again in a few minutes.'**
  String placeTooOften(String place);

  /// No description provided for @placeNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'{place} did not answer.'**
  String placeNoAnswer(String place);

  /// No description provided for @placeFailed.
  ///
  /// In en, this message translates to:
  /// **'{place} could not be asked: {why}'**
  String placeFailed(String place, String why);

  /// No description provided for @placeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open {place}’s search'**
  String placeOpen(String place);

  /// No description provided for @placeRetry.
  ///
  /// In en, this message translates to:
  /// **'Ask {place} again'**
  String placeRetry(String place);

  /// No description provided for @browseShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get browseShowMore;

  /// No description provided for @foundHoardItFor.
  ///
  /// In en, this message translates to:
  /// **'Hoard it: {title}'**
  String foundHoardItFor(String title);

  /// No description provided for @foundHoarded.
  ///
  /// In en, this message translates to:
  /// **'Hoarded: {shelf}'**
  String foundHoarded(String shelf);

  /// No description provided for @foundMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String foundMore(int count);

  /// No description provided for @foundWhy.
  ///
  /// In en, this message translates to:
  /// **'Shares {shared} with {because}.'**
  String foundWhy(String shared, String because);

  /// No description provided for @foundWhyExplicit.
  ///
  /// In en, this message translates to:
  /// **'You chose \"more like this\" on {because}: this shares {shared}.'**
  String foundWhyExplicit(String because, String shared);

  /// No description provided for @whyPairing.
  ///
  /// In en, this message translates to:
  /// **'the pairing {tag}'**
  String whyPairing(String tag);

  /// No description provided for @whyFandom.
  ///
  /// In en, this message translates to:
  /// **'the fandom {tag}'**
  String whyFandom(String tag);

  /// No description provided for @whyAuthor.
  ///
  /// In en, this message translates to:
  /// **'the author {tag}'**
  String whyAuthor(String tag);

  /// No description provided for @whyTag.
  ///
  /// In en, this message translates to:
  /// **'the tag {tag}'**
  String whyTag(String tag);

  /// No description provided for @whyCharacter.
  ///
  /// In en, this message translates to:
  /// **'the character {tag}'**
  String whyCharacter(String tag);

  /// No description provided for @listAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String listAnd(String first, String last);

  /// No description provided for @foundDetailsMore.
  ///
  /// In en, this message translates to:
  /// **'Show details, +{count} more'**
  String foundDetailsMore(int count);

  /// No description provided for @chaptersOf.
  ///
  /// In en, this message translates to:
  /// **'{posted} of {planned}'**
  String chaptersOf(int posted, int planned);

  /// No description provided for @chaptersNotAnnounced.
  ///
  /// In en, this message translates to:
  /// **'{posted} so far, total not announced'**
  String chaptersNotAnnounced(int posted);

  /// No description provided for @foundOpenOn.
  ///
  /// In en, this message translates to:
  /// **'Open the fic on {site}'**
  String foundOpenOn(String site);

  /// No description provided for @looking.
  ///
  /// In en, this message translates to:
  /// **'Looking…'**
  String get looking;

  /// No description provided for @accountHereOnly.
  ///
  /// In en, this message translates to:
  /// **'Signed in here only.'**
  String get accountHereOnly;

  /// No description provided for @accountSignOutElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere else'**
  String get accountSignOutElsewhere;

  /// No description provided for @readingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your reading'**
  String get readingTitle;

  /// No description provided for @readingHelp.
  ///
  /// In en, this message translates to:
  /// **'Fics finished, chapters and words: by month, fandom, pairing and tag.'**
  String get readingHelp;

  /// No description provided for @readingOpen.
  ///
  /// In en, this message translates to:
  /// **'See your reading in numbers'**
  String get readingOpen;

  /// No description provided for @readingSince.
  ///
  /// In en, this message translates to:
  /// **'Counted from what this server has written down since {date}, when your account was made. Only you can see it.'**
  String readingSince(String date);

  /// No description provided for @readingNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Could not count your reading: {why}'**
  String readingNotLoaded(String why);

  /// No description provided for @readingServerTooOld.
  ///
  /// In en, this message translates to:
  /// **'Your server cannot do this yet: it needs a newer version of Fic Hoard.'**
  String get readingServerTooOld;

  /// No description provided for @readingNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing read yet'**
  String get readingNothingTitle;

  /// No description provided for @readingNothing.
  ///
  /// In en, this message translates to:
  /// **'Mark a chapter read, here, in your browser or on your e-reader, and it is counted from then on.'**
  String get readingNothing;

  /// No description provided for @readingGoToHoard.
  ///
  /// In en, this message translates to:
  /// **'Go to your hoard'**
  String get readingGoToHoard;

  /// No description provided for @readingInAll.
  ///
  /// In en, this message translates to:
  /// **'In all'**
  String get readingInAll;

  /// No description provided for @readingFinished.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No fic finished yet} =1{1 fic finished} other{{count} fics finished}}'**
  String readingFinished(int count);

  /// No description provided for @readingFinishedWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic finished ({words} words)} other{{count} fics finished ({words} words)}}'**
  String readingFinishedWords(int count, int words);

  /// No description provided for @readingChapters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No chapter marked read} =1{1 chapter read} other{{count} chapters read}}'**
  String readingChapters(int count);

  /// No description provided for @readingWords.
  ///
  /// In en, this message translates to:
  /// **'{count} words in the fics finished'**
  String readingWords(int count);

  /// No description provided for @readingLongest.
  ///
  /// In en, this message translates to:
  /// **'The longest: {title}, {words} words'**
  String readingLongest(String title, int words);

  /// No description provided for @readingByMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get readingByMonth;

  /// No description provided for @readingMonths.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String readingMonths(String first, String last);

  /// No description provided for @readingNoMonth.
  ///
  /// In en, this message translates to:
  /// **'Month not known'**
  String get readingNoMonth;

  /// No description provided for @readingNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing marked read'**
  String get readingNone;

  /// No description provided for @readingByFandom.
  ///
  /// In en, this message translates to:
  /// **'By fandom'**
  String get readingByFandom;

  /// No description provided for @readingByFandomHelp.
  ///
  /// In en, this message translates to:
  /// **'A fic with more than one is counted under each. So with pairings and tags.'**
  String get readingByFandomHelp;

  /// No description provided for @readingByPairing.
  ///
  /// In en, this message translates to:
  /// **'By pairing'**
  String get readingByPairing;

  /// No description provided for @readingByTag.
  ///
  /// In en, this message translates to:
  /// **'By tag'**
  String get readingByTag;

  /// No description provided for @readingShowAll.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, month{Show every month} fandom{Show all {count} fandoms} pairing{Show all {count} pairings} other{Show all {count} tags}}'**
  String readingShowAll(String kind, int count);

  /// No description provided for @readingShowFewer.
  ///
  /// In en, this message translates to:
  /// **'Show fewer {kind, select, month{months} fandom{fandoms} pairing{pairings} other{tags}}'**
  String readingShowFewer(String kind);

  /// No description provided for @readingLeftOut.
  ///
  /// In en, this message translates to:
  /// **'How it is counted'**
  String get readingLeftOut;

  /// No description provided for @readingWhen.
  ///
  /// In en, this message translates to:
  /// **'A chapter counts in the month it was marked read. A chapter read again counts again.'**
  String get readingWhen;

  /// No description provided for @readingWordsHow.
  ///
  /// In en, this message translates to:
  /// **'Words are those of finished fics only. While you read, chapters are written down, not words.'**
  String get readingWordsHow;

  /// No description provided for @readingByHand.
  ///
  /// In en, this message translates to:
  /// **'A fic you move to Finished yourself counts as finished. Chapters of it that were never marked read are not counted.'**
  String get readingByHand;

  /// No description provided for @readingUnhoarded.
  ///
  /// In en, this message translates to:
  /// **'A fic you unhoard is no longer counted. One you go back to is not counted as finished until you finish it again.'**
  String get readingUnhoarded;

  /// No description provided for @readingUndated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic was already finished when you hoarded it. When you read it is not known, so it stands under \"Month not known\".} other{{count} fics were already finished when you hoarded them. When you read them is not known, so they stand under \"Month not known\".}}'**
  String readingUndated(int count);

  /// No description provided for @readingImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter you had read before an import is not counted.} other{{count} chapters you had read before an import are not counted.}}'**
  String readingImported(int count);

  /// No description provided for @readingUnmeasured.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The length of 1 finished fic is not known, so its words are missing.} other{The length of {count} finished fics is not known, so their words are missing.}}'**
  String readingUnmeasured(int count);

  /// No description provided for @runningTitle.
  ///
  /// In en, this message translates to:
  /// **'Running this server'**
  String get runningTitle;

  /// No description provided for @runningHelp.
  ///
  /// In en, this message translates to:
  /// **'See who has an account, suspend or delete accounts, and withdraw access someone has given.'**
  String get runningHelp;

  /// No description provided for @runningManage.
  ///
  /// In en, this message translates to:
  /// **'Manage people'**
  String get runningManage;

  /// No description provided for @scriptTitle.
  ///
  /// In en, this message translates to:
  /// **'Track reading in your browser'**
  String get scriptTitle;

  /// No description provided for @scriptHelp.
  ///
  /// In en, this message translates to:
  /// **'The Fic Hoard browser script marks chapters read as you finish them, and shows your shelves in the lists of fics on {sites}, with a button to add any fic.'**
  String scriptHelp(String sites);

  /// No description provided for @scriptStep1.
  ///
  /// In en, this message translates to:
  /// **'1. Install a userscript manager in your browser, such as Violentmonkey or Tampermonkey. In Chrome it also needs your permission to run scripts: on Chrome\'s Extensions page, open the manager\'s Details and turn on \"Allow User Scripts\".'**
  String get scriptStep1;

  /// No description provided for @scriptStep2.
  ///
  /// In en, this message translates to:
  /// **'2. Install the Fic Hoard script in that browser.'**
  String get scriptStep2;

  /// No description provided for @scriptInstall.
  ///
  /// In en, this message translates to:
  /// **'Install the Fic Hoard script'**
  String get scriptInstall;

  /// No description provided for @scriptStep3.
  ///
  /// In en, this message translates to:
  /// **'3. Create a connection code here, open any fic page, choose Connect in the Fic Hoard panel, and paste it.'**
  String get scriptStep3;

  /// No description provided for @codeShown.
  ///
  /// In en, this message translates to:
  /// **'Your connection code. It is not shown again.'**
  String get codeShown;

  /// No description provided for @codeBox.
  ///
  /// In en, this message translates to:
  /// **'Connection code'**
  String get codeBox;

  /// No description provided for @codeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get codeCopy;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get codeCopied;

  /// No description provided for @codeCreate.
  ///
  /// In en, this message translates to:
  /// **'Create connection code'**
  String get codeCreate;

  /// No description provided for @codeCreateAnother.
  ///
  /// In en, this message translates to:
  /// **'Create another code'**
  String get codeCreateAnother;

  /// No description provided for @copyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy. Select it and copy it by hand.'**
  String get copyFailed;

  /// No description provided for @tokensTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices and bridges'**
  String get tokensTitle;

  /// No description provided for @tokensHelp.
  ///
  /// In en, this message translates to:
  /// **'A device token is a long password made for one device or program, such as an e-reader bridge, so that it can report your reading. It works in your hoard only: it cannot change your account. Each can be removed without affecting the others.'**
  String get tokensHelp;

  /// No description provided for @tokenCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy token'**
  String get tokenCopy;

  /// No description provided for @tokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Token copied.'**
  String get tokenCopied;

  /// No description provided for @tokenName.
  ///
  /// In en, this message translates to:
  /// **'Name for a new token'**
  String get tokenName;

  /// No description provided for @tokenNameHint.
  ///
  /// In en, this message translates to:
  /// **'Kobo bridge'**
  String get tokenNameHint;

  /// No description provided for @tokenNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Give the token a name first.'**
  String get tokenNameEmpty;

  /// No description provided for @tokenCreate.
  ///
  /// In en, this message translates to:
  /// **'Create token'**
  String get tokenCreate;

  /// No description provided for @tokenNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'Never used'**
  String get tokenNeverUsed;

  /// No description provided for @tokenRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove token'**
  String get tokenRemove;

  /// No description provided for @tokenRemoved.
  ///
  /// In en, this message translates to:
  /// **'Token removed.'**
  String get tokenRemoved;

  /// No description provided for @invitesTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite people'**
  String get invitesTitle;

  /// No description provided for @invitesByInvite.
  ///
  /// In en, this message translates to:
  /// **'This server takes new accounts by invite only. Each invite works once.'**
  String get invitesByInvite;

  /// No description provided for @invitesOpen.
  ///
  /// In en, this message translates to:
  /// **'Invites are only needed while sign-up is by invite. Right now anyone can make an account here.'**
  String get invitesOpen;

  /// No description provided for @invitesClosed.
  ///
  /// In en, this message translates to:
  /// **'Invites are only needed while sign-up is by invite. Right now this server takes no new accounts.'**
  String get invitesClosed;

  /// No description provided for @invitesAnswer.
  ///
  /// In en, this message translates to:
  /// **'You answer for the people you invite: if you are removed for misuse, they can be too.'**
  String get invitesAnswer;

  /// No description provided for @inviteShown.
  ///
  /// In en, this message translates to:
  /// **'Send this link. It is not shown again.'**
  String get inviteShown;

  /// No description provided for @inviteBox.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get inviteBox;

  /// No description provided for @inviteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get inviteCopy;

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied.'**
  String get inviteCopied;

  /// No description provided for @inviteNote.
  ///
  /// In en, this message translates to:
  /// **'Who is it for? (optional)'**
  String get inviteNote;

  /// No description provided for @inviteNoteHint.
  ///
  /// In en, this message translates to:
  /// **'A friend'**
  String get inviteNoteHint;

  /// No description provided for @inviteNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'A reminder for you. The people who run this server can see it too.'**
  String get inviteNoteHelp;

  /// No description provided for @inviteCreate.
  ///
  /// In en, this message translates to:
  /// **'Create invite'**
  String get inviteCreate;

  /// No description provided for @inviteNoNote.
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get inviteNoNote;

  /// No description provided for @inviteUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get inviteUsed;

  /// No description provided for @inviteUnused.
  ///
  /// In en, this message translates to:
  /// **'Not used yet'**
  String get inviteUnused;

  /// No description provided for @inviteWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw invite'**
  String get inviteWithdraw;

  /// No description provided for @inviteWithdrawAsk.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this invite? A link already sent stops working.'**
  String get inviteWithdrawAsk;

  /// No description provided for @inviteWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Invite withdrawn.'**
  String get inviteWithdrawn;

  /// No description provided for @passwordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordTitle;

  /// No description provided for @passwordCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get passwordCurrent;

  /// No description provided for @passwordNew.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get passwordNew;

  /// No description provided for @passwordNewHelp.
  ///
  /// In en, this message translates to:
  /// **'10 or more characters.'**
  String get passwordNewHelp;

  /// No description provided for @passwordNote.
  ///
  /// In en, this message translates to:
  /// **'Every other browser or app signed in to your account is signed out.'**
  String get passwordNote;

  /// No description provided for @passwordWithdrawTokens.
  ///
  /// In en, this message translates to:
  /// **'Also withdraw device tokens'**
  String get passwordWithdrawTokens;

  /// No description provided for @passwordWithdrawTokensHelp.
  ///
  /// In en, this message translates to:
  /// **'Anything using one, such as a bridge for an e-reader, stops until you make it a new token. Untick to keep them working.'**
  String get passwordWithdrawTokensHelp;

  /// No description provided for @passwordTokensWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 device token withdrawn: make a new one for anything that should keep reporting.} other{{count} device tokens withdrawn: make new ones for anything that should keep reporting.}}'**
  String passwordTokensWithdrawn(int count);

  /// No description provided for @passwordChange.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChange;

  /// No description provided for @passwordBothNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password and a new one.'**
  String get passwordBothNeeded;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'A password needs 10 or more characters.'**
  String get passwordTooShort;

  /// No description provided for @dataTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get dataTitle;

  /// No description provided for @dataHelp.
  ///
  /// In en, this message translates to:
  /// **'Everything this server holds about you, as one file.'**
  String get dataHelp;

  /// No description provided for @dataHelpNoSave.
  ///
  /// In en, this message translates to:
  /// **'Everything this server holds about you, as one file. To download it, open your server in a browser: this app cannot save files.'**
  String get dataHelpNoSave;

  /// No description provided for @dataDownload.
  ///
  /// In en, this message translates to:
  /// **'Download my data'**
  String get dataDownload;

  /// No description provided for @dataSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get dataSaved;

  /// No description provided for @dataNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved there. Choose another place.'**
  String get dataNotSaved;

  /// No description provided for @privacyRead.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy page'**
  String get privacyRead;

  /// No description provided for @thisAppTitle.
  ///
  /// In en, this message translates to:
  /// **'This app'**
  String get thisAppTitle;

  /// No description provided for @thisAppChange.
  ///
  /// In en, this message translates to:
  /// **'Use another server'**
  String get thisAppChange;

  /// No description provided for @thisAppChangeAsk.
  ///
  /// In en, this message translates to:
  /// **'Disconnect this app from this server and choose another? Your account here is not affected.'**
  String get thisAppChangeAsk;

  /// No description provided for @thisAppChangeYes.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get thisAppChangeYes;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteTitle;

  /// No description provided for @deleteHelp.
  ///
  /// In en, this message translates to:
  /// **'Removes your account, hoard and reading log from this server. This cannot be undone.'**
  String get deleteHelp;

  /// No description provided for @deleteAdmin.
  ///
  /// In en, this message translates to:
  /// **'Your account helps run this server, so it cannot be deleted here: take it off the server\'s admin list first.'**
  String get deleteAdmin;

  /// No description provided for @deleteMine.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteMine;

  /// No description provided for @deleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAsk;

  /// No description provided for @deleteAskHelp.
  ///
  /// In en, this message translates to:
  /// **'Your account, hoard and reading log are removed from this server. This cannot be undone.'**
  String get deleteAskHelp;

  /// No description provided for @deletePassword.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get deletePassword;

  /// No description provided for @deletePasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your password first.'**
  String get deletePasswordEmpty;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get deleted;

  /// No description provided for @peopleTitle.
  ///
  /// In en, this message translates to:
  /// **'People on this server'**
  String get peopleTitle;

  /// No description provided for @personYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get personYou;

  /// No description provided for @personRuns.
  ///
  /// In en, this message translates to:
  /// **'Runs this server'**
  String get personRuns;

  /// No description provided for @personSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get personSuspended;

  /// No description provided for @personNotActive.
  ///
  /// In en, this message translates to:
  /// **'not active yet'**
  String get personNotActive;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// No description provided for @privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'This page describes what this Fic Hoard server keeps about you. It keeps as little as the features need.'**
  String get privacyIntro;

  /// No description provided for @privacyKept.
  ///
  /// In en, this message translates to:
  /// **'What is kept'**
  String get privacyKept;

  /// No description provided for @privacyKeptAccount.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get privacyKeptAccount;

  /// No description provided for @privacyKeptAccountText.
  ///
  /// In en, this message translates to:
  /// **'A username and a scrambled form of your password that cannot be turned back into the password. An email address only if you choose to give one. Who invited you, if you joined by invite.'**
  String get privacyKeptAccountText;

  /// No description provided for @privacyKeptInvites.
  ///
  /// In en, this message translates to:
  /// **'Invites you make'**
  String get privacyKeptInvites;

  /// No description provided for @privacyKeptInvitesText.
  ///
  /// In en, this message translates to:
  /// **'When you made each one, the reminder you wrote on it if any, and who used it.'**
  String get privacyKeptInvitesText;

  /// No description provided for @privacyKeptHoard.
  ///
  /// In en, this message translates to:
  /// **'Your hoard'**
  String get privacyKeptHoard;

  /// No description provided for @privacyKeptHoardText.
  ///
  /// In en, this message translates to:
  /// **'For each fic on your shelves: its shelf, the chapter you have reached and, when an app has said, how far you are into the next one, the dates you added, started and finished it, and your own rating and note.'**
  String get privacyKeptHoardText;

  /// No description provided for @privacyKeptLog.
  ///
  /// In en, this message translates to:
  /// **'Your reading log'**
  String get privacyKeptLog;

  /// No description provided for @privacyKeptLogText.
  ///
  /// In en, this message translates to:
  /// **'When your position in a fic moved, and which app or device reported it.'**
  String get privacyKeptLogText;

  /// No description provided for @privacyKeptSteering.
  ///
  /// In en, this message translates to:
  /// **'What steers your suggestions'**
  String get privacyKeptSteering;

  /// No description provided for @privacyKeptSteeringText.
  ///
  /// In en, this message translates to:
  /// **'Each \"more like this\", \"less like this\" and \"not interested\" you have chosen, and your list of tags never to suggest.'**
  String get privacyKeptSteeringText;

  /// No description provided for @privacyKeptSearches.
  ///
  /// In en, this message translates to:
  /// **'Searches you save'**
  String get privacyKeptSearches;

  /// No description provided for @privacyKeptSearchesText.
  ///
  /// In en, this message translates to:
  /// **'Each search you save in Browse: the name you gave it, its words, filters and order, and which sites it searched.'**
  String get privacyKeptSearchesText;

  /// No description provided for @privacyKeptTokens.
  ///
  /// In en, this message translates to:
  /// **'Sign-ins and device tokens'**
  String get privacyKeptTokens;

  /// No description provided for @privacyKeptTokensText.
  ///
  /// In en, this message translates to:
  /// **'Each place you are signed in, and each device token: its name, when it was made and when it was last used. A sign-in unused for 90 days is removed. For 30 days after you sign in, a scrambled note of the network address you signed in from.'**
  String get privacyKeptTokensText;

  /// No description provided for @privacyNever.
  ///
  /// In en, this message translates to:
  /// **'What is never kept'**
  String get privacyNever;

  /// No description provided for @privacyNeverText.
  ///
  /// In en, this message translates to:
  /// **'Fic text'**
  String get privacyNeverText;

  /// No description provided for @privacyNeverTextText.
  ///
  /// In en, this message translates to:
  /// **'No chapters and no author notes. Only what describes a fic: its title, authors, tags, counts and dates, and the author\'s own summary, with a link back to the site. A fic you download to read offline is kept on your phone alone, never sent here.'**
  String get privacyNeverTextText;

  /// No description provided for @privacyNeverPasswords.
  ///
  /// In en, this message translates to:
  /// **'Passwords for other sites'**
  String get privacyNeverPasswords;

  /// No description provided for @privacyNeverPasswordsText.
  ///
  /// In en, this message translates to:
  /// **'This server never asks for or sees your sign-in for any fic site.'**
  String get privacyNeverPasswordsText;

  /// No description provided for @privacyNeverTracking.
  ///
  /// In en, this message translates to:
  /// **'Tracking'**
  String get privacyNeverTracking;

  /// No description provided for @privacyNeverTrackingText.
  ///
  /// In en, this message translates to:
  /// **'No adverts, no analytics, no third-party scripts. Fic Hoard uses your network address to limit sign-in attempts. After you sign in, it keeps a scrambled note of that address for 30 days, so someone guessing your password cannot lock you out. The web server it runs behind may keep its own logs: that is up to whoever runs this server.'**
  String get privacyNeverTrackingText;

  /// No description provided for @privacyWho.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get privacyWho;

  /// No description provided for @privacyWhoText.
  ///
  /// In en, this message translates to:
  /// **'Only you. Your hoard, ratings and notes are private. Nothing is sold or shared. Details about fics themselves (title, tags, chapter counts) go into a catalogue shared by everyone on this server, without any link to who reads them.'**
  String get privacyWhoText;

  /// No description provided for @privacySmallServer.
  ///
  /// In en, this message translates to:
  /// **'On a server with only a few readers, the catalogue can give you away. The fics you open with the app or the browser script, and those you add by link, go into it whether you hoard them or not, and Discover can show them to the others. With few readers, they may guess which were yours. Those fics stay in the catalogue after you delete your account. Browse also tells this server which characters and languages a FanFiction.Net fandom\'s page offers when it reads that page, so the others may guess which fandoms you browsed there.'**
  String get privacySmallServer;

  /// No description provided for @privacyChecks.
  ///
  /// In en, this message translates to:
  /// **'When your phone checks for new chapters'**
  String get privacyChecks;

  /// No description provided for @privacyChecksAsks.
  ///
  /// In en, this message translates to:
  /// **'In the Android app you can have your phone check your fics. It is off until you turn it on, on each phone. The phone then asks each fic\'s own site for its page: the unfinished fics on Reading and To read, each about once a day, or once a week after six months with nothing new. The site sees what it sees when you open the fic in the app: your phone\'s network address and, if you signed in there in the app, that it is you.'**
  String get privacyChecksAsks;

  /// No description provided for @privacyChecksServer.
  ///
  /// In en, this message translates to:
  /// **'At each check your phone asks this server for your hoard and tells it what each page says: title, tags, counts and dates, as when you open a fic. It counts as using your sign-in, so you show as active on that day.'**
  String get privacyChecksServer;

  /// No description provided for @privacyChecksPhone.
  ///
  /// In en, this message translates to:
  /// **'What you have been told of, and when each page was asked for, is kept on your phone alone and goes when you sign out. The notification is made on your phone, passes through nobody else\'s service, and is not shown while the phone is locked.'**
  String get privacyChecksPhone;

  /// No description provided for @privacyRunners.
  ///
  /// In en, this message translates to:
  /// **'What the people running this server can see and do'**
  String get privacyRunners;

  /// No description provided for @privacyRunnersText.
  ///
  /// In en, this message translates to:
  /// **'Their screen shows your username, when you joined and were last active, who invited you, and the invites you have made with the reminders you wrote on them. It does not show your hoard, ratings or notes. They can sign you out, suspend your account, or delete it with everything in it.'**
  String get privacyRunnersText;

  /// No description provided for @privacyRunnersTrust.
  ///
  /// In en, this message translates to:
  /// **'Whoever runs a server also controls the computer it is on. Use a server run by someone you trust, or run your own.'**
  String get privacyRunnersTrust;

  /// No description provided for @privacyControls.
  ///
  /// In en, this message translates to:
  /// **'Your controls'**
  String get privacyControls;

  /// No description provided for @privacyControlsText.
  ///
  /// In en, this message translates to:
  /// **'On the Account screen you can change your password, sign out everywhere else, download everything held about you, and delete your account, which removes your hoard and reading log from this server.'**
  String get privacyControlsText;

  /// No description provided for @privacyContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContact;

  /// No description provided for @privacyContactOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the contact address'**
  String get privacyContactOpen;

  /// No description provided for @privacyFoot.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard is free, open-source software. Each server is run independently.'**
  String get privacyFoot;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {username}'**
  String accountSignedIn(String username);

  /// No description provided for @accountElsewhere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Also signed in on 1 other browser or app} other{Also signed in on {count} other browsers or apps}}. A sign-in nobody uses for 90 days ends by itself.'**
  String accountElsewhere(int count);

  /// No description provided for @accountSignedOutElsewhere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{You are not signed in anywhere else.} =1{Signed out of 1 other browser or app.} other{Signed out of {count} other browsers or apps.}}'**
  String accountSignedOutElsewhere(int count);

  /// No description provided for @accountNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Could not load your account: {why}'**
  String accountNotLoaded(String why);

  /// No description provided for @tokenShown.
  ///
  /// In en, this message translates to:
  /// **'Copy the token for \"{name}\" now. It is not shown again.'**
  String tokenShown(String name);

  /// No description provided for @tokenBox.
  ///
  /// In en, this message translates to:
  /// **'Token for \"{name}\"'**
  String tokenBox(String name);

  /// No description provided for @tokenLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used {day}'**
  String tokenLastUsed(String day);

  /// No description provided for @tokenRemoveFor.
  ///
  /// In en, this message translates to:
  /// **'Remove token: {name}'**
  String tokenRemoveFor(String name);

  /// No description provided for @tokenRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove the token \"{name}\"? The device using it will stop syncing.'**
  String tokenRemoveAsk(String name);

  /// No description provided for @invitesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{You have used all your invites. Withdrawing one nobody has used gives it back.} =1{You can make 1 more invite.} other{You can make {count} more invites.}}'**
  String invitesLeft(int count);

  /// No description provided for @inviteCodeAlone.
  ///
  /// In en, this message translates to:
  /// **'Or the code by itself: {code}'**
  String inviteCodeAlone(String code);

  /// No description provided for @inviteUsedBy.
  ///
  /// In en, this message translates to:
  /// **'Used by {name}'**
  String inviteUsedBy(String name);

  /// No description provided for @inviteMade.
  ///
  /// In en, this message translates to:
  /// **'made {day}'**
  String inviteMade(String day);

  /// No description provided for @inviteBy.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String inviteBy(String name);

  /// No description provided for @inviteWithdrawFor.
  ///
  /// In en, this message translates to:
  /// **'Withdraw invite: {note}'**
  String inviteWithdrawFor(String note);

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Password changed.} =1{Password changed. Signed out of 1 other browser or app.} other{Password changed. Signed out of {count} other browsers or apps.}}'**
  String passwordChanged(int count);

  /// No description provided for @thisAppVersionAndroid.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard for Android {version}, connected to {server}.'**
  String thisAppVersionAndroid(String version, String server);

  /// No description provided for @thisAppVersion.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard {version}, connected to {server}.'**
  String thisAppVersion(String version, String server);

  /// No description provided for @thisAppReader.
  ///
  /// In en, this message translates to:
  /// **'Fics open inside the app as their text alone, in colours and type you choose, and your place is kept as you read. The text goes from its site to your screen and nowhere else; a fic you download to read offline is kept on this phone alone. Your sign-in for a fic site stays between you and that site: Fic Hoard never sees it. Fic Hoard is unofficial: it is not connected to Archive of Our Own, FanFiction.Net, SpaceBattles or Sufficient Velocity.'**
  String get thisAppReader;

  /// No description provided for @homeEmptyShare.
  ///
  /// In en, this message translates to:
  /// **'From a browser or another app: use Share on any fic page, and choose \"Add to Fic Hoard\".'**
  String get homeEmptyShare;

  /// No description provided for @thisAppConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {server}.'**
  String thisAppConnected(String server);

  /// No description provided for @peopleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account} other{{count} accounts}}. You see account facts only: never anyone\'s hoard, ratings or notes.'**
  String peopleCount(int count);

  /// No description provided for @peopleNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Could not load the list: {why}'**
  String peopleNotLoaded(String why);

  /// No description provided for @personJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined {day}'**
  String personJoined(String day);

  /// No description provided for @personLastActive.
  ///
  /// In en, this message translates to:
  /// **'last active {day}'**
  String personLastActive(String day);

  /// No description provided for @personInvitedBy.
  ///
  /// In en, this message translates to:
  /// **'invited by {name}'**
  String personInvitedBy(String name);

  /// No description provided for @personInvited.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{has invited 1 person} other{has invited {count} people}}, directly or through them'**
  String personInvited(int count);

  /// No description provided for @personManage.
  ///
  /// In en, this message translates to:
  /// **'Manage {name}'**
  String personManage(String name);

  /// No description provided for @personSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign {name} out everywhere'**
  String personSignOut(String name);

  /// No description provided for @personSignOutAsk.
  ///
  /// In en, this message translates to:
  /// **'Sign {name} out of every browser and device? They can sign in again with their password.'**
  String personSignOutAsk(String name);

  /// No description provided for @personSignOutYes.
  ///
  /// In en, this message translates to:
  /// **'Sign {name} out'**
  String personSignOutYes(String name);

  /// No description provided for @personSignedOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Signed {name} out of 1 place.} other{Signed {name} out of {count} places.}}'**
  String personSignedOut(String name, int count);

  /// No description provided for @personSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend {name}'**
  String personSuspend(String name);

  /// No description provided for @personSuspendAsk.
  ///
  /// In en, this message translates to:
  /// **'Suspend {name}? They are signed out everywhere and cannot sign in until you lift it. Invites they have not handed out are withdrawn. Nothing else of theirs is deleted.'**
  String personSuspendAsk(String name);

  /// No description provided for @personSuspendedSaid.
  ///
  /// In en, this message translates to:
  /// **'{name} is suspended.'**
  String personSuspendedSaid(String name);

  /// No description provided for @personLift.
  ///
  /// In en, this message translates to:
  /// **'Lift {name}\'s suspension'**
  String personLift(String name);

  /// No description provided for @personLifted.
  ///
  /// In en, this message translates to:
  /// **'{name} can sign in again.'**
  String personLifted(String name);

  /// No description provided for @personDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}\'s account'**
  String personDelete(String name);

  /// No description provided for @personDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}\'s account? Their hoard, reading log and unused invites are erased. This cannot be undone.'**
  String personDeleteAsk(String name);

  /// No description provided for @personDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} has been deleted.'**
  String personDeleted(String name);

  /// No description provided for @personDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} and the {count, plural, =1{1 person} other{{count} people}} they invited'**
  String personDeleteAll(String name, int count);

  /// No description provided for @personDeleteAllAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} AND the {count, plural, =1{1 person} other{{count} people}} they invited (directly or through others)? All of their data is erased. This cannot be undone.'**
  String personDeleteAllAsk(String name, int count);

  /// No description provided for @privacyContactText.
  ///
  /// In en, this message translates to:
  /// **'The person running this server can be reached at: {contact}'**
  String privacyContactText(String contact);

  /// No description provided for @privacyBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Go back to sign in'**
  String get privacyBackToSignIn;

  /// No description provided for @shareNothing.
  ///
  /// In en, this message translates to:
  /// **'There was no fic link in what was shared.'**
  String get shareNothing;

  /// No description provided for @noticeSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out.'**
  String get noticeSignedOut;

  /// No description provided for @noticeSignedOutUntoldBrowser.
  ///
  /// In en, this message translates to:
  /// **'Signed out of this browser. The server could not be told: use \"Sign out everywhere else\" from another sign-in to be sure.'**
  String get noticeSignedOutUntoldBrowser;

  /// No description provided for @noticeSignedOutUntoldApp.
  ///
  /// In en, this message translates to:
  /// **'Signed out of this app. The server could not be told: use \"Sign out everywhere else\" from another sign-in to be sure.'**
  String get noticeSignedOutUntoldApp;

  /// No description provided for @unreachableSignOutBrowser.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this browser instead'**
  String get unreachableSignOutBrowser;

  /// No description provided for @unreachableSignOutApp.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this app instead'**
  String get unreachableSignOutApp;

  /// No description provided for @unreachableSignOutAsk.
  ///
  /// In en, this message translates to:
  /// **'Sign out without the server?'**
  String get unreachableSignOutAsk;

  /// No description provided for @unreachableSignOutDownloads.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The fic downloaded to this phone is deleted.} other{The {count} fics downloaded to this phone are deleted.}}'**
  String unreachableSignOutDownloads(int count);

  /// No description provided for @unreachableSignOutUntold.
  ///
  /// In en, this message translates to:
  /// **'Reading done here that the server has not heard of yet is lost.'**
  String get unreachableSignOutUntold;

  /// No description provided for @unreachableSignOutYes.
  ///
  /// In en, this message translates to:
  /// **'Sign out anyway'**
  String get unreachableSignOutYes;

  /// No description provided for @accountSignOutAsk.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get accountSignOutAsk;

  /// No description provided for @noticeUntoldKept.
  ///
  /// In en, this message translates to:
  /// **'What you read on this phone without the server is still here. It is told to the server when you sign in again.'**
  String get noticeUntoldKept;

  /// No description provided for @pageTitle.
  ///
  /// In en, this message translates to:
  /// **'{page} · Fic Hoard'**
  String pageTitle(String page);

  /// No description provided for @titleBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse · Discover'**
  String get titleBrowse;

  /// No description provided for @titlePeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get titlePeople;

  /// No description provided for @homeEmptyInstall.
  ///
  /// In en, this message translates to:
  /// **'On a phone: install this app from your browser menu, then use Share on any fic page.'**
  String get homeEmptyInstall;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Go to Home'**
  String get goHome;

  /// No description provided for @problemServer.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem. Try again in a moment.'**
  String get problemServer;

  /// No description provided for @problemRequest.
  ///
  /// In en, this message translates to:
  /// **'Request failed ({status}).'**
  String problemRequest(int status);

  /// No description provided for @serverChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get serverChecking;

  /// No description provided for @unreachableAnswered.
  ///
  /// In en, this message translates to:
  /// **'{server} answered, but not with what Fic Hoard asked for. Nothing is lost: try again in a moment.'**
  String unreachableAnswered(String server);

  /// No description provided for @personDeletedNames.
  ///
  /// In en, this message translates to:
  /// **'Deleted {names}.'**
  String personDeletedNames(String names);

  /// No description provided for @downloadTitle.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get downloadTitle;

  /// No description provided for @downloadNone.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. Download it to read it where there is no connection.'**
  String get downloadNone;

  /// No description provided for @downloadStart.
  ///
  /// In en, this message translates to:
  /// **'Download for offline reading'**
  String get downloadStart;

  /// No description provided for @downloadAgain.
  ///
  /// In en, this message translates to:
  /// **'Try the download again'**
  String get downloadAgain;

  /// No description provided for @downloadRunning.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {got} of {of} chapters'**
  String downloadRunning(int got, int of);

  /// No description provided for @downloadWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to download, after the fics before it'**
  String get downloadWaiting;

  /// No description provided for @downloadLeftAlone.
  ///
  /// In en, this message translates to:
  /// **'The site says it is being asked too often. The download goes on by itself in a few minutes.'**
  String get downloadLeftAlone;

  /// No description provided for @downloadKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Downloaded: 1 chapter, {day}} other{Downloaded: {count} chapters, {day}}}'**
  String downloadKept(int count, String day);

  /// No description provided for @downloadSiteAsks.
  ///
  /// In en, this message translates to:
  /// **'The site asked something first (to sign in, or to say you are old enough). Open the fic once in the reader and answer it, then try again.'**
  String get downloadSiteAsks;

  /// No description provided for @downloadNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'The site did not answer. Try again when you have a connection.'**
  String get downloadNoAnswer;

  /// No description provided for @downloadNotTheChapter.
  ///
  /// In en, this message translates to:
  /// **'The site showed something other than the next chapter, so the download stopped.'**
  String get downloadNotTheChapter;

  /// No description provided for @downloadNotKept.
  ///
  /// In en, this message translates to:
  /// **'Your phone had no room to keep it.'**
  String get downloadNotKept;

  /// No description provided for @downloadStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the download'**
  String get downloadStop;

  /// No description provided for @downloadRead.
  ///
  /// In en, this message translates to:
  /// **'Read the downloaded copy'**
  String get downloadRead;

  /// No description provided for @downloadUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for new chapters'**
  String get downloadUpdate;

  /// No description provided for @downloadNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Checked at {time}: no new chapters.'**
  String downloadNothingNew(String time);

  /// No description provided for @downloadNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Download the new chapter} other{Download the {count} new chapters}}'**
  String downloadNew(int count);

  /// No description provided for @downloadExport.
  ///
  /// In en, this message translates to:
  /// **'Export as EPUB'**
  String get downloadExport;

  /// No description provided for @downloadRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the download'**
  String get downloadRemove;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as an EPUB.'**
  String get exportSaved;

  /// No description provided for @exportNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The EPUB could not be saved there.'**
  String get exportNotSaved;

  /// No description provided for @exportBroken.
  ///
  /// In en, this message translates to:
  /// **'A chapter of the download could not be read. Remove the download and download it again.'**
  String get exportBroken;

  /// No description provided for @unreachableDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded to this phone'**
  String get unreachableDownloaded;

  /// No description provided for @unreachableDownloadedHelp.
  ///
  /// In en, this message translates to:
  /// **'These open without the server. What you read is told to it when it answers again.'**
  String get unreachableDownloadedHelp;

  /// No description provided for @unreachableRead.
  ///
  /// In en, this message translates to:
  /// **'Read {title}'**
  String unreachableRead(String title);

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline reading'**
  String get offlineTitle;

  /// No description provided for @offlineHelp.
  ///
  /// In en, this message translates to:
  /// **'A fic downloaded to this phone can be read where there is no connection: open it from your hoard as usual. Download one under More on its card. The text is kept only on this phone, never on the server.'**
  String get offlineHelp;

  /// No description provided for @offlineKeepReading.
  ///
  /// In en, this message translates to:
  /// **'Keep my Reading shelf downloaded'**
  String get offlineKeepReading;

  /// No description provided for @offlineKeepReadingHelp.
  ///
  /// In en, this message translates to:
  /// **'Every fic on Reading is downloaded, and its new chapters as they are posted.'**
  String get offlineKeepReadingHelp;

  /// No description provided for @offlineMobile.
  ///
  /// In en, this message translates to:
  /// **'Download over mobile data'**
  String get offlineMobile;

  /// No description provided for @offlineMobileHelp.
  ///
  /// In en, this message translates to:
  /// **'When this is off, your Reading shelf is downloaded on Wi-Fi only. A download you start yourself goes ahead on any connection.'**
  String get offlineMobileHelp;

  /// No description provided for @checksTitle.
  ///
  /// In en, this message translates to:
  /// **'New chapters'**
  String get checksTitle;

  /// No description provided for @checksOn.
  ///
  /// In en, this message translates to:
  /// **'Check my fics for new chapters'**
  String get checksOn;

  /// No description provided for @checksOnHelp.
  ///
  /// In en, this message translates to:
  /// **'Your phone looks by itself, with the app closed, and notifies you of what is new. It reads the page of each unfinished fic on Reading and To read about once a day, or once a week for a fic with nothing new in six months.'**
  String get checksOnHelp;

  /// No description provided for @checksMobile.
  ///
  /// In en, this message translates to:
  /// **'Check for new chapters over mobile data'**
  String get checksMobile;

  /// No description provided for @checksMobileHelp.
  ///
  /// In en, this message translates to:
  /// **'When this is off, fics are checked on Wi-Fi only.'**
  String get checksMobileHelp;

  /// No description provided for @checksNone.
  ///
  /// In en, this message translates to:
  /// **'No check yet. Android chooses the moment, usually within a day.'**
  String get checksNone;

  /// No description provided for @checksLast.
  ///
  /// In en, this message translates to:
  /// **'Last check: {date}, {time}. {read, plural, =0{No fic was read} =1{1 fic read} other{{read} fics read}}{news, plural, =0{, nothing new} =1{; 1 fic has news} other{; {news} fics have news}}.'**
  String checksLast(String date, String time, int read, int news);

  /// No description provided for @checksLastNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Last check: {date}, {time}. Nothing had to be read{news, plural, =0{, nothing new} =1{; 1 fic has news} other{; {news} fics have news}}.'**
  String checksLastNothingDue(String date, String time, int news);

  /// No description provided for @checksOldWebView.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard cannot read your fics\' pages on this phone as it is. It reads a fic site\'s pages with a part of Android called Android System WebView, and this phone has version {has} of it. Version {needs} or newer is needed. Update it, and the next check reads them.'**
  String checksOldWebView(int has, int needs);

  /// No description provided for @checksOldChrome.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard cannot read your fics\' pages on this phone as it is. On this phone it reads a fic site\'s pages with Chrome, and this phone has version {has} of it. Version {needs} or newer is needed. Update Chrome, and the next check reads them.'**
  String checksOldChrome(int has, int needs);

  /// No description provided for @checksUnread.
  ///
  /// In en, this message translates to:
  /// **'{fics, plural, =1{1 fic} other{{fics} fics}} could not be read: the page is gone, or its site did not answer.'**
  String checksUnread(int fics);

  /// No description provided for @checksMuted.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Fic Hoard on this phone. Your fics are still checked: what is new is on Home.'**
  String get checksMuted;

  /// No description provided for @checksMutedOpen.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get checksMutedOpen;

  /// No description provided for @checksAsks.
  ///
  /// In en, this message translates to:
  /// **'{site} asks something only you can answer, such as signing in or showing you are a person. {fics, plural, =1{1 fic} other{{fics} fics}} could not be checked.'**
  String checksAsks(String site, int fics);

  /// No description provided for @checksAsksOpen.
  ///
  /// In en, this message translates to:
  /// **'Answer on {site}'**
  String checksAsksOpen(String site);

  /// No description provided for @noticeTitle.
  ///
  /// In en, this message translates to:
  /// **'{fics, plural, =1{1 fic has news} other{{fics} fics have news}}'**
  String noticeTitle(int fics);

  /// No description provided for @noticeChapters.
  ///
  /// In en, this message translates to:
  /// **'{title}: {chapters, plural, =1{1 new chapter} other{{chapters} new chapters}}'**
  String noticeChapters(String title, int chapters);

  /// No description provided for @noticeChaptersComplete.
  ///
  /// In en, this message translates to:
  /// **'{title}: {chapters, plural, =1{1 new chapter} other{{chapters} new chapters}}, now complete'**
  String noticeChaptersComplete(String title, int chapters);

  /// No description provided for @noticeComplete.
  ///
  /// In en, this message translates to:
  /// **'{title}: now complete'**
  String noticeComplete(String title);

  /// No description provided for @noticeMore.
  ///
  /// In en, this message translates to:
  /// **'and {fics} more'**
  String noticeMore(int fics);

  /// No description provided for @hoardOnTop.
  ///
  /// In en, this message translates to:
  /// **'{fics, plural, =1{New in 1 fic} other{New in {fics} fics}}'**
  String hoardOnTop(int fics);

  /// No description provided for @hoardPutBack.
  ///
  /// In en, this message translates to:
  /// **'Show my usual list'**
  String get hoardPutBack;

  /// No description provided for @hoardTheRest.
  ///
  /// In en, this message translates to:
  /// **'The rest of your hoard'**
  String get hoardTheRest;

  /// No description provided for @readerCopyNoSitePage.
  ///
  /// In en, this message translates to:
  /// **'This is the copy downloaded to your phone. The fic\'s own page on its site needs a connection.'**
  String get readerCopyNoSitePage;

  /// No description provided for @readerNext.
  ///
  /// In en, this message translates to:
  /// **'Go to next chapter'**
  String get readerNext;

  /// No description provided for @readerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Go to previous chapter'**
  String get readerPrevious;

  /// No description provided for @readerUnknownCount.
  ///
  /// In en, this message translates to:
  /// **'?'**
  String get readerUnknownCount;

  /// No description provided for @readerNoteSummary.
  ///
  /// In en, this message translates to:
  /// **'Chapter summary'**
  String get readerNoteSummary;

  /// No description provided for @readerNoteNotes.
  ///
  /// In en, this message translates to:
  /// **'Author\'s notes'**
  String get readerNoteNotes;

  /// No description provided for @readerFold.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get readerFold;

  /// No description provided for @readerPictureMissing.
  ///
  /// In en, this message translates to:
  /// **'A picture that could not be shown'**
  String get readerPictureMissing;

  /// No description provided for @readerPictureUndescribed.
  ///
  /// In en, this message translates to:
  /// **'Picture without a description'**
  String get readerPictureUndescribed;

  /// No description provided for @readerLookTitle.
  ///
  /// In en, this message translates to:
  /// **'How the text looks'**
  String get readerLookTitle;

  /// No description provided for @readerLookClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get readerLookClose;

  /// No description provided for @readerLookColours.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get readerLookColours;

  /// No description provided for @readerPaperPhone.
  ///
  /// In en, this message translates to:
  /// **'Match phone'**
  String get readerPaperPhone;

  /// No description provided for @readerPaperPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get readerPaperPaper;

  /// No description provided for @readerPaperSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get readerPaperSepia;

  /// No description provided for @readerPaperDusk.
  ///
  /// In en, this message translates to:
  /// **'Dusk'**
  String get readerPaperDusk;

  /// No description provided for @readerPaperBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get readerPaperBlack;

  /// No description provided for @readerLookFace.
  ///
  /// In en, this message translates to:
  /// **'Typeface'**
  String get readerLookFace;

  /// No description provided for @readerLookChooseFace.
  ///
  /// In en, this message translates to:
  /// **'Choose typeface'**
  String get readerLookChooseFace;

  /// No description provided for @readerLookSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get readerLookSize;

  /// No description provided for @readerLookSmaller.
  ///
  /// In en, this message translates to:
  /// **'Make text smaller'**
  String get readerLookSmaller;

  /// No description provided for @readerLookLarger.
  ///
  /// In en, this message translates to:
  /// **'Make text larger'**
  String get readerLookLarger;

  /// No description provided for @readerLookWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get readerLookWeight;

  /// No description provided for @readerWeightLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get readerWeightLight;

  /// No description provided for @readerWeightRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get readerWeightRegular;

  /// No description provided for @readerWeightMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get readerWeightMedium;

  /// No description provided for @readerWeightBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get readerWeightBold;

  /// No description provided for @readerLookSpacing.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get readerLookSpacing;

  /// No description provided for @readerSpacingTight.
  ///
  /// In en, this message translates to:
  /// **'Tight'**
  String get readerSpacingTight;

  /// No description provided for @readerSpacingNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get readerSpacingNormal;

  /// No description provided for @readerSpacingRoomy.
  ///
  /// In en, this message translates to:
  /// **'Roomy'**
  String get readerSpacingRoomy;

  /// No description provided for @readerSpacingWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get readerSpacingWide;

  /// No description provided for @readerLookMargins.
  ///
  /// In en, this message translates to:
  /// **'Margins'**
  String get readerLookMargins;

  /// No description provided for @readerMarginNarrow.
  ///
  /// In en, this message translates to:
  /// **'Narrow'**
  String get readerMarginNarrow;

  /// No description provided for @readerMarginNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get readerMarginNormal;

  /// No description provided for @readerMarginWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get readerMarginWide;

  /// No description provided for @readerLookLineEnds.
  ///
  /// In en, this message translates to:
  /// **'Line ends'**
  String get readerLookLineEnds;

  /// No description provided for @readerLineEndsRagged.
  ///
  /// In en, this message translates to:
  /// **'Ragged'**
  String get readerLineEndsRagged;

  /// No description provided for @readerLineEndsJustified.
  ///
  /// In en, this message translates to:
  /// **'Justified'**
  String get readerLineEndsJustified;

  /// No description provided for @readerLookColoured.
  ///
  /// In en, this message translates to:
  /// **'Coloured text'**
  String get readerLookColoured;

  /// No description provided for @readerColouredAsWritten.
  ///
  /// In en, this message translates to:
  /// **'As written'**
  String get readerColouredAsWritten;

  /// No description provided for @readerColouredPlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get readerColouredPlain;

  /// No description provided for @readerFaceBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get readerFaceBack;

  /// No description provided for @readerKindSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get readerKindSerif;

  /// No description provided for @readerKindSans.
  ///
  /// In en, this message translates to:
  /// **'Sans serif'**
  String get readerKindSans;

  /// No description provided for @readerKindClear.
  ///
  /// In en, this message translates to:
  /// **'Letters that are hard to mix up'**
  String get readerKindClear;

  /// No description provided for @readerKindFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed width'**
  String get readerKindFixed;

  /// No description provided for @readerKindPhone.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s own'**
  String get readerKindPhone;

  /// No description provided for @readerFacePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone\'s typeface'**
  String get readerFacePhone;

  /// No description provided for @readerFaceSample.
  ///
  /// In en, this message translates to:
  /// **'The rain had not let up since morning.'**
  String get readerFaceSample;

  /// No description provided for @readerFaceLiterata.
  ///
  /// In en, this message translates to:
  /// **'Made for reading books on a screen.'**
  String get readerFaceLiterata;

  /// No description provided for @readerFaceLora.
  ///
  /// In en, this message translates to:
  /// **'Brushed curves; a little warmer.'**
  String get readerFaceLora;

  /// No description provided for @readerFaceLibreBaskerville.
  ///
  /// In en, this message translates to:
  /// **'A classic book face, wide and open.'**
  String get readerFaceLibreBaskerville;

  /// No description provided for @readerFaceInter.
  ///
  /// In en, this message translates to:
  /// **'Plain and even; made for screens.'**
  String get readerFaceInter;

  /// No description provided for @readerFaceAtkinson.
  ///
  /// In en, this message translates to:
  /// **'Every letter drawn to be told from the others.'**
  String get readerFaceAtkinson;

  /// No description provided for @readerFaceOpenDyslexic.
  ///
  /// In en, this message translates to:
  /// **'Heavy at the bottom; some dyslexic readers find it easier.'**
  String get readerFaceOpenDyslexic;

  /// No description provided for @readerFaceAtkinsonMono.
  ///
  /// In en, this message translates to:
  /// **'Every letter the same width.'**
  String get readerFaceAtkinsonMono;

  /// No description provided for @readerFacePhoneAbout.
  ///
  /// In en, this message translates to:
  /// **'Whatever your phone uses everywhere else.'**
  String get readerFacePhoneAbout;

  /// No description provided for @readerBy.
  ///
  /// In en, this message translates to:
  /// **'by {names}'**
  String readerBy(String names);

  /// No description provided for @readerEnd.
  ///
  /// In en, this message translates to:
  /// **'End of chapter {here} of {of}'**
  String readerEnd(int here, String of);

  /// No description provided for @readerEndNewest.
  ///
  /// In en, this message translates to:
  /// **'End of chapter {here} of {of}. That is the newest one.'**
  String readerEndNewest(int here, String of);

  /// No description provided for @readerElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Open {site}'**
  String readerElsewhere(String site);

  /// No description provided for @readerClose.
  ///
  /// In en, this message translates to:
  /// **'Close reader'**
  String get readerClose;

  /// No description provided for @readerAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust text'**
  String get readerAdjust;

  /// No description provided for @readerViewSite.
  ///
  /// In en, this message translates to:
  /// **'View site page'**
  String get readerViewSite;

  /// No description provided for @readerUseReader.
  ///
  /// In en, this message translates to:
  /// **'Use reader view'**
  String get readerUseReader;

  /// No description provided for @readerGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get readerGoBack;

  /// No description provided for @readerMenuHint.
  ///
  /// In en, this message translates to:
  /// **'Touch the page for the menu: text, the site\'s page, closing the reader and more.'**
  String get readerMenuHint;

  /// How the reader's menu is opened, said over the first chapter read, to someone using a keyboard.
  ///
  /// In en, this message translates to:
  /// **'Press M for the menu: text, the site\'s page, closing the reader and more.'**
  String get readerMenuHintKeys;

  /// No description provided for @readerOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get readerOpenBrowser;

  /// No description provided for @readerMenuOpen.
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get readerMenuOpen;

  /// No description provided for @readerMenuClose.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get readerMenuClose;

  /// No description provided for @readerLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get readerLoading;

  /// No description provided for @readerSlow.
  ///
  /// In en, this message translates to:
  /// **'Still waiting for the site’s page.'**
  String get readerSlow;

  /// No description provided for @readerSitePage.
  ///
  /// In en, this message translates to:
  /// **'The page as its site shows it'**
  String get readerSitePage;

  /// No description provided for @readerSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Fic Hoard to keep your place here.'**
  String get readerSignIn;

  /// No description provided for @readerBackToApp.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get readerBackToApp;

  /// No description provided for @readerLooking.
  ///
  /// In en, this message translates to:
  /// **'Looking in your hoard…'**
  String get readerLooking;

  /// No description provided for @readerNotHoarded.
  ///
  /// In en, this message translates to:
  /// **'Unhoarded: this fic is not in your hoard.'**
  String get readerNotHoarded;

  /// No description provided for @readerHoardIt.
  ///
  /// In en, this message translates to:
  /// **'Hoard it'**
  String get readerHoardIt;

  /// No description provided for @readerHoarded.
  ///
  /// In en, this message translates to:
  /// **'Hoarded: {shelf} · chapter {chapter} of {of}'**
  String readerHoarded(String shelf, int chapter, String of);

  /// No description provided for @readerBackWhere.
  ///
  /// In en, this message translates to:
  /// **'Back where you stopped: {percent}% through chapter {chapter}.'**
  String readerBackWhere(int percent, int chapter);

  /// No description provided for @readerStartAgain.
  ///
  /// In en, this message translates to:
  /// **'Start chapter again'**
  String get readerStartAgain;

  /// No description provided for @readerMarked.
  ///
  /// In en, this message translates to:
  /// **'Chapter {chapter} of {of} marked read.'**
  String readerMarked(int chapter, String of);

  /// No description provided for @readerUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get readerUndo;

  /// No description provided for @readerUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone: back at chapter {chapter} of {of}.'**
  String readerUndone(int chapter, String of);

  /// No description provided for @readerSiteAsks.
  ///
  /// In en, this message translates to:
  /// **'The site is asking for something before it shows the chapter. Answer it here; the reader view comes back by itself.'**
  String get readerSiteAsks;

  /// No description provided for @readerListing.
  ///
  /// In en, this message translates to:
  /// **'{hoarded} of the {fics, plural, =1{1 fic} other{{fics} fics}} on this page {hoarded, plural, =1{is} other{are}} hoarded.'**
  String readerListing(int hoarded, int fics);

  /// No description provided for @readerNextPage.
  ///
  /// In en, this message translates to:
  /// **'Go to next page'**
  String get readerNextPage;

  /// No description provided for @readerListingNone.
  ///
  /// In en, this message translates to:
  /// **'There is no fic on this page.'**
  String get readerListingNone;

  /// No description provided for @readerEveryPage.
  ///
  /// In en, this message translates to:
  /// **'Every page after this one too'**
  String get readerEveryPage;

  /// No description provided for @readerTurningFirst.
  ///
  /// In en, this message translates to:
  /// **'Hoarding every page…'**
  String get readerTurningFirst;

  /// No description provided for @readerTurning.
  ///
  /// In en, this message translates to:
  /// **'Hoarding every page: {fics, plural, =1{1 new fic} other{{fics} new fics}} from {pages, plural, =1{1 page} other{{pages} pages}} so far.'**
  String readerTurning(int fics, int pages);

  /// No description provided for @readerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get readerStop;

  /// No description provided for @readerTurned.
  ///
  /// In en, this message translates to:
  /// **'Every page is hoarded: {fics, plural, =1{1 new fic} other{{fics} new fics}} from {pages, plural, =1{1 page} other{{pages} pages}}.'**
  String readerTurned(int fics, int pages);

  /// No description provided for @readerStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped.'**
  String get readerStopped;

  /// No description provided for @readerStoppedAfter.
  ///
  /// In en, this message translates to:
  /// **'Stopped after {pages, plural, =1{1 page} other{{pages} pages}}: {fics, plural, =1{1 new fic} other{{fics} new fics}}.'**
  String readerStoppedAfter(int fics, int pages);

  /// No description provided for @readerTurnDidNotCome.
  ///
  /// In en, this message translates to:
  /// **'The next page of the list did not come: open it again to go on from it.'**
  String get readerTurnDidNotCome;

  /// No description provided for @readerTurnTooOften.
  ///
  /// In en, this message translates to:
  /// **'The site says it is being asked too often: go on from the next page in a few minutes.'**
  String get readerTurnTooOften;

  /// No description provided for @readerHoardAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Hoard it} other{Hoard all {count}}}'**
  String readerHoardAll(int count);

  /// No description provided for @readerHoardOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Hoard the other one} other{Hoard the other {count}}}'**
  String readerHoardOthers(int count);

  /// No description provided for @readerWhichShelf.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Put this fic on which shelf?} other{Put these {count} fics on which shelf?}}'**
  String readerWhichShelf(int count);

  /// No description provided for @readerPutOn.
  ///
  /// In en, this message translates to:
  /// **'Put on {shelf}'**
  String readerPutOn(String shelf);

  /// No description provided for @readerTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get readerTryAgain;

  /// No description provided for @readerOldWebView.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard cannot open a fic on this phone as it is. It shows a fic site\'s pages with a part of Android called Android System WebView, and this phone has version {has} of it. Version {needs} or newer is needed. Update it, then try again.'**
  String readerOldWebView(int has, int needs);

  /// No description provided for @readerOldWebViewUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update Android System WebView'**
  String get readerOldWebViewUpdate;

  /// No description provided for @readerOldChrome.
  ///
  /// In en, this message translates to:
  /// **'Fic Hoard cannot open a fic on this phone as it is. On this phone it shows a fic site\'s pages with Chrome, and this phone has version {has} of it. Version {needs} or newer is needed. Update Chrome, then try again.'**
  String readerOldChrome(int has, int needs);

  /// No description provided for @readerOldChromeUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update Chrome'**
  String get readerOldChromeUpdate;

  /// No description provided for @readerPageYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, go ahead'**
  String get readerPageYes;

  /// No description provided for @readerPageOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get readerPageOk;

  /// No description provided for @readerNoBrowser.
  ///
  /// In en, this message translates to:
  /// **'No app on this device can open that link.'**
  String get readerNoBrowser;

  /// No description provided for @licencesRead.
  ///
  /// In en, this message translates to:
  /// **'Read the licences'**
  String get licencesRead;

  /// No description provided for @browseFilters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Filters} other{Filters ({count} chosen)}}'**
  String browseFilters(int count);

  /// No description provided for @filterLine.
  ///
  /// In en, this message translates to:
  /// **'Filter string'**
  String get filterLine;

  /// No description provided for @filterLineHint.
  ///
  /// In en, this message translates to:
  /// **'rating:teen genre:romance'**
  String get filterLineHint;

  /// No description provided for @filterLineHelp.
  ///
  /// In en, this message translates to:
  /// **'What the filters below write. Type here too: what the form has no place for is kept.'**
  String get filterLineHelp;

  /// No description provided for @filterRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get filterRating;

  /// No description provided for @ratingName.
  ///
  /// In en, this message translates to:
  /// **'{rating, select, general{General} teen{Teen} mature{Mature} explicit{Explicit} unrated{Not rated} other{{rating}}}'**
  String ratingName(String rating);

  /// No description provided for @filterGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get filterGenres;

  /// No description provided for @filterAllGenres.
  ///
  /// In en, this message translates to:
  /// **'Show all genres'**
  String get filterAllGenres;

  /// No description provided for @filterFewerGenres.
  ///
  /// In en, this message translates to:
  /// **'Show fewer genres'**
  String get filterFewerGenres;

  /// No description provided for @filterClearFandom.
  ///
  /// In en, this message translates to:
  /// **'Clear the fandom'**
  String get filterClearFandom;

  /// No description provided for @filterYourFandoms.
  ///
  /// In en, this message translates to:
  /// **'Your fandoms'**
  String get filterYourFandoms;

  /// Said to a screen reader by the list under a box that offers things as it is typed into: how many it offers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 suggestion} other{{count} suggestions}}'**
  String filterOffered(int count);

  /// Said to a screen reader as the arrow keys move through such a list: the one they are on, and where in the list it is.
  ///
  /// In en, this message translates to:
  /// **'{option}, {at} of {count}'**
  String filterOfferedLit(String option, int at, int count);

  /// No description provided for @filterOfferedNone.
  ///
  /// In en, this message translates to:
  /// **'No suggestions'**
  String get filterOfferedNone;

  /// No description provided for @filterOfferedKeys.
  ///
  /// In en, this message translates to:
  /// **'Down arrow goes through the suggestions, Enter takes one'**
  String get filterOfferedKeys;

  /// No description provided for @filterCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get filterCharacters;

  /// No description provided for @filterRelationships.
  ///
  /// In en, this message translates to:
  /// **'Relationships'**
  String get filterRelationships;

  /// No description provided for @filterTagsIn.
  ///
  /// In en, this message translates to:
  /// **'Tags to include'**
  String get filterTagsIn;

  /// No description provided for @filterTagsOut.
  ///
  /// In en, this message translates to:
  /// **'Tags to leave out'**
  String get filterTagsOut;

  /// No description provided for @filterTypeName.
  ///
  /// In en, this message translates to:
  /// **'Type a name'**
  String get filterTypeName;

  /// No description provided for @filterRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String filterRemove(String name);

  /// No description provided for @filterCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories (Archive of Our Own)'**
  String get filterCategories;

  /// No description provided for @filterWarningsOut.
  ///
  /// In en, this message translates to:
  /// **'Warnings to leave out (Archive of Our Own)'**
  String get filterWarningsOut;

  /// No description provided for @filterWords.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get filterWords;

  /// No description provided for @filterWordsFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get filterWordsFrom;

  /// No description provided for @filterWordsTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get filterWordsTo;

  /// No description provided for @filterWordsHint.
  ///
  /// In en, this message translates to:
  /// **'50k'**
  String get filterWordsHint;

  /// No description provided for @filterLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get filterLanguage;

  /// No description provided for @filterAnyLanguage.
  ///
  /// In en, this message translates to:
  /// **'Any language'**
  String get filterAnyLanguage;

  /// No description provided for @languageName.
  ///
  /// In en, this message translates to:
  /// **'{language, select, english{English} spanish{Spanish} french{French} german{German} portuguese{Portuguese} italian{Italian} russian{Russian} chinese{Chinese} japanese{Japanese} polish{Polish} indonesian{Indonesian} vietnamese{Vietnamese} other{{language}}}'**
  String languageName(String language);

  /// No description provided for @filterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get filterClear;

  /// No description provided for @tipRating.
  ///
  /// In en, this message translates to:
  /// **'teen or mature, a romance (the filters write these)'**
  String get tipRating;

  /// What a key in the filter string takes, beside it where it is offered as the line is typed into.
  ///
  /// In en, this message translates to:
  /// **'{key, select, fandom{a fandom} rating{teen, mature, …; several: teen,mature} genre{a genre} character{a character} pairing{a relationship: a/b, either way round} tag{a tag} category{f/f, f/m, gen, m/m, multi or other} warning{an Archive Warning; -warning: leaves it out} wordsOver{at least this long: 10k} wordsUnder{at most this long} complete{yes or no} language{a language} author{a writer} site{ao3 or ffn} other{}}'**
  String filterKeyNote(String key);

  /// How many fics a name offered in the filter string has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fic} other{{count} fics}}'**
  String filterFics(int count);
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
