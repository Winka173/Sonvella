import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../sleep_program.dart';
import '../ui/common.dart';

/// Compact visual preview of unlimited saved mixes for the subscription sheet.
class MixesProDemo extends StatelessWidget {
  const MixesProDemo({super.key});

  static const _samples = [
    ('proDemoMixOne', [0.82, 0.28, 0.0]),
    ('proDemoMixTwo', [0.46, 0.20, 0.68]),
    ('proDemoMixThree', [0.18, 0.62, 0.0]),
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _samples.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: MixGlyph(_samples[i].$2, size: const Size(32, 22)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(context, _samples[i].$1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: paper),
                  ),
                ),
                Text(
                  '#${i + 11}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: amber,
                    fontFeatures: figures,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// Compact visual timeline preview of a multi-step sleep program with fade-down.
class SleepProgramProDemo extends StatelessWidget {
  const SleepProgramProDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final program = builtInSleepPrograms.first;
    final total = program.totalDuration.inMinutes;
    final fade = program.effectiveFadeLength.inMinutes;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 36,
              child: CustomPaint(
                painter: _SleepCurvePainter(program),
                size: Size.infinite,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (var i = 0; i < program.steps.length; i++)
                  _LegendDot(
                    color: i == 0 ? layerColors[0] : layerColors[1],
                    label:
                        '${tr(context, program.steps[i].label ?? 'sleepStepCurrent')} · ${tr(context, 'min').replaceAll('{n}', '${program.steps[i].duration.inMinutes}')}',
                  ),
                _LegendDot(
                  color: amber,
                  label: tr(
                    context,
                    'sleepFadeSummary',
                  ).replaceAll('{n}', '$fade').replaceAll('{total}', '$total'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: soft,
          fontFeatures: figures,
        ),
      ),
    ],
  );
}

class _SleepCurvePainter extends CustomPainter {
  const _SleepCurvePainter(this.program);
  final SleepProgram program;

  @override
  void paint(Canvas canvas, Size size) {
    final totalMs = program.totalDuration.inMilliseconds;
    if (totalMs <= 0) return;

    // Draw step segments along the baseline.
    var cursor = 0.0;
    for (var i = 0; i < program.steps.length; i++) {
      final share = program.steps[i].duration.inMilliseconds / totalMs;
      final w = size.width * share;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          cursor + 1,
          size.height - 6,
          (w - 2).clamp(2, size.width),
          4,
        ),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (i == 0 ? layerColors[0] : layerColors[1]).withValues(
            alpha: .75,
          ),
      );
      cursor += w;
    }

    // Plot the actual masterFade envelope evaluated by SleepProgram.
    final curve = Path();
    const samples = 48;
    for (var i = 0; i <= samples; i++) {
      final frac = i / samples;
      final elapsed = Duration(milliseconds: (totalMs * frac).round());
      final state = program.evaluate(
        elapsed,
        initialLevels: const [0.77, 0.28, 0.0],
        initialRain: program.steps.first.rain!,
        initialSheltered: true,
      );
      final x = size.width * frac;
      final y = (size.height - 12) * (1 - state.masterFade) + 4;
      if (i == 0) {
        curve.moveTo(x, y);
      } else {
        curve.lineTo(x, y);
      }
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SleepCurvePainter old) => old.program != program;
}
