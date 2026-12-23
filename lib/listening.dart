import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'controls.dart';
import 'design.dart';
import 'session.dart';
import 'ui/sure_slider.dart';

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
  Object? _seen;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSession);
    _seen = _state;
    _sync();
  }

  Object get _state =>
      (widget.session.playing, widget.session.busy, widget.session.duration);

  /// Follow play, pause and loading without waiting for a parent rebuild.
  void _onSession() {
    final next = _state;
    if (next == _seen) return;
    _seen = next;
    _sync();
    setState(() {});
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
    widget.session.removeListener(_onSession);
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
          child: SureSlider(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            value: time,
            max: max,
            activeColor: widget.accent,
            thumbColor: paper,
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
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                countdown(position),
                style: const TextStyle(
                  color: soft,
                  fontSize: 13,
                  fontFeatures: figures,
                ),
              ),
              Text(
                duration == Duration.zero ? '–:––' : countdown(duration),
                style: const TextStyle(
                  color: soft,
                  fontSize: 13,
                  fontFeatures: figures,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
