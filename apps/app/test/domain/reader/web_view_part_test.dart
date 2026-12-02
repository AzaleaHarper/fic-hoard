import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  WebViewPart part(int version) =>
      WebViewPart(package: 'com.google.android.webview', version: version);

  test('a fic is read with version 105 and newer, and not with older', () {
    expect(WebViewPart.oldest, 105);
    expect(part(104).tooOld, isTrue);
    expect(part(69).tooOld, isTrue);
    expect(part(1).tooOld, isTrue);
    expect(part(105).tooOld, isFalse);
    expect(part(143).tooOld, isFalse);
  });

  test('one that does not say its version is tried', () {
    expect(part(0).tooOld, isFalse);
  });
}
