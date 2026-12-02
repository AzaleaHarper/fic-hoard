import 'package:fic_hoard/domain/account/account.dart';

/// Running a server: for the people on its admin list. They cannot act on
/// themselves or on each other.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class PeopleRepository {
  /// Everyone with an account, in the order they joined.
  Future<List<Person>> people();

  /// Suspends [username] (signed out everywhere, cannot sign in, unused
  /// invites withdrawn), or lifts it.
  Future<void> suspend(String username, {required bool suspended});

  /// Ends every sign-in and device token of [username]. Answers how many.
  Future<int> signOutPerson(String username);

  /// Deletes the account of [username]; with [invited], also everyone they
  /// let in, directly or through others. Answers who was deleted.
  Future<List<String>> deletePerson(String username, {bool invited = false});
}
