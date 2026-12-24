import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/app_controller.dart';
import '../widgets/task_tile.dart';
import 'groups_screen.dart';
import 'history_screen.dart';
import 'people_screen.dart';
import 'settings_screen.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';
import 'tasks_admin_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _exitKiosk(BuildContext context) async {
    final secret = await showDialog<String>(
      context: context,
      builder: (context) => const _KioskExitDialog(),
    );
    if (secret == null || !context.mounted) return;
    final exited = await controller.exitKioskMode(secret);
    if (!context.mounted) return;
    if (!exited) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That PIN or password was not accepted')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final now = DateTime.now();
        final board = controller.glance(now);
        final wide = MediaQuery.sizeOf(context).width >= 800;
        final kiosk = controller.kioskMode;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              controller.displayGroupId == null
                  ? 'Kism Home'
                  : 'Kism Home · ${controller.displayGroupLabel}',
            ),
            actions: [
              if (kiosk)
                IconButton(
                  tooltip: 'Exit kiosk mode',
                  onPressed: () => _exitKiosk(context),
                  icon: const Icon(Icons.lock_open_outlined),
                ),
              if (controller.showAdmin) ...[
                IconButton(
                  tooltip: 'Tasks',
                  onPressed: () => _open(context, TasksAdminScreen(controller: controller)),
                  icon: const Icon(Icons.checklist),
                ),
                IconButton(
                  tooltip: 'People',
                  onPressed: () => _open(context, PeopleScreen(controller: controller)),
                  icon: const Icon(Icons.people_outline),
                ),
                IconButton(
                  tooltip: 'Groups',
                  onPressed: () => _open(context, GroupsScreen(controller: controller)),
                  icon: const Icon(Icons.groups_outlined),
                ),
                IconButton(
                  tooltip: 'History',
                  onPressed: () => _open(context, HistoryScreen(controller: controller)),
                  icon: const Icon(Icons.history),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => _open(context, SettingsScreen(controller: controller)),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ],
          ),
          floatingActionButton: controller.showAdmin
              ? FloatingActionButton.extended(
                  onPressed: () => _open(context, TaskFormScreen(controller: controller)),
                  icon: const Icon(Icons.add),
                  label: const Text('Task'),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: controller.refresh,
            child: board.isClear
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      if (controller.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            controller.error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        ),
                      const SizedBox(height: 80),
                      Icon(Icons.check_circle_outline, size: kiosk ? 72 : 48, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 12),
                      Text(
                        'Nothing needs attention right now.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  )
                : _singleColumn(context, board, now, kiosk, wide: wide),
          ),
        );
      },
    );
  }

  Widget _singleColumn(
    BuildContext context,
    GlanceBoard board,
    DateTime now,
    bool kiosk, {
    required bool wide,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(kiosk ? 20 : 12),
      children: [
        if (controller.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(controller.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _section(context, 'Overdue', board.overdue, now, kiosk, overdue: true)),
              const SizedBox(width: 16),
              Expanded(child: _section(context, 'Upcoming', board.upcoming, now, kiosk, overdue: false)),
            ],
          )
        else ...[
          _section(context, 'Overdue', board.overdue, now, kiosk, overdue: true),
          _section(context, 'Upcoming', board.upcoming, now, kiosk, overdue: false),
        ],
      ],
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    List<MaintenanceTask> tasks,
    DateTime now,
    bool kiosk, {
    required bool overdue,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '$title (${tasks.length})',
            style: (kiosk
                    ? Theme.of(context).textTheme.headlineSmall
                    : Theme.of(context).textTheme.titleLarge)
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (tasks.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(overdue ? 'No overdue tasks.' : 'Nothing coming up this week.'),
          ),
        for (final task in tasks)
          TaskTile(
            task: task,
            now: now,
            large: kiosk,
            overdue: overdue,
            groupName: controller.taskGroupLabel(task),
            onTap: () => _open(
              context,
              TaskDetailScreen(controller: controller, task: task),
            ),
          ),
      ],
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

class _KioskExitDialog extends StatefulWidget {
  const _KioskExitDialog();

  @override
  State<_KioskExitDialog> createState() => _KioskExitDialogState();
}

class _KioskExitDialogState extends State<_KioskExitDialog> {
  final _secret = TextEditingController();

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _secret.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Exit kiosk mode'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Enter the kiosk PIN or the signed-in account password.'),
          const SizedBox(height: 12),
          TextField(
            controller: _secret,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'PIN or password',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Exit')),
      ],
    );
  }
}
