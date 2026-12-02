import 'package:fic_hoard/application/opened_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// On Android, through the app's own Android code (`MainActivity.kt`): the
/// link the app was opened with, kept there until it is taken here; and
/// the phone's browser.
class DeviceLinks implements OpenedLinks {
  const new();

  static const _channel = MethodChannel('app.fichoard/open');

  @override
  Future<String?> take() => _channel.invokeMethod<String>('take');

  @override
  void listen(void Function() onOpened) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'opened') onOpened();
    });
  }

  @override
  Future<void> goBack() => _channel.invokeMethod<void>('away');

  /// Opens [address] in the phone's browser: not in this app, even where
  /// the reader has set it to open a fic site's links. Fails with a
  /// [PlatformException] where no browser takes it.
  Future<void> openInBrowser(Uri address) async {
    final opened = await _channel.invokeMethod<bool>('browser', {
      'url': '$address',
    });
    if (opened != true) {
      throw PlatformException(code: 'no_browser', message: '$address');
    }
  }
}

/// The links this kind of device hands the app. Null where it hands none
/// this way (a browser never does: the app is a page there).
DeviceLinks? openedLinksHere() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? const DeviceLinks()
    : null;
