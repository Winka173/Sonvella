import 'dart:math' as math;

enum Practice { focus, breathe, journey }

class FocusPlan {
  const FocusPlan(this.work, this.rest, this.longRest);
  final int work;
  final int rest;
  final int longRest;

  /// Four work periods, three short breaks, then one long break.
  int get duration => 4 * work + 3 * rest + longRest;

  ({int round, bool onBreak, int remaining}) position(int elapsed) {
    var cursor = elapsed.clamp(0, duration);
    for (var round = 1; round <= 4; round++) {
      if (cursor < work) {
        return (round: round, onBreak: false, remaining: work - cursor);
      }
      cursor -= work;
      final seconds = round == 4 ? longRest : rest;
      if (cursor < seconds || round == 4) {
        return (round: round, onBreak: true, remaining: seconds - cursor);
      }
      cursor -= seconds;
    }
    throw StateError('Invalid focus plan');
  }

  int workCompleted(int elapsed) {
    var seconds = elapsed.clamp(0, duration);
    var worked = 0;
    for (var round = 0; round < 4 && seconds > 0; round++) {
      worked += math.min(seconds, work);
      seconds -= work + rest;
    }
    return worked;
  }
}

class ObservatoryJourney {
  const ObservatoryJourney(this.duration);
  final int duration;
  static const levels = [
    [.82, .22, .35],
    [.52, .32, .80],
    [.32, .40, .30],
  ];
  int stage(int elapsed) => elapsed < duration ~/ 3
      ? 0
      : elapsed < 2 * duration ~/ 3
      ? 1
      : 2;

  /// Ramp into a new stage over eight seconds, including the initial entrance.
  List<double> gains(int elapsed, List<double> initial) {
    final index = stage(elapsed);
    final start = index * duration ~/ 3;
    final t = ((elapsed - start) / math.min(8, duration / 3)).clamp(0.0, 1.0);
    List<double> stageMix(int stage) => [
      levels[stage][0],
      levels[stage][1],
      levels[stage][2] * initial[2],
    ];
    final target = stageMix(index);
    if (t == 1) return target;
    final weight = t * t * (3 - 2 * t);
    final before = index == 0 ? initial : stageMix(index - 1);
    return [
      for (var i = 0; i < 3; i++) before[i] + (target[i] - before[i]) * weight,
    ];
  }
}

/// One step of an own journey: a saved mix (by name) for some minutes.
typedef JourneyStep = ({String mix, int minutes});

/// A journey the listener chains from saved mixes (Premium): each step plays
/// one mix's rain, wind and piano levels for its minutes, eased into over
/// eight seconds like the observatory's stages.
class OwnJourney {
  OwnJourney(List<JourneyStep> steps) : steps = List.unmodifiable(steps);
  final List<JourneyStep> steps;
  static const minSteps = 2, maxSteps = 4, maxMinutes = 60;

  int get duration => startOf(steps.length);
  int startOf(int i) =>
      steps.take(i).fold(0, (sum, step) => sum + step.minutes * 60);

  int stage(int elapsed) {
    for (var i = steps.length - 1; i > 0; i--) {
      if (elapsed >= startOf(i)) return i;
    }
    return 0;
  }

  /// The levels at [elapsed], from [levels] (one list per step).
  List<double> gains(
    int elapsed,
    List<double> initial,
    List<List<double>> levels,
  ) {
    final index = stage(elapsed);
    final start = startOf(index);
    final t = ((elapsed - start) / math.min(8, steps[index].minutes * 60))
        .clamp(0.0, 1.0);
    final target = levels[index];
    if (t == 1) return target;
    final weight = t * t * (3 - 2 * t);
    final before = index == 0 ? initial : levels[index - 1];
    return [
      for (var i = 0; i < target.length; i++)
        before[i] + (target[i] - before[i]) * weight,
    ];
  }

  List<Map<String, Object>> toJson() => [
    for (final s in steps) {'mix': s.mix, 'minutes': s.minutes},
  ];

  /// Reads a stored journey; null when it is missing or not valid.
  static OwnJourney? parse(Object? raw) {
    if (raw is! List || raw.length < minSteps || raw.length > maxSteps) {
      return null;
    }
    final steps = <JourneyStep>[];
    for (final row in raw) {
      if (row is! Map) return null;
      final mix = row['mix'], minutes = row['minutes'];
      if (mix is! String || mix.trim().isEmpty || mix.length > 64) return null;
      if (minutes is! int || minutes < 1 || minutes > maxMinutes) return null;
      steps.add((mix: mix, minutes: minutes));
    }
    return OwnJourney(steps);
  }
}

/// Persist a start time in UTC. Recalculate from the clock after suspension.
int elapsedAt(DateTime start, DateTime now) =>
    math.max(0, now.toUtc().difference(start.toUtc()).inSeconds);
