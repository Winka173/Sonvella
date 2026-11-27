import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Opt-in frame statistics for profile builds:
/// `--dart-define=SONVELLA_FRAME_LOG=true`, then read `adb logcat`.
/// Prints build and raster percentiles every 240 frames.
const frameLogEnabled = bool.fromEnvironment('SONVELLA_FRAME_LOG');

void startFrameLog() {
  final build = <double>[], raster = <double>[];
  SchedulerBinding.instance.addTimingsCallback((timings) {
    for (final FrameTiming t in timings) {
      build.add(t.buildDuration.inMicroseconds / 1000);
      raster.add(t.rasterDuration.inMicroseconds / 1000);
    }
    if (build.length < 240) return;
    String line(String name, List<double> values) {
      values.sort();
      double at(double p) => values[((values.length - 1) * p).round()];
      final slow = values.where((v) => v > 16.7).length;
      return '$name p50 ${at(.5).toStringAsFixed(1)} '
          'p90 ${at(.9).toStringAsFixed(1)} '
          'p99 ${at(.99).toStringAsFixed(1)} ms, over 16.7 ms: $slow';
    }

    debugPrint(
      'SONVELLA_FRAMES n=${build.length} | ${line('build', build)} | '
      '${line('raster', raster)}',
    );
    build.clear();
    raster.clear();
  });
}
