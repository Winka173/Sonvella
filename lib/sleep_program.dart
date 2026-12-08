import 'dart:math' as math;

import 'rain_edition.dart';

/// Number of audio mixer layers (rain, wind, piano).
const sleepLayerCount = 3;

/// Default smooth crossfade between consecutive sleep program steps.
const defaultStepCrossfade = Duration(seconds: 12);

/// Minimum and maximum minutes allowed for a single sleep step.
const minStepMinutes = 1;
const maxStepMinutes = 720;
const maxSleepSteps = 8;
const maxCustomSleepPrograms = 40;

List<double> _parseLevels(Object? raw) {
  if (raw is! List || raw.length != sleepLayerCount) {
    throw const FormatException('Invalid sleep step levels');
  }
  return List.unmodifiable(
    raw.map((v) {
      if (v is! num || !v.isFinite || v < 0 || v > 1) {
        throw const FormatException('Invalid sleep step gain');
      }
      return v.toDouble();
    }),
  );
}

/// One scheduled scene inside a [SleepProgram].
///
/// Leaving [levels], [rain], or [sheltered] null carries forward whatever was
/// active before this step started (initially the listener's current mix).
class SleepStep {
  SleepStep({
    required this.duration,
    this.label,
    List<double>? levels,
    this.rain,
    this.sheltered,
  }) : levels = levels == null ? null : List.unmodifiable(levels) {
    if (duration < const Duration(minutes: minStepMinutes) ||
        duration > const Duration(minutes: maxStepMinutes)) {
      throw const FormatException('Sleep step duration out of range');
    }
    if (this.levels != null &&
        (this.levels!.length != sleepLayerCount ||
            this.levels!.any((v) => !v.isFinite || v < 0 || v > 1))) {
      throw const FormatException('Invalid sleep step levels');
    }
    if (label != null && label!.trim().length > 64) {
      throw const FormatException('Sleep step label too long');
    }
  }

  final Duration duration;
  final String? label;
  final List<double>? levels;
  final RainEdition? rain;
  final bool? sheltered;

  Map<String, Object> toJson() => {
    'minutes': duration.inMinutes,
    if (label != null && label!.isNotEmpty) 'label': label!,
    'levels': ?levels,
    'rain': ?rain?.asset,
    'sheltered': ?sheltered,
  };

  static SleepStep parse(Object? value) {
    if (value is! Map) throw const FormatException('Invalid sleep step');
    final minutes = value['minutes'];
    if (minutes is! int ||
        minutes < minStepMinutes ||
        minutes > maxStepMinutes) {
      throw const FormatException('Invalid sleep step minutes');
    }
    final rawLabel = value['label'];
    if (rawLabel != null && (rawLabel is! String || rawLabel.length > 64)) {
      throw const FormatException('Invalid sleep step label');
    }
    final rawLevels = value['levels'];
    final levels = rawLevels == null ? null : _parseLevels(rawLevels);
    final rawRain = value['rain'];
    final rain = rawRain == null ? null : RainEdition.fromAsset(rawRain);
    if (rawRain != null && rain == null) {
      throw const FormatException('Unknown rain edition in sleep step');
    }
    final rawSheltered = value['sheltered'];
    if (rawSheltered != null && rawSheltered is! bool) {
      throw const FormatException('Invalid sheltered value in sleep step');
    }
    final trimmedLabel = (rawLabel as String?)?.trim();
    return SleepStep(
      duration: Duration(minutes: minutes),
      label: trimmedLabel == null || trimmedLabel.isEmpty ? null : trimmedLabel,
      levels: levels,
      rain: rain,
      sheltered: rawSheltered as bool?,
    );
  }
}

/// Snapshot of a running [SleepProgram] at a given real elapsed clock offset.
class SleepScheduleState {
  const SleepScheduleState({
    required this.stepIndex,
    required this.stepCount,
    required this.elapsed,
    required this.remaining,
    required this.stepRemaining,
    required this.totalDuration,
    required this.levels,
    required this.rain,
    required this.sheltered,
    required this.masterFade,
    required this.inFade,
    required this.finished,
  });

  final int stepIndex;
  final int stepCount;
  final Duration elapsed;
  final Duration remaining;
  final Duration stepRemaining;
  final Duration totalDuration;
  final List<double> levels;
  final RainEdition rain;
  final bool sheltered;
  final double masterFade;
  final bool inFade;
  final bool finished;
}

