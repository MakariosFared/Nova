import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/nova_theme.dart';

class TouchpadCard extends StatefulWidget {
  const TouchpadCard({
    super.key,
    required this.connected,
    required this.onMove,
    required this.onLeftClick,
    required this.onRightClick,
    required this.onDoubleClick,
    required this.onScroll,
    required this.onSendClipboard,
    required this.onGetClipboard,
    this.lastPcClipboard,
  });

  final bool connected;
  final void Function(int dx, int dy) onMove;
  final VoidCallback onLeftClick;
  final VoidCallback onRightClick;
  final VoidCallback onDoubleClick;
  final void Function(int delta) onScroll;
  final Future<void> Function() onSendClipboard;
  final VoidCallback onGetClipboard;
  final String? lastPcClipboard;

  @override
  State<TouchpadCard> createState() => _TouchpadCardState();
}

class _TouchpadCardState extends State<TouchpadCard> {
  static const double _moveScale = 1.8;
  static const Duration _throttleInterval = Duration(milliseconds: 30);

  double _accumDx = 0;
  double _accumDy = 0;
  Timer? _moveTimer;

  double _accumScroll = 0;
  Timer? _scrollTimer;

  Offset? _activeTouch;
  bool _isScrolling = false;
  bool _sendingClip = false;

  @override
  void dispose() {
    _moveTimer?.cancel();
    _scrollTimer?.cancel();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details) {
    setState(() => _activeTouch = details.localPosition);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _accumDx += details.delta.dx * _moveScale;
    _accumDy += details.delta.dy * _moveScale;
    setState(() => _activeTouch = details.localPosition);

    _moveTimer ??= Timer(_throttleInterval, _flushMove);
  }

  void _onPanEnd(DragEndDetails details) {
    _flushMove();
    setState(() => _activeTouch = null);
  }

  void _onPanCancel() {
    _flushMove();
    setState(() => _activeTouch = null);
  }

  void _flushMove() {
    _moveTimer?.cancel();
    _moveTimer = null;

    final int dx = _accumDx.round();
    final int dy = _accumDy.round();
    if (dx != 0 || dy != 0) {
      _accumDx -= dx;
      _accumDy -= dy;
      widget.onMove(dx, dy);
    }
  }

  void _onScrollStart(DragStartDetails details) {
    setState(() => _isScrolling = true);
  }

  void _onScrollUpdate(DragUpdateDetails details) {
    _accumScroll += details.delta.dy;
    _scrollTimer ??= Timer(_throttleInterval, _flushScroll);
  }

  void _onScrollEnd(DragEndDetails details) {
    _flushScroll();
    setState(() => _isScrolling = false);
  }

  void _onScrollCancel() {
    _flushScroll();
    setState(() => _isScrolling = false);
  }

  void _flushScroll() {
    _scrollTimer?.cancel();
    _scrollTimer = null;

    final int delta = (-_accumScroll / 4).round();
    if (delta != 0) {
      _accumScroll += delta * 4;
      widget.onScroll(delta);
    }
  }

  Future<void> _handleSendClipboard() async {
    if (_sendingClip) return;
    setState(() => _sendingClip = true);
    try {
      await widget.onSendClipboard();
    } finally {
      if (mounted) {
        setState(() => _sendingClip = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor =
        widget.connected ? NovaColors.emerald : NovaColors.rose;
    final String? clipPreview = widget.lastPcClipboard?.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NovaColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: NovaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top bar: title + clipboard actions
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withValues(alpha: 0.45),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.touch_app_rounded,
                size: 18,
                color: NovaColors.cyan,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Touchpad',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: NovaColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _CompactClipButton(
                label: _sendingClip ? 'Sending…' : 'Send Clip ↗',
                accent: NovaColors.cyan,
                onTap: _handleSendClipboard,
              ),
              const SizedBox(width: 6),
              _CompactClipButton(
                label: 'Get PC Clip ↙',
                accent: NovaColors.violet,
                onTap: widget.onGetClipboard,
              ),
            ],
          ),

          if (clipPreview != null && clipPreview.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: NovaColors.surfaceAlt.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: NovaColors.violet.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.content_paste_rounded,
                    size: 13,
                    color: NovaColors.violet,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      clipPreview.replaceAll('\n', ' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NovaColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          // Main interactive touch surface + vertical scroll strip
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onLeftClick,
                    onDoubleTap: widget.onDoubleClick,
                    onLongPress: widget.onRightClick,
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    onPanCancel: _onPanCancel,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        decoration: BoxDecoration(
                          color: NovaColors.bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _activeTouch != null
                                ? NovaColors.cyan.withValues(alpha: 0.7)
                                : NovaColors.border,
                            width: _activeTouch != null ? 1.4 : 1,
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_activeTouch != null)
                              Positioned(
                                left: _activeTouch!.dx - 28,
                                top: _activeTouch!.dy - 28,
                                child: IgnorePointer(
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          NovaColors.cyan
                                              .withValues(alpha: 0.32),
                                          NovaColors.cyan.withValues(alpha: 0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    widget.connected
                                        ? Icons.pan_tool_alt_rounded
                                        : Icons.link_off_rounded,
                                    size: 26,
                                    color: NovaColors.textMuted
                                        .withValues(alpha: 0.35),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.connected
                                        ? 'Tap • Double-tap • Hold for Right Click'
                                        : 'PC Disconnected',
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: NovaColors.textMuted
                                          .withValues(alpha: 0.55),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Right-side vertical scroll strip
                SizedBox(
                  width: 42,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: _onScrollStart,
                    onVerticalDragUpdate: _onScrollUpdate,
                    onVerticalDragEnd: _onScrollEnd,
                    onVerticalDragCancel: _onScrollCancel,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        color: _isScrolling
                            ? NovaColors.surfaceAlt
                            : NovaColors.bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _isScrolling
                              ? NovaColors.cyan.withValues(alpha: 0.7)
                              : NovaColors.border,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 18,
                              color: _isScrolling
                                  ? NovaColors.cyan
                                  : NovaColors.textMuted.withValues(alpha: 0.6),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Container(
                                width: 3,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: _isScrolling
                                      ? NovaColors.cyan
                                      : NovaColors.border,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: _isScrolling
                                  ? NovaColors.cyan
                                  : NovaColors.textMuted.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Bottom tactile click buttons
          Row(
            children: [
              Expanded(
                child: _MouseButton(
                  label: 'Left Click',
                  icon: Icons.mouse_rounded,
                  onTap: widget.onLeftClick,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MouseButton(
                  label: 'Right Click',
                  icon: Icons.menu_open_rounded,
                  onTap: widget.onRightClick,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactClipButton extends StatelessWidget {
  const _CompactClipButton({
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _MouseButton extends StatelessWidget {
  const _MouseButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NovaColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: NovaColors.cyan.withValues(alpha: 0.2),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: NovaColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: NovaColors.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: NovaColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
