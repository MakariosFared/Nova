# Nova Robot WebSocket Protocol (v1)

All real-time communication between **`tablet_launcher`** and **`pc_agent`** uses JSON messages over WebSocket (`ws://<host>:3838/ws`).

## Discovery (Wi-Fi LAN)
- **`pc_agent`** listens on UDP port `3839` and also broadcasts a beacon every 5 seconds on `255.255.255.255:3839`.
- Tablet can send `NOVA_DISCOVER` to UDP `255.255.255.255:3839` to receive an immediate JSON reply:
```json
{
  "service": "nova-robot-pc-agent",
  "version": "1.0.0",
  "hostname": "MY-LAPTOP",
  "robotName": "NOVA",
  "port": 3838,
  "ips": ["192.168.1.5"]
}
```
- **USB Fallback:** Run `adb reverse tcp:3838 tcp:3838` and connect to `ws://127.0.0.1:3838/ws`.

---

## Message Envelope
```json
{
  "type": "<message_type>",
  "id": "optional-correlation-id",
  "payload": {}
}
```

### Server (`pc_agent`) -> Client (`tablet_launcher`)
| `type` | `payload` | Description |
|---|---|---|
| `hello` | `{ hostname, robotName, version, aiProvider, hasGeminiKey, ollamaModel, macros, stats }` | Sent immediately on connect |
| `stats` | `{ cpu, ramPct, ramUsedGB, ramTotalGB, battery, charging, volume, muted, activeWindow, nowPlaying }` | Pushed every 2s & on volume/media change |
| `chat_reply` | `{ ok, reply, emotion, source, executed? }` | Response to a `chat` request (`emotion`: `idle`, `happy`, `thinking`, `vibing`, `focused`, `alert`) |
| `action_result` | `{ ok, action, micMuted?, error? }` | Result of a macro, mouse, hotkey, custom launch, clipboard set, or macro save action |
| `clipboard_data` | `{ text }` | Response to `clipboard_get` containing the current PC clipboard text |
| `macros_updated` | `{ macros }` | Broadcast to all clients after `save_macros` updates custom macros |
| `config_updated` | `{ robotName, aiProvider, hasGeminiKey, ollamaUrl, ollamaModel }` | Confirmation of config update |
| `pong` | `{ ts }` | Heartbeat reply |

### Client (`tablet_launcher`) -> Server (`pc_agent`)
| `type` | `payload` | Description |
|---|---|---|
| `ping` | `{ ts }` | Heartbeat |
| `media` | `{ cmd, value? }` | `media_playpause`, `media_next`, `media_prev`, `vol_up`, `vol_down`, `vol_mute`, `vol_set` (`0..100`) |
| `action` | `{ action }` | Macro action ID (`open_chrome`, `open_vscode`, `open_youtube`, `open_spotify`, `open_terminal`, `open_explorer`, `open_calc`, `open_taskmgr`, `screenshot`, `minimize_all`, `lock_pc`, `sleep_display`, `open_spacedesk`) |
| `mouse` | `{ cmd, dx?, dy?, delta? }` | Remote trackpad control: `move` (`dx`, `dy`), `click`, `right_click`, `double_click`, `scroll` (`delta`) |
| `hotkey` | `{ key }` | Keyboard shortcut / mic toggle: `alt_tab`, `ctrl_shift_t`, `switch_lang`, `copy`, `paste`, `undo`, `close_tab`, `win_v`, `mute_mic` |
| `open_custom` | `{ target }` | Safely opens a custom URL (`https://...`) or executable name on the PC |
| `clipboard_get` | `{}` | Requests the current PC clipboard text (replied with `clipboard_data`) |
| `clipboard_set` | `{ text }` | Sets the PC clipboard text (UTF-8) |
| `save_macros` | `{ macros: [...] }` | Persists custom macros to `custom-macros.json` and broadcasts `macros_updated` |
| `chat` | `{ message }` | Sends text/voice transcript to Local Intent Engine -> Gemini / Ollama |
| `update_config` | `{ robotName?, aiProvider?, geminiApiKey?, ollamaUrl?, ollamaModel? }` | Updates AI provider (`auto` \| `gemini` \| `ollama` \| `local`) and settings |
| `request_stats` | `{}` | Forces an immediate telemetry refresh |
