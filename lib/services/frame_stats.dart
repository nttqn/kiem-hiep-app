import 'dart:ui' show FrameTiming, FramePhase, AppLifecycleState;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../render/quality.dart';
import 'analytics.dart';
import 'perf.dart';

/// How smoothly the game draws on this phone (1.31.1): a few players said
/// it lagged after the painted UI of 1.25, with nothing to tell which
/// phones or where. Once per app run it reports the menus and the battle
/// apart (`perf_menu`, `perf_battle`), with the phone's chip, so Firebase
/// can be cut by `soc` and by device model (collected by Firebase itself).
class FrameStats {
  FrameStats._();
  static final FrameStats instance = FrameStats._();

  /// Where the frames now drawn belong: 'menu', 'battle', or anything else
  /// (Treo máy) to count nothing.
  String context = 'menu';

  /// The phone's chip (Android: SoC model, or hardware/board before
  /// Android 12); empty on iOS, where the device model says it all.
  String soc = '';

  final Map<String, _Acc> _acc = {'menu': _Acc(240), 'battle': _Acc(900)};
  bool _started = false;

  static const _ch = MethodChannel('kh/screen');

  void start() {
    if (_started || kIsWeb) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _loadSoc();
  }

  Future<void> _loadSoc() async {
    try {
      soc = await _ch.invokeMethod<String>('soc') ?? '';
    } catch (_) {
      soc = '';
    }
    if (soc.isEmpty) return;
    Analytics.instance.setUserProp('soc', soc.length > 36 ? soc.substring(0, 36) : soc);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (SchedulerBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    final a = _acc[context];
    if (a == null || a.sent) return;
    for (final t in timings) {
      a.add(t);
    }
    if (a.frames < a.need) return;
    a.sent = true;
    final params = <String, Object>{
      'frames': a.frames,
      'build': _r(a.buildSum / a.frames),
      'raster': _r(a.rasterSum / a.frames),
      'raster90': _r(a.p90),
      'slow': (a.slow * 100 / a.frames).round(),
      'lite': liteGraphics ? 1 : 0,
      if (soc.isNotEmpty) 'soc': soc.length > 90 ? soc.substring(0, 90) : soc,
    };
    if (context == 'battle') {
      params['fps'] = _r(a.fps);
      params['view'] = ViewRange.instance.level.value;
    }
    Analytics.instance.log('perf_$context', params);
  }

  static double _r(double v) => (v * 10).roundToDouble() / 10;
}

class _Acc {
  _Acc(this.need);
  final int need;
  bool sent = false;
  int frames = 0, slow = 0;
  double buildSum = 0, rasterSum = 0;
  final List<double> _raster = [];

  /// Gaps over 0.1 s (a dialog, a still menu) are not counted as frames.
  double _spanUs = 0;
  int _spans = 0;
  int? _lastVsync;

  void add(FrameTiming t) {
    final b = t.buildDuration.inMicroseconds / 1000;
    final r = t.rasterDuration.inMicroseconds / 1000;
    frames++;
    buildSum += b;
    rasterSum += r;
    _raster.add(r);
    // Over a frame and a half at 60 Hz: a visible hitch.
    if (b > 25 || r > 25) slow++;
    final v = t.timestampInMicroseconds(FramePhase.vsyncStart);
    final last = _lastVsync;
    if (last != null) {
      final gap = v - last;
      if (gap > 0 && gap < 100000) {
        _spanUs += gap;
        _spans++;
      }
    }
    _lastVsync = v;
  }

  double get fps => _spanUs <= 0 ? 0 : _spans * 1e6 / _spanUs;

  double get p90 {
    if (_raster.isEmpty) return 0;
    final s = List<double>.of(_raster)..sort();
    return s[(s.length * 0.9).floor().clamp(0, s.length - 1)];
  }
}
