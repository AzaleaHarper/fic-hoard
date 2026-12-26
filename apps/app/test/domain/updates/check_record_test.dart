import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('what came of a check is read back as it was kept', () {
    final kept = CheckRecord(
      at: DateTime.utc(2026, 6, 15, 7, 40),
      read: 12,
      news: 2,
      unread: 4,
      nothingDue: true,
      oldWebView: const (package: 'part', version: 69),
      asks: const {'ffn': (fics: 3, url: 'https://www.fanfiction.net/s/555')},
    );
    final again = CheckRecord.fromJson(kept.toJson())!;
    expect(again.at, kept.at);
    expect(again.read, 12);
    expect(again.news, 2);
    expect(again.asks, kept.asks);
    expect(again.unread, 4);
    expect(again.nothingDue, isTrue);
    expect(again.oldWebView, kept.oldWebView);
  });

  test('nothing kept, or nothing that can be read, is no check', () {
    for (final kept in [null, '', '[]', '{"at":"soon"}', '{"read":1}']) {
      expect(CheckRecord.fromJson(kept), isNull, reason: '$kept');
    }
  });
}
