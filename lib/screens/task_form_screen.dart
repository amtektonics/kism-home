import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/app_controller.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, required this.controller, this.task});

  final AppController controller;
  final MaintenanceTask? task;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  late final TextEditingController _name;
  late final TextEditingController _notes;
  late final TextEditingController _customDays;
  late DateTime _due;
  late bool _repeat;
  late int _interval;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _name = TextEditingController(text: task?.name ?? '');
    _notes = TextEditingController(text: task?.notes ?? '');
    _due = task?.dueAt.toLocal() ?? DateTime.now().add(const Duration(hours: 1));
    _repeat = task?.isRepeat ?? false;
    _interval = task?.intervalDays ?? 7;
    _customDays = TextEditingController(
      text: intervalPresets.contains(_interval) ? '' : '$_interval',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _customDays.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due),
    );
    if (time == null) return;
    setState(() {
      _due = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required')));
      return;
    }
    var interval = _interval;
    if (_repeat && !intervalPresets.contains(_interval)) {
      interval = int.tryParse(_customDays.text.trim()) ?? 0;
    }
    if (_repeat && interval < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Repeat tasks need a positive day interval')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (widget.task == null) {
        await widget.controller.createTask(
          name: name,
          notes: _notes.text.trim(),
          dueAt: _due,
          isRepeat: _repeat,
          intervalDays: _repeat ? interval : null,
        );
      } else {
        await widget.controller.updateTask(
          id: widget.task!.id,
          name: name,
          notes: _notes.text.trim(),
          dueAt: _due,
          isRepeat: _repeat,
          intervalDays: _repeat ? interval : null,
        );
      }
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
    final custom = _repeat && !intervalPresets.contains(_interval);
    return Scaffold(
      appBar: AppBar(title: Text(widget.task == null ? 'New task' : 'Edit task')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Due'),
            subtitle: Text(_due.toLocal().toString()),
            trailing: const Icon(Icons.event),
            onTap: _pickDue,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Repeat after completion'),
            value: _repeat,
            onChanged: (value) => setState(() => _repeat = value),
          ),
          if (_repeat) ...[
            Wrap(
              spacing: 8,
              children: [
                for (final days in intervalPresets)
                  ChoiceChip(
                    label: Text(intervalLabel(days)),
                    selected: _interval == days,
                    onSelected: (_) => setState(() => _interval = days),
                  ),
                ChoiceChip(
                  label: const Text('Custom'),
                  selected: custom,
                  onSelected: (_) => setState(() => _interval = 0),
                ),
              ],
            ),
            if (custom) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _customDays,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Days after completion',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    );
  }
}
