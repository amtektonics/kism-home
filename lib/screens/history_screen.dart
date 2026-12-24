import 'package:flutter/material.dart';

import '../format.dart';
import '../models/task.dart';
import '../state/app_controller.dart';
import 'task_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tasks = controller.visibleCompletedTasks;
        return Scaffold(
          appBar: AppBar(title: const Text('History')),
          body: tasks.isEmpty
              ? const Center(child: Text('No completed tasks yet.'))
              : ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return ListTile(
                      title: Text(task.name),
                      subtitle: Text(
                        [
                          if (task.completedBy != null) task.completedBy,
                          if (task.completedAt != null) formatWhen(task.completedAt!),
                          task.isRepeat ? intervalLabel(task.intervalDays) : 'One-time',
                          controller.taskGroupLabel(task),
                        ].join(' · '),
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TaskDetailScreen(controller: controller, task: task),
                          ),
                        );
                      },
                    );
                  },
                ),
        );
      },
    );
  }
}
