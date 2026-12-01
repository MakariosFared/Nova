import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/nova_theme.dart';

class PomodoroCard extends StatefulWidget {
  const PomodoroCard({
    super.key,
    required this.onFocusChanged,
    required this.onPhaseFinished,
  });

  final void Function(bool isFocusing) onFocusChanged;
  final void Function(bool wasFocus) onPhaseFinished;

  @override
  State<PomodoroCard> createState() => _PomodoroCardState();
}

class _QuickTask {
  _QuickTask({required this.id, required this.title});

  final int id;
  final String title;
  bool done = false;
}

class _PomodoroCardState extends State<PomodoroCard> {
  static const int _focusDurationSeconds = 25 * 60;
  static const int _breakDurationSeconds = 5 * 60;

  bool _isFocusMode = true;
  bool _isRunning = false;
  bool _lastReportedFocusing = false;
  int _remainingSeconds = _focusDurationSeconds;
  Timer? _timer;

  final TextEditingController _taskController = TextEditingController();
  final List<_QuickTask> _tasks = <_QuickTask>[];
  int _nextTaskId = 1;

  int get _totalSeconds =>
      _isFocusMode ? _focusDurationSeconds : _breakDurationSeconds;

  double get _progress {
    if (_totalSeconds <= 0) return 0;
    return (1.0 - (_remainingSeconds / _totalSeconds)).clamp(0.0, 1.0);
  }

  String get _formattedTime {
    final int minutes = _remainingSeconds ~/ 60;
    final int seconds = _remainingSeconds % 60;
    final String mm = minutes.toString().padLeft(2, '0');
    final String ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _taskController.dispose();
    super.dispose();
  }

  void _syncFocusState() {
    final bool focusingNow = _isRunning && _isFocusMode;
    if (focusingNow != _lastReportedFocusing) {
      _lastReportedFocusing = focusingNow;
      widget.onFocusChanged(focusingNow);
    }
  }

  void _selectMode(bool focusMode) {
    if (_isFocusMode == focusMode) return;
    _timer?.cancel();
    _timer = null;
    setState(() {
      _isFocusMode = focusMode;
      _isRunning = false;
      _remainingSeconds = _totalSeconds;
    });
    _syncFocusState();
  }

  void _toggleRun() {
    if (_isRunning) {
      _timer?.cancel();
      _timer = null;
      setState(() => _isRunning = false);
      _syncFocusState();
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = _totalSeconds;
    }

    setState(() => _isRunning = true);
    _syncFocusState();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds > 1) {
        setState(() => _remainingSeconds -= 1);
      } else {
        _completePhase();
      }
    });
  }

  void _completePhase() {
    _timer?.cancel();
    _timer = null;
    final bool wasFocus = _isFocusMode;

    setState(() {
      _isRunning = false;
      _isFocusMode = !wasFocus;
      _remainingSeconds = _totalSeconds;
    });

    _syncFocusState();
    widget.onPhaseFinished(wasFocus);
  }

  void _resetTimer() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _isRunning = false;
      _remainingSeconds = _totalSeconds;
    });
    _syncFocusState();
  }

  void _addTask() {
    final String text = _taskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _tasks.insert(0, _QuickTask(id: _nextTaskId++, title: text));
      _taskController.clear();
    });
  }

  void _toggleTask(_QuickTask task) {
    setState(() => task.done = !task.done);
  }

  void _deleteTask(_QuickTask task) {
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
  }

  @override
  Widget build(BuildContext context) {
    final Color phaseColor =
        _isFocusMode ? NovaColors.cyan : NovaColors.emerald;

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
          // Top row: mode chips + countdown + play/pause & reset
          Row(
            children: [
              // Mode chips
              Flexible(
                flex: 4,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _ModeChip(
                      label: 'Focus 25m',
                      selected: _isFocusMode,
                      accent: NovaColors.cyan,
                      onTap: () => _selectMode(true),
                    ),
                    _ModeChip(
                      label: 'Break 5m',
                      selected: !_isFocusMode,
                      accent: NovaColors.emerald,
                      onTap: () => _selectMode(false),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Countdown display
              Flexible(
                flex: 3,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _formattedTime,
                      style: TextStyle(
                        color: NovaColors.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        shadows: _isRunning
                            ? [
                                Shadow(
                                  color: phaseColor.withValues(alpha: 0.45),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Controls
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CircleActionButton(
                    icon: _isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: phaseColor,
                    filled: true,
                    tooltip: _isRunning ? 'Pause' : 'Start',
                    onTap: _toggleRun,
                  ),
                  const SizedBox(width: 6),
                  _CircleActionButton(
                    icon: Icons.refresh_rounded,
                    color: NovaColors.textMuted,
                    filled: false,
                    tooltip: 'Reset',
                    onTap: _resetTimer,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Linear progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 6,
              backgroundColor: NovaColors.surfaceAlt,
              valueColor: AlwaysStoppedAnimation<Color>(phaseColor),
            ),
          ),

          const SizedBox(height: 12),

          // Quick Tasks input row
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _taskController,
                    onSubmitted: (_) => _addTask(),
                    style: const TextStyle(
                      color: NovaColors.textPrimary,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Quick task...',
                      hintStyle: TextStyle(
                        color: NovaColors.textMuted.withValues(alpha: 0.65),
                        fontSize: 13,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: phaseColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _addTask,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: phaseColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      color: phaseColor,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Quick Tasks list
          Expanded(
            child: _tasks.isEmpty
                ? Center(
                    child: Text(
                      'No quick tasks yet',
                      style: TextStyle(
                        color: NovaColors.textMuted.withValues(alpha: 0.55),
                        fontSize: 12,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: _tasks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final _QuickTask task = _tasks[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: NovaColors.surfaceAlt.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: NovaColors.border),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => _toggleTask(task),
                              borderRadius: BorderRadius.circular(6),
                              child: Icon(
                                task.done
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 18,
                                color: task.done
                                    ? NovaColors.emerald
                                    : NovaColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _toggleTask(task),
                                child: Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: task.done
                                        ? NovaColors.textMuted
                                        : NovaColors.textPrimary,
                                    fontSize: 13,
                                    decoration: task.done
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => _deleteTask(task),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: NovaColors.textMuted
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.18)
          : NovaColors.surfaceAlt.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.65)
                  : NovaColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? accent : NovaColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.color,
    required this.filled,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final bool filled;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? color.withValues(alpha: 0.2) : NovaColors.surfaceAlt,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: filled
                    ? color.withValues(alpha: 0.65)
                    : NovaColors.border,
              ),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}
