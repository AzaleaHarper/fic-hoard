import 'package:fic_hoard/domain/work/work.dart';

/// A fic's place in a series, as its site said it.
typedef SeriesPart = ({
  /// What its writer calls the series.
  String name,

  /// The series' own number on its site.
  String id,

  /// Which part of it the fic is. Null: its site did not say.
  int? position,
});

/// The address of the series numbered [id] on Archive of Our Own, the one
/// site the app reads that has series.
///
/// Made from the number alone, never the address a report gave: that was
/// sent by a reader's device, and could lead anywhere.
Uri seriesAddress(String id) => Uri.https('archiveofourown.org', '/series/$id');

final _numbered = RegExp(r'^[^?#]*/series/(\d{1,12})(?=$|[/?#])');

extension SeriesOfFic on Details {
  /// Every series the fic is part of, in its site's order. One with no
  /// name or no address of a series is left out: what read a series' page
  /// before this gave the fics' tags as series too.
  List<SeriesPart> get series => switch (meta['series']) {
    final List<dynamic> listed => [
      for (final one in listed)
        if (one case {'name': final String name, 'url': final String url}
            when name.trim().isNotEmpty)
          if (_numbered.firstMatch(url)?.group(1) case final id?)
            (
              name: name.trim(),
              id: id,
              position: switch (one['position']) {
                final int at when at > 0 => at,
                _ => null,
              },
            ),
    ],
    _ => const [],
  };
}
