/// For the app's own tests on a device: where a fic site's pages come
/// from in place of the site (the tests' own, invented pages), written
/// as `host=origin` pairs:
///
///     archiveofourown.org=http://10.0.2.2:8788,www.fanfiction.net=…
///
/// A page of `https://archiveofourown.org/works/1` is then fetched from
/// `http://10.0.2.2:8788/works/1`, and everything else is as with the
/// site itself: the reader is told the site's address, never the other.
/// The app people install is built without any (see `main.dart`).
class StandIns {
  const new _(this._origins);

  /// Each site's host, and where its pages come from.
  final Map<String, Uri> _origins;

  /// What [written] says. Null: nothing, or nothing that can be used.
  static StandIns? from(String written) {
    final origins = <String, Uri>{};
    for (final pair in written.split(',')) {
      final at = pair.indexOf('=');
      if (at <= 0) continue;
      final origin = Uri.tryParse(pair.substring(at + 1).trim());
      if (origin == null || !origin.hasScheme || origin.host.isEmpty) continue;
      origins[pair.substring(0, at).trim().toLowerCase()] = Uri.parse(
        origin.origin,
      );
    }
    return origins.isEmpty ? null : StandIns._(origins);
  }

  /// Where the sites' pages come from, each as `scheme://host:port`.
  List<String> get origins => [
    for (final origin in _origins.values) origin.origin,
  ];

  /// Where the page at [real] (an address on a fic site) comes from.
  Uri shown(Uri real) {
    final origin = _origins[real.host.toLowerCase()];
    if (origin == null) return real;
    return real.replace(
      scheme: origin.scheme,
      host: origin.host,
      port: origin.port,
    );
  }

  /// The address on its site of the page that came from [shown]. An
  /// address that is nobody's stand-in is itself.
  Uri real(Uri shown) {
    for (final MapEntry(key: host, value: origin) in _origins.entries) {
      if (shown.hasScheme && shown.origin == origin.origin) {
        // (Without the port the other one was at.)
        return Uri(
          scheme: 'https',
          host: host,
          path: shown.path,
          query: shown.hasQuery ? shown.query : null,
          fragment: shown.hasFragment ? shown.fragment : null,
        );
      }
    }
    return shown;
  }

  /// True when [address] is on a fic site itself, which has a stand-in.
  bool standsInFor(Uri address) =>
      _origins.containsKey(address.host.toLowerCase());

  /// [answer], a page's account of itself, with every address in it that
  /// is a stand-in's written as its site's.
  String realIn(String answer) {
    var read = answer;
    for (final MapEntry(key: host, value: origin) in _origins.entries) {
      read = read
          .replaceAll(origin.origin, 'https://$host')
          // (As JSON writes a slash, where it writes it so.)
          .replaceAll(
            origin.origin.replaceAll('/', r'\/'),
            'https:\\/\\/$host',
          );
    }
    return read;
  }
}
