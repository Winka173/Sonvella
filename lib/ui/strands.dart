import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';

import '../content/shelf.dart';
import '../design.dart';
import '../downloaded_layers.dart';
import '../session.dart';
import 'common.dart';
import 'focus_ring.dart';
import 'motion.dart';

/// The signature element: the brand mark's three lines become the mixer.
/// Each layer is a strand whose wave height is its level, and the strand is
/// the slider. Drift and easing are painted from controllers, so dragging or
/// a journey ramp never rebuilds widgets per frame.
class StrandMixer extends StatefulWidget {
  const StrandMixer(this.session, {super.key});
  final ListeningSession session;

  static const names = ['strandRain', 'strandAir', 'strandScore'];

  @override
  State<StrandMixer> createState() => _StrandMixerState();
}

class _StrandMixerState extends State<StrandMixer>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  void _sync(bool playing) {
    final run =
        playing && motionOf(context) && TickerMode.valuesOf(context).enabled;
    if (run && !_drift.isAnimating) {
      _drift.repeat();
    } else if (!run && _drift.isAnimating) {
      _drift.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return SessionSelect(
      session: session,
      select: (s) => (
        playing: s.playing,
        g0: s.gains[0],
        g1: s.gains[1],
        g2: s.gains[2],
        m0: s.muted.contains(0),
        m1: s.muted.contains(1),
        m2: s.muted.contains(2),
        solo: s.solo,
        master: s.master,
        downloads: Object.hashAll([
          for (final l in s.downloadLayers) (l.id, l.level, l.availability),
        ]),
      ),
      builder: (context, v) {
        _sync(v.playing);
        final gains = [v.g0, v.g1, v.g2];
        final muted = [v.m0, v.m1, v.m2];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 3; i++)
              _StrandRow(
                title: tr(context, StrandMixer.names[i]),
                detail: tr(context, layerKeys[i]),
                value: gains[i],
                color: layerColors[i],
                drift: _drift,
                offset: i / 3,
                silent: muted[i] || (v.solo != null && v.solo != i),
                onChanged: (value) => session.changeGain(i, value),
                toggles: [
                  _Toggle(
                    label: tr(context, 'mute'),
                    semantic:
                        '${tr(context, 'mute')} · ${tr(context, StrandMixer.names[i])}',
                    selected: muted[i],
                    onTap: () => session.toggleMute(i),
                    icon: Icons.volume_off_rounded,
                  ),
                  _Toggle(
                    label: tr(context, 'solo'),
                    semantic:
                        '${tr(context, 'solo')} · ${tr(context, StrandMixer.names[i])}',
                    selected: v.solo == i,
                    onTap: () => session.toggleSolo(i),
                    icon: Icons.headphones_rounded,
                  ),
                ],
              ),
            for (final (i, layer) in session.downloadLayers.indexed)
              _download(context, layer, i, v.solo),
            _StrandRow(
              title: tr(context, 'master'),
              value: v.master,
              color: paper,
              drift: _drift,
              offset: .5,
              thin: true,
              onChanged: session.changeMaster,
            ),
          ],
        );
      },
    );
  }

  /// A downloaded recording's strand. One that cannot sound here keeps its
  /// level and says why, with the way to fix it.
  Widget _download(
    BuildContext context,
    DownloadLayer layer,
    int index,
    int? solo,
  ) {
    final session = widget.session;
    final title = session.downloadTitle(layer);
    final scope = DownloadsScope.maybeOf(context);
    final pack = scope?.shelf.asset(layer.id)?.pack;
    return _StrandRow(
      title: title,
      detail: tr(context, switch (layer.availability) {
        DownloadAvailability.ready => 'downloadedRecording',
        DownloadAvailability.pending => 'layerChecking',
        DownloadAvailability.missing => 'layerMissingShort',
        DownloadAvailability.locked => 'layerLockedShort',
        DownloadAvailability.unknown => 'layerUnknownShort',
      }),
      value: layer.level,
      color: downloadColor,
      drift: _drift,
      offset: (index + 3) / 7,
      silent: !layer.ready || solo != null,
      onChanged: (value) => session.changeDownloadGain(layer.id, value),
      toggles: [
        if ((layer.availability == DownloadAvailability.missing ||
                layer.availability == DownloadAvailability.locked) &&
            scope != null &&
            pack != null)
          _Toggle(
            label: tr(context, 'layerFix'),
            semantic: '${tr(context, 'layerFix')} · $title',
            selected: false,
            onTap: () => scope.openPack(pack),
            icon: Icons.download_rounded,
          ),
        _Toggle(
          label: tr(context, 'remove'),
          semantic: '${tr(context, 'layerRemove')} · $title',
          selected: false,
          onTap: () => session.removeDownloadLayer(layer.id),
          icon: Icons.close_rounded,
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.semantic,
    required this.selected,
    required this.onTap,
    required this.icon,
  });
  final String label, semantic;
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: selected,
    label: semantic,
    excludeSemantics: true,
    // The pill stays small; the tap area around it is 48 px tall and at least
    // 48 px wide, so a sleepy thumb still hits it.
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        alignment: Alignment.center,
        padding: const EdgeInsets.only(left: 6),
        child: _pill(context),
      ),
    ),
  );

  Widget _pill(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: KeyRing(
      radius: 18,
      child: Material(
        color: selected ? paper : raised,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedDefaultTextStyle(
            duration: timed(context, quick),
            style: TextStyle(
              fontFamily: sans,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? background : soft,
            ),
            // Icons at every width (polish 2), so the strand keeps its width;
            // the tooltip and the screen reader keep the word.
            child: Tooltip(
              message: semantic,
              child: SizedBox.square(
                dimension: 36,
                child: Icon(
                  icon,
                  size: 18,
                  color: selected ? background : soft,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _StrandRow extends StatelessWidget {
  const _StrandRow({
    required this.title,
    required this.value,
    required this.color,
    required this.drift,
    required this.offset,
    required this.onChanged,
    this.detail,
    this.silent = false,
    this.thin = false,
    this.toggles = const [],
  });
  final String title;
  final String? detail;
  final double value;
  final Color color;
  final Animation<double> drift;
  final double offset;
  final bool silent, thin;
  final ValueChanged<double> onChanged;
  final List<Widget> toggles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) =>
        _Compact(on: box.maxWidth < 340, child: _row(context)),
  );

  Widget _row(BuildContext context) {
    // On a desktop the mixer is read beside a large sky: one type step up.
    final large = MediaQuery.sizeOf(context).width >= 1024;
    return _rowAt(context, large);
  }

  Widget _rowAt(BuildContext context, bool large) => Padding(
    padding: EdgeInsets.only(top: thin ? 14 : 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: large ? 16 : 15,
                      fontWeight: FontWeight.w600,
                      color: silent ? soft : paper,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      // Wraps instead of cutting: "Goldberg Variations ·"
                      // lost "Aria" at the largest text (Mac session T11).
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: large ? 13.5 : 12.5,
                        color: faint,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: Text(
                '${(value * 100).round()}%',
                softWrap: false,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: large ? 15 : 14,
                  color: silent ? faint : paper,
                  fontFeatures: figures,
                  decoration: silent ? TextDecoration.lineThrough : null,
                  decorationColor: faint,
                ),
              ),
            ),
            ...toggles,
          ],
        ),
        Strand(
          label: title,
          value: value,
          color: color,
          drift: drift,
          offset: offset,
          silent: silent,
          thin: thin,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

class _Compact extends InheritedWidget {
  const _Compact({required this.on, required super.child});
  final bool on;
  @override
  bool updateShouldNotify(_Compact old) => old.on != on;
}

/// One strand: a real [Slider] for touch, keyboard and screen readers, with
/// the wave painted behind it. Programmatic level changes (a journey stage, a
/// loaded mix, reset) ease; a drag follows the finger exactly.
class Strand extends StatefulWidget {
  const Strand({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.drift,
    required this.onChanged,
    this.offset = 0,
    this.silent = false,
    this.thin = false,
  });
  final String label;
  final double value;
  final Color color;
  final Animation<double> drift;
  final ValueChanged<double> onChanged;
  final double offset;
  final bool silent, thin;

  @override
  State<Strand> createState() => _StrandState();
}

/// What the finger on a strand turned out to do.
enum _Touch { unsure, drag, scroll }

class _StrandState extends State<Strand> with TickerProviderStateMixin {
  late final _level = AnimationController(vsync: this, value: widget.value);

  /// Let go of a strand and it is plucked: it shivers along its length and
  /// dies away, as a string does.
  late final _pluck = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  bool _dragging = false;

  /// A finger on the strand sets nothing until it is plain what it does: a
  /// drag sideways or a tap sets the level, a scroll of the page leaves it.
  /// The slider itself jumps to a finger after a tenth of a second.
  _Touch? _touch;
  var _from = Offset.zero;
  double? _wanted;

  void _pressed(PointerDownEvent event) {
    _touch = _Touch.unsure;
    _from = event.position;
    _wanted = null;
  }

  void _moved(PointerMoveEvent event) {
    if (_touch != _Touch.unsure) return;
    final by = event.position - _from;
    final slop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    if (by.dy.abs() > slop && by.dy.abs() >= by.dx.abs()) {
      _touch = _Touch.scroll;
    } else if (by.dx.abs() > slop) {
      _touch = _Touch.drag;
      _apply();
    }
  }

  void _lifted(PointerUpEvent event) {
    if (_touch == _Touch.unsure) _apply();
    _touch = null;
  }

  void _apply() {
    if (_wanted case final v?) _set(v);
    _wanted = null;
  }

  void _change(double v) {
    if (_touch == _Touch.unsure || _touch == _Touch.scroll) {
      _wanted = v;
    } else {
      _set(v);
    }
  }

  void _set(double v) {
    // A tick in the hand at silence and at full.
    final old = widget.value;
    if ((v <= 0 && old > 0) || (v >= 1 && old < 1)) touch();
    widget.onChanged(v);
  }

  @override
  void initState() {
    super.initState();
    strandsTied.addListener(_tied);
  }

  void _tied() {
    if (mounted && motionOf(context) && widget.value > .02) {
      _pluck.forward(from: 0);
    }
  }

  void _release() {
    _dragging = false;
    if (motionOf(context) && widget.value > .02) _pluck.forward(from: 0);
  }

  @override
  void didUpdateWidget(Strand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == _level.value) return;
    if (_dragging || !motionOf(context)) {
      _level.value = widget.value;
    } else {
      _level.animateTo(
        widget.value,
        duration: const Duration(milliseconds: 650),
        curve: ease,
      );
    }
  }

  @override
  void dispose() {
    strandsTied.removeListener(_tied);
    _level.dispose();
    _pluck.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _StrandPainter(
              level: _level,
              pluck: _pluck,
              drift: widget.drift,
              offset: widget.offset,
              color: widget.color,
              silent: widget.silent,
              thin: widget.thin,
            ),
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 0,
            activeTrackColor: Colors.transparent,
            inactiveTrackColor: Colors.transparent,
            thumbColor: Colors.transparent,
            overlayColor: widget.color.withValues(alpha: .14),
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 9,
              elevation: 0,
              pressedElevation: 0,
            ),
          ),
          child: Semantics(
            label: widget.label,
            child: Listener(
              onPointerDown: _pressed,
              onPointerMove: _moved,
              onPointerUp: _lifted,
              onPointerCancel: (_) => _touch = null,
              child: Slider(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                value: widget.value.clamp(0.0, 1.0),
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                onChangeStart: (_) => _dragging = true,
                onChangeEnd: (_) => _release(),
                onChanged: _change,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _StrandPainter extends CustomPainter {
  _StrandPainter({
    required this.level,
    required this.pluck,
    required this.drift,
    required this.offset,
    required this.color,
    required this.silent,
    required this.thin,
  }) : super(repaint: Listenable.merge([level, drift, pluck]));
  final Animation<double> level, drift, pluck;
  final double offset;
  final Color color;
  final bool silent, thin;

  static const _thumb = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final value = level.value.clamp(0.0, 1.0);
    // Match the slider's own geometry: the thumb travels inside the padding.
    final start = _thumb, width = size.width - 2 * _thumb;
    final end = start + width * value;
    // The unheard part of the strand is star dust: dots, not a rule.
    final dust = Paint()..color = soft.withValues(alpha: .34);
    for (var x = start + width; x > end + 5; x -= 7) {
      canvas.drawCircle(Offset(x, mid), .95, dust);
    }
    final amp = silent || thin ? 0.0 : 2 + 9 * value;
    final phase = (drift.value + offset) * math.pi * 2;
    // A plucked string: one standing wave across the heard part, fading.
    final p = pluck.value;
    final shiver = p >= 1
        ? 0.0
        : 7 * (1 - p) * (1 - p) * math.cos(p * math.pi * 2 * 7);
    final path = Path()..moveTo(start, mid);
    const step = 3.0;
    for (var x = start; x <= end; x += step) {
      final rise = math.min(1.0, (x - start) / 24);
      path.lineTo(
        x,
        mid +
            amp *
                rise *
                math.sin((x - start) / 17 + phase) *
                (0.75 + 0.25 * math.sin((x - start) / 53 - phase)) +
            (end > start
                ? shiver * math.sin(math.pi * (x - start) / (end - start))
                : 0),
      );
    }
    path.lineTo(end, mid);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thin ? 2 : 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = silent ? color.withValues(alpha: .35) : color;
    canvas.drawPath(path, pen);
    // The thumb is a small star: a disc with a ring in the strand's hue.
    final star = Offset(end, mid);
    canvas.drawCircle(
      star,
      _thumb + 3.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (silent ? soft : color).withValues(alpha: .45),
    );
    canvas.drawCircle(star, _thumb - 1, Paint()..color = silent ? soft : paper);
  }

  @override
  bool shouldRepaint(_StrandPainter old) =>
      old.color != color ||
      old.silent != silent ||
      old.thin != thin ||
      old.offset != offset ||
      old.level != level ||
      old.pluck != pluck ||
      old.drift != drift;
}
