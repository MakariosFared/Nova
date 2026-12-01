import 'package:flutter/material.dart';
import '../../core/network/nova_ws_client.dart';
import '../../core/platform/launcher_channel.dart';
import '../../core/theme/nova_theme.dart';
import '../robot_face/robot_emotion.dart';

class MacroDeckCard extends StatefulWidget {
  final NovaWsClient client;
  final LauncherChannel channel;

  const MacroDeckCard({
    super.key,
    required this.client,
    required this.channel,
  });

  @override
  State<MacroDeckCard> createState() => _MacroDeckCardState();
}

class _MacroDeckCardState extends State<MacroDeckCard> {
  String _selectedPage = 'work';

  static const _pages = [
    ('work', 'شغل'),
    ('media', 'ميديا'),
    ('system', 'نظام'),
  ];

  IconData _mapIcon(String name) {
    switch (name) {
      case 'public':
        return Icons.public_rounded;
      case 'code':
        return Icons.code_rounded;
      case 'play_circle':
        return Icons.play_circle_filled_rounded;
      case 'music_note':
        return Icons.music_note_rounded;
      case 'play_arrow':
        return Icons.play_arrow_rounded;
      case 'skip_next':
        return Icons.skip_next_rounded;
      case 'skip_previous':
        return Icons.skip_previous_rounded;
      case 'volume_off':
        return Icons.volume_off_rounded;
      case 'volume_up':
        return Icons.volume_up_rounded;
      case 'mic_off':
        return Icons.mic_off_rounded;
      case 'terminal':
        return Icons.terminal_rounded;
      case 'screenshot':
        return Icons.screenshot_monitor_rounded;
      case 'desktop_windows':
        return Icons.desktop_windows_rounded;
      case 'lock':
        return Icons.lock_rounded;
      case 'monitor':
        return Icons.connected_tv_rounded;
      case 'swap_horiz':
        return Icons.swap_horiz_rounded;
      case 'restore':
        return Icons.restore_rounded;
      case 'translate':
        return Icons.translate_rounded;
      case 'monitoring':
        return Icons.monitor_heart_rounded;
      case 'folder':
        return Icons.folder_rounded;
      case 'calculate':
        return Icons.calculate_rounded;
      case 'bedtime':
        return Icons.bedtime_rounded;
      case 'content_copy':
        return Icons.content_copy_rounded;
      case 'content_paste':
        return Icons.content_paste_rounded;
      default:
        return Icons.bolt_rounded;
    }
  }

  Color _parseColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final val = int.tryParse(cleaned, radix: 16);
    if (val == null) return NovaColors.cyan;
    return Color(0xFF000000 | val);
  }

  Future<void> _handleMacroTap(MacroItem item) async {
    if (item.id == 'open_spacedesk') {
      if (widget.client.connected) {
        widget.client.sendAction('open_spacedesk');
      }
      final launched = await widget.channel.launchSpacedesk();
      if (!launched) {
        widget.client.showLocalNotice(
          'تطبيق Spacedesk غير مثبت على التابلت بعد — ثبّته ليفتح فوراً كشاشة ثانية 🖥️',
          RobotEmotion.alert,
        );
      }
      return;
    }

    if (!widget.client.connected) {
      widget.client.showLocalNotice('الكمبيوتر غير متصل حالياً 🔌', RobotEmotion.alert);
      return;
    }

    switch (item.type) {
      case 'hotkey':
        widget.client.sendHotkey(item.id);
        break;
      case 'media':
        widget.client.sendMedia(item.id);
        break;
      case 'custom':
        if (item.target != null && item.target!.isNotEmpty) {
          widget.client.sendCustomOpen(item.target!);
        }
        break;
      default:
        widget.client.sendAction(item.id);
        break;
    }
  }

  Future<void> _openAddMacroDialog() async {
    final labelCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final result = await showDialog<MacroItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NovaColors.surface,
        title: const Text('إضافة زر ماكرو مخصص'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'اسم الزر (مثلاً: GitHub أو WhatsApp)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetCtrl,
                decoration: const InputDecoration(
                  labelText: 'الرابط أو البرنامج (مثلاً: https://github.com أو notepad.exe)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final label = labelCtrl.text.trim();
              final target = targetCtrl.text.trim();
              if (label.isEmpty || target.isEmpty) return;
              Navigator.pop(
                ctx,
                MacroItem(
                  id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                  label: label,
                  icon: 'bolt',
                  color: '#22D3EE',
                  page: _selectedPage,
                  type: 'custom',
                  target: target,
                ),
              );
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    labelCtrl.dispose();
    targetCtrl.dispose();

    if (result != null) {
      final updated = [...widget.client.macros, result];
      widget.client.saveCustomMacros(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageItems = widget.client.macros.where((m) => m.page == _selectedPage).toList();
    final items = pageItems.isNotEmpty ? pageItems : widget.client.macros;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.grid_view_rounded, color: NovaColors.violet, size: 16),
                const SizedBox(width: 6),
                for (final (id, title) in _pages) ...[
                  InkWell(
                    onTap: () => setState(() => _selectedPage = id),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _selectedPage == id
                            ? NovaColors.violet.withValues(alpha: 0.25)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _selectedPage == id
                              ? NovaColors.violet.withValues(alpha: 0.7)
                              : NovaColors.border,
                        ),
                      ),
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _selectedPage == id ? NovaColors.textPrimary : NovaColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                const Spacer(),
                InkWell(
                  onTap: _openAddMacroDialog,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: NovaColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NovaColors.border),
                    ),
                    child: const Icon(Icons.add_rounded, size: 16, color: NovaColors.cyan),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: GridView.builder(
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 7,
                  crossAxisSpacing: 7,
                  childAspectRatio: 1.18,
                ),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final accent = _parseColor(item.color);
                  return Material(
                    color: NovaColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => _handleMacroTap(item),
                      onLongPress: item.type == 'custom'
                          ? () {
                              final updated =
                                  widget.client.macros.where((m) => m.id != item.id).toList();
                              widget.client.saveCustomMacros(updated);
                            }
                          : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: accent.withValues(alpha: 0.30)),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_mapIcon(item.icon), color: accent, size: 20),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: NovaColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
