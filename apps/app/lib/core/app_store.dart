import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The little the app keeps on the device between runs: which server, and
/// the sign-in to it.
abstract interface class AppStore {
  Future<String?> read(StoreKey key);

  /// Keeps [value] under [key]; null forgets it.
  Future<void> write(StoreKey key, String? value);
}

enum StoreKey {
  /// The server's address, as the reader gave it.
  server,

  /// The sign-in token. Kept in the device's secure storage.
  token,

  /// How the reader last had their hoard shown: shelf, filters, order.
  hoardView,

  /// The finished fics the reader chose not to be asked about.
  asked,

  /// The reader's name on Archive of Our Own, typed to make the links to
  /// their lists there. Never sent to the server.
  ao3Name,
}

/// The device's own storage: the platform's secure storage (Keystore,
/// Keychain) for the token, preferences for the rest.
class DeviceStore implements AppStore {
  new({FlutterSecureStorage? secure})
    : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  static String _name(StoreKey key) => 'fichoard.${key.name}';

  @override
  Future<String?> read(StoreKey key) async => key == StoreKey.token
      ? await _secure.read(key: _name(key))
      : (await SharedPreferences.getInstance()).getString(_name(key));

  @override
  Future<void> write(StoreKey key, String? value) async {
    if (key == StoreKey.token) {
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

/// A store that forgets when the app stops. For tests.
class MemoryStore implements AppStore {
  new([Map<StoreKey, String>? kept]) : _kept = {...?kept};

  final Map<StoreKey, String> _kept;

  @override
  Future<String?> read(StoreKey key) async => _kept[key];

  @override
  Future<void> write(StoreKey key, String? value) async {
    if (value == null) {
      _kept.remove(key);
    } else {
      _kept[key] = value;
    }
  }
}
