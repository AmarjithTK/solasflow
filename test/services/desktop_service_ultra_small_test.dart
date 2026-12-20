import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:solasflow/services/desktop_service.dart';

const MethodChannel _desktopChannel = MethodChannel(
  'com.atherpulse.solasflow/desktop',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;
  late Future<Object?> Function(MethodCall call) handler;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    handler = (call) async {
      switch (call.method) {
        case 'configure':
          return false;
        case 'ultraSmallMode':
          return true;
        default:
          return null;
      }
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_desktopChannel, (call) async {
          calls.add(call);
          return handler(call);
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_desktopChannel, null);
  });

  test(
    'setUltraSmallMode applies native result and updates notifier',
    () async {
      final service = DesktopService();
      addTearDown(service.dispose);
      expect(service.ultraSmallMode.value, isFalse);

      expect(await service.setUltraSmallMode(true), isTrue);
      expect(service.ultraSmallMode.value, isTrue);
      expect(calls.last.method, 'ultraSmallMode');
      expect(calls.last.arguments, isTrue);

      expect(await service.setUltraSmallMode(false), isTrue);
      expect(service.ultraSmallMode.value, isFalse);
      expect(calls.last.method, 'ultraSmallMode');
      expect(calls.last.arguments, isFalse);
    },
    skip: !Platform.isLinux && !Platform.isWindows,
  );

  test(
    'setUltraSmallMode leaves notifier unchanged when native rejects',
    () async {
      handler = (call) async {
        if (call.method == 'configure') return false;
        if (call.method == 'ultraSmallMode') return false;
        return null;
      };
      final service = DesktopService();
      addTearDown(service.dispose);

      expect(await service.setUltraSmallMode(true), isFalse);
      expect(service.ultraSmallMode.value, isFalse);
    },
    skip: !Platform.isLinux && !Platform.isWindows,
  );

  test(
    'setUltraSmallMode reports failure and keeps the queue usable on error',
    () async {
      final service = DesktopService();
      addTearDown(service.dispose);
      handler = (call) async {
        if (call.method == 'configure') return false;
        if (call.method == 'ultraSmallMode') {
          throw PlatformException(code: 'native-failure');
        }
        return null;
      };

      expect(await service.setUltraSmallMode(true), isFalse);
      expect(service.ultraSmallMode.value, isFalse);

      handler = (call) async {
        if (call.method == 'configure') return false;
        if (call.method == 'ultraSmallMode') return true;
        return null;
      };
      expect(await service.setUltraSmallMode(true), isTrue);
      expect(service.ultraSmallMode.value, isTrue);
    },
    skip: !Platform.isLinux && !Platform.isWindows,
  );

  test('native ultraSmallModeChanged callbacks keep the notifier in sync', () async {
    final service = DesktopService();
    addTearDown(service.dispose);
    await service.initialize();
    final codec = const StandardMethodCodec();
    Future<void> sendState(bool value) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              _desktopChannel.name,
              codec.encodeMethodCall(MethodCall('ultraSmallModeChanged', value)),
              (_) {},
            );

    await sendState(true);
    expect(service.ultraSmallMode.value, isTrue);
    await sendState(false);
    expect(service.ultraSmallMode.value, isFalse);
  }, skip: !Platform.isLinux && !Platform.isWindows);

  test('beginMove sends the native window drag request', () async {
    final service = DesktopService();
    addTearDown(service.dispose);
    await service.beginMove();
    expect(calls.any((call) => call.method == 'beginMove'), isTrue);
  }, skip: !Platform.isLinux && !Platform.isWindows);
}
