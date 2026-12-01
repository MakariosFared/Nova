import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../core/theme/nova_theme.dart';
import 'robot_emotion.dart';

class RobotFaceWidget extends StatefulWidget {
  final RobotEmotion emotion;
  final String robotName;
  final bool isThinking;
  final double voiceLevel;
  final VoidCallback? onPet;
  final VoidCallback? onDoubleTap;

  const RobotFaceWidget({
    super.key,
    required this.emotion,
    required this.robotName,
    this.isThinking = false,
    this.voiceLevel = 0.0,
    this.onPet,
    this.onDoubleTap,
  });

  @override
  State<RobotFaceWidget> createState() => _RobotFaceWidgetState();
}

class _RobotFaceWidgetState extends State<RobotFaceWidget>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _blinkCtrl;
  Timer? _blinkTimer;
  Timer? _idleGazeTimer;

  Offset _gazeTarget = Offset.zero;
  Offset _gazeCurrent = Offset.zero;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );

    _scheduleBlink();
    _idleGazeTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() {
        _gazeTarget = Offset(
          (_rng.nextDouble() - 0.5) * 0.55,
          (_rng.nextDouble() - 0.5) * 0.35,
        );
      });
    });
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final delayMs = 2400 + _rng.nextInt(3200);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (!mounted) return;
      try {
        await _blinkCtrl.forward();
        await _blinkCtrl.reverse();
      } catch (_) {}
      if (mounted) _scheduleBlink();
    });
  }

  void _updateGazeFromLocal(Offset localPos, Size size) {
    final nx = ((localPos.dx / size.width) - 0.5) * 2.0;
    final ny = ((localPos.dy / size.height) - 0.5) * 2.0;
    setState(() {
      _gazeTarget = Offset(nx.clamp(-1.0, 1.0), ny.clamp(-1.0, 1.0));
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _idleGazeTimer?.cancel();
    _pulseCtrl.dispose();
    _blinkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateGazeFromLocal(d.localPosition, size),
          onTap: () => widget.onPet?.call(),
          onPanUpdate: (d) => _updateGazeFromLocal(d.localPosition, size),
          onPanEnd: (_) => setState(() => _gazeTarget = Offset.zero),
          onDoubleTap: widget.onDoubleTap,
          child: AnimatedBuilder(
            animation: Listenable.merge([_pulseCtrl, _blinkCtrl]),
            builder: (context, _) {
              // Smoothly lerp gaze each frame for fluid 60fps eye movement
              _gazeCurrent = Offset.lerp(_gazeCurrent, _gazeTarget, 0.14) ?? Offset.zero;
              return CustomPaint(
                size: size,
                painter: _NovaFacePainter(
                  emotion: widget.emotion,
                  pulse: _pulseCtrl.value,
                  blink: _blinkCtrl.value,
                  gaze: _gazeCurrent,
                  isThinking: widget.isThinking,
                  voiceLevel: widget.voiceLevel,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _NovaFacePainter extends CustomPainter {
  final RobotEmotion emotion;
  final double pulse;
  final double blink;
  final Offset gaze;
  final bool isThinking;
  final double voiceLevel;

  const _NovaFacePainter({
    required this.emotion,
    required this.pulse,
    required this.blink,
    required this.gaze,
    required this.isThinking,
    required this.voiceLevel,
  });

  Color _accentColor() {
    switch (emotion) {
      case RobotEmotion.happy:
        return const Color(0xFF38BDF8);
      case RobotEmotion.listening:
        return const Color(0xFF34D399);
      case RobotEmotion.thinking:
        return NovaColors.violet;
      case RobotEmotion.vibing:
        return NovaColors.emerald;
      case RobotEmotion.focused:
        return const Color(0xFF60A5FA);
      case RobotEmotion.alert:
        return NovaColors.amber;
      case RobotEmotion.sleepy:
        return const Color(0xFF475569);
      case RobotEmotion.idle:
        return NovaColors.cyan;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final accent = _accentColor();
    final minDim = math.min(size.width, size.height);

    // Soft ambient radial glow behind face
    final glowRadius = minDim * (0.44 + pulse * 0.04);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: emotion == RobotEmotion.sleepy ? 0.06 : 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    // Eye geometry
    final eyeSpacing = minDim * 0.25;
    final eyeWidth = minDim * 0.20;
    final baseEyeHeight = minDim * 0.24;
    final gazeShift = Offset(gaze.dx * eyeWidth * 0.26, gaze.dy * baseEyeHeight * 0.20);

    final vibingBounce = emotion == RobotEmotion.vibing
        ? math.sin(pulse * math.pi * 2) * (minDim * 0.025)
        : 0.0;

    final leftCenter = Offset(
      center.dx - eyeSpacing + gazeShift.dx,
      center.dy - minDim * 0.04 + gazeShift.dy + vibingBounce,
    );
    final rightCenter = Offset(
      center.dx + eyeSpacing + gazeShift.dx,
      center.dy - minDim * 0.04 + gazeShift.dy - vibingBounce,
    );

    _drawEye(canvas, leftCenter, eyeWidth, baseEyeHeight, accent, isLeft: true);
    _drawEye(canvas, rightCenter, eyeWidth, baseEyeHeight, accent, isLeft: false);
    _drawMouth(canvas, center + Offset(gazeShift.dx * 0.35, minDim * 0.19), minDim * 0.16, accent);
  }

  void _drawEye(
    Canvas canvas,
    Offset c,
    double w,
    double h,
    Color accent, {
    required bool isLeft,
  }) {
    final glowPaint = Paint()
      ..color = accent.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);

    final fillPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    // Happy arched smiling eyes
    if (emotion == RobotEmotion.happy && blink < 0.5) {
      final arcPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.20
        ..strokeCap = StrokeCap.round;

      final rect = Rect.fromCenter(center: c + Offset(0, h * 0.08), width: w * 0.92, height: h * 0.72);
      canvas.drawArc(rect, math.pi * 1.12, math.pi * 0.76, false, glowPaint..style = PaintingStyle.stroke..strokeWidth = w * 0.24);
      canvas.drawArc(rect, math.pi * 1.12, math.pi * 0.76, false, arcPaint);
      return;
    }

    double heightFactor = 1.0;
    if (emotion == RobotEmotion.sleepy) heightFactor = 0.28;
    if (emotion == RobotEmotion.focused) heightFactor = 0.65;
    if (emotion == RobotEmotion.thinking) {
      heightFactor = isLeft ? (0.85 + pulse * 0.15) : (0.72 + (1 - pulse) * 0.15);
    }

    final openHeight = math.max(h * 0.08, h * heightFactor * (1.0 - blink * 0.92));
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: w, height: openHeight),
      Radius.circular(w * 0.42),
    );

    canvas.drawRRect(rrect, glowPaint);
    canvas.drawRRect(rrect, fillPaint);

    // Subtle specular highlight inside open eyes
    if (openHeight > h * 0.32 && emotion != RobotEmotion.sleepy) {
      final highlightPaint = Paint()..color = Colors.white.withValues(alpha: 0.42);
      canvas.drawCircle(
        Offset(c.dx - w * 0.18, c.dy - openHeight * 0.20),
        w * 0.11,
        highlightPaint,
      );
    }
  }

  void _drawMouth(Canvas canvas, Offset c, double w, Color accent) {
    final mouthPaint = Paint()
      ..color = accent.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4.0, w * 0.075)
      ..strokeCap = StrokeCap.round;

    if (emotion == RobotEmotion.listening) {
      // Live 5-bar voice waveform reacting to microphone RMS
      final barCount = 5;
      final spacing = w * 0.22;
      for (int i = 0; i < barCount; i++) {
        final offsetIndex = i - 2;
        final wave = math.sin((pulse * math.pi * 2) + i * 0.9).abs();
        final barH = math.max(8.0, (12.0 + (voiceLevel * 28.0 + wave * 14.0)) * (1.0 - offsetIndex.abs() * 0.16));
        final x = c.dx + offsetIndex * spacing;
        canvas.drawLine(
          Offset(x, c.dy - barH / 2),
          Offset(x, c.dy + barH / 2),
          mouthPaint..strokeWidth = math.max(5.0, w * 0.08),
        );
      }
      return;
    }

    if (isThinking || emotion == RobotEmotion.thinking) {
      // Three animated thinking dots
      for (int i = -1; i <= 1; i++) {
        final phase = ((pulse * 3) + (i + 1) * 0.33) % 1.0;
        final dy = -math.sin(phase * math.pi) * 8;
        canvas.drawCircle(
          Offset(c.dx + i * (w * 0.28), c.dy + dy),
          math.max(4.5, w * 0.065),
          Paint()..color = accent.withValues(alpha: 0.65 + phase * 0.35),
        );
      }
      return;
    }

    final path = Path();
    if (emotion == RobotEmotion.happy || emotion == RobotEmotion.vibing) {
      path.moveTo(c.dx - w * 0.45, c.dy - 4);
      path.quadraticBezierTo(c.dx, c.dy + w * 0.36, c.dx + w * 0.45, c.dy - 4);
    } else if (emotion == RobotEmotion.alert) {
      path.moveTo(c.dx - w * 0.35, c.dy + 8);
      path.quadraticBezierTo(c.dx, c.dy - 10, c.dx + w * 0.35, c.dy + 8);
    } else if (emotion == RobotEmotion.sleepy) {
      path.moveTo(c.dx - w * 0.22, c.dy);
      path.lineTo(c.dx + w * 0.22, c.dy);
    } else {
      path.moveTo(c.dx - w * 0.32, c.dy);
      path.quadraticBezierTo(c.dx, c.dy + w * 0.15, c.dx + w * 0.32, c.dy);
    }
    canvas.drawPath(path, mouthPaint);
  }

  @override
  bool shouldRepaint(covariant _NovaFacePainter oldDelegate) {
    return oldDelegate.emotion != emotion ||
        oldDelegate.pulse != pulse ||
        oldDelegate.blink != blink ||
        oldDelegate.gaze != gaze ||
        oldDelegate.isThinking != isThinking ||
        oldDelegate.voiceLevel != voiceLevel;
  }
}
