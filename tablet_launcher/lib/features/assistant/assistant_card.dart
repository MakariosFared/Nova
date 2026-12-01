import 'package:flutter/material.dart';
import '../../core/network/nova_ws_client.dart';
import '../../core/theme/nova_theme.dart';

class AssistantCard extends StatefulWidget {
  final NovaWsClient client;
  final bool isListening;
  final String voiceLocale;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleLocale;

  const AssistantCard({
    super.key,
    required this.client,
    required this.isListening,
    required this.voiceLocale,
    required this.onToggleMic,
    required this.onToggleLocale,
  });

  @override
  State<AssistantCard> createState() => _AssistantCardState();
}

class _AssistantCardState extends State<AssistantCard> {
  final _ctrl = TextEditingController();

  static const _quickCommands = [
    'حالة الجهاز',
    'شغل/وقف',
    'خلي الصوت 50',
    'افتح يوتيوب',
  ];

  void _submit([String? overrideText]) {
    final text = (overrideText ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    widget.client.sendChat(text);
    if (overrideText == null) {
      _ctrl.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.client.agentConfig.aiProvider.toUpperCase();
    final thinking = widget.client.isThinking;
    final isAr = widget.voiceLocale.startsWith('ar');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: NovaColors.cyan, size: 17),
                const SizedBox(width: 8),
                const Text(
                  'Nova AI & Voice',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: NovaColors.textPrimary,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: widget.onToggleLocale,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: NovaColors.cyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NovaColors.cyan.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      isAr ? '🎤 عربي' : '🎤 EN',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: NovaColors.cyan,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: NovaColors.violet.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NovaColors.violet.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    provider,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: NovaColors.violet,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 30,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickCommands.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final cmd = _quickCommands[i];
                  return ActionChip(
                    label: Text(cmd, style: const TextStyle(fontSize: 11.5)),
                    backgroundColor: NovaColors.surfaceAlt,
                    side: const BorderSide(color: NovaColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    visualDensity: VisualDensity.compact,
                    onPressed: thinking ? null : () => _submit(cmd),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Material(
                  color: widget.isListening ? NovaColors.emerald : NovaColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: widget.onToggleMic,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 42,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: widget.isListening
                              ? NovaColors.emerald
                              : NovaColors.cyan.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(
                        widget.isListening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: widget.isListening ? NovaColors.bg : NovaColors.cyan,
                        size: 21,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    style: const TextStyle(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: widget.isListening
                          ? 'أنا سامعك... اتكلم دلوقتي 🎙️'
                          : 'اتكلم بالمايك أو اكتب أمر...',
                      hintStyle: TextStyle(
                        color: widget.isListening ? NovaColors.emerald : NovaColors.textMuted,
                        fontSize: 13,
                      ),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: thinking ? NovaColors.surfaceAlt : NovaColors.cyan,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: thinking ? null : () => _submit(),
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 42,
                      height: 40,
                      child: thinking
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded, color: NovaColors.bg, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
