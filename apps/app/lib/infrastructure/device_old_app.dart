import 'package:fic_hoard/application/account/old_android_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the Android app before this one left on the phone, read by this
/// app's own Android code (`MainActivity.kt`): the two are the same app
/// to Android, so what the first kept is this one's to take.
class DeviceOldApp implements OldAppKept {
  const new();

  static const _channel = MethodChannel('app.fichoard/before');

  @override
  Future<Map<String, Object?>> take() async =>
      await _channel.invokeMapMethod<String, Object?>('take') ?? const {};

  @override
  Future<void> forget() => _channel.invokeMethod<void>('forget');
}

/// Null where there was never such an app: anywhere but Android.
OldAppKept? oldAppHere() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? const DeviceOldApp()
    : null;
