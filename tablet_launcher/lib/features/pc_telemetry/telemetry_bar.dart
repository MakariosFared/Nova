import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/network/nova_ws_client.dart';
import '../../core/platform/launcher_channel.dart';
import '../../core/theme/nova_theme.dart';

class TelemetryBar extends StatefulWidget {
  final NovaWsClient client;
  final TabletBattery tabletBattery;
  final bool nightDim;
  final VoidCallback onToggleNightDim;
  final VoidCallback onEnterSleepMode;
  final VoidCallback onOpenApps;
  final VoidCallback onOpenSettings;

  const TelemetryBar({
    super.key,
    required this.client,
    required this.tabletBattery,
    required this.nightDim,
    required this.onToggleNightDim,
    required this.onEnterSleepMode,
    required this.onOpenApps,
    required this.onOpenSettings,
  });

  @override
  State<TelemetryBar> createState() => _TelemetryBarState();
}

class _TelemetryBarState extends State<TelemetryBar> {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    final stats = c.stats;

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: NovaColors.surface,
        border: Border(bottom: BorderSide(color: NovaColors.border)),
      ),
      child: Row(
        children: [
          // Connection pill
          InkWell(
            onTap: widget.onOpenSettings,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: c.connected
                    ? NovaColors.emerald.withValues(alpha: 0.14)
                    : NovaColors.rose.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: c.connected
                      ? NovaColors.emerald.withValues(alpha: 0.45)
                      : NovaColors.rose.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.connected ? NovaColors.emerald : NovaColors.rose,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    c.connected
                        ? '${c.agentConfig.robotName} · ${c.host}'
                        : (c.connecting ? 'Connecting...' : 'PC Offline'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: NovaColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 14),

          // Live PC Telemetry chips
          if (c.connected) ...[
            _StatChip(
              icon: Icons.memory,
              label: 'CPU ${stats.cpu}%',
              color: stats.cpu >= 80 ? NovaColors.amber : NovaColors.cyan,
            ),
            const SizedBox(width: 8),
            _StatChip(
              icon: Icons.storage,
              label: 'RAM ${stats.ramPct}%',
              color: stats.ramPct >= 85 ? NovaColors.amber : NovaColors.violet,
            ),
            const SizedBox(width: 8),
            _StatChip(
              icon: stats.charging ? Icons.battery_charging_full : Icons.battery_std,
              label: 'PC ${stats.battery}%',
              color: NovaColors.emerald,
            ),
          ],

          const Spacer(),

          // Active window name (truncated cleanly)
          if (c.connected && stats.activeWindow.isNotEmpty)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  stats.activeWindow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: NovaColors.textMuted),
                ),
              ),
            ),

          // Tablet battery
          _StatChip(
            icon: widget.tabletBattery.charging
                ? Icons.bolt
                : Icons.tablet_android,
            label: '${widget.tabletBattery.level}%',
            color: widget.tabletBattery.level < 20 ? NovaColors.rose : NovaColors.textMuted,
          ),

          const SizedBox(width: 12),

          // Digital clock
          Text(
            _formatClock(_now),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: NovaColors.textPrimary,
            ),
          ),

          const SizedBox(width: 10),

          IconButton(
            tooltip: 'Sleep & Battery Saver',
            onPressed: widget.onEnterSleepMode,
            icon: const Icon(
              Icons.bedtime_rounded,
              color: NovaColors.violet,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: 'Night Dim',
            onPressed: widget.onToggleNightDim,
            icon: Icon(
              widget.nightDim ? Icons.dark_mode : Icons.light_mode_outlined,
              color: widget.nightDim ? NovaColors.amber : NovaColors.textMuted,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: 'Android Apps',
            onPressed: widget.onOpenApps,
            icon: const Icon(Icons.apps_rounded, color: NovaColors.cyan, size: 22),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: widget.onOpenSettings,
            icon: const Icon(Icons.settings_rounded, color: NovaColors.textPrimary, size: 21),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: NovaColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: NovaColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: NovaColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
