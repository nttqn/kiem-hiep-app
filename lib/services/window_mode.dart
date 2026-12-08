import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Whether the game's window can still be seen. Players farm with
/// the game beside another app (split screen, a floating window). With
/// battery saver on, some phones then report the game as hidden or stop
/// sending it frames, and the fight froze. In front, or beside another
/// app while the screen is on, the fight goes on; on the home screen or
/// behind the lock screen it still waits, as before.
class WindowMode {
  WindowMode._();

  static const _ch = MethodChannel('kh/screen');
  static bool _shared = false;
  static bool _asking = false;
  static final Stopwatch _since = Stopwatch();

  static bool get onScreen {
    final s = WidgetsBinding.instance.lifecycleState;
    if (s == AppLifecycleState.resumed || s == AppLifecycleState.inactive) return true;
    if (s == AppLifecycleState.detached || kIsWeb) return false;
    _refresh();
    return _shared;
  }

  /// Asks Android at most once a second; the answer serves the next calls.
  static void _refresh() {
    if (_asking || (_since.isRunning && _since.elapsedMilliseconds < 1000)) return;
    _asking = true;
    _since
      ..reset()
      ..start();
    _ch.invokeMethod<bool>('sharedScreen').then((v) => _shared = v ?? false, onError: (_) => _shared = false).whenComplete(
          () => _asking = false,
        );
  }
}
