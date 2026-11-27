import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'controls.dart';
import 'design.dart';
import 'session.dart';

class ReleaseCover extends StatelessWidget {
  const ReleaseCover(
    this.visual, {
    super.key,
    required this.size,
    this.radius = 10,
  });
  final ListeningVisual visual;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Image.asset(
      visual.art,
      width: size,
      height: size,
      fit: BoxFit.cover,
      alignment: Alignment(visual.crop, 0),
      excludeFromSemantics: true,
    ),
  );
}

class AudioEntryRow extends StatelessWidget {
  const AudioEntryRow(this.session, this.visual, this.open, {super.key});
  final ListeningSession session;
  final ListeningVisual visual;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final current = session.selectedLayer == visual.layer && session.playing;
    return Material(
      color: current ? visual.accent.withValues(alpha: .09) : surface,
      borderRadius: BorderRadius.circular(15),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: ReleaseCover(visual, size: 53),
        title: Text(
          tr(context, visual.title),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: current ? visual.accent : paper,
          ),
        ),
        subtitle: Text(
          tr(context, visual.subtitle),
          style: const TextStyle(color: soft),
        ),
        onTap: session.busy ? null : open,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FavoriteButton(session, entry: visual),
            PlayButton(session, entry: visual, small: true),
          ],
        ),
      ),
    );
  }
}

/// Refresh only the time readout while the decoder plays the selected recording.
class TrackProgress extends StatefulWidget {
  const TrackProgress(this.session, {super.key, required this.accent});
  final ListeningSession session;
  final Color accent;

  @override
  State<TrackProgress> createState() => _TrackProgressState();
}

class _TrackProgressState extends State<TrackProgress> {
  Timer? _timer;
  double? _dragMilliseconds;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TrackProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.session.playing) {
      _timer ??= Timer.periodic(const Duration(milliseconds: 320), (_) {
        if (_dragMilliseconds == null) setState(() {});
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final duration = session.duration;
    final max = duration.inMilliseconds > 1
        ? (duration.inMilliseconds - 1).toDouble()
        : 1.0;
    final time =
        (_dragMilliseconds ?? session.position.inMilliseconds.toDouble()).clamp(
          0.0,
          max,
        );
    final position = Duration(milliseconds: time.round());
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: tr(context, 'seek'),
          child: Slider(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            value: time,
            max: max,
            activeColor: widget.accent,
            thumbColor: widget.accent,
            semanticFormatterCallback: (value) =>
                countdown(Duration(milliseconds: value.round())),
            onChanged: duration == Duration.zero || session.busy
                ? null
                : (value) {
                    if (_dragMilliseconds == null) {
                      session.seek(Duration(milliseconds: value.round()));
                      setState(() {});
                    } else {
                      setState(() => _dragMilliseconds = value);
                    }
                  },
            onChangeStart: (value) => setState(() => _dragMilliseconds = value),
            onChangeEnd: (value) {
              session.seek(Duration(milliseconds: value.round()));
              setState(() => _dragMilliseconds = null);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(countdown(position), style: const TextStyle(color: soft)),
              Text(
                duration == Duration.zero ? '–:––' : countdown(duration),
                style: const TextStyle(color: soft),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
