import 'package:flutter/material.dart';

import '../petdb/discovery.dart';
import '../state/app_controller.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _url;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: widget.controller.baseUrl ?? '');
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await widget.controller.saveUrl(_url.text);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Connect to PetDB')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Enter the PetDB address, find it on the LAN, or use the hotspot fallback.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _url,
            decoration: const InputDecoration(
              labelText: 'Server URL',
              hintText: 'http://192.168.1.20:8080',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: controller.busy ? null : _save,
            child: const Text('Save address'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: controller.busy ? null : controller.discover,
            child: const Text('Find servers on this network'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              _url.text = petDbHotspotUrl;
            },
            child: const Text('Use hotspot address $petDbHotspotUrl'),
          ),
          if (controller.error != null) ...[
            const SizedBox(height: 12),
            Text(controller.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          for (final server in controller.discovered)
            ListTile(
              title: Text(server.hostname.isEmpty ? server.url : server.hostname),
              subtitle: Text(server.url),
              onTap: () {
                _url.text = server.url;
                _save();
              },
            ),
        ],
      ),
    );
  }
}
