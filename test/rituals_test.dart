import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/rituals/timeline.dart';

void main() {
  const plan = FocusPlan(60, 10, 30);
  test('one wall-clock jump crosses work and break intervals accurately', () {
    expect(plan.position(60), (round: 1, onBreak: true, remaining: 10));
    expect(plan.position(70), (round: 2, onBreak: false, remaining: 60));
    expect(plan.workCompleted(200), 180);
    expect(plan.position(270), (round: 4, onBreak: true, remaining: 30));
    expect(plan.workCompleted(10000), 240);
    expect(plan.position(plan.duration).remaining, 0);
    expect(
      elapsedAt(
        DateTime.utc(2026),
        DateTime.utc(2026).subtract(const Duration(seconds: 5)),
      ),
      0,
    );
  });

  test('journey stages start from the previous mix, ramp and settle', () {
    const journey = ObservatoryJourney(90);
    const start = [.1, .2, .3];
    expect(journey.gains(0, start), start);
    for (final boundary in [30, 60]) {
      expect(
        journey.gains(boundary, start),
        journey.gains(boundary - 1, start),
      );
      expect(journey.gains(boundary + 8, start), [
        ...ObservatoryJourney.levels[boundary ~/ 30].take(2),
        ObservatoryJourney.levels[boundary ~/ 30][2] * start[2],
      ]);
    }
    expect(journey.gains(34, start)[2], closeTo((.35 + .80) * .3 / 2, .00001));
    expect(journey.gains(50, [.77, .28, 0])[2], 0);
  });
}
