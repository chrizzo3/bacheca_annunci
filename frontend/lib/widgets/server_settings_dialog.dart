import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ServerSettingsDialog extends StatefulWidget {
  final VoidCallback? onSaved;

  const ServerSettingsDialog({super.key, this.onSaved});

  static Future<void> show(BuildContext context, {VoidCallback? onSaved}) {
    return showDialog(
      context: context,
      builder: (context) => ServerSettingsDialog(onSaved: onSaved),
    );
  }

  @override
  State<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<ServerSettingsDialog> {
  late TextEditingController _urlController;
  final ApiService _api = ApiService();

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: _api.baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _applyPreset(String url) {
    setState(() {
      _urlController.text = url;
    });
  }

  Future<void> _save() async {
    final newUrl = _urlController.text.trim();
    if (newUrl.isNotEmpty) {
      await _api.setBaseUrl(newUrl);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server impostato su: $newUrl'),
            backgroundColor: Colors.teal,
          ),
        );
        widget.onSaved?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.dns, color: Colors.tealAccent),
          SizedBox(width: 8),
          Text('Configura Server API'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Indirizzo IP/URL del backend locale. Per testare da smartphone, inserisci l\'IP locale del PC (es: http://192.168.1.X:3000).',
              style: TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'URL Server Backend',
                hintText: 'http://192.168.1.50:3000',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 14),
            const Text(
              'Preset rapidi:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  label: const Text('Emulatore (10.0.2.2)'),
                  onPressed: () => _applyPreset('http://10.0.2.2:3000'),
                ),
                ActionChip(
                  label: const Text('Localhost (3000)'),
                  onPressed: () => _applyPreset('http://localhost:3000'),
                ),
                ActionChip(
                  label: const Text('Localhost (8080)'),
                  onPressed: () => _applyPreset('http://localhost:8080'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save),
          label: const Text('Salva'),
        ),
      ],
    );
  }
}
