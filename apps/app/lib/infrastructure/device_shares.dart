import 'package:fic_hoard/application/shared_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What was shared to the app on Android, kept by the app's own Android
/// code (`MainActivity.kt`) until it is taken here.
class DeviceShares implements SharedLinks {
  const new();

  static const _channel = MethodChannel('app.fichoard/share');

  @override
  Future<String?> take() => _channel.invokeMethod<String>('take');

  @override
  void listen(void Function() onShared) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shared') onShared();
    });
  }
}

/// The shares this kind of device delivers. Null where there are none of
/// this kind: a browser is given a shared link as an address (`/share`).
SharedLinks? sharedLinksHere() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? const DeviceShares()
    : null;
