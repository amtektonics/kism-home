import 'package:flutter/material.dart';

import '../models/person.dart';
import '../models/task.dart';
import '../state/app_controller.dart';

Future<void> showCompleteSheet({
  required BuildContext context,
  required AppController controller,
  required MaintenanceTask task,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => CompleteSheet(controller: controller, task: task),
  );
}

class CompleteSheet extends StatefulWidget {
  const CompleteSheet({
    super.key,
    required this.controller,
    required this.task,
  });

  final AppController controller;
  final MaintenanceTask task;

  @override
  State<CompleteSheet> createState() => _CompleteSheetState();
}

class _CompleteSheetState extends State<CompleteSheet> {
  Person? _selected;
  bool _someoneElse = false;
  final _other = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  String? get _who {
    if (_someoneElse) {
      final typed = _other.text.trim();
      return typed.isEmpty ? null : typed;
    }
    return _selected?.name;
  }

  Future<void> _confirm() async {
    final who = _who;
    if (who == null) return;
    setState(() => _saving = true);
    try {
      await widget.controller.completeTask(widget.task, who);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = widget.controller.peopleForTask(widget.task);
    final large = widget.controller.kioskMode;
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Who finished this?',
            style: large
                ? Theme.of(context).textTheme.headlineSmall
                : Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(widget.task.name),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final person in people)
                ChoiceChip(
                  label: Text(person.name, style: TextStyle(fontSize: large ? 18 : 14)),
                  selected: !_someoneElse && _selected?.id == person.id,
                  onSelected: (_) {
                    setState(() {
                      _someoneElse = false;
                      _selected = person;
                    });
                  },
                ),
              ChoiceChip(
                label: Text('Someone else', style: TextStyle(fontSize: large ? 18 : 14)),
                selected: _someoneElse,
                onSelected: (_) {
                  setState(() {
                    _someoneElse = true;
                    _selected = null;
                  });
                },
              ),
            ],
          ),
          if (_someoneElse) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _other,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _who == null || _saving ? null : _confirm,
            child: Text(_saving ? 'Saving…' : 'Mark complete'),
          ),
        ],
      ),
    );
  }
}
