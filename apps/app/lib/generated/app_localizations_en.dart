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
}
