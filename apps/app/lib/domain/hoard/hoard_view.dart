import 'dart:convert';

import 'package:diacritic/diacritic.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// Whether to show finished stories, unfinished ones, or both.
enum Completion { any, complete, inProgress }

/// The orders a hoard can be shown in.
enum HoardOrder {
  recentlyRead,
  newestUpdate,
  oldestUpdate,
  mostUnread,
  shortest,
  longest,
  title,
}

/// How the reader has their hoard shown: one shelf or all, narrowed or not,
/// in which order. Kept on the device between runs.
class HoardView {
  const new({
    this.shelf,
    this.completion = Completion.any,
    this.fandom,
    this.site,
    this.order = HoardOrder.recentlyRead,
  });

  /// Reads what [toJson] wrote. Anything unreadable is the plain view.
  factory fromJson(String? kept) {
    try {
      final json = jsonDecode(kept ?? '{}') as Map<String, dynamic>;
      T? named<T extends Enum>(List<T> values, String key) =>
          values.where((v) => v.name == json[key]).firstOrNull;
      return HoardView(
        shelf: named(Shelf.values, 'shelf'),
        completion: named(Completion.values, 'completion') ?? Completion.any,
        fandom: json['fandom'] as String?,
        site: json['site'] as String?,
        order: named(HoardOrder.values, 'order') ?? HoardOrder.recentlyRead,
      );
    } on Object {
      return const HoardView();
    }
  }

  /// The one shelf shown. Null: all of them.
  final Shelf? shelf;
  final Completion completion;

  /// Only this fandom. Null: all.
  final String? fandom;

  /// Only this site. Null: all.
  final String? site;
  final HoardOrder order;

  /// How many of the filters are on (the shelf and the order are not
  /// filters: they are always something).
  int get filtersOn =>
      (completion == Completion.any ? 0 : 1) +
      (fandom == null ? 0 : 1) +
      (site == null ? 0 : 1);

  HoardView onShelf(Shelf? shelf) => _with(shelf: () => shelf);

  HoardView withCompletion(Completion completion) =>
      _with(completion: completion);

  HoardView inFandom(String? fandom) => _with(fandom: () => fandom);

  HoardView onSite(String? site) => _with(site: () => site);

  HoardView inOrder(HoardOrder order) => _with(order: order);

  /// The same shelf in the same order, with every filter off.
  HoardView get unfiltered => HoardView(shelf: shelf, order: order);

  HoardView _with({
    Shelf? Function()? shelf,
    Completion? completion,
    String? Function()? fandom,
    String? Function()? site,
    HoardOrder? order,
  }) => HoardView(
    shelf: shelf == null ? this.shelf : shelf(),
    completion: completion ?? this.completion,
    fandom: fandom == null ? this.fandom : fandom(),
    site: site == null ? this.site : site(),
    order: order ?? this.order,
  );

  String toJson() => jsonEncode({
    'shelf': ?shelf?.name,
    'completion': completion.name,
    'fandom': ?fandom,
    'site': ?site,
    'order': order.name,
  });

  /// The fics of [entries] this view shows, with [query] typed in the
  /// search box, in its order. Every word typed has to be somewhere in the
  /// fic: its title, address, writers, fandoms, pairings, characters, tags,
  /// or the reader's note.
  List<Entry> apply(List<Entry> entries, {String query = ''}) {
    final wanted = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    bool matches(Entry e) {
      if (wanted.isEmpty) return true;
      final work = e.work;
      final text = [
        work.title,
        work.url,
        e.note ?? '',
        ...work.authors,
        ...work.fandoms,
        ...work.relationships,
        ...work.characters,
        ...work.tags,
      ].join('\n').toLowerCase();
      return wanted.every(text.contains);
    }

    return entries
        .where(
          (e) =>
              (shelf == null || e.status == shelf) &&
              (completion == Completion.any ||
                  (completion == Completion.complete) == e.work.complete) &&
              (fandom == null || e.work.fandoms.contains(fandom)) &&
              (site == null || e.work.site == site) &&
              matches(e),
        )
        .toList()
      ..sort(_orders[order]);
  }
}

/// Most recently read first; what was never read, by when it was hoarded.
int byRecent(Entry a, Entry b) =>
    (b.progressAt ?? b.addedAt).compareTo(a.progressAt ?? a.addedAt);

// By its letters alone: capitals and accents do not move a title in the
// list ("Éclair" is among the E, not after the Z).
String _name(Entry e) =>
    removeDiacritics(e.work.title.isEmpty ? e.work.url : e.work.title)
        .toLowerCase();

final _orders = <HoardOrder, Comparator<Entry>>{
  HoardOrder.recentlyRead: byRecent,
  HoardOrder.newestUpdate: (a, b) =>
      (b.work.updatedAt ?? '').compareTo(a.work.updatedAt ?? ''),
  // A fic whose last update is not known goes last either way.
  HoardOrder.oldestUpdate: (a, b) =>
      (a.work.updatedAt ?? '9999').compareTo(b.work.updatedAt ?? '9999'),
  HoardOrder.mostUnread: (a, b) => b.unreadChapters.compareTo(a.unreadChapters),
  // A length that is not known is neither short nor long: last either way.
  HoardOrder.shortest: (a, b) =>
      // A length that is not known comes last. Said outright, not with a
      // number "larger than any fic": in a browser whole numbers are not
      // what they are on a phone, and such a number came out as nothing.
      a.work.words == null || b.work.words == null
      ? (a.work.words == null ? 1 : 0) - (b.work.words == null ? 1 : 0)
      : a.work.words!.compareTo(b.work.words!),
  HoardOrder.longest: (a, b) =>
      (b.work.words ?? -1).compareTo(a.work.words ?? -1),
  HoardOrder.title: (a, b) => _name(a).compareTo(_name(b)),
};
