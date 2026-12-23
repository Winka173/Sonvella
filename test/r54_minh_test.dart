import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // MINH54-sonvella-01
  testWidgets('landscape Library: the filters fade while Favorites waits', (
    t,
  ) async {
    await boot(t, size: const Size(823, 400), route: '/library');
    await settle(t);
    final row = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    final mask = find.ancestor(of: row, matching: find.byType(ShaderMask));
    expect(mask, findsOneWidget);
    final position = t
        .state<ScrollableState>(
          find.descendant(of: row, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position.extentAfter, greaterThan(1));
    final faded = t.renderObject<RenderShaderMask>(mask).shaderCallback;
    await shot(t, 'library-landscape-start');
    await t.drag(row, const Offset(-400, 0));
    await settle(t);
    expect(position.extentAfter, lessThan(1));
    expect(
      t.renderObject<RenderShaderMask>(mask).shaderCallback,
      isNot(same(faded)),
    );
    expect(find.text('Favorites').hitTestable(), findsOneWidget);
    await shot(t, 'library-landscape-end');
    expect(t.takeException(), isNull);
  });
}
