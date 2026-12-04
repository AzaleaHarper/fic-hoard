import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone calling [method] on [channel], as Android calls the app.
Future<void> phoneSays(MethodChannel channel, String method) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method)),
          (_) {},
        );
