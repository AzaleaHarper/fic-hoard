import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';

/// What the Android app before this one kept on the phone, under the
/// names it kept it by: `server`, `session`, and the reader view's
/// `reader.…` settings.
abstract interface class OldAppKept {
  /// Everything it kept. Empty: it was never on this phone, or what it
  /// kept has been taken over already.
  Future<Map<String, Object?>> take();

  /// Removes what it kept.
  Future<void> forget();
}

final _session = RegExp(r'^fh_[A-Za-z0-9_-]+$');

/// What the old reader view called its three typefaces, as the ones this
/// app has.
const Map<String, ReaderFont> _faces = {
  'serif': ReaderFont.literata,
  'sans': ReaderFont.inter,
  'mono': ReaderFont.atkinsonMono,
};

/// A reader whose phone had the Android app before this one opens this
/// one for the first time (it arrives as an update of the same app): the
/// server they chose, their sign-in, and how they had the reader view's
/// text are taken over, so that nothing changes for them but the app.
/// What the old app kept is then removed: a sign-in left lying there would
/// outlive signing out.
///
/// Nothing this app already has is replaced.
Future<void> adoptOldAndroidApp(AppStore store, OldAppKept old) async {
  final kept = await old.take();
  if (kept.isEmpty) return;
  if (await store.read(StoreKey.server) == null &&
      await store.read(StoreKey.token) == null) {
    final server = _server(kept['server']);
    final session = kept['session'];
    if (server != null) {
      await store.write(StoreKey.server, server);
      // A sign-in is one on that server: without the server it is nothing.
      if (session is String && _session.hasMatch(session)) {
        await store.write(StoreKey.token, session);
      }
    }
  }
  final look = {
    for (final MapEntry(:key, :value) in kept.entries)
      if (key.startsWith('reader.') && key != 'reader.view')
        key.substring('reader.'.length): value,
  };
  if (look.isNotEmpty && await store.read(StoreKey.readerLook) == null) {
    await store.write(
      StoreKey.readerLook,
      jsonEncode(
        TextLook.fromJson({
          ...look,
          'font': _faces[look['font']]?.key,
          // (It kept the height of a line as words: "1.55".)
          'spacing': double.tryParse('${look['spacing']}'),
        }).toJson(),
      ),
    );
  }
  if (kept['reader.view'] == false &&
      await store.read(StoreKey.readerView) == null) {
    await store.write(StoreKey.readerView, 'site');
  }
  await old.forget();
}

/// [kept] if it is the address of a server: a web address with a host.
String? _server(Object? kept) {
  if (kept is! String) return null;
  final address = Uri.tryParse(kept);
  if (address == null || address.host.isEmpty) return null;
  if (!address.isScheme('https') && !address.isScheme('http')) return null;
  return kept;
}
