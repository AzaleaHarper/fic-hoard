import 'package:fic_hoard/domain/discover/catalogue.dart';

// A Browse search is part of the app's address: a reload, a bookmark and
// a link someone shares come back to the search, and not to an empty
// Browse.

/// [query] as the part of an address after the question mark: its words
/// (`q`), its filters as their line (`f`) and its order (`sort`), each
/// where there is one. Nothing asked for is nothing in the address.
Map<String, String> searchInAddress(BrowseQuery query) => {
  if (query.q.isNotEmpty) 'q': query.q,
  if (query.filters.isNotEmpty) 'f': query.filters,
  if (query.sort != const BrowseQuery().sort) 'sort': query.sort.name,
};

/// The search [address] asks Browse for. Null: it asks for none. (An
/// order that is not known, as in a link from a newer app, is none.)
BrowseQuery? searchAskedBy(Uri address) {
  final said = address.queryParameters;
  final q = said['q']?.trim() ?? '';
  final filters = said['f'] ?? '';
  final sort = BrowseOrder.values.asNameMap()[said['sort']];
  if (q.isEmpty && filters.isEmpty && sort == null) return null;
  return BrowseQuery(
    q: q,
    filters: filters,
    sort: sort ?? const BrowseQuery().sort,
  );
}

/// Keeps Browse's search and its address saying the same thing, whichever
/// of the two changed: a search typed is to be written into the address,
/// and an address that says another search (the browser's Back to an
/// earlier one, a link) is the search to show.
///
/// An address written arrives at its screen a moment later, and the
/// reader may have typed on by then: what the screen wrote itself is
/// remembered until it arrives, and is not taken for a search asked for
/// from outside, which would take away what was typed since.
class SearchAndAddress {
  // The search the address said when it was last looked at: null when it
  // said none, and before it has been looked at.
  BrowseQuery? _seen;

  // What was written into the address and has not arrived there yet, the
  // oldest first.
  final _onTheirWay = <BrowseQuery>[];

  /// What is to be done, and with which search, now that the address
  /// says [address] (null: no search) and Browse is asked for [search].
  /// Null: nothing.
  (Settle, BrowseQuery)? settle({
    required BrowseQuery? address,
    required BrowseQuery search,
  }) {
    if (address != _seen) {
      _seen = address;
      final written = _onTheirWay.indexOf(address ?? const BrowseQuery());
      if (written >= 0) {
        // This screen's own, arrived: no news. (Nor is anything written
        // before it waited for any longer: it never came.)
        _onTheirWay.removeRange(0, written + 1);
      } else if (address != null && address != search) {
        // From outside, and it says a search. (One that says none asks
        // for none: Browse come to by its name keeps what it was asked.)
        _onTheirWay.clear();
        return (Settle.show, address);
      }
    }
    // What the address will say once all that was written has arrived.
    final toBe = _onTheirWay.lastOrNull ?? address ?? const BrowseQuery();
    if (toBe == search) return null;
    _onTheirWay.add(search);
    return (Settle.write, search);
  }
}

/// What is to be done for a search and its address to say the same.
enum Settle {
  /// The address says a search that is not the one shown: it is to be
  /// shown.
  show,

  /// The search shown is not what the address says: it is to be written
  /// into the address.
  write,
}
