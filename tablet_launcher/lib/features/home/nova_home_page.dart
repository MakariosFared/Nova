import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/network/nova_ws_client.dart';
import '../../core/platform/launcher_channel.dart';
import '../../core/theme/nova_theme.dart';
import '../app_drawer/app_drawer_sheet.dart';
import '../assistant/assistant_card.dart';
import '../macro_deck/macro_deck_card.dart';
import '../media_control/media_control_card.dart';
import '../pc_telemetry/telemetry_bar.dart';
import '../pomodoro/pomodoro_card.dart';
import '../robot_face/robot_emotion.dart';
import '../robot_face/robot_face_widget.dart';
import '../settings/settings_dialog.dart';
import '../sleep/night_clock_overlay.dart';
import '../touchpad/touchpad_card.dart';

class NovaHomePage extends StatefulWidget {
  const NovaHomePage({super.key});

  @override
  State<NovaHomePage> createState() => _NovaHomePageState();
}

class _NovaHomePageState extends State<NovaHomePage> with WidgetsBindingObserver {
  final LauncherChannel _channel = LauncherChannel();
  late final NovaWsClient _wsClient;
  Timer? _batteryTimer;
  StreamSubscription<VoiceEvent>? _voiceSub;

  TabletBattery _tabletBattery = const TabletBattery(level: 100, charging: false);
  bool _fullScreenRobot = false;
  bool _nightDim = false;
  bool _sleepMode = false;
  bool _keepAwake = true;
  bool _pomodoroFocusing = false;
  double _brightness = 0.80;

  // Right panel active tab: 0 = Macros, 1 = Touchpad, 2 = Pomodoro
  int _rightTab = 0;

