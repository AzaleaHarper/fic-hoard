// Where the app keeps things on the device: what says who someone is, in
// the device's secure storage; the rest with the app's preferences.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/device_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<Map<String, String>> secrets() =>
      const FlutterSecureStorage().readAll();

  test('a sign-in, and the sign-ins kept for other servers, are kept in '
      'secure storage and nowhere else', () async {
    final store = DeviceStore();

    for (final key in StoreKey.values) {
      await store.write(key, 'kept ${key.name}');
    }

    expect(StoreKey.values.where((key) => key.secret), [
      StoreKey.token,
      StoreKey.signIns,
    ]);
    expect(await secrets(), {
      'fichoard.token': 'kept token',
      'fichoard.signIns': 'kept signIns',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {
      for (final key in StoreKey.values)
        if (!key.secret) 'fichoard.${key.name}',
    });
    for (final key in StoreKey.values) {
      expect(await store.read(key), 'kept ${key.name}', reason: key.name);
    }
  });

  test('what is forgotten is gone from where it was', () async {
    final store = DeviceStore();
    for (final key in StoreKey.values) {
      await store.write(key, 'kept');
    }

    for (final key in StoreKey.values) {
      await store.write(key, null);
    }

    expect(await secrets(), isEmpty);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    for (final key in StoreKey.values) {
      expect(await store.read(key), isNull, reason: key.name);
    }
  });

  test('where there is no secure storage to use (a page that did not come '
      'over a protected connection), a sign-in is kept with the rest: '
      'signing in works there', () async {
    final store = DeviceStore(plain: true);

    await store.write(StoreKey.token, 'fh_token');
    await store.write(StoreKey.signIns, '{}');

    expect(await secrets(), isEmpty);
    expect(await store.read(StoreKey.token), 'fh_token');
    expect(await store.read(StoreKey.signIns), '{}');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('fichoard.token'), 'fh_token');

    await store.write(StoreKey.token, null);

    expect(await store.read(StoreKey.token), isNull);
    expect(prefs.getString('fichoard.token'), isNull);
  });
}
