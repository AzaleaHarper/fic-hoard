import 'package:fic_hoard/application/app_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The device's own storage: the platform's secure storage (Keystore,
/// Keychain) for the sign-in, preferences for the rest.
class DeviceStore implements AppStore {
  new({FlutterSecureStorage? secure, this.plain = false})
    : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  /// True where there is no secure storage to use: a browser showing a
  /// page that did not come over a protected connection (a server at home
  /// without TLS) refuses it. The sign-in is then kept with the rest, as
  /// the web app before this one kept it.
  final bool plain;

  static String _name(StoreKey key) => 'fichoard.${key.name}';

  @override
  Future<String?> read(StoreKey key) async => key.secret && !plain
      ? await _secure.read(key: _name(key))
      : (await SharedPreferences.getInstance()).getString(_name(key));

  @override
  Future<void> write(StoreKey key, String? value) async {
    if (key.secret && !plain) {
      if (value == null) {
        await _secure.delete(key: _name(key));
      } else {
        await _secure.write(key: _name(key), value: value);
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_name(key));
    } else {
      await prefs.setString(_name(key), value);
    }
  }
}