  bool _isListening = false;
  double _voiceLevel = 0.0;
  String _voiceLocale = 'ar-EG';
  String? _liveTranscript;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wsClient = NovaWsClient(_channel);
    _wsClient.init();
    _refreshTabletBattery();
    _batteryTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refreshTabletBattery());
    _voiceSub = _channel.voiceEvents.listen(_handleVoiceEvent);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _wsClient.pauseForSleep();
    } else if (state == AppLifecycleState.resumed && !_sleepMode) {
      _wsClient.resumeFromSleep();
      _refreshTabletBattery();
    }
  }

  void _handleVoiceEvent(VoiceEvent e) {
    if (!mounted) return;
    switch (e.event) {
      case 'listening':
        final active = (e.data['active'] as bool?) ?? false;
        setState(() {
          _isListening = active;
          if (!active) {
            _voiceLevel = 0.0;
            _liveTranscript = null;
          }
        });
        break;
      case 'rms':
        final lvl = (e.data['level'] as num?)?.toDouble() ?? 0.0;
        setState(() => _voiceLevel = lvl);
        break;
      case 'partial':
        final txt = (e.data['text'] ?? '').toString();
        if (txt.isNotEmpty) {
          setState(() => _liveTranscript = txt);
        }
        break;
      case 'final':
        final txt = (e.data['text'] ?? '').toString().trim();
        setState(() {
          _isListening = false;
          _voiceLevel = 0.0;
          _liveTranscript = null;
        });
        if (txt.isNotEmpty) {
          _wsClient.sendChat(txt);
        }
        break;
      case 'error':
        final msg = (e.data['message'] ?? '').toString();
        setState(() {
          _isListening = false;
          _voiceLevel = 0.0;
          _liveTranscript = null;
        });
        if (msg.isNotEmpty) {
          _wsClient.showLocalNotice(msg, RobotEmotion.alert);
        }
        break;
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _channel.stopListening();
    } else {
      setState(() {
        _isListening = true;
        _liveTranscript = _voiceLocale.startsWith('ar') ? 'باسمعك...' : 'Listening...';
      });
      await _channel.startListening(locale: _voiceLocale);
    }
  }

  void _toggleVoiceLocale() {
    setState(() {
      _voiceLocale = _voiceLocale.startsWith('ar') ? 'en-US' : 'ar-EG';
    });
  }

  Future<void> _refreshTabletBattery() async {
    final b = await _channel.getTabletBattery();
    if (mounted) setState(() => _tabletBattery = b);
  }

  void _toggleNightDim() {
    setState(() => _nightDim = !_nightDim);
    _channel.setScreenBrightness(_nightDim ? 0.12 : _brightness);
    _wsClient.setTemporaryEmotion(
      _nightDim ? RobotEmotion.sleepy : RobotEmotion.idle,
      seconds: 3,
    );
  }

  Future<void> _enterSleepMode() async {
    setState(() {
      _sleepMode = true;
      _keepAwake = false;
    });
    await _channel.setKeepScreenOn(false);
    await _channel.setScreenBrightness(0.06);
    await _wsClient.pauseForSleep();
  }

  Future<void> _wakeFromSleep() async {
    setState(() {
      _sleepMode = false;
      _keepAwake = true;
    });
    await _channel.setKeepScreenOn(true);
    await _channel.setScreenBrightness(_nightDim ? 0.12 : _brightness);
    await _wsClient.resumeFromSleep();
  }

  Future<void> _toggleKeepAwake() async {
    final next = !_keepAwake;
    setState(() => _keepAwake = next);
    await _channel.setKeepScreenOn(next);
  }

  void _openApps() {
    showDialog<void>(
      context: context,
      builder: (_) => AppDrawerSheet(channel: _channel),
    );
  }

  void _openSettings() {
    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        client: _wsClient,
        channel: _channel,
        initialBrightness: _brightness,
        onBrightnessChanged: (val) {
          _brightness = val;
          if (!_nightDim && !_sleepMode) {
            _channel.setScreenBrightness(val);
          }
        },
      ),
    );
  }

  RobotEmotion _resolveFaceEmotion() {
    if (_isListening) return RobotEmotion.listening;
    if (_nightDim) return RobotEmotion.sleepy;
    if (_wsClient.emotion != RobotEmotion.idle) return _wsClient.emotion;
    if (_pomodoroFocusing) return RobotEmotion.focused;
    if (_wsClient.connected && _wsClient.stats.mediaPlaying) {
      return RobotEmotion.vibing;
    }
    return RobotEmotion.idle;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _voiceSub?.cancel();
    _batteryTimer?.cancel();
    _wsClient.dispose();
    _channel.dispose();
    super.dispose();
  }

  Widget _buildRightPanelTabBar() {
    const tabs = [
      (0, Icons.grid_view_rounded, 'ماكروز'),
      (1, Icons.touch_app_rounded, 'تاتش باد'),
      (2, Icons.timer_rounded, 'تركيز'),
    ];
    return Row(
      children: [
        for (final (idx, icon, label) in tabs) ...[
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _rightTab = idx),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: _rightTab == idx
                      ? NovaColors.cyan.withValues(alpha: 0.16)
                      : NovaColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _rightTab == idx
                        ? NovaColors.cyan.withValues(alpha: 0.65)
                        : NovaColors.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 15,
                      color: _rightTab == idx ? NovaColors.cyan : NovaColors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _rightTab == idx ? NovaColors.textPrimary : NovaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (idx < 2) const SizedBox(width: 6),
        ],
      ],
    );
  }

  Widget _buildActiveRightPanel() {
    switch (_rightTab) {
      case 1:
        return TouchpadCard(
          connected: _wsClient.connected,
          onMove: _wsClient.sendMouseMove,
          onLeftClick: () => _wsClient.sendMouseClick('click'),
          onRightClick: () => _wsClient.sendMouseClick('right_click'),
          onDoubleClick: () => _wsClient.sendMouseClick('double_click'),
          onScroll: _wsClient.sendMouseScroll,
          onSendClipboard: _wsClient.sendTabletClipboardToPc,
          onGetClipboard: _wsClient.requestClipboard,
          lastPcClipboard: _wsClient.lastPcClipboard,
        );
      case 2:
        return PomodoroCard(
          onFocusChanged: (focusing) {
            setState(() => _pomodoroFocusing = focusing);
          },
          onPhaseFinished: (wasFocus) {
            final msg = wasFocus
                ? 'عاش! خلّصت جلسة التركيز — وقت بريك 5 دقايق 🎉'
                : 'انتهى البريك — يلا نرجع نركّز! 💪';
            _wsClient.showLocalNotice(msg, RobotEmotion.happy);
            if (_wsClient.autoSpeak) {
              _channel.speak(msg);
            }
          },
        );
      default:
        return MacroDeckCard(
          client: _wsClient,
          channel: _channel,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sleepMode) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: NightClockOverlay(
            tabletBatteryLevel: _tabletBattery.level,
            tabletCharging: _tabletBattery.charging,
            keepAwakeEnabled: _keepAwake,
            onToggleKeepAwake: _toggleKeepAwake,
            onWake: _wakeFromSleep,
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: AnimatedBuilder(
        animation: _wsClient,
        builder: (context, _) {
          final overlayText = _liveTranscript ?? _wsClient.lastReply;
          return Scaffold(
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              child: Column(
                children: [
                  if (!_fullScreenRobot)
                    TelemetryBar(
                      client: _wsClient,
                      tabletBattery: _tabletBattery,
                      nightDim: _nightDim,
                      onToggleNightDim: _toggleNightDim,
                      onEnterSleepMode: _enterSleepMode,
                      onOpenApps: _openApps,
                      onOpenSettings: _openSettings,
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Left / Primary: 60fps Interactive Robot Face + Floating Mic + Reply
                          Expanded(
                            flex: _fullScreenRobot ? 10 : 6,
                            child: Container(
                              decoration: BoxDecoration(
                                color: NovaColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _isListening
                                      ? NovaColors.emerald.withValues(alpha: 0.7)
                                      : NovaColors.border,
                                  width: _isListening ? 2 : 1,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: RobotFaceWidget(
                                      emotion: _resolveFaceEmotion(),
                                      robotName: _wsClient.agentConfig.robotName,
                                      isThinking: _wsClient.isThinking,
                                      voiceLevel: _voiceLevel,
                                      onPet: () {
                                        _wsClient.setTemporaryEmotion(RobotEmotion.happy, seconds: 3);
                                      },
                                      onDoubleTap: () {
                                        setState(() => _fullScreenRobot = !_fullScreenRobot);
                                      },
                                    ),
                                  ),
                                  Positioned(
                                    top: 12,
                                    left: 16,
                                    child: Text(
                                      _fullScreenRobot
                                          ? 'Double-tap to exit Full-Screen'
                                          : 'Double-tap for Full-Screen Face',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: NovaColors.textMuted.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 12,
                                    right: 14,
                                    child: Material(
                                      color: _isListening
                                          ? NovaColors.emerald
                                          : NovaColors.surfaceAlt.withValues(alpha: 0.9),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        onTap: _toggleMic,
                                        customBorder: const CircleBorder(),
                                        child: Padding(
                                          padding: const EdgeInsets.all(11),
                                          child: Icon(
                                            _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                                            color: _isListening ? NovaColors.bg : NovaColors.cyan,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (overlayText != null)
                                    Positioned(
                                      left: 16,
                                      right: 16,
                                      bottom: 16,
                                      child: GestureDetector(
                                        onTap: _isListening ? _toggleMic : _wsClient.dismissReply,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: NovaColors.bg.withValues(alpha: 0.92),
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(
                                              color: (_isListening ? NovaColors.emerald : NovaColors.cyan)
                                                  .withValues(alpha: 0.55),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              if (_isListening) ...[
                                                const Icon(
                                                  Icons.graphic_eq_rounded,
                                                  color: NovaColors.emerald,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 8),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  overlayText,
                                                  textDirection: TextDirection.rtl,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    height: 1.4,
                                                    color: NovaColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.close_rounded,
                                                size: 16,
                                                color: NovaColors.textMuted,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),

                          // Right Control Column
                          if (!_fullScreenRobot) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  MediaControlCard(client: _wsClient),
                                  const SizedBox(height: 8),
                                  _buildRightPanelTabBar(),
                                  const SizedBox(height: 8),
                                  Expanded(child: _buildActiveRightPanel()),
                                  const SizedBox(height: 8),
                                  AssistantCard(
                                    client: _wsClient,
                                    isListening: _isListening,
                                    voiceLocale: _voiceLocale,
                                    onToggleMic: _toggleMic,
                                    onToggleLocale: _toggleVoiceLocale,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
