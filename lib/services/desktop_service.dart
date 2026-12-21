import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Window controls for desktop ultra-small mode (Linux/Windows) and the
/// Android floating pill overlay.
class DesktopService {
  static const MethodChannel _channel = MethodChannel(
    'com.atherpulse.solasflow/desktop',
  );
  static const String _backgroundKey = 'DesktopBackgroundEnabled';
  static const String _alwaysOnTopKey = 'DesktopAlwaysOnTop';

  /// GTK requests this hint; the compositor decides whether to honor it.
  static const String alwaysOnTopNote =
      'Always on top is a window-manager hint. Some Wayland desktops ignore it; '
      'use the compositor’s window rules if needed.';

  final ValueNotifier<bool> backgroundEnabled = ValueNotifier(false);
  final ValueNotifier<bool> alwaysOnTop = ValueNotifier(false);

  /// Includes both a hidden background window and an iconified/minimized one.
  final ValueNotifier<bool> hidden = ValueNotifier(false);

  /// Fullscreen focus route has temporarily switched to the tiny always-on-top
  /// patch. Session-only; never persisted.
  final ValueNotifier<bool> ultraSmallMode = ValueNotifier(false);

  /// Flush app state and dispose speech, then call [quit] to exit the process.
  VoidCallback? onQuitRequested;

  SharedPreferences? _preferences;
  Future<void>? _initialization;
  Future<void> _updates = Future<void>.value();
  bool _disposed = false;

  bool get isSupported =>
      !kIsWeb &&
      (Platform.isLinux || Platform.isWindows || Platform.isAndroid);

  /// Android's floating pill overlay is positioned/dragged by its native view.
  bool get supportsNativeMove =>
      !kIsWeb && (Platform.isLinux || Platform.isWindows);

  /// Android floating pill uses the "Display over other apps" permission.
  bool get requiresOverlayPermission =>
      !kIsWeb && Platform.isAndroid;

  Future<bool> hasOverlayPermission() async {
    if (!requiresOverlayPermission) return true;
    try {
      return await _channel.invokeMethod<bool>('hasOverlayPermission') == true;
    } catch (error, stackTrace) {
      debugPrint('Overlay permission check failed: $error\n$stackTrace');
      return false;
    }
  }

