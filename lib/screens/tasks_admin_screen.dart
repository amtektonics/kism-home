import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/app_controller.dart';
import '../widgets/task_tile.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

class TasksAdminScreen extends StatelessWidget {
  const TasksAdminScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final now = DateTime.now();
        final board = controller.adminBoard(now);
        return Scaffold(
          appBar: AppBar(title: const Text('All open tasks')),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => TaskFormScreen(controller: controller)),
              );
            },
            child: const Icon(Icons.add),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _group(context, 'Overdue', board.overdue, now, true),
              _group(context, 'Upcoming', board.upcoming, now, false),
              _group(context, 'Later', board.later, now, false),
            ],
          ),
        );
      },
    );
  }

  Widget _group(
    BuildContext context,
    String title,
    List<MaintenanceTask> tasks,
    DateTime now,
    bool overdue,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('$title (${tasks.length})', style: Theme.of(context).textTheme.titleMedium),
        ),
        if (tasks.isEmpty) const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('None')),
        for (final task in tasks)
          TaskTile(
            task: task,
            now: now,
            overdue: overdue,
            groupName: controller.taskGroupLabel(task),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TaskDetailScreen(controller: controller, task: task),
                ),
              );
            },
          ),
      ],
    );
  }
}
