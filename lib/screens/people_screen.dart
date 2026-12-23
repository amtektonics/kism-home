import 'package:flutter/material.dart';

import '../state/app_controller.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _add(BuildContext context) async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add person'),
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
        await controller.addPerson(name.text.trim());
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
          appBar: AppBar(title: const Text('People')),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _add(context),
            child: const Icon(Icons.person_add_alt),
          ),
          body: ListView(
            children: [
              if (controller.people.isEmpty)
                const ListTile(title: Text('No names yet. Add people so the kiosk can record who finished a task.')),
              for (final person in controller.people)
                ListTile(
                  title: Text(person.name),
                  trailing: IconButton(
                    tooltip: 'Remove from picker',
                    onPressed: () => controller.deactivatePerson(person),
                    icon: const Icon(Icons.person_off_outlined),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
