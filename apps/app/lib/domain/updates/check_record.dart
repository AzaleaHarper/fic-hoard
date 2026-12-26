import 'dart:convert';

/// A site that would not show a fic's page to a check, because it asks
/// something only the reader can answer: to sign in, how old they are,
/// whether they are a person.
typedef SiteAsks = ({
  /// How many fics could not be read for it.
  int fics,

  /// The page of one of them, where the reader can answer.
  String url,
});

/// What shows a page on a phone, too old to read any with: what the phone's
/// store knows it by, and its version.
typedef OldWebView = ({String package, int version});

/// What came of the last check of the reader's fics for new chapters.
/// Kept on the device.
class CheckRecord {
  const new({
    required this.at,
    required this.read,
    required this.news,
    this.asks = const {},
    this.unread = 0,
    this.nothingDue = false,
    this.oldWebView,
  });

  /// Reads what [toJson] wrote. Null for anything unreadable: then no
  /// check is known of.
  static CheckRecord? fromJson(String? kept) {
    if (kept == null) return null;
    try {
      final json = jsonDecode(kept) as Map<String, dynamic>;
      return CheckRecord(
        at: DateTime.parse(json['at'] as String),
        read: json['read'] as int,
        news: json['news'] as int,
        unread: json['unread'] as int? ?? 0,
        nothingDue: json['nothingDue'] as bool? ?? false,
        oldWebView: switch (json['oldWebView']) {
          {'package': final String package, 'version': final int version} => (
            package: package,
            version: version,
          ),
          _ => null,
        },
        asks: {
          for (final MapEntry(key: site, :value)
              in (json['asks'] as Map<String, dynamic>).entries)
            site: (
              fics: (value as Map<String, dynamic>)['fics'] as int,
              url: value['url'] as String,
            ),
        },
      );
    } on Object {
      return null;
    }
  }

  final DateTime at;

  /// How many fics' pages were read.
  final int read;

  /// How many fics had something new, whoever found it: this check, or
  /// somebody else the server heard it from.
  final int news;

  /// How many fics' pages could not be read: they are gone, or the site
  /// did not answer.
  final int unread;

  /// True where no fic's page was due to be read.
  final bool nothingDue;

  /// What shows a page on this phone, where it is too old for any fic's
  /// page to be read with, and some were due.
  final OldWebView? oldWebView;

  /// The sites that ask the reader something, by name.
  final Map<String, SiteAsks> asks;

  String toJson() => jsonEncode({
    'at': at.toUtc().toIso8601String(),
    'read': read,
    'news': news,
    'unread': unread,
    'nothingDue': nothingDue,
    if (oldWebView case final part?)
      'oldWebView': {'package': part.package, 'version': part.version},
    'asks': {
      for (final MapEntry(key: site, value: asks) in asks.entries)
        site: {'fics': asks.fics, 'url': asks.url},
    },
  });
}