  Future<void> requestOverlayPermission() async {
    if (!requiresOverlayPermission) return;
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } catch (error, stackTrace) {
      debugPrint('Overlay permission request failed: $error\n$stackTrace');
    }
  }

  Future<void> clearOverlayPill() async {
    if (!requiresOverlayPermission) return;
    try {
      await _channel.invokeMethod<void>('hidePill');
    } catch (error, stackTrace) {
      debugPrint('Hiding overlay pill failed: $error\n$stackTrace');
    }
  }

  void _ensureAlive() {
    if (_disposed) throw StateError('DesktopService has been disposed');
  }

  Future<void> initialize() {
    _ensureAlive();
    if (!isSupported) return Future<void>.value();
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    _channel.setMethodCallHandler(_handleNativeCall);
    if (Platform.isAndroid) return;
    final preferences = await SharedPreferences.getInstance();
    _ensureAlive();
    final background = preferences.getBool(_backgroundKey) ?? false;
    final top = preferences.getBool(_alwaysOnTopKey) ?? false;
    await _configure(background: background, top: top);
    _ensureAlive();
    _preferences = preferences;
    backgroundEnabled.value = background;
    alwaysOnTop.value = top;
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (_disposed) return false;
    switch (call.method) {
      case 'visibilityChanged':
        if (call.arguments is! bool) {
          throw PlatformException(
            code: 'invalid-arguments',
            message: 'visibilityChanged requires a boolean.',
          );
        }
        hidden.value = call.arguments as bool;
        return null;
      case 'ultraSmallModeChanged':
        if (call.arguments is! bool) {
          throw PlatformException(
            code: 'invalid-arguments',
            message: 'ultraSmallModeChanged requires a boolean.',
          );
        }
        ultraSmallMode.value = call.arguments as bool;
        return null;
      case 'quitRequested':
        final callback = onQuitRequested;
        if (callback == null) return false;
        callback();
        return true;
      default:
        throw MissingPluginException(
          'Unknown desktop callback: ${call.method}',
        );
    }
  }

  Future<void> _configure({required bool background, required bool top}) async {
    final isHidden = await _channel.invokeMethod<bool>('configure', {
      'background': background,
      'alwaysOnTop': top,
    });
    _ensureAlive();
    if (isHidden != null) hidden.value = isHidden;
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    _ensureAlive();
    if (!isSupported) return Future<void>.value();
    final task = _updates
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint('Previous desktop operation failed: $error');
        })
        .then((_) async {
          await initialize();
          _ensureAlive();
          await operation();
        });
    _updates = task.catchError((Object error, StackTrace stackTrace) {
      debugPrint('Desktop operation failed: $error\n$stackTrace');
    });
    return task;
  }

  Future<void> setBackgroundEnabled(bool enabled) => _enqueue(() async {
    await _configure(background: enabled, top: alwaysOnTop.value);
    backgroundEnabled.value = enabled;
    final written = await _preferences!.setBool(_backgroundKey, enabled);
    if (!written) {
      throw StateError('SharedPreferences rejected desktop background setting');
    }
  });

  Future<void> setAlwaysOnTop(bool enabled) => _enqueue(() async {
    await _configure(background: backgroundEnabled.value, top: enabled);
    alwaysOnTop.value = enabled;
    final written = await _preferences!.setBool(_alwaysOnTopKey, enabled);
    if (!written) {
      throw StateError(
        'SharedPreferences rejected desktop always-on-top setting',
      );
    }
  });

  /// Enter or leave the tiny always-on-top ultra-small mode.
  ///
  /// On desktop this resizes the native window; on Android [mode] selects the
  /// live value shown by the native floating pill (`clock`, `timer`,
  /// `stopwatch`).
  ///
  /// Returns true only when the native window accepted the transition.
  Future<bool> setUltraSmallMode(bool enabled, {String? mode}) async {
    if (!isSupported) return false;
    var applied = false;
    try {
      await _enqueue(() async {
        final arguments = requiresOverlayPermission
            ? {'enabled': enabled, 'mode': mode ?? 'clock'}
            : enabled;
        final result = await _channel.invokeMethod<bool>(
          'ultraSmallMode',
          arguments,
        );
        applied = result == true;
        if (applied) ultraSmallMode.value = enabled;
      });
    } catch (error, stackTrace) {
      debugPrint('Ultra-small desktop mode failed: $error\n$stackTrace');
      return false;
    }
    return applied;
  }

  /// Begins a native window-manager drag (used by the borderless ultra-small
  /// patch).
  Future<void> beginMove() =>
      _enqueue(() => _channel.invokeMethod<void>('beginMove'));

  Future<void> hide() => _enqueue(() => _channel.invokeMethod<void>('hide'));

  Future<void> show() => _enqueue(() => _channel.invokeMethod<void>('show'));

  /// No maximum window geometry is imposed, so fullscreen and landscape work.
  Future<void> setFullscreen(bool enabled) =>
      _enqueue(() => _channel.invokeMethod<void>('fullscreen', enabled));

  Future<void> notify(String title, String body) => _enqueue(
    () => _channel.invokeMethod<void>('notify', {'title': title, 'body': body}),
  );

  /// Final native exit, not a request for Dart cleanup. Call after app cleanup.
  Future<void> quit() async {
    _ensureAlive();
    if (!isSupported) return;
    try {
      await _updates;
    } catch (error) {
      // A failed preference write must not make explicit Quit impossible.
      debugPrint('Desktop operation failed before quit: $error');
    }
    _ensureAlive();
    await _channel.invokeMethod<void>('quit');
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    onQuitRequested = null;
    if (isSupported) _channel.setMethodCallHandler(null);
    backgroundEnabled.dispose();
    alwaysOnTop.dispose();
    hidden.dispose();
    ultraSmallMode.dispose();
  }
}
