import 'package:fic_hoard/domain/discover/catalogue.dart';

/// The catalogue: every fic the server has heard of.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class CatalogueRepository {
  /// Fics the reader does not have that share something with their
  /// shelves and with what they have said, best first.
  Future<Suggestions> suggestions({int limit = 20, int offset = 0});

  /// Fics of the catalogue the reader does not have that match [query].
  Future<SearchPage> search(
    BrowseQuery query, {
    int limit = 20,
    int offset = 0,
  });

  /// The parts that come next in the series the reader has finished a part
  /// of: those the catalogue holds and the reader does not have.
  Future<List<FoundPart>> nextParts();

  /// The fandoms of the catalogue, most fics first.
  Future<List<Fandom>> fandoms();

  /// Names of one [kind] (character, relationship, tag) that fics of the
  /// catalogue carry, most fics first: what a filter box offers as it is
  /// typed into. [fandom] (a name or key) keeps it to that fandom's fics;
  /// [typed] to names that have it in them.
  Future<List<CatalogueName>> names(
    String kind, {
    String? fandom,
    String typed = '',
    int limit = 12,
  });

  /// Reports what a reader app can see of fics on a page that is open: how
  /// the catalogue learns titles and new chapters. Each is the `WorkMeta`
  /// shape of `packages/core`.
  Future<void> observe(List<Map<String, dynamic>> works);
}