/// A sleep schedule that either fades the current mix down over a chosen
/// duration or steps through scenes on a clock-driven schedule.
class SleepProgram {
  SleepProgram({
    required this.id,
    required this.name,
    required List<SleepStep> steps,
    required this.fadeLength,
    this.crossfade = defaultStepCrossfade,
    this.builtIn = false,
  }) : steps = List.unmodifiable(steps) {
    if (id.trim().isEmpty || id.length > 64) {
      throw const FormatException('Invalid sleep program id');
    }
    if (name.trim().isEmpty || name.length > 64) {
      throw const FormatException('Invalid sleep program name');
    }
    if (this.steps.isEmpty || this.steps.length > maxSleepSteps) {
      throw const FormatException('Invalid sleep program step count');
    }
    if (fadeLength < Duration.zero) {
      throw const FormatException('Negative fade length');
    }
    if (crossfade < Duration.zero) {
      throw const FormatException('Negative crossfade');
    }
  }

  /// Creates a single-step program that holds the listener's current mix and
  /// fades it smoothly down over [fadeLength].
  factory SleepProgram.fadeOnly({
    required Duration duration,
    required Duration fadeLength,
    String id = 'fade-only',
    String name = 'sleepProgramFadeTitle',
  }) {
    final clampedFade = fadeLength > duration ? duration : fadeLength;
    return SleepProgram(
      id: id,
      name: name,
      steps: [SleepStep(duration: duration)],
      fadeLength: clampedFade,
      crossfade: Duration.zero,
      builtIn: id == 'fade-only',
    );
  }

  final String id;
  final String name;
  final List<SleepStep> steps;
  final Duration fadeLength;
  final Duration crossfade;
  final bool builtIn;

  Duration get totalDuration =>
      steps.fold(Duration.zero, (sum, step) => sum + step.duration);

  /// The actual fade-down window, capped at [totalDuration].
  Duration get effectiveFadeLength =>
      fadeLength > totalDuration ? totalDuration : fadeLength;

