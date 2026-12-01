import 'dart:async';
import 'package:flutter/services.dart';

class VoiceEvent {
  final String event; // listening | rms | partial | final | error
  final Map<String, dynamic> data;

  const VoiceEvent(this.event, this.data);
}

class InstalledApp {
  final String name;
  final String packageName;
  final Uint8List? icon;

  const InstalledApp({
    required this.name,
    required this.packageName,
    this.icon,
  });
}

class TabletBattery {
  final int level;
  final bool charging;

  const TabletBattery({required this.level, required this.charging});
}

class LauncherChannel {
  static const MethodChannel _channel = MethodChannel('com.novarobot.launcher/system');
  final StreamController<VoiceEvent> _voiceController = StreamController<VoiceEvent>.broadcast();

  Stream<VoiceEvent> get voiceEvents => _voiceController.stream;

  LauncherChannel() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onVoiceEvent' && call.arguments is Map) {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final event = (args['event'] ?? '').toString();
        final data = args['data'] is Map
            ? Map<String, dynamic>.from(args['data'] as Map)
            : <String, dynamic>{};
        if (!_voiceController.isClosed) {
          _voiceController.add(VoiceEvent(event, data));
        }
      }
    });
  }

  Future<void> startListening({String locale = 'ar-EG'}) async {
    try {
      await _channel.invokeMethod('startListening', {'locale': locale});
    } catch (_) {}
  }

  Future<void> stopListening() async {
    try {
      await _channel.invokeMethod('stopListening');
    } catch (_) {}
  }

  void dispose() {
    _voiceController.close();
  }

  Future<List<InstalledApp>> getInstalledApps() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      if (raw == null) return const [];
      return raw.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return InstalledApp(
          name: (map['name'] ?? '') as String,
          packageName: (map['packageName'] ?? '') as String,
          icon: map['icon'] as Uint8List?,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<bool> launchApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('launchApp', {'packageName': packageName}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> launchSpacedesk() async {
    try {
      return await _channel.invokeMethod<bool>('launchSpacedesk') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasSpacedesk() async {
    try {
      return await _channel.invokeMethod<bool>('hasSpacedesk') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openHomeSettings() async {
    try {
      await _channel.invokeMethod('openHomeSettings');
    } catch (_) {}
  }

  Future<void> openAndroidSettings() async {
    try {
      await _channel.invokeMethod('openAndroidSettings');
    } catch (_) {}
  }

  Future<TabletBattery> getTabletBattery() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getTabletBattery');
      if (res == null) return const TabletBattery(level: 100, charging: false);
      return TabletBattery(
        level: (res['level'] as int?) ?? 100,
        charging: (res['charging'] as bool?) ?? false,
      );
    } catch (_) {
      return const TabletBattery(level: 100, charging: false);
    }
  }

  Future<void> setScreenBrightness(double value) async {
    try {
      await _channel.invokeMethod('setScreenBrightness', {'value': value.clamp(0.05, 1.0)});
    } catch (_) {}
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod('setKeepScreenOn', {'enabled': enabled});
    } catch (_) {}
  }

  Future<void> speak(String text) async {
    try {
      await _channel.invokeMethod('speak', {'text': text});
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    try {
      await _channel.invokeMethod('stopSpeaking');
    } catch (_) {}
  }

  Future<String> prefsGet(String key, {String defaultValue = ''}) async {
    try {
      return await _channel.invokeMethod<String>('prefsGet', {
            'key': key,
            'default': defaultValue,
          }) ??
          defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  Future<void> prefsSet(String key, String value) async {
    try {
      await _channel.invokeMethod('prefsSet', {'key': key, 'value': value});
    } catch (_) {}
  }
}
