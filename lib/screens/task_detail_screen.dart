import 'package:flutter/material.dart';

import '../format.dart';
import '../models/task.dart';
import '../state/app_controller.dart';
import 'complete_sheet.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({
    super.key,
    required this.controller,
    required this.task,
  });

  final AppController controller;
  final MaintenanceTask task;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final current = _currentTask();
        return Scaffold(
          appBar: AppBar(
            title: Text(current.name),
            actions: [
              if (current.isOpen && controller.showAdmin)
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TaskFormScreen(controller: controller, task: current),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _row('Due', formatWhen(current.dueAt)),
              _row('Created', formatWhen(current.createdAt)),
              _row('Kind', current.isRepeat ? intervalLabel(current.intervalDays) : 'One-time'),
              _row('Assigned to', controller.taskGroupLabel(current)),
              if (current.notes != null) _row('Notes', current.notes!),
              if (current.completedBy != null) _row('Finished by', current.completedBy!),
              if (current.completedAt != null) _row('Finished', formatWhen(current.completedAt!)),
              const SizedBox(height: 24),
              if (current.isOpen)
                FilledButton.icon(
                  onPressed: () => showCompleteSheet(
                    context: context,
                    controller: controller,
                    task: current,
                  ),
                  icon: const Icon(Icons.check),
                  label: const Text('Complete'),
                ),
            ],
          ),
        );
      },
    );
  }

  MaintenanceTask _currentTask() {
    for (final item in controller.openTasks) {
      if (item.id == task.id) return item;
    }
    for (final item in controller.completedTasks) {
      if (item.id == task.id) return item;
    }
    return task;
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(value),
        ],
      ),
    );
  }
}
