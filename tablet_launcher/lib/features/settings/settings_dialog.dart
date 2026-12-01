import 'package:flutter/material.dart';
import '../../core/network/nova_ws_client.dart';
import '../../core/platform/launcher_channel.dart';
import '../../core/theme/nova_theme.dart';

class SettingsDialog extends StatefulWidget {
  final NovaWsClient client;
  final LauncherChannel channel;
  final double initialBrightness;
  final ValueChanged<double> onBrightnessChanged;

  const SettingsDialog({
    super.key,
    required this.client,
    required this.channel,
    required this.initialBrightness,
    required this.onBrightnessChanged,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _geminiKeyCtrl;
  late final TextEditingController _ollamaUrlCtrl;
  late final TextEditingController _ollamaModelCtrl;

  late String _aiProvider;
  late double _brightness;
  late bool _autoSpeak;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final cfg = widget.client.agentConfig;
    _hostCtrl = TextEditingController(text: widget.client.host);
    _portCtrl = TextEditingController(text: widget.client.port.toString());
    _geminiKeyCtrl = TextEditingController();
    _ollamaUrlCtrl = TextEditingController(text: cfg.ollamaUrl);
    _ollamaModelCtrl = TextEditingController(text: cfg.ollamaModel);
    _aiProvider = cfg.aiProvider;
    _brightness = widget.initialBrightness;
    _autoSpeak = widget.client.autoSpeak;
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _geminiKeyCtrl.dispose();
    _ollamaUrlCtrl.dispose();
    _ollamaModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _autoDiscover() async {
    setState(() => _statusMsg = 'Searching LAN for Nova PC Agent...');
    final found = await widget.client.discoverPc(autoConnect: true);
    if (!mounted) return;
    if (found != null) {
      final parts = found.split(':');
      _hostCtrl.text = parts[0];
      if (parts.length > 1) _portCtrl.text = parts[1];
      setState(() => _statusMsg = 'Found & connected: $found');
    } else {
      setState(() => _statusMsg = 'No PC Agent found on LAN. Make sure pc_agent is running.');
    }
  }

  Future<void> _saveAndConnect() async {
    final host = _hostCtrl.text.trim();
    final port = int.tryParse(_portCtrl.text.trim()) ?? 3838;
    if (host.isNotEmpty) {
      await widget.client.setEndpoint(host, port);
    }
    await widget.client.setAutoSpeak(_autoSpeak);

    if (widget.client.connected) {
      widget.client.updateAgentConfig(
        aiProvider: _aiProvider,
        geminiApiKey: _geminiKeyCtrl.text.trim().isNotEmpty ? _geminiKeyCtrl.text.trim() : null,
        ollamaUrl: _ollamaUrlCtrl.text.trim(),
        ollamaModel: _ollamaModelCtrl.text.trim(),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: NovaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: NovaColors.border),
      ),
      child: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.settings_rounded, color: NovaColors.cyan),
                  const SizedBox(width: 10),
                  const Text(
                    'Nova Robot Settings',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Launcher & Hardware section
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => widget.channel.openHomeSettings(),
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Set as Default Home Launcher'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: _autoDiscover,
                    icon: const Icon(Icons.wifi_find_rounded),
                    label: const Text('Auto-Discover PC'),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      _hostCtrl.text = '127.0.0.1';
                      _portCtrl.text = '3838';
                    },
                    icon: const Icon(Icons.usb_rounded),
                    label: const Text('USB Preset'),
                  ),
                ],
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 8),
                Text(_statusMsg!, style: const TextStyle(color: NovaColors.cyan, fontSize: 12.5)),
              ],

              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _hostCtrl,
                      decoration: const InputDecoration(labelText: 'PC IP Address (Wi-Fi or 127.0.0.1 for USB)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _portCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Port'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              const Text(
                'AI Assistant Provider (Local + Gemini + Ollama)',
                style: TextStyle(fontWeight: FontWeight.w600, color: NovaColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['auto', 'gemini', 'ollama', 'local'].map((p) {
                  final selected = _aiProvider == p;
                  return ChoiceChip(
                    label: Text(p.toUpperCase()),
                    selected: selected,
                    onSelected: (_) => setState(() => _aiProvider = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _geminiKeyCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: widget.client.agentConfig.hasGeminiKey
                      ? 'Gemini API Key (Configured — leave blank to keep)'
                      : 'Gemini API Key (Optional)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _ollamaUrlCtrl,
                      decoration: const InputDecoration(labelText: 'Ollama URL (on PC)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ollamaModelCtrl,
                      decoration: const InputDecoration(labelText: 'Ollama Model'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.brightness_6_rounded, size: 20, color: NovaColors.amber),
                  const SizedBox(width: 10),
                  const Text('Brightness'),
                  Expanded(
                    child: Slider(
                      value: _brightness,
                      min: 0.08,
                      max: 1.0,
                      onChanged: (v) {
                        setState(() => _brightness = v);
                        widget.onBrightnessChanged(v);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: _autoSpeak,
                    onChanged: (v) => setState(() => _autoSpeak = v),
                  ),
                  const Text('Voice TTS'),
                ],
              ),

              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _saveAndConnect,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Save & Connect'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
