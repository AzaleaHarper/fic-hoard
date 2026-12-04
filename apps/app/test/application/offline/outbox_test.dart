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
    await outbox.remember(await api.library(), (fic) => fic == id);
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
