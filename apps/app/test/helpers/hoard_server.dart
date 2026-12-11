import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A real Fic Hoard server, started for a test and gone after it.
///
/// The app is tested against the server people run, not a copy of it: what
/// the server answers here is what it answers a reader. Needs `node` (see
/// the repository's README) and the repository around this package.
class HoardServer {
  new _(this._process, this.address, this._kept);

  final Process _process;

  // Where its database is, when it is kept in a file.
  final Directory? _kept;

  /// Where the server is listening.
  final Uri address;

  /// Starts a server with nothing in it. Completes when the server has said
  /// it is listening: its own line, not a guess at how long that takes.
  ///
  /// With [onDisk] its database is a file, so that [invite] can reach it.
  static Future<HoardServer> start({
    String signup = 'open',
    List<String> admins = const [],
    int invitesPerUser = 0,
    bool onDisk = false,
  }) async {
    final repository = Directory.current.parent.parent.path;
    final kept = onDisk
        ? await Directory.systemTemp.createTemp('fic-hoard-contract')
        : null;
    // The server ends with whoever started it, also one killed before it
    // could call stop() (a test run stopped at its time limit): its stdin is
    // this process's pipe, closed by the system when it ends.
    const endsWithUs =
        'data:text/javascript,'
        'process.stdin.on("end",()=>process.exit(0)).resume()';
    final process = await Process.start(
      'node',
      ['--import', endsWithUs, 'apps/server/src/main.ts'],
      workingDirectory: repository,
      environment: {
        'PORT': '0',
        'HOST': '127.0.0.1',
        'FICHOARD_DB': kept == null ? ':memory:' : '${kept.path}/hoard.db',
        'SIGNUP': signup,
        'FICHOARD_ADMINS': admins.join(','),
        'FICHOARD_INVITES_PER_USER': '$invitesPerUser',
        'NODE_OPTIONS': '--disable-warning=ExperimentalWarning',
      },
    );
    final said = StringBuffer();
    final listening = Completer<Uri>();
    void hear(String line) {
      said.writeln(line);
      final port = RegExp(r'fic-hoard server on http://[^:]+:(\d+)')
          .firstMatch(line)
          ?.group(1);
      if (port != null && port != '0' && !listening.isCompleted) {
        listening.complete(Uri.parse('http://127.0.0.1:$port'));
      }
    }

    const lines = LineSplitter();
    process.stdout.transform(utf8.decoder).transform(lines).listen(hear);
    process.stderr.transform(utf8.decoder).transform(lines).listen(hear);
    // A server that stops before it listens has said why: pass that on.
    unawaited(
      process.exitCode.then((code) {
        if (!listening.isCompleted) {
          listening.completeError(
            StateError('the server stopped (exit $code):\n$said'),
          );
        }
      }),
    );
    return HoardServer._(process, await listening.future, kept);
  }

  /// Makes an invite as whoever runs a server does, from its command line
  /// (`apps/server/src/invite.ts`). Answers its code.
  Future<String> invite() async {
    final kept = _kept;
    if (kept == null) throw StateError('start the server with onDisk');
    final made = await Process.run(
      'node',
      ['apps/server/src/invite.ts'],
      workingDirectory: Directory.current.parent.parent.path,
      environment: {
        'FICHOARD_DB': '${kept.path}/hoard.db',
        'NODE_OPTIONS': '--disable-warning=ExperimentalWarning',
      },
    );
    final code = (made.stdout as String).trim();
    if (made.exitCode != 0 || code.isEmpty) {
      throw StateError('no invite (exit ${made.exitCode}):\n${made.stderr}');
    }
    return code;
  }

  /// Does to the server what the end of whoever started it does: closes
  /// its stdin. Answers how it ended.
  Future<int> loseStarter() async {
    await _process.stdin.close();
    return await _process.exitCode;
  }

  /// Stops the server. Completes when its process has gone.
  Future<void> stop() async {
    _process.kill();
    await _process.exitCode;
    await _kept?.delete(recursive: true);
  }
}
