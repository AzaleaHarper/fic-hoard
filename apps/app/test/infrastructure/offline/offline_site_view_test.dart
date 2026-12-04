import 'dart:convert';

import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/offline/offline_site_view.dart';
import 'package:flutter_test/flutter_test.dart';

const _fic = WorkId(site: 'ao3', siteWorkId: '4040');

Uri _first() => Uri.parse('https://archiveofourown.org/works/4040');
Uri _at(int n) =>
    Uri.parse('https://archiveofourown.org/works/4040/chapters/${n * 10}');

/// What the page script told of chapter [n] of 3, read from its page.
String _told(int n) => jsonEncode({
  'site': 'ao3',
  'title': 'The Long Way Round',
  'authors': ['quillfeather'],
  'here': n,
  'of': 3,
  'parts': [
    {'title': 'Chapter $n', 'html': '<p>Kept text of chapter $n.</p>'},
  ],
  'prev': n > 1 ? '${_at(n - 1)}' : null,
  'next': n < 3 ? '${_at(n + 1)}' : null,
});

class _Kept implements CopyStore {
  @override
  Future<String?> chapter(WorkId fic, int here) async =>
      here >= 1 && here <= 3 ? _told(here) : null;

  @override
  Future<List<KeptCopy>> copies() async => const [];
  @override
  Future<void> keep(KeptCopy copy) async {}
  @override
  Future<void> keepChapter(WorkId fic, int here, String answer) async {}
  @override
  Future<void> forget(WorkId fic) async {}

  @override
  Future<void> forgetAll() async {}
}

class _Heard implements SiteEvents {
  int starts = 0;
  int finishes = 0;
  @override
  void pageStarted() => starts++;
  @override
  void pageFinished() => finishes++;
  @override
  void pageDied() {}
  @override
  void wentOutside(Uri address, {bool? pressed}) {}
}

void main() {
  // Chapter 1 kept from the fic's own page, as a download starts there.
  final copy = KeptCopy(
    fic: _fic,
    title: 'The Long Way Round',
    authors: const ['quillfeather'],
    chapters: [
      KeptChapter(here: 1, address: _first()),
      KeptChapter(here: 2, address: _at(2)),
      KeptChapter(here: 3, address: _at(3)),
    ],
    keptAt: DateTime.utc(2026, 12, 3),
    meta: const {'title': 'The Long Way Round', 'chaptersPosted': 3},
  );

  late OfflineSiteView view;
  late _Heard heard;

  setUp(() {
    view = OfflineSiteView(_Kept(), copy, start: 2);
    heard = _Heard();
    view.events = heard;
  });

  Future<int?> here() async => switch (await view.look()) {
    StoryPage(:final here) => here,
    _ => null,
  };

  test('a kept chapter is read from the phone as its page told it, and is '
      'a page of the fic as the reader knows one', () async {
    await view.open(_at(2));

    expect(await view.address(), _at(2));
    final page = await view.look();
    expect(page, isA<StoryPage>());
    expect((page! as StoryPage).fic, _fic);
    expect((page as StoryPage).posted, 3);
    expect((await view.chapter())!.parts.single.title, 'Chapter 2');
    expect((heard.starts, heard.finishes), (1, 1));
  });

  test('the next and previous chapters, as the chapter showing names '
      'them, are the kept ones', () async {
    await view.open(_at(2));
    await view.open((await view.chapter())!.previous!);
    expect(
      await here(),
      1,
      reason: "chapter 1's page on the site, kept as the fic's own",
    );

    await view.open((await view.chapter())!.next!);
    await view.open((await view.chapter())!.next!);
    expect(await here(), 3);
    expect((await view.chapter())!.next, isNull);

    expect(await view.back(), isTrue);
    expect(await here(), 2);
  });

  test("an address of the fic's that does not say which chapter opens "
      'where the reader is', () async {
    await view.open(
      Uri.parse('https://archiveofourown.org/works/4040/navigate'),
    );
    expect(await here(), 2);
  });

  test('"go on at chapter 3", as the server writes it, opens chapter 3; '
      'one not kept yet opens the last kept', () async {
    await view.open(
      Uri.parse('https://archiveofourown.org/works/4040/navigate#chapter-3'),
    );
    expect(await here(), 3);
    await view.open(
      Uri.parse('https://archiveofourown.org/works/4040/navigate#chapter-9'),
    );
    expect(await here(), 3);
  });

  test('anything else is not opened: nothing is fetched', () async {
    await view.open(Uri.parse('https://archiveofourown.org/works/5050'));
    await view.open(Uri.parse('https://example.org/'));
    expect(await view.address(), isNull);
    expect(await view.look(), isA<OtherPage>());
    expect(heard.starts, 0);
  });
}
