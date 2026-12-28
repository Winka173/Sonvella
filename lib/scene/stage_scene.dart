import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../session.dart';
import '../ui/common.dart';
import 'art.dart';
import 'living.dart';
import 'sleep_moon.dart';

/// The place that plays, alive, with room for the words at its foot. While a
/// sleep timer runs the lamps in the picture burn down with it.
class StageScene extends StatelessWidget {
  const StageScene(
    this.session, {
    super.key,
    required this.visual,
    this.radius = 0,
    this.full = false,
  });
  final ListeningSession session;
  final ListeningVisual visual;
  final double radius;

  /// The picture alone on the screen: only a name to carry.
  final bool full;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Stack(
      fit: StackFit.expand,
      children: [
        SleepWatch(
          session,
          builder: (context, phase) => SessionMood(
            session,
            visual: visual,
            builder: (context, mood) => SessionSelect(
              session: session,
              select: (s) => sceneArt(visual, s),
              builder: (context, art) =>
                  LivingScene(art: art, mood: mood, lamp: phase),
            ),
          ),
        ),
        StageShade(full: full),
      ],
    ),
  );
}

/// Dark enough at the top for the header's icons and at the foot for the
/// title, which stands on the night itself.
class StageShade extends StatelessWidget {
  const StageShade({super.key, this.full = false});
  final bool full;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            background.withValues(alpha: full ? .2 : .62),
            background.withValues(alpha: 0),
            background.withValues(alpha: 0),
            background.withValues(alpha: full ? .42 : .74),
            background.withValues(alpha: full ? .8 : 1),
          ],
          stops: full
              ? const [0, .12, .62, .84, 1]
              : const [0, .2, .46, .76, 1],
        ),
      ),
    ),
  );
}

/// The painted moon, waning with the sleep timer. Until the painting is in
/// the bundle [instead] stands in its place.
class PaintedMoon extends StatelessWidget {
  const PaintedMoon(this.phase, {super.key, required this.size, this.instead});
  final ValueListenable<SleepPhase> phase;
  final double size;

  final Widget? instead;

  static const path = 'assets/art/moon.webp';
  static bool get painted => ArtShelf.instance.has(path);

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipOval(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (painted)
            Image.asset(
              path,
              fit: BoxFit.cover,
              cacheWidth: (size * MediaQuery.devicePixelRatioOf(context) * 1.2)
                  .round(),
              excludeFromSemantics: true,
            )
          else
            ?instead,
          MoonShade(phase),
        ],
      ),
    ),
  );
}

/// The moon while a sleep timer runs, nothing otherwise.
class TimerMoon extends StatelessWidget {
  const TimerMoon(this.session, {super.key, required this.size});
  final ListeningSession session;
  final double size;

  @override
  Widget build(BuildContext context) => SleepWatch(
    session,
    builder: (context, phase) => SessionSelect(
      session: session,
      select: (s) => s.sleepEnd != null,
      builder: (context, on) => AnimatedSwitcher(
        duration: timed(context, settle),
        child: on && PaintedMoon.painted
            ? PaintedMoon(phase, size: size)
            : const SizedBox.shrink(),
      ),
    ),
  );
}
