import 'package:flutter/material.dart';
import '../../core/network/nova_ws_client.dart';
import '../../core/theme/nova_theme.dart';

class MediaControlCard extends StatefulWidget {
  final NovaWsClient client;

  const MediaControlCard({super.key, required this.client});

  @override
  State<MediaControlCard> createState() => _MediaControlCardState();
}

class _MediaControlCardState extends State<MediaControlCard> {
  double? _draggingVolume;

  @override
  Widget build(BuildContext context) {
    final stats = widget.client.stats;
    final enabled = widget.client.connected;
    final displayVol = (_draggingVolume ?? stats.volume.toDouble()).clamp(0.0, 100.0);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  stats.mediaPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                  color: stats.mediaPlaying ? NovaColors.emerald : NovaColors.cyan,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    stats.nowPlaying.isNotEmpty
                        ? stats.nowPlaying
                        : (enabled ? 'PC Media & Volume' : 'Connect PC to control media'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: NovaColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _MediaBtn(
                  icon: Icons.skip_previous_rounded,
                  enabled: enabled,
                  onTap: () => widget.client.sendMedia('media_prev'),
                ),
                const SizedBox(width: 6),
                _MediaBtn(
                  icon: stats.mediaPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  enabled: enabled,
                  primary: true,
                  onTap: () => widget.client.sendMedia('media_playpause'),
                ),
                const SizedBox(width: 6),
                _MediaBtn(
                  icon: Icons.skip_next_rounded,
                  enabled: enabled,
                  onTap: () => widget.client.sendMedia('media_next'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                InkWell(
                  onTap: enabled ? () => widget.client.sendMedia('vol_mute') : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      stats.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: stats.muted ? NovaColors.rose : NovaColors.cyan,
                      size: 20,
                    ),
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      value: displayVol,
                      min: 0,
                      max: 100,
                      activeColor: stats.muted ? NovaColors.textMuted : NovaColors.cyan,
                      inactiveColor: NovaColors.surfaceAlt,
                      onChanged: enabled
                          ? (v) => setState(() => _draggingVolume = v)
                          : null,
                      onChangeEnd: enabled
                          ? (v) {
                              setState(() => _draggingVolume = null);
                              widget.client.sendMedia('vol_set', value: v.round());
                            }
                          : null,
                    ),
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: Text(
                    '${displayVol.round()}%',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: NovaColors.textPrimary,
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

class _MediaBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final bool primary;
  final VoidCallback onTap;

  const _MediaBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary
          ? (enabled ? NovaColors.cyan : NovaColors.surfaceAlt)
          : NovaColors.surfaceAlt,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 36,
          height: 34,
          child: Icon(
            icon,
            size: 20,
            color: primary
                ? (enabled ? NovaColors.bg : NovaColors.textMuted)
                : (enabled ? NovaColors.textPrimary : NovaColors.textMuted),
          ),
        ),
      ),
    );
  }
}
