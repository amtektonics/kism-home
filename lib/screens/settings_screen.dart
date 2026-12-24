import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _changePin(BuildContext context) async {
    final pin = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kiosk PIN'),
        content: TextField(
          controller: pin,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'New PIN'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && pin.text.trim().length >= 4) {
      await controller.setKioskPin(pin.text.trim());
    }
    pin.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            children: [
              ListTile(
                title: const Text('Server'),
                subtitle: Text(controller.baseUrl ?? 'Not set'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => SetupScreen(controller: controller)),
                  );
                },
              ),
              ListTile(
                title: const Text('Signed in as'),
                subtitle: Text(controller.username ?? ''),
              ),
              ListTile(
                title: const Text('Display group'),
                subtitle: Text(
                  controller.displayGroupId == null
                      ? 'Showing tasks for all groups'
                      : 'Showing ${controller.displayGroupLabel} and tasks for all groups',
                ),
              ),
              RadioListTile<int?>(
                title: const Text('All groups'),
                value: null,
                groupValue: controller.displayGroupId,
                onChanged: controller.setDisplayGroupId,
              ),
              for (final group in controller.groups)
                RadioListTile<int?>(
                  title: Text(group.name),
                  value: group.id,
                  groupValue: controller.displayGroupId,
                  onChanged: controller.setDisplayGroupId,
                ),
              SwitchListTile(
                title: const Text('Kiosk mode'),
                subtitle: const Text('Fullscreen board, keep screen on. Exit with the lock button, PIN, or account password.'),
                value: controller.kioskMode,
                onChanged: (enabled) async {
                  await controller.setKioskMode(enabled);
                  if (enabled && context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
              ),
              ListTile(
                title: const Text('Kiosk PIN'),
                subtitle: const Text('Used to unlock admin on a shared tablet'),
                onTap: () => _changePin(context),
              ),
              ListTile(
                title: const Text('Sign out'),
                onTap: () async {
                  await controller.logout();
                  if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
