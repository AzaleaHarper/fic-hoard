import 'package:fic_hoard/domain/discover/saved_search.dart';

/// The Browse searches a reader keeps with their account, to come back to
/// on any device they sign in on.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class SavedSearchRepository {
  /// All that are kept, in the order they were kept.
  Future<SavedSearches> savedSearches();

  /// Keeps [search]: in the place of the one kept under the same name
  /// (whatever its capitals), or after the others. Answers all that are
  /// now kept, those kept meanwhile on another device too.
  Future<SavedSearches> keepSearch(SavedSearch search);

  /// Keeps the one named [name] (whatever its capitals) no longer, if there
  /// is one. Answers all that are now kept.
  Future<SavedSearches> forgetSearch(String name);
}