  /// Evaluates the schedule at real wall-clock [elapsed] time since start.
  ///
  /// Uses smoothstep gain crossfades between consecutive steps and a smooth
  /// cosine fade-down over [effectiveFadeLength] at the end of the program.
  SleepScheduleState evaluate(
    Duration elapsed, {
    required List<double> initialLevels,
    required RainEdition initialRain,
    required bool initialSheltered,
  }) {
    final baseLevels = _parseLevels(initialLevels);
    final total = totalDuration;
    final clampedElapsed = elapsed <= Duration.zero
        ? Duration.zero
        : (elapsed >= total ? total : elapsed);
    final finished = elapsed >= total;
    final remaining = finished ? Duration.zero : total - clampedElapsed;

    // Resolve each step's concrete levels, rain, and perspective by carrying
    // forward prior values when a step omits them.
    final resolvedLevels = <List<double>>[];
    final resolvedRain = <RainEdition>[];
    final resolvedSheltered = <bool>[];
    var currentLevels = baseLevels;
    var currentRain = initialRain;
    var currentSheltered = initialSheltered;
    for (final step in steps) {
      currentLevels = step.levels ?? currentLevels;
      currentRain = step.rain ?? currentRain;
      currentSheltered = step.sheltered ?? currentSheltered;
      resolvedLevels.add(currentLevels);
      resolvedRain.add(currentRain);
      resolvedSheltered.add(currentSheltered);
    }

    // Locate the active step and offset inside it.
    var activeIndex = steps.length - 1;
    var stepStart = Duration.zero;
    var cursor = Duration.zero;
    for (var i = 0; i < steps.length; i++) {
      final end = cursor + steps[i].duration;
      if (clampedElapsed < end || i == steps.length - 1) {
        activeIndex = i;
        stepStart = cursor;
        break;
      }
      cursor = end;
    }

    final stepOffset = clampedElapsed - stepStart;
    final stepDuration = steps[activeIndex].duration;
    final stepRemaining = finished
        ? Duration.zero
        : (stepDuration - stepOffset <= Duration.zero
              ? Duration.zero
              : stepDuration - stepOffset);

    // Smoothstep crossfade from the previous state into the active step.
    final fromLevels = activeIndex == 0
        ? baseLevels
        : resolvedLevels[activeIndex - 1];
    final toLevels = resolvedLevels[activeIndex];
    final maxFadeMs = math.min(
      crossfade.inMilliseconds,
      stepDuration.inMilliseconds,
    );
    final List<double> levels;
    if (maxFadeMs <= 0 || stepOffset.inMilliseconds >= maxFadeMs) {
      levels = toLevels;
    } else {
      final t = (stepOffset.inMilliseconds / maxFadeMs).clamp(0.0, 1.0);
      final w = t * t * (3 - 2 * t);
      levels = List.unmodifiable([
        for (var i = 0; i < sleepLayerCount; i++)
          (fromLevels[i] + (toLevels[i] - fromLevels[i]) * w).clamp(0.0, 1.0),
      ]);
    }

    // Smooth cosine fade-down over the final effectiveFadeLength.
    final fadeWindow = effectiveFadeLength;
    final inFade =
        finished || (fadeWindow > Duration.zero && remaining <= fadeWindow);
    final double masterFade;
    if (finished) {
      masterFade = 0.0;
    } else if (fadeWindow <= Duration.zero || remaining >= fadeWindow) {
      masterFade = 1.0;
    } else {
      final t = (remaining.inMilliseconds / fadeWindow.inMilliseconds).clamp(
        0.0,
        1.0,
      );
      masterFade = 0.5 * (1 - math.cos(math.pi * t));
    }

    return SleepScheduleState(
      stepIndex: activeIndex,
      stepCount: steps.length,
      elapsed: clampedElapsed,
      remaining: remaining,
      stepRemaining: stepRemaining,
      totalDuration: total,
      levels: levels,
      rain: resolvedRain[activeIndex],
      sheltered: resolvedSheltered[activeIndex],
      masterFade: masterFade,
      inFade: inFade,
      finished: finished,
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'fadeSeconds': fadeLength.inSeconds,
    'crossfadeSeconds': crossfade.inSeconds,
    'steps': [for (final step in steps) step.toJson()],
  };

  static SleepProgram parse(Object? value) {
    if (value is! Map) throw const FormatException('Invalid sleep program');
    final id = value['id'];
    final name = value['name'];
    final fadeSeconds = value['fadeSeconds'];
    final crossfadeSeconds = value['crossfadeSeconds'] ?? 12;
    final rawSteps = value['steps'];
    if (id is! String ||
        id.trim().isEmpty ||
        id.length > 64 ||
        name is! String ||
        name.trim().isEmpty ||
        name.length > 64 ||
        fadeSeconds is! int ||
        fadeSeconds < 0 ||
        fadeSeconds > maxStepMinutes * maxSleepSteps * 60 ||
        crossfadeSeconds is! int ||
        crossfadeSeconds < 0 ||
        crossfadeSeconds > 300 ||
        rawSteps is! List ||
        rawSteps.isEmpty ||
        rawSteps.length > maxSleepSteps) {
      throw const FormatException('Invalid sleep program fields');
    }
    return SleepProgram(
      id: id.trim(),
      name: name.trim(),
      steps: [for (final s in rawSteps) SleepStep.parse(s)],
      fadeLength: Duration(seconds: fadeSeconds),
      crossfade: Duration(seconds: crossfadeSeconds),
    );
  }
}

/// Curated multi-step sleep schedules built on Sonvella's bundled recordings.
final List<SleepProgram> builtInSleepPrograms = List.unmodifiable([
  SleepProgram(
    id: 'rain-to-wind',
    name: 'sleepProgramRainToWind',
    builtIn: true,
    fadeLength: const Duration(minutes: 10),
    steps: [
      SleepStep(
        duration: const Duration(minutes: 20),
        label: 'sleepStepRain',
        levels: const [0.78, 0.25, 0.0],
        rain: RainEdition.rainfall,
        sheltered: false,
      ),
      SleepStep(
        duration: const Duration(minutes: 25),
        label: 'sleepStepWind',
        levels: const [0.0, 0.58, 0.0],
        sheltered: true,
      ),
    ],
  ),
  SleepProgram(
    id: 'piano-to-rain',
    name: 'sleepProgramPianoToRain',
    builtIn: true,
    fadeLength: const Duration(minutes: 10),
    steps: [
      SleepStep(
        duration: const Duration(minutes: 15),
        label: 'sleepStepPianoRain',
        levels: const [0.45, 0.15, 0.62],
        rain: RainEdition.window,
        sheltered: true,
      ),
      SleepStep(
        duration: const Duration(minutes: 30),
        label: 'sleepStepWindowRain',
        levels: const [0.72, 0.22, 0.0],
        rain: RainEdition.window,
        sheltered: true,
      ),
    ],
  ),
  SleepProgram(
    id: 'storm-to-shelter',
    name: 'sleepProgramStormToShelter',
    builtIn: true,
    fadeLength: const Duration(minutes: 10),
    steps: [
      SleepStep(
        duration: const Duration(minutes: 15),
        label: 'sleepStepOpenRain',
        levels: const [0.85, 0.35, 0.0],
        rain: RainEdition.terrace,
        sheltered: false,
      ),
      SleepStep(
        duration: const Duration(minutes: 20),
        label: 'sleepStepRoofRain',
        levels: const [0.62, 0.20, 0.0],
        rain: RainEdition.roof,
        sheltered: true,
      ),
      SleepStep(
        duration: const Duration(minutes: 15),
        label: 'sleepStepQuietWind',
        levels: const [0.12, 0.45, 0.0],
        rain: RainEdition.roof,
        sheltered: true,
      ),
    ],
  ),
]);
