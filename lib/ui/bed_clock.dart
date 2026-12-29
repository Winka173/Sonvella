import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../design.dart';
import '../scene/art.dart';
import '../scene/sleep_moon.dart';
import '../scene/stage_scene.dart';
import '../session.dart';
import 'common.dart';

Future<void> openBedClock(BuildContext context, ListeningSession session) =>
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: '/clock'),
        transitionDuration: timed(context, travel),
        reverseTransitionDuration: timed(context, settle),
        pageBuilder: (_, _, _) => BedClock(session),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );

/// How strongly the resting clock glows, dimmest first.
const bedClockGlow = [.2, .34, .52];

/// Where the picture stands in a given minute: a slow walk inside a small
/// box, so no pixel of a screen that is on all night shows the same thing.
Offset bedClockDrift(int minute) =>
    Offset(26 * math.sin(minute * .61), 34 * math.sin(minute * .37 + 1));

/// The phone on the nightstand: the time and a small moon with the picture of
/// what plays, dim on black. The moon wanes with the sleep timer. A touch
/// brings the controls for a few seconds; the screen stays on meanwhile.
class BedClock extends StatefulWidget {
  const BedClock(this.session, {super.key, this.now = DateTime.now});
  final ListeningSession session;
  final DateTime Function() now;

  @override
  State<BedClock> createState() => _BedClockState();
}

class _BedClockState extends State<BedClock> {
  static const _key = 'sonvella.clock.v1';
  static const _rest = Duration(seconds: 6);
  late DateTime _time = widget.now();
  Timer? _tick, _hide;
  int _glow = 1;
  bool _controls = true;

  bool get _phone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _next();
    unawaited(_awake(true));
    if (_phone) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
    }
    unawaited(_readGlow());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _show();
  }

  Future<void> _awake(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (error) {
      // The clock still shows; the device just sleeps when it wants to.
      debugPrint('Sonvella clock keeps no screen: $error');
    }
  }

  Future<void> _readGlow() async {
    try {
      final saved = await SharedPreferencesAsync().getInt(_key);
      if (!mounted || saved == null) return;
      setState(() => _glow = saved.clamp(0, bedClockGlow.length - 1));
    } catch (_) {}
  }

  void _next() {
    _tick = Timer(
      Duration(milliseconds: 60000 - _time.second * 1000 - _time.millisecond),
      () {
        setState(() => _time = widget.now());
        _next();
      },
    );
  }

  /// Controls stay for a screen reader: it cannot tap an empty screen.
  void _show() {
    _hide?.cancel();
    if (!_controls) setState(() => _controls = true);
    if (MediaQuery.accessibleNavigationOf(context)) return;
    _hide = Timer(_rest, () => setState(() => _controls = false));
  }

  void _dim() {
    setState(() => _glow = (_glow + 1) % bedClockGlow.length);
    unawaited(
      SharedPreferencesAsync().setInt(_key, _glow).catchError((Object _) {}),
    );
    _show();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _hide?.cancel();
    unawaited(_awake(false));
    if (_phone) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final material = MaterialLocalizations.of(context);
    final time = TimeOfDay.fromDateTime(_time);
    final full = material.formatTimeOfDay(
      time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    // The figures alone: "AM" on a nightstand says nothing new.
    final hour = material.formatHour(
      time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final short = '$hour:${material.formatMinute(time)}';
    final drift = bedClockDrift(_time.minute);
    final glow = _controls ? .64 : bedClockGlow[_glow];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.maybePop(context),
          const SingleActivator(LogicalKeyboardKey.space): () {
            _show();
            unawaited(session.togglePlayback());
          },
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent) _show();
            return KeyEventResult.ignored;
          },
          child: Material(
            color: const Color(0xff000000),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _controls
                  ? () {
                      _hide?.cancel();
                      if (!MediaQuery.accessibleNavigationOf(context)) {
                        setState(() => _controls = false);
                      }
                    }
                  : _show,
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth > box.maxHeight;
                    final size = math.min(
                      box.maxWidth * (wide ? .26 : .33),
                      box.maxHeight * .5,
                    );
                    final moon = math.min(size * .62, 120.0);
                    final face = [
                      _moon(moon),
                      SizedBox(width: size * .28, height: size * .1),
                      // Sized by the screen, not by the text setting: it is
                      // already as large as it fits.
                      Semantics(
                        label: full,
                        excludeSemantics: true,
                        child: Text(
                          short,
                          maxLines: 1,
                          softWrap: false,
                          textScaler: TextScaler.noScaling,
                          style: display(size).copyWith(
                            color: amber,
                            height: 1.1,
                            fontFeatures: figures,
                          ),
                        ),
                      ),
                    ];
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: timed(context, const Duration(seconds: 3)),
                          left: drift.dx,
                          right: -drift.dx,
                          top: drift.dy - 24,
                          bottom: 24 - drift.dy,
                          // Room for the drift: wide digits (Bengali) fill the
                          // screen and would slide off its edge.
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Center(
                              child: AnimatedOpacity(
                                key: const ValueKey('clock-glow'),
                                duration: timed(context, travel),
                                opacity: glow,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: wide
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: face,
                                        )
                                      : Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: face,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 12,
                          child: AnimatedOpacity(
                            duration: timed(context, settle),
                            opacity: _controls ? 1 : 0,
                            child: IgnorePointer(
                              ignoring: !_controls,
                              child: ExcludeFocus(
                                excluding: !_controls,
                                child: _bar(context),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _moon(double size) => SleepWatch(
    widget.session,
    builder: (context, phase) => Opacity(
      opacity: .7,
      child: PaintedMoon(
        phase,
        size: size,
        instead: SessionSelect(
          session: widget.session,
          select: (s) => sceneArt(playingVisual(s), s),
          builder: (context, art) => Cover(art, size: size),
        ),
      ),
    ),
  );

  Widget _bar(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListenableBuilder(
            listenable: widget.session,
            builder: (context, _) => Text(
              [
                playingTitle(context, widget.session),
                if (widget.session.sleepEnd != null)
                  tr(context, 'widgetLeft').replaceAll(
                    '{n}',
                    '${(widget.session.remaining.inSeconds + 59) ~/ 60}',
                  ),
              ].join(' · '),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: soft, fontFeatures: figures),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr(context, 'bedClockCharger'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: faint),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: tr(context, 'bedClockGlow'),
                onPressed: _dim,
                icon: Icon(
                  const [
                    Icons.brightness_low_rounded,
                    Icons.brightness_medium_rounded,
                    Icons.brightness_high_rounded,
                  ][_glow],
                  color: soft,
                ),
              ),
              Listener(
                onPointerUp: (_) => _show(),
                // Never a white disc in a dark room.
                child: Opacity(
                  opacity: .62,
                  child: PlayControl(widget.session, round: true, diameter: 56),
                ),
              ),
              IconButton(
                key: const ValueKey('close-clock'),
                tooltip: tr(context, 'close'),
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.close_rounded, color: soft),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
