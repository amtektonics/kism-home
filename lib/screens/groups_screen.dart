import 'package:flutter/material.dart';

import '../state/app_controller.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _add(BuildContext context) async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add group'),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      try {
        await controller.createGroup(name.text.trim());
      } catch (err) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
        }
      }
    }
    name.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Groups')),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _add(context),
            child: const Icon(Icons.group_add_outlined),
          ),
          body: ListView(
            children: [
              if (controller.groups.isEmpty)
                const ListTile(
                  title: Text('No groups yet. Add a group, then assign people and tasks to it.'),
                ),
              for (final group in controller.groups)
                ListTile(
                  title: Text(group.name),
                  subtitle: Text(
                    '${controller.people.where((person) => person.groupIds.contains(group.id)).length} people',
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove group',
                    onPressed: () => controller.deactivateGroup(group),
                    icon: const Icon(Icons.group_off_outlined),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
