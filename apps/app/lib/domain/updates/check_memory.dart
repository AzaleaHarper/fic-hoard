import 'dart:convert';

/// What came of asking a site for a fic's page.
enum Asked {
  /// It was read.
  read,

  /// The site asks something only the reader can answer.
  asks,

  /// There is no such page, or the site did not answer.
  nothing,
}

/// What the phone remembers from one check to the next: when it asked for
/// each fic's page and what came of it, and which sites want to be left
/// alone.
class CheckMemory {
  new();

  /// Reads what [toJson] wrote; anything unreadable is nothing remembered.
  factory fromJson(String? kept) {
    final memory = CheckMemory();
    try {
      final json = jsonDecode(kept ?? '{}') as Map<String, dynamic>;
      for (final MapEntry(:key, :value) in _map(json['asked']).entries) {
        final [at as String, was as String] = value as List<dynamic>;
        memory._asked[key] = (
          at: DateTime.parse(at),
          was: Asked.values.byName(was),
        );
      }
      for (final MapEntry(:key, :value) in _map(json['alone']).entries) {
        final [from as String, length as int] = value as List<dynamic>;
        memory._alone[key] = (
          from: DateTime.parse(from),
          length: Duration(seconds: length),
        );
      }
      return memory;
    } on Object {
      return CheckMemory();
    }
  }

  static Map<String, dynamic> _map(Object? json) =>
      json is Map<String, dynamic> ? json : const {};

  final _asked = <String, ({DateTime at, Asked was})>{};
  final _alone = <String, ({DateTime from, Duration length})>{};

  DateTime? askedAt(String fic) => _asked[fic]?.at;

  Asked? was(String fic) => _asked[fic]?.was;

  void ask(String fic, DateTime now, [Asked was = Asked.nothing]) =>
      _asked[fic] = (at: now, was: was);

  /// [fic] was not asked for after all, or what came of it was lost: it is
  /// as it was before ([at], [was]).
  void unask(String fic, DateTime? at, Asked? was) {
    if (at == null || was == null) {
      _asked.remove(fic);
    } else {
      _asked[fic] = (at: at, was: was);
    }
  }

  /// Forgets every fic that is not among [fics].
  void keepOnly(Set<String> fics) =>
      _asked.removeWhere((fic, _) => !fics.contains(fic));

  /// [site] says it is asked too often: nothing is asked of it for
  /// [length] from [now].
  void leaveAlone(String site, DateTime now, Duration length) =>
      _alone[site] = (from: now, length: length);

  bool leftAlone(String site, DateTime now) {
    final alone = _alone[site];
    if (alone == null) return false;
    if (now.isBefore(alone.from)) {
      // (A clock set back: from now, not longer, and not sooner.)
      _alone[site] = (from: now, length: alone.length);
      return true;
    }
    if (now.difference(alone.from) < alone.length) return true;
    _alone.remove(site);
    return false;
  }

  String toJson() => jsonEncode({
    'asked': {
      for (final MapEntry(:key, :value) in _asked.entries)
        key: [value.at.toUtc().toIso8601String(), value.was.name],
    },
    'alone': {
      for (final MapEntry(:key, :value) in _alone.entries)
        key: [value.from.toUtc().toIso8601String(), value.length.inSeconds],
    },
  });
}
