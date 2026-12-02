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
}

/// The device's own storage: preferences for the address, the platform's
/// secure storage (Keystore, Keychain) for the token.
class DeviceStore implements AppStore {
  new({FlutterSecureStorage? secure})
    : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  static const _serverKey = 'fichoard.server';
  static const _tokenKey = 'fichoard.token';

  @override
  Future<String?> read(StoreKey key) async => switch (key) {
    StoreKey.server => (await SharedPreferences.getInstance()).getString(
      _serverKey,
    ),
    StoreKey.token => await _secure.read(key: _tokenKey),
  };

  @override
  Future<void> write(StoreKey key, String? value) async {
    switch (key) {
      case StoreKey.server:
        final prefs = await SharedPreferences.getInstance();
        if (value == null) {
          await prefs.remove(_serverKey);
        } else {
          await prefs.setString(_serverKey, value);
        }
      case StoreKey.token:
        if (value == null) {
          await _secure.delete(key: _tokenKey);
        } else {
          await _secure.write(key: _tokenKey, value: value);
        }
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
