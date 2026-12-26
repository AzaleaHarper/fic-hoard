// The words of the notification a check ends with.
import 'package:fic_hoard/domain/updates/fic_news.dart';
import 'package:fic_hoard/generated/app_localizations_en.dart';
import 'package:fic_hoard/presentation/updates/news_notice.dart';
import 'package:flutter_test/flutter_test.dart';

FicNews _news(String title, int chapters, {bool complete = false}) =>
    (key: 'ao3:1', title: title, chapters: chapters, complete: complete);

void main() {
  final words = AppLocalizationsEn();

  test('one fic', () {
    final notice = newsNotice(words, [_news('Paper Boats', 1)]);
    expect(notice.title, '1 fic has news');
    expect(notice.lines, ['Paper Boats: 1 new chapter']);
  });

  test('each fic with what is new of it', () {
    final notice = newsNotice(words, [
      _news('Paper Boats', 2),
      _news('Three Rooms', 1, complete: true),
      _news('Old Roads', 0, complete: true),
    ]);
    expect(notice.title, '3 fics have news');
    expect(notice.lines, [
      'Paper Boats: 2 new chapters',
      'Three Rooms: 1 new chapter, now complete',
      'Old Roads: now complete',
    ]);
  });

  test('as many as fit are all named; of more, how many more there are', () {
    List<FicNews> some(int count) => [
      for (var n = 1; n <= count; n++) _news('Fic $n', 1),
    ];
    expect(newsNotice(words, some(6)).lines, hasLength(6));
    expect(newsNotice(words, some(6)).lines.last, 'Fic 6: 1 new chapter');
    final more = newsNotice(words, some(9));
    expect(more.title, '9 fics have news');
    expect(more.lines, hasLength(6));
    expect(more.lines[4], 'Fic 5: 1 new chapter');
    expect(more.lines.last, 'and 4 more');
  });
}
