import 'package:flutter_test/flutter_test.dart';
import 'package:kism_home/models/task.dart';

MaintenanceTask task({
  required int id,
  required DateTime dueAt,
}) {
  return MaintenanceTask(
    id: id,
    name: 'Task $id',
    createdAt: DateTime.utc(2026, 1, 1),
    dueAt: dueAt,
    isRepeat: false,
  );
}

void main() {
  final now = DateTime.utc(2026, 12, 23, 12);

  test('groups overdue, upcoming within 7 days, and later tasks', () {
    final board = groupOpenTasks(
      [
        task(id: 1, dueAt: now.subtract(const Duration(hours: 2))),
        task(id: 2, dueAt: now.add(const Duration(days: 2))),
        task(id: 3, dueAt: now.add(const Duration(days: 7))),
        task(id: 4, dueAt: now.add(const Duration(days: 7, minutes: 1))),
        task(id: 5, dueAt: now),
      ],
      now,
    );

    expect(board.overdue.map((item) => item.id), [1]);
    expect(board.upcoming.map((item) => item.id), [5, 2, 3]);
    expect(board.later.map((item) => item.id), [4]);
    expect(board.isClear, isFalse);
  });

  test('glance is clear when only later tasks remain', () {
    final board = groupOpenTasks(
      [task(id: 9, dueAt: now.add(const Duration(days: 30)))],
      now,
    );
    expect(board.isClear, isTrue);
    expect(board.later, hasLength(1));
  });
}
