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

  /// Lets go of what is held underneath. The client is not used after.
  void close();
}
