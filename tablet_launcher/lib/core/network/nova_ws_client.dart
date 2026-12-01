import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../features/robot_face/robot_emotion.dart';
import '../platform/launcher_channel.dart';

class PcStats {
  final int cpu;
  final int ramPct;
  final double ramUsedGB;
  final double ramTotalGB;
  final int battery;
  final bool charging;
  final int volume;
  final bool muted;
  final String activeWindow;
  final String nowPlaying;
  final bool mediaPlaying;

  const PcStats({
    this.cpu = 0,
    this.ramPct = 0,
    this.ramUsedGB = 0,
    this.ramTotalGB = 0,
    this.battery = 100,
    this.charging = true,
    this.volume = 50,
    this.muted = false,
    this.activeWindow = '',
    this.nowPlaying = '',
    this.mediaPlaying = false,
  });

  factory PcStats.fromJson(Map<String, dynamic> j) {
    return PcStats(
      cpu: (j['cpu'] as num?)?.round() ?? 0,
      ramPct: (j['ramPct'] as num?)?.round() ?? 0,
      ramUsedGB: (j['ramUsedGB'] as num?)?.toDouble() ?? 0,
      ramTotalGB: (j['ramTotalGB'] as num?)?.toDouble() ?? 0,
      battery: (j['battery'] as num?)?.round() ?? 100,
      charging: (j['charging'] as bool?) ?? true,
      volume: (j['volume'] as num?)?.round() ?? 50,
      muted: (j['muted'] as bool?) ?? false,
      activeWindow: (j['activeWindow'] ?? '').toString(),
      nowPlaying: (j['nowPlaying'] ?? '').toString(),
      mediaPlaying: (j['mediaPlaying'] as bool?) ?? false,
    );
  }
}

class MacroItem {
  final String id;
  final String label;
  final String icon;
  final String color;
  final String page; // work | media | system
  final String type; // action | hotkey | media | custom
  final String? target;

  const MacroItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    this.page = 'work',
    this.type = 'action',
    this.target,
  });

  factory MacroItem.fromJson(Map<String, dynamic> j) {
    return MacroItem(
      id: (j['id'] ?? '').toString(),
      label: (j['label'] ?? '').toString(),
      icon: (j['icon'] ?? 'bolt').toString(),
      color: (j['color'] ?? '#22D3EE').toString(),
      page: (j['page'] ?? 'work').toString(),
      type: (j['type'] ?? 'action').toString(),
      target: j['target']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'icon': icon,
        'color': color,
        'page': page,
        'type': type,
        if (target != null) 'target': target,
      };
}

class AgentConfig {
  final String robotName;
  final String aiProvider;
  final bool hasGeminiKey;
  final String ollamaUrl;
  final String ollamaModel;

  const AgentConfig({
    this.robotName = 'NOVA',
    this.aiProvider = 'auto',
    this.hasGeminiKey = false,
    this.ollamaUrl = 'http://127.0.0.1:11434',
    this.ollamaModel = 'llama3.2',
  });

  factory AgentConfig.fromJson(Map<String, dynamic> j) {
    return AgentConfig(
      robotName: (j['robotName'] ?? 'NOVA').toString(),
      aiProvider: (j['aiProvider'] ?? 'auto').toString(),
      hasGeminiKey: (j['hasGeminiKey'] as bool?) ?? false,
      ollamaUrl: (j['ollamaUrl'] ?? 'http://127.0.0.1:11434').toString(),
      ollamaModel: (j['ollamaModel'] ?? 'llama3.2').toString(),
    );
  }
}

class NovaWsClient extends ChangeNotifier {
  final LauncherChannel _channel;

  NovaWsClient(this._channel);

  WebSocket? _ws;
  Timer? _reconnectTimer;
  Timer? _emotionResetTimer;
  Timer? _replyHideTimer;
  bool _disposed = false;
  bool _sleeping = false;

  String host = '192.168.1.5';
  int port = 3838;
  bool connected = false;
  bool connecting = false;
  bool discovering = false;
  bool autoSpeak = true;
  bool isThinking = false;
  String pcHostname = '';
  String? lastPcClipboard;

  PcStats stats = const PcStats();
  AgentConfig agentConfig = const AgentConfig();
  RobotEmotion emotion = RobotEmotion.idle;
  String? lastReply;
  String? lastReplySource;

