import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/nova_theme.dart';

class NightClockOverlay extends StatefulWidget {
  const NightClockOverlay({
    super.key,
    required this.tabletBatteryLevel,
    required this.tabletCharging,
    required this.keepAwakeEnabled,
    required this.onToggleKeepAwake,
    required this.onWake,
  });

  final int tabletBatteryLevel;
  final bool tabletCharging;
  final bool keepAwakeEnabled;
  final VoidCallback onToggleKeepAwake;
  final VoidCallback onWake;

  @override
  State<NightClockOverlay> createState() => _NightClockOverlayState();
}

class _NightClockOverlayState extends State<NightClockOverlay> {
  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final DateTime current = DateTime.now();
      if (current.minute != _now.minute || current.hour != _now.hour) {
        setState(() => _now = current);
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String get _formattedClock {
    final String hh = _now.hour.toString().padLeft(2, '0');
    final String mm = _now.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String get _formattedDate {
    final String weekday = _weekdays[_now.weekday - 1];
    final String month = _months[_now.month - 1];
    return '$weekday, ${_now.day} $month';
  }

  Color get _batteryColor {
    if (widget.tabletCharging) return NovaColors.emerald;
    if (widget.tabletBatteryLevel <= 20) return NovaColors.rose;
    if (widget.tabletBatteryLevel <= 40) return NovaColors.amber;
    return NovaColors.cyan;
  }

  IconData get _batteryIcon {
    if (widget.tabletCharging) return Icons.battery_charging_full_rounded;
    if (widget.tabletBatteryLevel >= 85) return Icons.battery_full_rounded;
    if (widget.tabletBatteryLevel >= 55) return Icons.battery_5_bar_rounded;
    if (widget.tabletBatteryLevel >= 30) return Icons.battery_3_bar_rounded;
    return Icons.battery_1_bar_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final int clampedBattery = widget.tabletBatteryLevel.clamp(0, 100);

    return Material(
      color: Colors.black,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onWake,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Column(
              children: [
                const Spacer(flex: 2),

                // Subtle sleeping eyes + moon emblem
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: const Size(86, 26),
                      painter: _SleepingEyesPainter(
                        color: NovaColors.cyan.withValues(alpha: 0.42),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.nights_stay_rounded,
                      size: 20,
                      color: NovaColors.violet.withValues(alpha: 0.45),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Large dim digital clock
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formattedClock,
                    style: TextStyle(
                      color: NovaColors.textPrimary.withValues(alpha: 0.72),
                      fontSize: 96,
                      fontWeight: FontWeight.w200,
                      letterSpacing: 6,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Date + tablet battery status
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _formattedDate,
                      style: TextStyle(
                        color: NovaColors.textMuted.withValues(alpha: 0.58),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _batteryColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _batteryIcon,
                            size: 16,
                            color: _batteryColor.withValues(alpha: 0.75),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$clampedBattery%',
                            style: TextStyle(
                              color: NovaColors.textPrimary
                                  .withValues(alpha: 0.65),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Arabic power-saving info banner
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.power_settings_new_rounded,
                            size: 18,
                            color: NovaColors.amber.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'يمكنك الآن الضغط على زر الباور لإطفاء الشاشة بالكامل وتوفير البطارية',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: NovaColors.textMuted
                                    .withValues(alpha: 0.72),
                                fontSize: 13.5,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // Bottom action buttons (stop tap propagation to outer wake handler)
                GestureDetector(
                  onTap: () {},
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      _NightActionButton(
                        icon: widget.keepAwakeEnabled
                            ? Icons.bedtime_off_rounded
                            : Icons.visibility_rounded,
                        label: widget.keepAwakeEnabled
                            ? 'إيقاف إبقاء الشاشة'
                            : 'تفعيل إبقاء الشاشة',
                        accent: widget.keepAwakeEnabled
                            ? NovaColors.amber
                            : NovaColors.emerald,
                        onTap: widget.onToggleKeepAwake,
                      ),
                      _NightActionButton(
                        icon: Icons.wb_sunny_rounded,
                        label: 'رجوع لـ Nova',
                        accent: NovaColors.cyan,
                        onTap: widget.onWake,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Tap anywhere to wake',
                  style: TextStyle(
                    color: NovaColors.textMuted.withValues(alpha: 0.3),
                    fontSize: 11.5,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NightActionButton extends StatelessWidget {
  const _NightActionButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: accent.withValues(alpha: 0.85)),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: NovaColors.textPrimary.withValues(alpha: 0.82),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SleepingEyesPainter extends CustomPainter {
  const _SleepingEyesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final Rect leftEye = Rect.fromLTWH(4, 2, 30, size.height - 6);
    final Rect rightEye = Rect.fromLTWH(size.width - 34, 2, 30, size.height - 6);

    canvas.drawArc(leftEye, 0.15 * math.pi, 0.7 * math.pi, false, paint);
    canvas.drawArc(rightEye, 0.15 * math.pi, 0.7 * math.pi, false, paint);
  }

  @override
  bool shouldRepaint(covariant _SleepingEyesPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
