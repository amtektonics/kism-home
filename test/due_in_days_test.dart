import 'package:flutter_test/flutter_test.dart';
import 'package:kism_home/format.dart';

void main() {
  test('dueInDays schedules from the given time', () {
    final now = DateTime(2026, 12, 24, 15, 30);
    expect(dueInDays(0, now), now);
    expect(dueInDays(7, now), DateTime(2026, 12, 31, 15, 30));
  });
}
