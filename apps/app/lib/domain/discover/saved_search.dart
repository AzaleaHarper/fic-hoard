import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filters.dart';

/// A Browse search the reader kept, to come back to: what they named it,
/// what it asks for, and where it asks.
final class SavedSearch {
  const new({required this.name, required this.query, this.places = const {}});

  /// Read back from what [toJson] wrote; null for what is no saved search
  /// (written by something else, or broken): one such is left out, and
  /// the rest are still read.
  static SavedSearch? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final name = json['name'];
    if (name is! String || name.trim().isEmpty) return null;
    final q = json['q'];
    final filters = json['filters'];
    final sort = json['sort'];
    final places = json['places'];
    return SavedSearch(
      name: name.trim(),
      query: BrowseQuery(
        q: q is String ? q : '',
        filters: filters is String ? filters : '',
        sort: BrowseOrder.values.firstWhere(
          (order) => order.name == sort,
          orElse: () => BrowseOrder.updated,
        ),
      ),
      places: {
        if (places is List)
          for (final place in places)
            if (place is String) place,
      },
    );
  }

  final String name;
  final BrowseQuery query;

  /// Where it searched when it was kept (the server, `ao3`, `ffn` …);
  /// empty where the device searched no fic sites, only the reader's
  /// server.
  final Set<String> places;

  Map<String, Object?> toJson() => {
    'name': name,
    'q': query.q,
    'filters': query.filters,
    'sort': query.sort.name,
    'places': [...places],
  };

  /// True when [asked] is this search: the same words (whatever their
  /// case and the spaces between them), the same filters (in any order:
  /// the form writes them in its own), the same order. Where it searches
  /// is the caller's to compare: it means something only where the device
  /// searches the sites.
  bool asks(BrowseQuery asked) =>
      _words(asked.q) == _words(query.q) &&
      Filters.parse(asked.filters).line == Filters.parse(query.filters).line &&
      asked.sort == query.sort;

  static String _words(String typed) =>
      typed.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// A name for [query] until the reader gives it one: its words and its
  /// filters, as they were asked for.
  static String nameFor(BrowseQuery query) => query.asked;
}

/// The searches a reader kept, in the order they kept them. Each change
/// gives another list; this one stays as it is.
final class SavedSearches {
  const new([this.all = const []]);

  /// Read back from what [toJson] wrote. What is not a saved search is
  /// left out; what is not a list at all is none.
  factory fromJson(Object? json) => SavedSearches([
    if (json is List)
      for (final each in json) ?SavedSearch.fromJson(each),
  ]);

  final List<SavedSearch> all;

  bool get isEmpty => all.isEmpty;

  List<Object?> toJson() => [for (final search in all) search.toJson()];

  /// The one kept under [name] (case aside), if any.
  SavedSearch? named(String name) {
    final wanted = name.trim().toLowerCase();
    for (final search in all) {
      if (search.name.toLowerCase() == wanted) return search;
    }
    return null;
  }

  /// [search] kept: in the place of one of the same name, or after all
  /// the others.
  SavedSearches keep(SavedSearch search) {
    final same = named(search.name);
    return SavedSearches([
      for (final each in all)
        if (identical(each, same)) search else each,
      if (same == null) search,
    ]);
  }

  /// [search] no longer kept.
  SavedSearches without(SavedSearch search) =>
      SavedSearches([...all]..remove(search));
}
