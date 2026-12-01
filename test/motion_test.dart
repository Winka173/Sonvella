import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/motion.dart';

/// 01/12: rings leave the play button only as the sound starts, stars only
/// as a favourite is kept, and neither moves when the system asks for less
/// motion.
void main() {
  Widget host(bool on, {bool still = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SoundRings(
          on: on,
          child: StarBurst(
            on: on,
            color: const Color(0xFFFFC857),
            child: const SizedBox.square(dimension: 48),
          ),
        ),
      ),
    ),
  );

  int animating(WidgetTester t) => t.binding.transientCallbackCount;

  testWidgets('they play once when turned on, then rest', (t) async {
    await t.pumpWidget(host(false));
    expect(animating(t), 0);
    await t.pumpWidget(host(true));
    expect(animating(t), greaterThan(0));
    await t.pumpAndSettle();
    await t.pumpWidget(host(true));
    expect(animating(t), 0, reason: 'staying on does not replay');
  });

  testWidgets('reduced motion keeps them still', (t) async {
    await t.pumpWidget(host(false, still: true));
    await t.pumpWidget(host(true, still: true));
    expect(animating(t), 0);
  });
}