  List<MacroItem> macros = const [
    // Work page
    MacroItem(id: 'open_chrome', label: 'Chrome', icon: 'public', color: '#4285F4', page: 'work', type: 'action'),
    MacroItem(id: 'open_vscode', label: 'VS Code', icon: 'code', color: '#007ACC', page: 'work', type: 'action'),
    MacroItem(id: 'open_terminal', label: 'Terminal', icon: 'terminal', color: '#10B981', page: 'work', type: 'action'),
    MacroItem(id: 'screenshot', label: 'Snip', icon: 'screenshot', color: '#8B5CF6', page: 'work', type: 'action'),
    MacroItem(id: 'alt_tab', label: 'Alt+Tab', icon: 'swap_horiz', color: '#38BDF8', page: 'work', type: 'hotkey'),
    MacroItem(id: 'ctrl_shift_t', label: 'Reopen Tab', icon: 'restore', color: '#6366F1', page: 'work', type: 'hotkey'),
    MacroItem(id: 'switch_lang', label: 'AR / EN', icon: 'translate', color: '#14B8A6', page: 'work', type: 'hotkey'),
    MacroItem(id: 'open_spacedesk', label: 'Spacedesk', icon: 'monitor', color: '#EC4899', page: 'work', type: 'action'),
    // Media page
    MacroItem(id: 'open_youtube', label: 'YouTube', icon: 'play_circle', color: '#FF0000', page: 'media', type: 'action'),
    MacroItem(id: 'open_spotify', label: 'Spotify', icon: 'music_note', color: '#1DB954', page: 'media', type: 'action'),
    MacroItem(id: 'media_playpause', label: 'Play/Pause', icon: 'play_arrow', color: '#22D3EE', page: 'media', type: 'media'),
    MacroItem(id: 'media_next', label: 'Next', icon: 'skip_next', color: '#38BDF8', page: 'media', type: 'media'),
    MacroItem(id: 'media_prev', label: 'Previous', icon: 'skip_previous', color: '#38BDF8', page: 'media', type: 'media'),
    MacroItem(id: 'vol_mute', label: 'Mute Audio', icon: 'volume_off', color: '#F43F5E', page: 'media', type: 'media'),
    MacroItem(id: 'mute_mic', label: 'Mute Mic', icon: 'mic_off', color: '#F59E0B', page: 'media', type: 'hotkey'),
    MacroItem(id: 'vol_up', label: 'Vol +', icon: 'volume_up', color: '#10B981', page: 'media', type: 'media'),
    // System page
    MacroItem(id: 'minimize_all', label: 'Desktop', icon: 'desktop_windows', color: '#06B6D4', page: 'system', type: 'action'),
    MacroItem(id: 'open_taskmgr', label: 'Task Mgr', icon: 'monitoring', color: '#8B5CF6', page: 'system', type: 'action'),
    MacroItem(id: 'open_explorer', label: 'Files', icon: 'folder', color: '#F59E0B', page: 'system', type: 'action'),
    MacroItem(id: 'open_calc', label: 'Calc', icon: 'calculate', color: '#10B981', page: 'system', type: 'action'),
    MacroItem(id: 'lock_pc', label: 'Lock PC', icon: 'lock', color: '#F43F5E', page: 'system', type: 'action'),
    MacroItem(id: 'sleep_display', label: 'Sleep PC', icon: 'bedtime', color: '#64748B', page: 'system', type: 'action'),
    MacroItem(id: 'copy', label: 'Copy', icon: 'content_copy', color: '#38BDF8', page: 'system', type: 'hotkey'),
    MacroItem(id: 'paste', label: 'Paste', icon: 'content_paste', color: '#22D3EE', page: 'system', type: 'hotkey'),
  ];

  Future<void> init() async {
    final savedHost = await _channel.prefsGet('pc_host', defaultValue: '192.168.1.5');
    final savedPort = await _channel.prefsGet('pc_port', defaultValue: '3838');
    final savedTts = await _channel.prefsGet('auto_speak', defaultValue: 'true');

    if (savedHost.isNotEmpty) host = savedHost;
    port = int.tryParse(savedPort) ?? 3838;
    autoSpeak = savedTts != 'false';
    notifyListeners();

    await connect();
    if (!connected) {
      unawaited(discoverPc(autoConnect: true));
    }
  }

  Future<void> pauseForSleep() async {
    _sleeping = true;
    _reconnectTimer?.cancel();
    try {
      await _ws?.close();
    } catch (_) {}
    _ws = null;
    connected = false;
    connecting = false;
    notifyListeners();
  }

  Future<void> resumeFromSleep() async {
    if (!_sleeping) return;
    _sleeping = false;
    await connect();
  }

  Future<void> setEndpoint(String newHost, int newPort) async {
    host = newHost.trim();
    port = newPort;
    await _channel.prefsSet('pc_host', host);
    await _channel.prefsSet('pc_port', port.toString());
    notifyListeners();
    await connect();
  }

  Future<void> setAutoSpeak(bool enabled) async {
    autoSpeak = enabled;
    await _channel.prefsSet('auto_speak', enabled ? 'true' : 'false');
    if (!enabled) {
      await _channel.stopSpeaking();
    }
    notifyListeners();
  }

