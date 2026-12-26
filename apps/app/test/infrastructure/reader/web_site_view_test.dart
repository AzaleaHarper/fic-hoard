// A fic site's page in the phone's web view: what is let load in it, what
// is run in it, and how its answers come back. (The web view itself is a
// stand-in here; the real one is driven on a phone by the device tests.)
@TestOn('vm')
library;

// What is run in a page is compared piece by piece, as it is put together.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/reader/stand_ins.dart';
import 'package:fic_hoard/infrastructure/reader/web_site_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../helpers/fake_web_view.dart';

const _script = '/* the page script */';
final Uri _chapter = Uri.parse(
  'https://archiveofourown.org/works/1234567/chapters/40',
);
final Uri _search = Uri.parse(
  'https://archiveofourown.org/works/search?q=rain',
);

final String _story = jsonEncode({
  'kind': 'story',
  'site': 'ao3',
  'work': {'site': 'ao3', 'siteWorkId': '1234567', 'title': 'The Long Way'},
  'here': 4,
  'whole': false,
  'end': false,
  'at': 0.25,
});

class _Events implements SiteEvents {
  final said = <String>[];

  @override
  void pageStarted() => said.add('started');

  @override
  void pageFinished() => said.add('finished');

  @override
  void wentOutside(Uri address, {bool? pressed}) => said.add(
    pressed == null ? 'outside $address' : 'outside $address pressed $pressed',
  );

  @override
  void pageDied() => said.add('died');
}

class _Dialogs implements SiteDialogs {
  new({required this.answer});

  final bool answer;
  final shown = <String>[];

  @override
  Future<void> say(String message) async => shown.add('say $message');

  @override
  Future<bool> ask(String message) async {
    shown.add('ask $message');
    return answer;
  }
}

