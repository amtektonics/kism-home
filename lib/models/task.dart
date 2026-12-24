import 'person.dart';

class MaintenanceTask {
  const MaintenanceTask({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.dueAt,
    required this.isRepeat,
    this.notes,
    this.completedAt,
    this.completedBy,
    this.intervalDays,
    this.parentTaskId,
    this.groupId,
  });

  final int id;
  final String name;
  final String? notes;
  final DateTime createdAt;
  final DateTime dueAt;
  final DateTime? completedAt;
  final String? completedBy;
  final bool isRepeat;
  final int? intervalDays;
  final int? parentTaskId;
  final int? groupId;

  bool get isOpen => completedAt == null;

  factory MaintenanceTask.fromRow(Map<String, dynamic> row) {
    return MaintenanceTask(
      id: asInt(row['id']),
      name: (row['name'] as String?)?.trim() ?? '',
      notes: (row['notes'] as String?)?.trim().isEmpty ?? true
          ? null
          : (row['notes'] as String).trim(),
      createdAt: asDateTime(row['created_at']),
      dueAt: asDateTime(row['due_at']),
      completedAt: asDateTimeOrNull(row['completed_at']),
      completedBy: (row['completed_by'] as String?)?.trim().isEmpty ?? true
          ? null
          : (row['completed_by'] as String).trim(),
      isRepeat: asBool(row['is_repeat']),
      intervalDays: asIntOrNull(row['interval_days']),
      parentTaskId: asIntOrNull(row['parent_task_id']),
      groupId: asIntOrNull(row['group_id']),
    );
  }
}

enum TaskBucket { overdue, upcoming, later }

const upcomingWindow = Duration(days: 7);

TaskBucket bucketFor(MaintenanceTask task, DateTime now) {
  final due = task.dueAt.toUtc();
  final current = now.toUtc();
  if (due.isBefore(current)) return TaskBucket.overdue;
  if (!due.isAfter(current.add(upcomingWindow))) return TaskBucket.upcoming;
  return TaskBucket.later;
}

class GlanceBoard {
  const GlanceBoard({
    required this.overdue,
    required this.upcoming,
    required this.later,
  });

  final List<MaintenanceTask> overdue;
  final List<MaintenanceTask> upcoming;
  final List<MaintenanceTask> later;

  bool get isClear => overdue.isEmpty && upcoming.isEmpty;
}

GlanceBoard groupOpenTasks(List<MaintenanceTask> tasks, DateTime now) {
  final overdue = <MaintenanceTask>[];
  final upcoming = <MaintenanceTask>[];
  final later = <MaintenanceTask>[];
  for (final task in tasks) {
    switch (bucketFor(task, now)) {
      case TaskBucket.overdue:
        overdue.add(task);
      case TaskBucket.upcoming:
        upcoming.add(task);
      case TaskBucket.later:
        later.add(task);
    }
  }
  int byDue(MaintenanceTask a, MaintenanceTask b) {
    final cmp = a.dueAt.compareTo(b.dueAt);
    return cmp != 0 ? cmp : a.id.compareTo(b.id);
  }

  overdue.sort(byDue);
  upcoming.sort(byDue);
  later.sort(byDue);
  return GlanceBoard(overdue: overdue, upcoming: upcoming, later: later);
}

String intervalLabel(int? days) {
  switch (days) {
    case 7:
      return 'Weekly';
    case 14:
      return 'Every 2 weeks';
    case 30:
      return 'Monthly';
    case 90:
      return 'Quarterly';
    case 365:
      return 'Yearly';
    case null:
      return 'One-time';
    default:
      return 'Every $days days';
  }
}

const intervalPresets = [7, 14, 30, 90, 365];
