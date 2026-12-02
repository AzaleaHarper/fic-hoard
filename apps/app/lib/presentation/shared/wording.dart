import 'package:fic_hoard/core/api/models.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The shelves, in the order a fic usually moves through them.
const List<Shelf> shelvesInOrder = [
  Shelf.reading,
  Shelf.toRead,
  Shelf.waiting,
  Shelf.finished,
  Shelf.dropped,
];

/// What a shelf is called. [long] where there is room to say what Waiting
/// is waiting for.
String shelfName(AppLocalizations words, Shelf shelf, {bool long = false}) =>
    switch (shelf) {
      Shelf.reading => words.shelfReading,
      Shelf.toRead => words.shelfToRead,
      Shelf.waiting => long ? words.shelfWaitingLong : words.shelfWaiting,
      Shelf.finished => words.shelfFinished,
      Shelf.dropped => words.shelfDropped,
    };

/// A site's own name, or what the server calls it when the app has none.
String siteName(AppLocalizations words, String site) => switch (site) {
  'ao3' => words.siteAo3,
  'ffn' => words.siteFfn,
  _ => site,
};

/// When [iso] was: a site's bare date (`2026-03-04`), or a moment.
DateTime? _when(String? iso) => iso == null
    ? null
    : DateTime.tryParse(iso.contains('T') ? iso : '${iso}T00:00:00Z');

/// Whole days from [iso] to [now]. Null when [iso] is no date.
int? daysSince(String? iso, DateTime now) {
  final then = _when(iso);
  return then == null ? null : now.difference(then).inDays;
}

/// "3 days ago". Dates only, so anything inside a day is "today".
String ago(AppLocalizations words, int days) {
  if (days <= 0) return words.agoToday;
  if (days == 1) return words.agoYesterday;
  if (days < 14) return words.agoDays(days);
  if (days < 60) return words.agoWeeks(days ~/ 7);
  if (days < 730) return words.agoMonths((days / 30.44).floor());
  return words.agoYears((days / 365.25).floor());
}

/// "4 Mar 2026", as the reader's language writes dates. A moment is shown
/// as the day it was where the reader is.
String longDate(BuildContext context, String iso) {
  final then = _when(iso);
  if (then == null) return iso;
  final day = iso.contains('T') ? then.toLocal() : then;
  return DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
      .format(DateTime(day.year, day.month, day.day));
}

/// A whole number as the reader's language writes it: 41,250.
String number(BuildContext context, int value) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag())
        .format(value);
