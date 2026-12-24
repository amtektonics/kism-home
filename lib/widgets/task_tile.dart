import 'package:flutter/material.dart';

import '../format.dart';
import '../models/task.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    required this.onTap,
    this.large = false,
    this.overdue = false,
    this.groupName,
  });

  final MaintenanceTask task;
  final DateTime now;
  final VoidCallback onTap;
  final bool large;
  final bool overdue;
  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = overdue ? scheme.error : scheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(large ? 20 : 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 6,
                height: large ? 64 : 48,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      style: (large
                              ? Theme.of(context).textTheme.headlineSmall
                              : Theme.of(context).textTheme.titleMedium)
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatDue(task.dueAt, now),
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w600,
                        fontSize: large ? 18 : 14,
                      ),
                    ),
                    if (groupName != null) ...[
                      const SizedBox(height: 4),
                      Text(groupName!),
                    ],
                    if (task.notes != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.notes!,
                        maxLines: large ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Chip(
                label: Text(task.isRepeat ? intervalLabel(task.intervalDays) : 'Once'),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
