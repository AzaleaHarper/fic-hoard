import 'package:fic_hoard/application/app_store.dart';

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
