import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/application/offline/offline_fics.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fics.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late Outbox outbox;
  final id = idOf(longWay);

  /// The server itself, as the app tells it what was held.
  Future<HoardApi> server() async =>
      hoard.client(token: await store.read(StoreKey.token));

  /// The hoard as the reader sees it, reading a downloaded fic.
  Future<OfflineFics> fics() async =>
      OfflineFics(await server(), outbox, now: () => hoard.now);

  setUp(() async {
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    outbox = Outbox(store);
    // What the hoard said of the fic when it was downloaded: chapter 3.
    final api = hoard.client(token: await store.read(StoreKey.token));
    await outbox.remember('reader', await api.library(), (fic) => fic == id);
  });

  test(
    'with the server answering, all goes to it and nothing is held',
    () async {
      final entry = await (await fics()).progress(id, chapter: 4);
      expect(entry.lastChapter, 4);
      expect(outbox.holding, isFalse);
    },
  );

  test('with no connection, a chapter read is held, and the fic is as far '
      'on as the reader is; told when the server answers, in order', () async {
    hoard.unreachable = true;
    final offline = await fics();

    expect((await offline.lookup([id])).single.lastChapter, 3);
    expect((await offline.progress(id, chapter: 4)).lastChapter, 4);
    expect((await offline.progress(id, chapter: 5)).lastChapter, 5);
    expect((await offline.lookup([id])).single.lastChapter, 5);
    expect(outbox.holding, isTrue);

    // Still held after the app is closed and opened again.
    final again = Outbox(store);
    expect((await again.known(id))!.lastChapter, 5);

    expect(
      await again.send(await server()),
      isFalse,
      reason: 'still no server',
    );
    hoard.unreachable = false;
    expect(await again.send(await server()), isTrue);
    expect(again.holding, isFalse);
    expect((await held(hoard, store, id)).lastChapter, 5);
  });

  test('a place held with no connection is told with the time it was '
      'there: a newer one from elsewhere is not undone', () async {
    hoard.unreachable = true;
    await (await fics()).keepPlace(id, chapter: 4, fraction: 0.3);
    final then = hoard.now;

    hoard
      ..unreachable = false
      ..now = then.add(const Duration(hours: 1));
    final api = hoard.client(token: await store.read(StoreKey.token));
    await api.keepPlace(id, chapter: 4, fraction: 0.8);

    expect(await outbox.send(await server()), isTrue);
    expect((await held(hoard, store, id)).place?.fraction, 0.8);
  });

  test('a fic the phone knows nothing of is not read as if it were: the '
      'failure is said', () async {
    hoard.unreachable = true;
    final offline = await fics();
    expect(
      () => offline.progress(idOf(threeRooms), chapter: 2),
      throwsA(isA<Unreachable>()),
    );
  });

  test('what the server refuses for good (the fic was unhoarded) is let '
      'go, and the rest is told', () async {
    hoard.unreachable = true;
    final offline = await fics();
    await offline.progress(id, chapter: 4);
    await offline.keepPlace(id, chapter: 5, fraction: 0.5);
    hoard.unreachable = false;
    final api = hoard.client(token: await store.read(StoreKey.token));
    await api.unhoard(id);

    expect(await outbox.send(await server()), isTrue);
    expect(outbox.holding, isFalse);
    expect(
      (await api.library()).map((entry) => entry.work.id),
      isNot(contains(id)),
      reason: 'a fic unhoarded since stays unhoarded',
    );
  });

  test('cleared when the device is disconnected from the server, and read '
      'again from the phone when connecting back puts it there', () async {
    hoard.unreachable = true;
    await (await fics()).progress(id, chapter: 4);
    final keptForThem = await store.read(StoreKey.outbox);

    await outbox.clear();
    expect(await outbox.untold(), isFalse);

    // Connecting to that server again puts back what was kept for them,
    // and says so.
    await store.write(StoreKey.outbox, keptForThem);
    outbox.reread();
    expect(await outbox.untold(), isTrue);
  });

  group('a sign-in ended by the server, with reading not yet told it', () {
    /// As the session leaves the phone's store when the server ends the
    /// reader's sign-in, and tells what holds a copy to read it again.
    Future<void> signedOutByServer() async {
      await store.write(
        StoreKey.outbox,
        Outbox.untoldOf(await store.read(StoreKey.outbox)),
      );
      outbox.reread();
    }

    test('what was read stays on the phone for the reader it was, and is '
        'told the server when they sign in again; what the hoard said of '
        'the downloads goes with them', () async {
      hoard.unreachable = true;
      final offline = await fics();
      await offline.progress(id, chapter: 4);
      await offline.keepPlace(id, chapter: 5, fraction: 0.5);
      hoard.unreachable = false;

      await signedOutByServer();

      expect(await outbox.untold(), isTrue);
      expect(await outbox.known(id), isNull);
      final kept = await store.read(StoreKey.outbox);
      expect(kept, contains('"reader":"reader"'));
      expect(kept, isNot(contains('"known"')));

      // They sign in again: the hoard comes in, and what was held is told.
      final api = await server();
      await outbox.remember('reader', await api.library(), (fic) => false);
      expect(outbox.holding, isTrue);
      expect(await outbox.send(api), isTrue);
      final now = await held(hoard, store, id);
      expect(now.lastChapter, 4);
      expect(now.place?.chapter, 5);
      expect(await store.read(StoreKey.outbox), isNull);
    });

    test('someone else who signs in on the phone after them is not told '
        'it, and it is let go', () async {
      hoard.unreachable = true;
      await (await fics()).progress(id, chapter: 4);
      hoard.unreachable = false;
      await signedOutByServer();

      // (Someone with the same fic in their hoard, at its start.)
      final other = hoard.client(token: hoard.join('someone-else'));
      await other.observe([longWayNow]);
      await other.hoard(id);
      await outbox.remember(
        'someone-else',
        await other.library(),
        (_) => false,
      );

      expect(outbox.holding, isFalse);
      expect(await outbox.send(other), isTrue);
      expect((await other.entry(id)).lastChapter, 0);
      expect(await store.read(StoreKey.outbox), isNull);
    });

    test('with nothing untold, nothing stays', () async {
      await signedOutByServer();

      expect(await store.read(StoreKey.outbox), isNull);
      expect(await outbox.untold(), isFalse);
    });

    test('what an older app held, which did not say whose it was, is the '
        "reader's who holds the sign-in; with the sign-in ended it is "
        "nobody's, and goes", () async {
      hoard.unreachable = true;
      await (await fics()).progress(id, chapter: 4);
      // As the app before this one kept it: no reader named.
      final old = (await store.read(StoreKey.outbox))!
          .replaceFirst('"reader":"reader",', '');
      expect(old, isNot(contains('"reader"')));

      await store.write(StoreKey.outbox, old);
      outbox.reread();
      expect(await outbox.untold(), isTrue, reason: 'still held');
      hoard.unreachable = false;
      final api = await server();
      await outbox.remember('reader', await api.library(), (fic) => fic == id);
      expect(outbox.holding, isTrue, reason: 'and theirs to tell');

      await store.write(StoreKey.outbox, old);
      outbox.reread();
      await signedOutByServer();
      expect(await store.read(StoreKey.outbox), isNull);
    });

    test('what cannot be read is not kept', () async {
      expect(Outbox.untoldOf('not what this app wrote'), isNull);
      expect(Outbox.untoldOf('[1, 2]'), isNull);
      expect(Outbox.untoldOf(null), isNull);
    });
  });

  test('the server in trouble or busy is not a refusal for good: '
      'everything is kept and told next time', () async {
    hoard.unreachable = true;
    final offline = await fics();
    await offline.progress(id, chapter: 4);
    await offline.progress(id, chapter: 5);
    hoard
      ..unreachable = false
      ..failing = const ApiError(
        status: 500,
        code: 'internal',
        message: 'Something went wrong on the server.',
      );

    expect(await outbox.send(await server()), isFalse);
    expect(outbox.holding, isTrue);

    hoard.failing = const ApiError(
      status: 429,
      code: 'rate_limited',
      message: 'Too many requests.',
    );
    expect(await outbox.send(await server()), isFalse);
    expect(outbox.holding, isTrue);

    hoard.failing = null;
    expect(await outbox.send(await server()), isTrue);
    expect((await held(hoard, store, id)).lastChapter, 5);
  });

  test('a chapter read with no connection is told as of when it was read: '
      'an Undo then does not undo reading done elsewhere since', () async {
    hoard.unreachable = true;
    final offline = await fics();
    await offline.progress(id, chapter: 4);
    // Undo, in the reader: back to chapter 3.
    await offline.progress(id, chapter: 3, reread: true);
    final then = hoard.now;

    hoard
      ..unreachable = false
      ..now = then.add(const Duration(hours: 1));
    final api = hoard.client(token: await store.read(StoreKey.token));
    await api.progress(id, chapter: 6);

    expect(await outbox.send(await server()), isTrue);
    expect((await held(hoard, store, id)).lastChapter, 6);
  });
}
