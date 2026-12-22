import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// TUNG36-sonvella-01: on a small widget the name covered Play/Pause. The
/// button is 48 dp in every layout and only the words may shrink.
void main() {
  String read(String path) =>
      File('android/app/src/main/res/$path').readAsStringSync();
  String tag(String xml, String id) =>
      RegExp('<[A-Za-z]+[^>]*@\\+id/$id"[^>]*>').firstMatch(xml)![0]!;

  test('Play/Pause is 48 dp in every Android layout', () {
    for (final name in ['compact', 'medium', 'tall']) {
      final pill = tag(read('layout/widget_$name.xml'), 'pill');
      expect(pill, contains('layout_width="48dp"'), reason: name);
      expect(pill, contains('layout_height="48dp"'), reason: name);
    }
  });

  test('no size the widget allows is lower than the button', () {
    final info = read('xml/player_widget_small.xml');
    final low = RegExp(r'minResizeHeight="(\d+)dp"').firstMatch(info)![1]!;
    expect(int.parse(low), greaterThanOrEqualTo(48));
    // No padding above or below that would eat into it.
    expect(read('layout/widget_compact.xml'), isNot(contains('g="10dp"')));
  });

  test('tall: the words take the rest, the button row its own height', () {
    final xml = read('layout/widget_tall.xml');
    final row = RegExp(r'<LinearLayout[^>]*>')
        .allMatches(xml.substring(0, xml.indexOf('@+id/moon')))
        .last[0]!;
    expect(row, contains('layout_height="wrap_content"'));
    final words = RegExp(r'<LinearLayout[^>]*>')
        .allMatches(xml.substring(0, xml.indexOf('@+id/title')))
        .last[0]!;
    expect(words, contains('layout_height="0dp"'));
    expect(words, contains('layout_weight="1"'));
  });

  // TUNG37-sonvella-01/02: "Sleeps in 1" for 15 minutes, "Obser/vatory". The
  // sizes are measured in PlayerWidgets.kt; the layouts must match its sums.
  test('every layout has what the measuring relies on', () {
    for (final name in ['compact', 'medium', 'tall']) {
      final xml = read('layout/widget_$name.xml');
      expect(xml, contains('@+id/status"'), reason: name);
      final title = tag(xml, 'title');
      expect(title, contains('breakStrategy="simple"'), reason: name);
      expect(title, contains('hyphenationFrequency="none"'), reason: name);
      expect(title, contains('textSize="17sp"'), reason: name);
      expect(tag(xml, 'timer'), contains('textSize="13sp"'), reason: name);
    }
    final kotlin = File(
      'android/app/src/main/kotlin/studio/sonvella/sonvella/PlayerWidgets.kt',
    ).readAsStringSync();
    for (final id in ['title', 'detail', 'timer']) {
      expect(kotlin, contains('setTextViewTextSize(R.id.$id,'), reason: id);
    }
  });
}
