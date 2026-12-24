import 'package:flutter_test/flutter_test.dart';
import 'package:kism_home/models/group.dart';

void main() {
  test('a display group sees its own tasks and tasks for all groups', () {
    expect(taskVisibleForGroup(null, null), isTrue);
    expect(taskVisibleForGroup(2, null), isTrue);
    expect(taskVisibleForGroup(null, 2), isTrue);
    expect(taskVisibleForGroup(2, 2), isTrue);
    expect(taskVisibleForGroup(3, 2), isFalse);
  });
}
