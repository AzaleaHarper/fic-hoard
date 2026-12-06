import 'package:fic_hoard/domain/account/account.dart';

/// Getting into a Fic Hoard server, and the reader's own account on it
/// (`docs/API.md`).
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class AccountRepository {
  /// Is a Fic Hoard server at this address, and how does it let people in?
  Future<Health> health();

  Future<SignedIn> signIn({
    required String username,
    required String password,
    String? device,
  });

  Future<SignedIn> createAccount({
    required String username,
    required String password,
    String? invite,
  });

  /// Ends the sign-in this client holds.
  Future<void> signOut();

  Future<Account> account();

  // All below need a sign-in made with the password: a device token is
  // refused (`not_allowed`).

  /// The reader's device tokens, and the places they are signed in.
  Future<Access> access();

  /// Makes a token for a device or program, called [name] (1 to 100
  /// characters).
  Future<NewToken> createToken(String name);

  /// Removes the device token [id]: what used it stops working.
  Future<void> removeToken(int id);

  /// Ends every sign-in but this one. Answers how many were ended. Device
  /// tokens keep working.
  Future<int> signOutElsewhere();

  /// Changes the password, which also ends every other sign-in, and with
  /// [withdrawTokens] withdraws every device token too. Answers how many
  /// sign-ins were ended and how many tokens withdrawn.
  Future<({int ended, int withdrawn})> changePassword({
    required String current,
    required String password,
    required bool withdrawTokens,
  });

  /// The invites the reader has made, newest first. The people who run the
  /// server see everyone's.
  Future<List<Invite>> invites();

  /// Makes an invite. [note] is a reminder of who it is for.
  Future<NewInvite> createInvite({String? note});

  /// Withdraws the invite [id], which nobody has used: its code stops
  /// working.
  Future<void> withdrawInvite(int id);

  /// Everything the server holds about the reader, as it sends it.
  Future<Map<String, dynamic>> exportData();

  /// Deletes the reader's account, hoard and reading log. It cannot be
  /// undone.
  Future<void> deleteAccount(String password);
}
