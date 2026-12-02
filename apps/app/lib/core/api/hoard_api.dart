import 'package:fic_hoard/core/api/models.dart';

/// What the app can ask of a Fic Hoard server (`docs/API.md`).
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class HoardApi {
  /// The address of the server, as the reader gave it.
  Uri get server;

  /// The sign-in (or device) token sent with every request that needs one.
  String? get token;
  set token(String? value);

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

  /// The reader's hoard, or one shelf of it.
  Future<List<Entry>> library({Shelf? shelf});

  /// Adds a fic to the hoard, or moves it to another shelf.
  Future<Entry> hoard(WorkRef work, {Shelf? shelf});

  Future<Entry> entry(WorkId work);

  /// Removes the fic from the hoard, with its reading log.
  Future<void> unhoard(WorkId work);

  /// Says the reader has reached [chapter] (0: not started). Progress only
  /// goes forward unless [reread] says going back is meant.
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
  });

  /// Puts a hoarded fic on another shelf.
  Future<Entry> move(WorkId work, Shelf shelf);

  /// The reader's own rating, 1 to 5; null takes it away.
  Future<Entry> rate(WorkId work, int? rating);

  /// The reader's own note; null takes it away.
  Future<Entry> annotate(WorkId work, String? note);

  /// Stops showing [works] (or, without them, everything) as new.
  Future<void> markSeen({List<WorkId>? works});

  /// Says "more like this", "less like this", "do not learn from this", or
  /// (null) nothing.
  Future<Steering> steer(WorkId work, Steer? signal);

  /// Narrows "more" or "less" to parts of the fic; empty: all of it.
  Future<Steering> steerBy(WorkId work, List<String> aspects);

  /// Says "not interested": the fic is never suggested again.
  Future<Found> hide(WorkId work);

  /// Everything the reader has said to steer suggestions, newest first.
  Future<List<Found>> signals();

  /// Takes back all that was said about [work].
  Future<void> clearSignal(WorkId work);

  /// The tags the reader never wants suggested.
  Future<List<String>> exclusions();

  /// Replaces them with [tags]; answers what is now kept.
  Future<List<String>> exclude(List<String> tags);

  /// Fics the reader does not have that share something with their
  /// shelves and with what they have said, best first.
  Future<Suggestions> suggestions({int limit = 20, int offset = 0});

  /// Fics of the catalogue the reader does not have that match [query].
  Future<SearchPage> search(
    BrowseQuery query, {
    int limit = 20,
    int offset = 0,
  });

  /// The fandoms of the catalogue, most fics first.
  Future<List<Fandom>> fandoms();

  /// Reports what a reader app can see of fics on a page that is open: how
  /// the catalogue learns titles and new chapters. Each is the `WorkMeta`
  /// shape of `packages/core`.
  Future<void> observe(List<Map<String, dynamic>> works);

  /// Asks what bringing [works] (1 to 500 of them) in would do. Nothing is
  /// changed.
  Future<ImportPreview> previewImport(List<ImportWork> works);

  /// Brings [works] (1 to 500 of them) into the hoard: on the shelf each
  /// comes with, or else on [shelf]. It only adds: a fic already hoarded is
  /// left exactly as it is.
  Future<ImportDone> importWorks(List<ImportWork> works, {Shelf? shelf});

  // --- the account -----------------------------------------------------------
  // All but [exportData] need a sign-in made with the password: a device
  // token is refused (`not_allowed`).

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

  /// Changes the password, which also ends every other sign-in. Answers
  /// how many were ended.
  Future<int> changePassword({
    required String current,
    required String password,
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

  // --- running the server ----------------------------------------------------
  // For the people on the server's admin list. They cannot act on
  // themselves or on each other.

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

  /// Lets go of what is held underneath. The client is not used after.
  void close();
}
