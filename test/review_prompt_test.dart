import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/review_prompt.dart';

void main() {
  final first = DateTime(2026, 12, 1);
  bool due({
    required DateTime now,
    DateTime? firstAt,
    int moments = 5,
    DateTime? last,
  }) => ReviewPrompt.due(
    now: now,
    first: firstAt ?? first,
    moments: moments,
    lastAsk: last,
  );

  test('never on the first two days', () {
    expect(due(now: first.add(const Duration(hours: 47))), isFalse);
    expect(due(now: first.add(const Duration(days: 2))), isTrue);
  });

  test('needs three good moments', () {
    final now = first.add(const Duration(days: 10));
    expect(due(now: now, moments: 2), isFalse);
    expect(due(now: now, moments: 3), isTrue);
  });

  test('never without a first moment', () {
    expect(
      ReviewPrompt.due(now: first, first: null, moments: 9, lastAsk: null),
      isFalse,
    );
  });

  test('waits 120 days between two asks', () {
    final last = first.add(const Duration(days: 10));
    expect(due(now: last.add(const Duration(days: 119)), last: last), isFalse);
    expect(due(now: last.add(const Duration(days: 120)), last: last), isTrue);
  });
}