  Future<void> connect() async {
    if (_disposed || _sleeping) return;
    _reconnectTimer?.cancel();
    try {
      await _ws?.close();
    } catch (_) {}
    _ws = null;
    connected = false;
    connecting = true;
    notifyListeners();

    try {
      final socket = await WebSocket.connect('ws://$host:$port/ws')
          .timeout(const Duration(seconds: 4));
      if (_disposed || _sleeping) {
        await socket.close();
        return;
      }
      _ws = socket;
      connected = true;
      connecting = false;
      setTemporaryEmotion(RobotEmotion.happy, seconds: 3);
      notifyListeners();

      socket.listen(
        _onMessage,
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
        cancelOnError: true,
      );
    } catch (_) {
      connected = false;
      connecting = false;
      notifyListeners();
      _scheduleReconnect();
    }
  }

  void _onDisconnected() {
    if (_disposed) return;
    connected = false;
    connecting = false;
    _ws = null;
    notifyListeners();
    if (!_sleeping) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_sleeping) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), () {
      if (!_disposed && !connected && !_sleeping) {
        connect();
      }
    });
  }

  void _onMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final type = decoded['type']?.toString();
      final payload = (decoded['payload'] as Map?)?.cast<String, dynamic>() ?? {};

      switch (type) {
        case 'hello':
          pcHostname = (payload['hostname'] ?? '').toString();
          agentConfig = AgentConfig.fromJson(payload);
          if (payload['stats'] is Map) {
            stats = PcStats.fromJson(Map<String, dynamic>.from(payload['stats'] as Map));
          }
          if (payload['macros'] is List) {
            final parsed = (payload['macros'] as List)
                .whereType<Map>()
                .map((m) => MacroItem.fromJson(Map<String, dynamic>.from(m)))
                .toList();
            if (parsed.isNotEmpty) macros = parsed;
          }
          notifyListeners();
          break;

        case 'macros_updated':
          if (payload['macros'] is List) {
            final parsed = (payload['macros'] as List)
                .whereType<Map>()
                .map((m) => MacroItem.fromJson(Map<String, dynamic>.from(m)))
                .toList();
            if (parsed.isNotEmpty) macros = parsed;
            notifyListeners();
          }
          break;

        case 'stats':
          stats = PcStats.fromJson(payload);
          if (stats.cpu >= 85 && emotion == RobotEmotion.idle) {
            setTemporaryEmotion(RobotEmotion.alert, seconds: 4);
          }
          notifyListeners();
          break;

        case 'clipboard_data':
          final txt = (payload['text'] ?? '').toString();
          lastPcClipboard = txt;
          if (txt.isNotEmpty) {
            Clipboard.setData(ClipboardData(text: txt));
            showLocalNotice('تم نسخ حافظة اللاب إلى التابلت 📋', RobotEmotion.happy);
          } else {
            showLocalNotice('حافظة اللاب فارغة حالياً', RobotEmotion.idle);
          }
          notifyListeners();
          break;

        case 'chat_reply':
          isThinking = false;
          final reply = (payload['reply'] ?? '').toString();
          final emo = RobotEmotion.fromString(payload['emotion']?.toString());
          lastReply = reply;
          lastReplySource = payload['source']?.toString();
          setTemporaryEmotion(emo, seconds: 6);
          _scheduleReplyHide();
          if (autoSpeak && reply.isNotEmpty) {
            _channel.speak(reply);
          }
          notifyListeners();
          break;

        case 'config_updated':
          agentConfig = AgentConfig.fromJson(payload);
          notifyListeners();
          break;

        default:
          break;
      }
    } catch (_) {}
  }

  void _send(String type, Map<String, dynamic> payload) {
    if (_ws == null || !connected) return;
    try {
      _ws!.add(jsonEncode({'type': type, 'payload': payload}));
    } catch (_) {}
  }

  void sendMedia(String cmd, {int? value}) {
    final payload = <String, dynamic>{'cmd': cmd};
    if (value != null) payload['value'] = value;
    _send('media', payload);
    if (cmd.startsWith('media_')) {
      setTemporaryEmotion(RobotEmotion.vibing, seconds: 3);
    }
  }

  void sendAction(String actionId) {
    _send('action', {'action': actionId});
    setTemporaryEmotion(RobotEmotion.focused, seconds: 2);
  }

  void sendHotkey(String key) {
    _send('hotkey', {'key': key});
    setTemporaryEmotion(RobotEmotion.focused, seconds: 2);
  }

  void sendCustomOpen(String target) {
    _send('open_custom', {'target': target});
    setTemporaryEmotion(RobotEmotion.focused, seconds: 2);
  }

  void sendMouseMove(int dx, int dy) {
    _send('mouse', {'cmd': 'move', 'dx': dx, 'dy': dy});
  }

  void sendMouseClick(String btn) {
    _send('mouse', {'cmd': btn});
  }

  void sendMouseScroll(int delta) {
    _send('mouse', {'cmd': 'scroll', 'delta': delta});
  }

  void requestClipboard() {
    if (!connected) {
      showLocalNotice('الكمبيوتر غير متصل حالياً 🔌', RobotEmotion.alert);
      return;
    }
    _send('clipboard_get', {});
  }

  Future<void> sendTabletClipboardToPc() async {
    if (!connected) {
      showLocalNotice('الكمبيوتر غير متصل حالياً 🔌', RobotEmotion.alert);
      return;
    }
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text ?? '';
    if (txt.isEmpty) {
      showLocalNotice('حافظة التابلت فارغة', RobotEmotion.idle);
      return;
    }
    _send('clipboard_set', {'text': txt});
    showLocalNotice('تم إرسال النص لحافظة اللاب ↗️📋', RobotEmotion.happy);
  }

  void saveCustomMacros(List<MacroItem> updated) {
    macros = updated;
    notifyListeners();
    _send('save_macros', {'macros': updated.map((m) => m.toJson()).toList()});
  }

  void sendChat(String message) {
    final text = message.trim();
    if (text.isEmpty) return;
    if (!connected) {
      showLocalNotice('الكمبيوتر غير متصل حالياً — افتح الإعدادات للاتصال 🔌', RobotEmotion.alert);
      return;
    }
    isThinking = true;
    emotion = RobotEmotion.thinking;
    notifyListeners();
    _send('chat', {'message': text});
  }

  void updateAgentConfig({
    String? robotName,
    String? aiProvider,
    String? geminiApiKey,
    String? ollamaUrl,
    String? ollamaModel,
  }) {
    final payload = <String, dynamic>{};
    if (robotName != null) payload['robotName'] = robotName;
    if (aiProvider != null) payload['aiProvider'] = aiProvider;
    if (geminiApiKey != null) payload['geminiApiKey'] = geminiApiKey;
    if (ollamaUrl != null) payload['ollamaUrl'] = ollamaUrl;
    if (ollamaModel != null) payload['ollamaModel'] = ollamaModel;
    _send('update_config', payload);
  }

  void setTemporaryEmotion(RobotEmotion next, {int seconds = 4}) {
    _emotionResetTimer?.cancel();
    emotion = next;
    notifyListeners();
    if (next != RobotEmotion.idle && next != RobotEmotion.sleepy) {
      _emotionResetTimer = Timer(Duration(seconds: seconds), () {
        if (!_disposed && !isThinking) {
          emotion = RobotEmotion.idle;
          notifyListeners();
        }
      });
    }
  }

  void showLocalNotice(String message, RobotEmotion emo) {
    lastReply = message;
    lastReplySource = 'nova';
    setTemporaryEmotion(emo, seconds: 4);
    _scheduleReplyHide();
    notifyListeners();
  }

  void dismissReply() {
    _replyHideTimer?.cancel();
    lastReply = null;
    notifyListeners();
  }

  void _scheduleReplyHide() {
    _replyHideTimer?.cancel();
    _replyHideTimer = Timer(const Duration(seconds: 12), () {
      if (!_disposed) {
        lastReply = null;
        notifyListeners();
      }
    });
  }

  Future<String?> discoverPc({bool autoConnect = false}) async {
    if (discovering) return null;
    discovering = true;
    notifyListeners();

    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      final completer = Completer<String?>();
      final sub = socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = socket?.receive();
          if (dg == null) return;
          try {
            final data = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
            if (data['service'] == 'nova-robot-pc-agent') {
              final ips = (data['ips'] as List?)?.map((e) => e.toString()).toList() ?? [];
              final foundIp = ips.isNotEmpty ? ips.first : dg.address.address;
              final foundPort = (data['port'] as num?)?.toInt() ?? 3838;
              if (!completer.isCompleted) {
                completer.complete('$foundIp:$foundPort');
              }
            }
          } catch (_) {}
        }
      });

      final probe = utf8.encode('NOVA_DISCOVER');
      socket.send(probe, InternetAddress('255.255.255.255'), 3839);

      final result = await completer.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );
      await sub.cancel();

      if (result != null && autoConnect) {
        final parts = result.split(':');
        if (parts.length == 2) {
          await setEndpoint(parts[0], int.tryParse(parts[1]) ?? 3838);
        }
      }
      return result;
    } catch (_) {
      return null;
    } finally {
      socket?.close();
      discovering = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _emotionResetTimer?.cancel();
    _replyHideTimer?.cancel();
    try {
      _ws?.close();
    } catch (_) {}
    super.dispose();
  }
}