void main() {
  late FakeWebPlatform platform;
  late WebSiteView view;
  late _Events events;

  FakeWeb web() => platform.web;

  setUp(() {
    platform = FakeWebPlatform.use();
    events = _Events();
    view = WebSiteView(script: _script)..events = events;
  });

  test(
    'scripts are on, and the paper colour shows before a page does',
    () async {
      await view.open(_chapter);

      expect(web().scripts, JavaScriptMode.unrestricted);
      expect(web().background, const Color(0xFFFBF7EF));
    },
  );

  test('a page of a fic site is opened, and says when it starts and when '
      'it has loaded, with the page script in it by then', () async {
    web().slow = true;
    await view.open(_chapter);

    expect(web().history, ['$_chapter']);
    expect(events.said, ['started']);
    expect(web().ran, isEmpty);

    web().finish();
    await pumpEventQueue();

    expect(web().ran, [_script]);
    expect(events.said, ['started', 'finished']);
    expect(await view.address(), _chapter);
  });

  test('nothing but a fic site’s page is ever opened or put in its '
      'place', () async {
    await view.open(_chapter);
    final ran = web().ran.length;

    for (final elsewhere in [
      'https://example.org/works/1',
      'http://archiveofourown.org/works/1',
      'file:///data/data/app.fichoard/shared_prefs/x.xml',
      'javascript:alert(1)',
    ]) {
      await view.open(Uri.parse(elsewhere));
      await view.replace(Uri.parse(elsewhere));
    }

    expect(web().history, ['$_chapter']);
    expect(web().ran, hasLength(ran));
  });

  test('a page may go on to another page of a fic site, and nowhere '
      'else: that is stopped, and said', () async {
    await view.open(_chapter);
    events.said.clear();

    expect(await web().go('$_search'), isTrue);
    await pumpEventQueue();
    expect(await web().go('https://example.org/prize'), isFalse);
    expect(await web().go('intent://scan/#Intent;scheme=zxing;end'), isFalse);
    expect(await web().go('http://archiveofourown.org/works/1'), isFalse);
    await pumpEventQueue();

    expect(web().history, ['$_chapter', '$_search']);
    expect(events.said, [
      'started',
      'finished',
      'outside https://example.org/prize',
      'outside intent://scan/#Intent;scheme=zxing;end',
      'outside http://archiveofourown.org/works/1',
    ]);
  });

  group('on Android, with the app’s own guard over the web view', () {
    const channel = MethodChannel('app.fichoard/site');
    final asked = <MethodCall>[];
    var stands = true;

    /// What the guard says from Android's side.
    Future<void> guardSays(String method, Map<String, Object?> what) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              channel.name,
              channel.codec.encodeMethodCall(MethodCall(method, what)),
              (_) {},
            );

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      asked.clear();
      stands = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            asked.add(call);
            return stands;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      view = WebSiteView(script: _script, androidView: (_) => 7)
        ..events = events;
    });

    test('the guard is stood over that web view, once the web view has '
        'been told what to ask before a page goes anywhere', () async {
      await view.open(_chapter);

      expect(asked.single.method, 'guard');
      // With whose pages a page may go on to by itself: the fic sites'.
      expect(asked.single.arguments, {
        'view': 7,
        'allowed': [
          'https://archiveofourown.org',
          'https://www.fanfiction.net',
          'https://m.fanfiction.net',
          'https://fanfiction.net',
          'https://forums.spacebattles.com',
          'https://forum.spacebattles.com',
          'https://forums.sufficientvelocity.com',
        ],
      });
      expect(web().navigation?.request, isNotNull);
    });

    test("in the app's own tests on a device, those are the sites' "
        'stand-ins, and not the sites', () async {
      final standing = WebSiteView(
        script: _script,
        androidView: (_) => 8,
        standIns: StandIns.from('archiveofourown.org=http://10.0.2.2:8790'),
      );

      await standing.open(_chapter);

      // (The web view every test here starts with has its own guard.)
      expect(
        [
          for (final call in asked)
            if ((call.arguments as Map)['view'] == 8) call.arguments,
        ],
        [
          {
            'view': 8,
            'allowed': ['http://10.0.2.2:8790'],
          },
        ],
      );
    });

    test('the page’s process dying is said, for this web view and no '
        'other', () async {
      await view.open(_chapter);
      events.said.clear();

      await guardSays('died', {'view': 8});
      expect(events.said, isEmpty);

      await guardSays('died', {'view': 7});
      expect(events.said, ['died']);
    });

    test('somewhere a page goes is said with whether a link was pressed '
        'for it; a press is for one going, and for that address', () async {
      await view.open(_chapter);
      events.said.clear();

      await guardSays('asked', {
        'view': 7,
        'url': 'https://example.org/blog',
        'pressed': true,
      });
      expect(await web().go('https://example.org/blog'), isFalse);
      expect(await web().go('https://example.org/blog'), isFalse);

      await guardSays('asked', {
        'view': 7,
        'url': 'https://example.org/prize',
        'pressed': false,
      });
      expect(await web().go('https://example.org/prize'), isFalse);

      await guardSays('asked', {
        'view': 7,
        'url': 'https://example.org/one',
        'pressed': true,
      });
      expect(await web().go('https://example.org/another'), isFalse);

      expect(events.said, [
        'outside https://example.org/blog pressed true',
        'outside https://example.org/blog',
        'outside https://example.org/prize pressed false',
        'outside https://example.org/another',
      ]);
    });

    group('a page refused as asked for too often says how long to wait', () {
      Future<Duration?> waited(String after, {String? url}) async {
        web()
          ..slow = true
          ..answers = (_) => _story;
        await view.open(_chapter);
        web().refuse('$_chapter', 429);
        await guardSays('wait', {
          'view': 7,
          'url': url ?? '$_chapter',
          'after': after,
        });
        web().finish();
        await pumpEventQueue();
        return (await view.look() as TooOften?)!.wait;
      }

      test('in seconds', () async {
        expect(await waited('7200'), const Duration(hours: 2));
      });

      test('until a moment', () async {
        final until = DateTime.now().add(const Duration(hours: 3));
        final left = await waited(HttpDate.format(until));
        expect(left!.inMinutes, inInclusiveRange(178, 180));
      });

      test('until one that is past, or in no way that can be read, or for '
          'another address: nothing', () async {
        expect(await waited('Mon, 01 Jan 2024 00:00:00 GMT'), isNull);
        expect(await waited('soon'), isNull);
        expect(await waited('-5'), isNull);
        expect(await waited('60', url: '$_search'), isNull);
      });
    });

    test('where no guard can be stood, nothing is said of presses', () async {
      stands = false;
      view = WebSiteView(script: _script, androidView: (_) => 9)
        ..events = events;
      await view.open(_chapter);
      events.said.clear();

      await guardSays('asked', {
        'view': 9,
        'url': 'https://example.org/blog',
        'pressed': true,
      });
      await guardSays('died', {'view': 9});
      expect(await web().go('https://example.org/blog'), isFalse);

      expect(events.said, ['outside https://example.org/blog']);
    });
  });

  test('a frame inside a page is left to itself', () async {
    await view.open(_chapter);
    events.said.clear();

    final let = await web().go(
      'https://example.org/embedded-video',
      mainFrame: false,
    );

    expect(let, isTrue);
    expect(events.said, isEmpty);
    expect(web().history, ['$_chapter']);
  });

  group("in the app's own tests on a device, a site's pages come from "
      'a stand-in', () {
    const pages = 'http://10.0.2.2:8788';
    late WebSiteView standing;

    setUp(() {
      standing = WebSiteView(
        script: _script,
        standIns: StandIns.from(
          'archiveofourown.org=$pages, www.fanfiction.net=http://10.0.2.2:8789/',
        ),
      )..events = events;
    });

    test('the page is fetched from it, and everybody is told the '
        "site's own address", () async {
      await standing.open(_chapter);

      expect(web().history, ['$pages${_chapter.path}']);
      expect(await standing.address(), _chapter);
    });

    test('a page it answered with "429 Too Many Requests" is the site '
        'saying it is asked too often', () async {
      web().slow = true;
      await standing.open(_chapter);
      web()
        ..refuse('$pages${_chapter.path}', 429)
        ..finish();
      await pumpEventQueue();

      expect(await standing.look(), isA<TooOften>());
    });

    test('the page script reads the page as the site’s, and what it '
        'answers names the site', () async {
      await standing.open(_chapter);
      web().answers = (_) => jsonEncode({
        'site': 'ao3',
        'title': 'A Study in Rain',
        'authors': ['someone'],
        'here': 3,
        'of': 12,
        'parts': [
          {
            'title': 'Three',
            'html': '<p>See <a href="$pages/works/9">nine</a>.</p>',
          },
        ],
        'prev': null,
        'next': '$pages/works/1234567/chapters/445',
      });

      final chapter = await standing.chapter();

      expect(
        web().ran.last,
        contains('FicHoardPage.chapter(${jsonEncode('$_chapter')})'),
      );
      expect(
        '${chapter!.next}',
        'https://archiveofourown.org/works/1234567/chapters/445',
      );
      expect(
        outline(chapter.parts.single.text),
        contains('-> https://archiveofourown.org/works/9'),
      );

      web().answers = (_) => _story;
      expect(await standing.look(), isA<StoryPage>());
      expect(
        web().ran.last,
        contains('FicHoardPage.read(${jsonEncode('$_chapter')})'),
      );
    });

    test('a page goes on to another of its stand-in as to another of the '
        'site; a link to the site itself is taken to the stand-in; '
        'anywhere else is still stopped, and said', () async {
      await standing.open(_chapter);
      events.said.clear();

      expect(await web().go('$pages${_search.path}'), isTrue);
      await pumpEventQueue();
      expect(
        await standing.address(),
        Uri.parse('https://${_search.host}${_search.path}'),
      );

      expect(await web().go('https://archiveofourown.org/works/77'), isFalse);
      await pumpEventQueue();
      expect(web().history.last, '$pages/works/77');

      expect(await web().go('http://10.0.2.2:9999/works/1'), isFalse);
      expect(await web().go('https://example.org/prize'), isFalse);
      await pumpEventQueue();
      expect(events.said.where((said) => said.startsWith('outside')), [
        'outside http://10.0.2.2:9999/works/1',
        'outside https://example.org/prize',
      ]);
    });

    test('putting another page in its place puts the stand-in’s', () async {
      await standing.open(_chapter);

      await standing.replace(
        Uri.parse('https://www.fanfiction.net/s/808/2/Some-Title'),
      );

      expect(
        web().ran.last,
        contains('location.replace("http://10.0.2.2:8789/s/808/2/Some-Title")'),
      );
    });

    test('what is written of the stand-ins is read with care: nothing '
        'usable is none at all', () {
      for (final written in ['', ' ', 'archiveofourown.org', '=x', 'a=b']) {
        expect(StandIns.from(written), isNull, reason: '"$written"');
      }
      final one = StandIns.from('Archiveofourown.org=http://10.0.2.2:8788')!;
      final real = Uri.parse('https://archiveofourown.org/works/1?view=full#c');

      expect('${one.shown(real)}', 'http://10.0.2.2:8788/works/1?view=full#c');
      expect(one.real(one.shown(real)), real);
      expect(
        one.shown(Uri.parse('https://example.org/x')),
        Uri.parse('https://example.org/x'),
      );
      // (As JSON may write its slashes.)
      expect(
        one.realIn(r'{"next":"http:\/\/10.0.2.2:8788\/works\/2"}'),
        r'{"next":"https:\/\/archiveofourown.org\/works\/2"}',
      );
    });
  });

  group('what a page says it is', () {
    test('is asked of the page script, and read whether the phone hands '
        'it back quoted or as it is', () async {
      await view.open(_chapter);
      for (final handed in [jsonEncode(_story), _story]) {
        web().answers = (_) => handed;

        final page = await view.look() as StoryPage?;

        expect(page!.fic?.siteWorkId, '1234567');
        expect(page.here, 4);
        expect(page.through, 0.25);
      }
      expect(
        web().ran.last,
        '(function(){try{return '
        "typeof FicHoardPage==='undefined'?'':FicHoardPage.read(null)"
        "}catch(e){return ''}})()",
      );
    });

    test('is nothing while the page has no answer', () async {
      await view.open(_chapter);
      for (final handed in ['""', '', 7, true, '"{"', 'null', '"7"']) {
        web().answers = (_) => handed;

        expect(await view.look(), isNull, reason: '$handed');
      }
    });

    test('is nothing when the page has gone, or is going', () async {
      await view.open(_chapter);
      web().answers = (_) => _story;

      web().whileAnswering = () => web().history.add('$_search');
      expect(await view.look(), isNull);

      web()
        ..whileAnswering = null
        ..gone = true;
      expect(await view.look(), isNull);
      expect(await view.chapter(), isNull);
    });

    test('is not asked before a page is open', () async {
      expect(await view.look(), isNull);
      expect(await view.chapter(), isNull);
      expect(await view.address(), isNull);
      expect(web().ran, isEmpty);
    });

    test('is the site saying it is asked too often, where the site '
        'answered the page itself with "429 Too Many Requests": whatever '
        'the page says, which is not asked', () async {
      web()
        ..slow = true
        ..answers = (_) => _story;
      await view.open(_chapter);
      web()
        ..refuse('$_chapter', 429)
        ..finish();
      await pumpEventQueue();
      final ran = web().ran.length;

      expect(await view.look(), isA<TooOften>());
      expect(web().ran, hasLength(ran));
    });

    test('is what the page says, where the site refused something else: '
        'a picture of the page so, or the page itself for another '
        'reason', () async {
      web()
        ..slow = true
        ..answers = (_) => _story;
      await view.open(_chapter);
      web()
        ..refuse('https://archiveofourown.org/images/one.png', 429)
        ..refuse('$_chapter', 404)
        ..refuse('$_chapter', 503)
        ..finish();
      await pumpEventQueue();

      expect(await view.look(), isA<StoryPage>());
    });

    for (final (number, gone) in [(404, true), (410, true), (503, false)]) {
      test('answered with $number, says ${gone ? '' : 'not '}that there is '
          'no such page', () async {
        web()
          ..slow = true
          ..answers = (_) => jsonEncode({'kind': 'other', 'ofFic': true});
        await view.open(_chapter);
        web()
          ..refuse('$_chapter', number)
          ..finish();
        await pumpEventQueue();
        expect((await view.look() as OtherPage?)!.gone, gone);
      });
    }

    test('is the page’s own again at the next page, one at the same '
        'address too', () async {
      web()
        ..slow = true
        ..answers = (_) => _story;
      await view.open(_chapter);
      web()
        ..refuse('$_chapter', 429)
        ..finish();
      await pumpEventQueue();
      expect(await view.look(), isA<TooOften>());

      // (Asked again, and given.)
      await view.open(_chapter);
      web().finish();
      await pumpEventQueue();

      expect(await view.look(), isA<StoryPage>());
    });

    test('is not the refusal of the page before, once another is on its '
        'way', () async {
      web()
        ..slow = true
        ..answers = (_) => _story;
      await view.open(_chapter);
      web()
        ..refuse('$_chapter', 429)
        ..finish();
      await pumpEventQueue();

      // (Gone on to another page, which has not finished loading.)
      expect(await web().go('$_search'), isTrue);

      expect(await view.look(), isNot(isA<TooOften>()));
    });

    test(
      'a refusal told of an address with a place in the page in it (as '
      'the phone has what it asked for) is that page’s all the same',
      () async {
        web()
          ..slow = true
          ..answers = (_) => _story;
        await view.open(Uri.parse('$_chapter#workskin'));
        web()
          ..refuse('$_chapter#workskin', 429)
          ..finish();
        await pumpEventQueue();

        expect(await view.look(), isA<TooOften>());
      },
    );

    test('a refusal the phone tells of before it says the page has '
        'started is that page’s all the same; so is one for a page '
        'opened at a place in it', () async {
      await view.open(_search);
      web()
        ..slow = true
        ..answers = (_) => _story;
      // (A page gone to by a link or a script of the page before: the
      // phone says it has started only once its answer has come.)
      web().refuse('$_chapter', 429);
      expect(await web().go('$_chapter#workskin'), isTrue);
      web().finish();
      await pumpEventQueue();

      expect(await view.look(), isA<TooOften>());
    });
  });

  test('the chapter is asked of the page script, made safe to draw', () async {
    await view.open(_chapter);
    web().answers = (_) => jsonEncode(
      jsonEncode({
        'site': 'ao3',
        'title': 'The Long Way',
        'authors': ['quillfeather'],
        'here': 4,
        'of': 7,
        'parts': [
          {
            'title': 'Chapter 4',
            'before': <Object>[],
            'html': '<p>Rain.</p><script>alert(1)</script>',
            'after': <Object>[],
          },
        ],
        'prev': null,
        'next': 'https://example.org/elsewhere',
      }),
    );

    final chapter = await view.chapter();

    expect(chapter?.title, 'The Long Way');
    expect(chapter?.here, 4);
    expect(chapter?.parts.single.text, hasLength(1));
    expect(chapter?.next, isNull);
    expect(
      web().ran.last,
      "(function(){try{return FicHoardPage.chapter(null)}catch(e){return ''}})"
      '()',
    );
  });

  test('the page is scrolled to a place in its chapter, and to nowhere '
      'that is not one', () async {
    await view.open(_chapter);

    await view.goTo(0.425);
    expect(
      web().ran.last,
      '(function(){try{FicHoardPage.goTo(0.425)}catch(e){}})()',
    );

    final ran = web().ran.length;
    for (final nowhere in [-0.1, 1.5, double.nan, double.infinity]) {
      await view.goTo(nowhere);
    }
    expect(web().ran, hasLength(ran));
  });

  test('what is hoarded is given to the page script to draw, as words it '
      'reads itself', () async {
    await view.open(_search);

    await view.mark({
      '1234567': const ListingMark(
        status: 'reading',
        lastChapter: 3,
        newChapters: 2,
        chaptersPosted: 7,
      ),
      '"); alert(1); ("': const ListingMark(
        status: 'to_read',
        lastChapter: 0,
        newChapters: 0,
      ),
    });

    final ran = web().ran.last;
    const before = '(function(){try{FicHoardPage.mark(';
    const after = ')}catch(e){}})()';
    expect(ran, startsWith(before));
    expect(ran, endsWith(after));
    // One string, whatever is in it: nothing of it is script.
    final given = jsonDecode(
      ran.substring(before.length, ran.length - after.length),
    );
    expect(jsonDecode(given as String), {
      '1234567': {
        'status': 'reading',
        'lastChapter': 3,
        'chaptersPosted': 7,
        'newChapters': 2,
      },
      '"); alert(1); ("': {
        'status': 'to_read',
        'lastChapter': 0,
        'chaptersPosted': null,
        'newChapters': 0,
      },
    });
  });

  test(
    'a page is put in the place of the one showing by the page itself',
    () async {
      await view.open(_search);

      await view.replace(_chapter);

      expect(
        web().ran.last,
        '(function(){try{location.replace('
        '"https://archiveofourown.org/works/1234567/chapters/40"'
        ')}catch(e){}})()',
      );
    },
  );

  test('going back goes back a page, and says when there is none', () async {
    await view.open(_search);
    expect(await view.back(), isFalse);

    await view.open(_chapter);
    expect(await view.back(), isTrue);

    expect(await view.address(), _search);
    expect(await view.back(), isFalse);
  });

  test('a page that has gone is not a failure of the app', () async {
    await view.open(_chapter);
    web().gone = true;

    await view.goTo(0.5);
    await view.mark({});
    await view.replace(_search);
    web().finish();
    await pumpEventQueue();

    expect(events.said.last, 'finished');
  });

  group('a window on a fic site’s pages', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final phone in [TargetPlatform.android, TargetPlatform.iOS]) {
      test('is made on a phone ($phone), with the page script the app '
          'carries in it', () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        debugDefaultTargetPlatformOverride = phone;

        final open = await siteWindowHere();
        final window = open!();
        await window.view.open(_chapter);
        await pumpEventQueue();

        expect(window.view, isA<WebSiteView>());
        expect(window.window, isA<WebViewWidget>());
        // The script that answers for a page: the built one, whole.
        expect(web().ran.single, contains('FicHoardPage'));
        expect(web().ran.single.length, greaterThan(10000));
        debugDefaultTargetPlatformOverride = null;
      });
    }

    test('is not to be had where there is no web view', () async {
      for (final desk in [
        TargetPlatform.linux,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      ]) {
        debugDefaultTargetPlatformOverride = desk;

        expect(await siteWindowHere(), isNull, reason: '$desk');
      }
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('what a page wants said or asked', () {
    test('is put to the reader, and their answer given back', () async {
      await view.open(_chapter);
      final dialogs = _Dialogs(answer: true);
      view.dialogs = dialogs;

      await web().alert!(
        const JavaScriptAlertDialogRequest(message: 'Saved.', url: 'x'),
      );
      final yes = await web().confirm!(
        const JavaScriptConfirmDialogRequest(message: 'Delete?', url: 'x'),
      );

      expect(dialogs.shown, ['say Saved.', 'ask Delete?']);
      expect(yes, isTrue);
    });

    test('is answered no when there is nobody to ask', () async {
      await view.open(_chapter);

      await web().alert!(
        const JavaScriptAlertDialogRequest(message: 'Saved.', url: 'x'),
      );
      final yes = await web().confirm!(
        const JavaScriptConfirmDialogRequest(message: 'Delete?', url: 'x'),
      );

      expect(yes, isFalse);
    });
  });
}
