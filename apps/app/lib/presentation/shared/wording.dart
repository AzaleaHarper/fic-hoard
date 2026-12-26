import 'dart:async';

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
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
  'sb' => words.siteSb,
  'sv' => words.siteSv,
  _ => site,
};

/// Every site a fic can be hoarded from, by name, as a sentence lists
/// them: "A, B or C" ([all]: "A, B and C"). Made from the sites the app
/// knows, so a sentence that names them cannot leave a new one out.
String sitesSaid(AppLocalizations words, {bool all = false}) {
  final names = [for (final site in storySites) siteName(words, site.id)];
  if (names.length < 2) return names.join();
  final most = names.sublist(0, names.length - 1).join(', ');
  return all
      ? words.sitesAnd(most, names.last)
      : words.sitesOr(most, names.last);
}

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
  return DateFormat.yMMMd(_formats(context))
      .format(DateTime(day.year, day.month, day.day));
}

/// "June 2026": the month [day] is in.
String monthOf(BuildContext context, DateTime day) =>
    DateFormat.yMMMM(_formats(context)).format(day);

/// Whose way of writing dates and numbers is used: the reader's own
/// region's when it writes the language the app is in ("4 Mar 2026" in
/// Britain, "Mar 4, 2026" in the United States), and the app's language's
/// otherwise, so that a date is never in one language inside a sentence in
/// another.
String _formats(BuildContext context) {
  _everyRegion();
  final app = Localizations.localeOf(context);
  final device = View.of(context).platformDispatcher.locale;
  if (device.languageCode != app.languageCode) return app.toLanguageTag();
  // The region's own way if it is known, the language's otherwise.
  return Intl.verifiedLocale(
        device.toLanguageTag(),
        DateFormat.localeExists,
        onFailure: (_) => app.toLanguageTag(),
      ) ??
      app.toLanguageTag();
}

// How every region writes its dates, taken in once. It is done by the time
// the call returns: what it hands back is only for those who wait.
void _everyRegion() {
  if (_everyRegionKnown) return;
  _everyRegionKnown = true;
  unawaited(initializeDateFormatting());
}

bool _everyRegionKnown = false;

/// A whole number as the reader's language writes it: 41,250.
String number(BuildContext context, int value) =>
    NumberFormat.decimalPattern(_formats(context)).format(value);

/// A site's name where room is short (a card's last line): "AO3", "SB",
/// "SV"; FanFiction.Net, whose name is short enough, as it is.
String siteShortName(AppLocalizations words, String site) => switch (site) {
  'ao3' => words.siteShortAo3,
  'sb' => words.siteShortSb,
  'sv' => words.siteShortSv,
  _ => siteName(words, site),
};
