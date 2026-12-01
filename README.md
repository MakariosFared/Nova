# 🤖 Nova Robot

> **Turn any old Android tablet (Android 8.0 / API 26+) into an open-source Desk Companion Robot, AI Assistant, and Windows PC Controller.**

Nova Robot replaces heavy stock tablet launchers (like Samsung TouchWiz/Experience) with a blazing-fast **Native Flutter Android Home Launcher**, paired with a lightweight **Windows PC Companion Agent** over Wi-Fi or USB.

![Nova Robot running on Samsung Galaxy Tab A 10.1 (Android 8.1)](docs/screenshots/nova-home.png)

---

## ✨ Key Features

- **Native Android Home Launcher (API 26+ / 32-bit & 64-bit):** Replaces your tablet's default launcher to free up RAM and keep old tablets snappy.
- **60fps Interactive Robot Face:** Expressive vector eyes with blink, touch gaze-tracking, pet reactions, and dynamic emotions (`idle`, `happy`, `listening`, `thinking`, `vibing`, `focused`, `alert`, `sleepy`).
- **Real-Time PC Telemetry & Windows SMTC Media:** Live CPU, RAM, Battery/Charging, Active Window, and **Spotify / Chrome / VLC Now Playing** + direct Play/Pause/Next/Prev & 0–100% CoreAudio master volume.
- **Multi-Page Custom Macro Deck:** 3 built-in pages (**Work**, **Media**, **System** — 24 macros including `Alt+Tab`, `Ctrl+Shift+T`, `AR/EN` language switch, Mic Mute, Screenshot, Lock PC) + **Add Custom Macro** buttons + one-tap **Spacedesk** Second Screen launch.
- **Wireless PC Touchpad & Clipboard Sync:** Control your PC mouse, right-click, and vertical scroll from the tablet, plus 1-tap bi-directional **Clipboard Sync** (like KDE Connect).
- **Pomodoro Focus Timer & Quick Tasks:** 25m Focus / 5m Break timer with live robot emotion reactions (`focused` during work, `happy` celebration on break) + quick To-Do list.
- **🌙 Sleep Mode & Battery Saver:** Pure-black Night Clock overlay that disables `KeepScreenOn` and pauses WebSocket traffic while the screen is off for near-zero overnight battery drain.
- **AI Assistant (Local + Gemini + Ollama):** Instant offline Arabic & English PC control commands + pluggable **Google Gemini API** and local **Ollama** LLM support.
- **PC Agent Web Dashboard & System Tray:** Manage and monitor the PC agent at `http://127.0.0.1:3838` or from the Windows System Tray.

---

## 📁 Monorepo Structure

```text
nova-robot/
├── pc_agent/         # Windows PC Companion Agent (Node.js + PowerShell WinBridge + System Tray)
├── tablet_launcher/  # Flutter Native Android Home Launcher APK (Android 8.0 / API 26+)
└── protocol/         # WebSocket & UDP Discovery Protocol Specification
```

---

## 🚀 Quick Start

### 1. Start the Windows PC Agent
```powershell
cd pc_agent
npm install
npm start
```
Or launch with the Windows System Tray icon:
```powershell
powershell -ExecutionPolicy Bypass -File scripts/tray.ps1
```
To auto-start silently when Windows boots:
```powershell
powershell -ExecutionPolicy Bypass -File scripts/install-startup.ps1
```

### 2. Build & Install the Android Launcher APK
For 32-bit ARM tablets (e.g., Samsung Galaxy Tab A 2016 `SM-T585`):
```powershell
cd tablet_launcher
flutter pub get
flutter build apk --release --target-platform android-arm
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
For universal APKs (32-bit + 64-bit):
```powershell
flutter build apk --release
```
Open **Nova Robot** on your tablet, tap **Settings -> Set as Default Home Launcher**, and select **Nova Robot**.

### 3. Optional USB Connection
```powershell
cd pc_agent
powershell -ExecutionPolicy Bypass -File scripts/usb-connect.ps1
```
Then connect the tablet to `127.0.0.1:3838` (or use automatic Wi-Fi discovery).

---

## 📄 License
MIT License — see [LICENSE](LICENSE).
