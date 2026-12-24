import 'package:flutter/material.dart';

import '../format.dart';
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
  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _customDays = TextEditingController();
  final _daysForward = TextEditingController(text: '7');
  DateTime _due = DateTime.now().add(const Duration(hours: 1));
  bool _repeat = false;
  int _interval = 7;
  bool _dueInDays = false;
  int? _groupId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _name.text = task?.name ?? '';
    _notes.text = task?.notes ?? '';
    _dueInDays = false;
    _daysForward.text = '7';
    _due = task?.dueAt.toLocal() ?? DateTime.now().add(const Duration(hours: 1));
    _repeat = task?.isRepeat ?? false;
    _interval = task?.intervalDays ?? 7;
    _customDays.text = intervalPresets.contains(_interval) ? '' : '$_interval';
    _groupId = task?.groupId;
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _customDays.dispose();
    _daysForward.dispose();
    super.dispose();
  }

  int? get _parsedDaysForward {
    final days = int.tryParse(_daysForward.text.trim());
    if (days == null || days < 0) return null;
    return days;
  }

  DateTime get _resolvedDue {
    if (!_dueInDays) return _due;
    final days = _parsedDaysForward;
    if (days == null) return _due;
    return dueInDays(days);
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
    if (_dueInDays && _parsedDaysForward == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a whole number of days, 0 or more')),
      );
      return;
    }
    final dueAt = _resolvedDue;
    setState(() => _saving = true);
    try {
      if (widget.task == null) {
        await widget.controller.createTask(
          name: name,
          notes: _notes.text.trim(),
          dueAt: dueAt,
          isRepeat: _repeat,
          intervalDays: _repeat ? interval : null,
          groupId: _groupId,
        );
      } else {
        await widget.controller.updateTask(
          id: widget.task!.id,
          name: name,
          notes: _notes.text.trim(),
          dueAt: dueAt,
          isRepeat: _repeat,
          intervalDays: _repeat ? interval : null,
          groupId: _groupId,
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
    final groups = widget.controller.groups;
    final missingGroup = _groupId != null && groups.every((group) => group.id != _groupId);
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
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Calendar'), icon: Icon(Icons.event)),
              ButtonSegment(value: true, label: Text('In days'), icon: Icon(Icons.timelapse)),
            ],
            selected: {_dueInDays},
            onSelectionChanged: (value) {
              setState(() {
                _dueInDays = value.first;
                if (_dueInDays) {
                  final days = _parsedDaysForward ?? 7;
                  _daysForward.text = '$days';
                  _due = dueInDays(days);
                }
              });
            },
          ),
          const SizedBox(height: 12),
          if (_dueInDays) ...[
            TextField(
              controller: _daysForward,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Due in days',
                helperText: '0 means due now. 7 means due one week from now.',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Text(
              _parsedDaysForward == null
                  ? 'Enter a whole number of days.'
                  : 'Due ${formatWhen(_resolvedDue)}',
            ),
          ] else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Due'),
              subtitle: Text(formatWhen(_due)),
              trailing: const Icon(Icons.event),
              onTap: _pickDue,
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            value: _groupId,
            decoration: const InputDecoration(
              labelText: 'Assigned to',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('All groups')),
              if (missingGroup)
                DropdownMenuItem<int?>(
                  value: _groupId,
                  child: Text(widget.controller.taskGroupLabel(widget.task!)),
                ),
              for (final group in groups)
                DropdownMenuItem<int?>(value: group.id, child: Text(group.name)),
            ],
            onChanged: (value) => setState(() => _groupId = value),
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
