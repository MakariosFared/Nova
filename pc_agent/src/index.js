const http = require('http');
const dgram = require('dgram');
const fs = require('fs');
const path = require('path');
const os = require('os');
const { WebSocketServer } = require('ws');
const { WinBridgeClient } = require('./bridge/bridge-client');
const { handleLocalIntent } = require('./ai/local-intents');
const { askLLM, checkOllamaAvailable } = require('./ai/llm-router');

const ROOT_DIR = path.join(__dirname, '..');
const CONFIG_PATH = path.join(ROOT_DIR, 'config.json');
const DEFAULT_MACROS_PATH = path.join(__dirname, 'macros', 'default-macros.json');
const CUSTOM_MACROS_PATH = path.join(__dirname, 'macros', 'custom-macros.json');
const VERSION = '1.0.0';

const DEFAULT_CONFIG = {
  robotName: 'NOVA',
  port: 3838,
  discoveryPort: 3839,
  aiProvider: 'auto', // auto | gemini | ollama | local
  geminiApiKey: '',
  geminiModel: 'gemini-2.5-flash',
  ollamaUrl: 'http://127.0.0.1:11434',
  ollamaModel: 'llama3.2'
};

function loadConfig() {
  try {
    const raw = JSON.parse(fs.readFileSync(CONFIG_PATH, 'utf8'));
    return { ...DEFAULT_CONFIG, ...raw };
  } catch {
    return { ...DEFAULT_CONFIG };
  }
}

function saveConfig(cfg) {
  fs.writeFileSync(CONFIG_PATH, JSON.stringify(cfg, null, 2), 'utf8');
}

function loadMacros() {
  for (const p of [CUSTOM_MACROS_PATH, DEFAULT_MACROS_PATH]) {
    try {
      if (fs.existsSync(p)) {
        const parsed = JSON.parse(fs.readFileSync(p, 'utf8'));
        if (Array.isArray(parsed)) return parsed;
      }
    } catch {}
  }
  return [];
}

function saveMacros(list) {
  fs.writeFileSync(CUSTOM_MACROS_PATH, JSON.stringify(list, null, 2), 'utf8');
}

let config = loadConfig();
let macros = loadMacros();
const bridge = new WinBridgeClient();

let latestStats = {
  cpu: 0,
  ramPct: 0,
  ramUsedGB: 0,
  ramTotalGB: 0,
  battery: 100,
  charging: true,
  volume: 50,
  muted: false,
  activeWindow: '',
  nowPlaying: '',
  mediaTitle: '',
  mediaArtist: '',
  mediaPlaying: false
};

function getLanIPs() {
  const nets = os.networkInterfaces();
  const ips = [];
  for (const name of Object.keys(nets)) {
    if (/loopback|virtual|vethernet|wsl|docker|hyper-v/i.test(name)) continue;
    for (const net of nets[name]) {
      if (net.family === 'IPv4' && !net.internal && !net.address.startsWith('169.254.')) {
        ips.push({ name, address: net.address });
      }
    }
  }
  return ips;
}

function publicConfig() {
  return {
    robotName: config.robotName,
    aiProvider: config.aiProvider,
    hasGeminiKey: !!config.geminiApiKey,
    geminiModel: config.geminiModel,
    ollamaUrl: config.ollamaUrl,
    ollamaModel: config.ollamaModel
  };
}

// HTTP Server (Health / Info / REST fallback)
function sendJSON(res, obj, code = 200) {
  res.writeHead(code, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'Access-Control-Allow-Origin': '*'
  });
  res.end(JSON.stringify(obj));
}

const DASHBOARD_HTML = `<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Nova Robot PC Agent</title>
  <style>
    body { margin:0; font-family: system-ui, -apple-system, sans-serif; background:#060a13; color:#f1f5f9; padding:24px; }
    .wrap { max-width:760px; margin:0 auto; }
    .card { background:#0e1525; border:1px solid #1f2d4a; border-radius:16px; padding:18px; margin-bottom:16px; }
    h1 { margin:0 0 6px; font-size:22px; color:#22d3ee; }
    .muted { color:#94a3b8; font-size:13px; }
    .grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(150px,1fr)); gap:10px; margin-top:12px; }
    .stat { background:#151f35; border:1px solid #1f2d4a; border-radius:12px; padding:12px; }
    .stat b { display:block; font-size:20px; color:#22d3ee; margin-top:4px; }
    button { border:0; border-radius:10px; padding:10px 16px; font-weight:700; cursor:pointer; margin-left:8px; }
    .btn-danger { background:#f43f5e; color:#fff; }
    .btn-cyan { background:#22d3ee; color:#060a13; }
    .badge { display:inline-block; padding:4px 10px; border-radius:20px; font-size:12px; background:#10b98122; color:#10b981; border:1px solid #10b98166; }
  </style>
</head>
<body>
  <div class="wrap">
    <div class="card">
      <h1>🤖 Nova Robot PC Agent</h1>
      <div class="muted">لوحة التحكم المباشرة للكمبيوتر · <span id="status" class="badge">متصل</span></div>
      <div class="grid" id="stats"></div>
    </div>
    <div class="card">
      <div style="margin-bottom:10px;font-weight:700;">🎵 الميديا الحالية (Spotify / Chrome / VLC)</div>
      <div id="media" style="font-size:16px;color:#38bdf8;">—</div>
    </div>
    <div class="card">
      <div style="margin-bottom:10px;font-weight:700;">⚙️ التحكم في السيرفر</div>
      <button class="btn-cyan" onclick="refresh()">تحديث الآن</button>
      <button class="btn-danger" onclick="stopAgent()">إيقاف PC Agent</button>
    </div>
  </div>
  <script>
    async function refresh() {
      try {
        const r = await fetch('/api/info');
        const d = await r.json();
        document.getElementById('status').textContent = 'شغال · ' + d.ips.join(', ') + ':' + d.port + ' · تابلت متصل: ' + d.wsClients;
        const s = d.stats || {};
        document.getElementById('stats').innerHTML =
          '<div class="stat"><span class="muted">CPU</span><b>' + (s.cpu ?? 0) + '%</b></div>' +
          '<div class="stat"><span class="muted">RAM</span><b>' + (s.ramPct ?? 0) + '%</b></div>' +
          '<div class="stat"><span class="muted">الصوت</span><b>' + (s.muted ? 'مكتوم' : (s.volume ?? 0) + '%') + '</b></div>' +
          '<div class="stat"><span class="muted">AI Provider</span><b>' + (d.config?.aiProvider || 'auto').toUpperCase() + '</b></div>';
        document.getElementById('media').textContent = s.nowPlaying
          ? (s.mediaPlaying ? '▶ ' : '⏸ ') + s.nowPlaying
          : 'لا توجد موسيقى قيد التشغيل حالياً';
      } catch {
        document.getElementById('status').textContent = 'متوقف';
      }
    }
    async function stopAgent() {
      if (!confirm('إيقاف Nova Robot PC Agent الآن؟')) return;
      await fetch('/api/shutdown', { method: 'POST' });
      document.getElementById('status').textContent = 'تم الإيقاف';
    }
    refresh();
    setInterval(refresh, 2000);
  </script>
</body>
</html>`;

const server = http.createServer(async (req, res) => {
  const urlObj = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  if (urlObj.pathname === '/' && req.method === 'GET') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    return res.end(DASHBOARD_HTML);
  }
  if (urlObj.pathname === '/api/shutdown' && req.method === 'POST') {
    sendJSON(res, { ok: true, message: 'Shutting down' });
    setTimeout(() => {
      bridge.stop();
      process.exit(0);
    }, 250);
    return;
  }
  if (urlObj.pathname === '/health' || urlObj.pathname === '/api/info') {
    const ips = getLanIPs();
    const ollama = await checkOllamaAvailable(config);
    return sendJSON(res, {
      ok: true,
      service: 'nova-robot-pc-agent',
      version: VERSION,
      hostname: os.hostname(),
      port: config.port,
      ips: ips.map((i) => i.address),
      wsClients: wss.clients.size,
      ollamaAvailable: ollama.available,
      ollamaModels: ollama.models,
      config: publicConfig(),
      stats: latestStats
    });
  }
  return sendJSON(res, { ok: false, error: 'Use WebSocket at /ws or GET /api/info' }, 404);
});

// WebSocket Hub
const wss = new WebSocketServer({ server, path: '/ws' });

function wsSend(ws, type, payload, id) {
  if (ws.readyState !== ws.OPEN) return;
  const msg = id ? { type, id, payload } : { type, payload };
  ws.send(JSON.stringify(msg));
}

function broadcast(type, payload) {
  const raw = JSON.stringify({ type, payload });
  for (const client of wss.clients) {
    if (client.readyState === client.OPEN) {
      client.send(raw);
    }
  }
}

async function refreshStats(forceBroadcast = false) {
  if (!bridge.ready) return;
  try {
    const res = await bridge.send('stats');
    if (res && res.ok && res.data) {
      latestStats = res.data;
      if (wss.clients.size > 0 || forceBroadcast) {
        broadcast('stats', latestStats);
      }
    }
  } catch {}
}

setInterval(() => {
  if (wss.clients.size > 0) {
    refreshStats();
  }
}, 2000);

setTimeout(() => refreshStats(), 1200);

async function handleChat(text) {
  const clean = String(text || '').trim();
  if (!clean) {
    return { ok: false, reply: 'اكتب أو قول أي أمر!', emotion: 'idle', source: 'local' };
  }

  // 1. Instant local PC commands (AR + EN)
  const local = await handleLocalIntent(clean, {
    bridge,
    getStats: () => latestStats,
    refreshStats
  });
  if (local) {
    if (local.refreshStats) {
      setTimeout(() => refreshStats(true), 150);
    }
    return { ok: true, ...local, source: 'local' };
  }

  // 2. Pluggable LLM Router (Gemini API / Local Ollama)
  try {
    const llmReply = await askLLM(clean, config);
    if (llmReply) {
      return { ok: true, ...llmReply };
    }
  } catch (err) {
    return {
      ok: true,
      reply: `حصل خطأ في الاتصال بالـ AI: ${err.message}`,
      emotion: 'alert',
      source: 'error'
    };
  }

  // 3. Helpful fallback when neither Gemini key nor Ollama is running
  return {
    ok: true,
    reply:
      'أقدر أنفذ أوامر اللاب فوراً زي: "شغل/وقف"، "خلي الصوت 50"، "افتح كروم/يوتيوب/كود"، "حالة الجهاز"، أو "اقفل الشاشة".\nوللدردشة الذكية، ضيف Gemini API Key أو شغّل Ollama محلياً من الإعدادات ⚙️',
    emotion: 'thinking',
    source: 'local'
  };
}

wss.on('connection', (ws, req) => {
  const remote = req.socket.remoteAddress;
  console.log(`[WS] Tablet connected from ${remote}`);

  wsSend(ws, 'hello', {
    hostname: os.hostname(),
    version: VERSION,
    ...publicConfig(),
    macros,
    stats: latestStats
  });

  ws.on('message', async (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString('utf8'));
    } catch {
      return;
    }

    const { type, id, payload = {} } = msg;

    try {
      switch (type) {
        case 'ping':
          wsSend(ws, 'pong', { ts: Date.now() }, id);
          break;

        case 'request_stats':
          await refreshStats(true);
          break;

        case 'media': {
          const allowed = [
            'media_playpause',
            'media_next',
            'media_prev',
            'vol_up',
            'vol_down',
            'vol_mute',
            'vol_set'
          ];
          if (!allowed.includes(payload.cmd)) {
            wsSend(ws, 'action_result', { ok: false, error: 'Invalid media command' }, id);
            break;
          }
          const line =
            payload.cmd === 'vol_set'
              ? `vol_set ${Math.max(0, Math.min(100, parseInt(payload.value, 10) || 0))}`
              : payload.cmd;
          const r = await bridge.send(line);
          if (typeof r.volume === 'number') latestStats.volume = r.volume;
          if (typeof r.muted === 'boolean') latestStats.muted = r.muted;
          broadcast('stats', latestStats);
          if (payload.cmd.startsWith('media_')) {
            setTimeout(() => refreshStats(true), 350);
          }
          wsSend(ws, 'action_result', { ok: !!r.ok, action: payload.cmd }, id);
          break;
        }

        case 'action': {
          const r = await bridge.send(`action ${payload.action || ''}`);
          wsSend(
            ws,
            'action_result',
            { ok: !!r.ok, action: payload.action, error: r.error },
            id
          );
          break;
        }

        case 'mouse': {
          const cmd = payload.cmd;
          let line = null;
          if (cmd === 'move') {
            const dx = Math.trunc(Number(payload.dx) || 0);
            const dy = Math.trunc(Number(payload.dy) || 0);
            line = `mouse_move ${dx} ${dy}`;
          } else if (cmd === 'click') {
            line = 'mouse_click left';
          } else if (cmd === 'right_click') {
            line = 'mouse_click right';
          } else if (cmd === 'double_click') {
            line = 'mouse_click double';
          } else if (cmd === 'scroll') {
            const delta = Math.trunc(Number(payload.delta) || 0);
            line = `mouse_scroll ${delta}`;
          } else {
            wsSend(ws, 'action_result', { ok: false, error: 'Invalid mouse command' }, id);
            break;
          }
          const r = await bridge.send(line);
          if (cmd !== 'move' || id) {
            wsSend(ws, 'action_result', { ok: !!r.ok, action: `mouse:${cmd}`, error: r.error }, id);
          }
          break;
        }

        case 'hotkey': {
          const allowedHotkeys = [
            'alt_tab',
            'ctrl_shift_t',
            'switch_lang',
            'copy',
            'paste',
            'undo',
            'close_tab',
            'win_v',
            'mute_mic'
          ];
          if (!allowedHotkeys.includes(payload.key)) {
            wsSend(ws, 'action_result', { ok: false, error: 'Invalid hotkey' }, id);
            break;
          }
          const r = await bridge.send(`hotkey ${payload.key}`);
          wsSend(
            ws,
            'action_result',
            { ok: !!r.ok, action: payload.key, micMuted: r.micMuted, error: r.error },
            id
          );
          break;
        }

        case 'open_custom': {
          const target = typeof payload.target === 'string' ? payload.target.trim() : '';
          if (!target || /[\r\n]/.test(target)) {
            wsSend(ws, 'action_result', { ok: false, error: 'Invalid custom target' }, id);
            break;
          }
          const r = await bridge.send(`open_custom ${target}`);
          wsSend(
            ws,
            'action_result',
            { ok: !!r.ok, action: 'open_custom', error: r.error },
            id
          );
          break;
        }

        case 'clipboard_get': {
          const r = await bridge.send('clip_get');
          wsSend(ws, 'clipboard_data', { text: r.text || '' }, id);
          break;
        }

        case 'clipboard_set': {
          const text = String(payload.text ?? '');
          const b64 = Buffer.from(text, 'utf8').toString('base64');
          const r = await bridge.send(`clip_set ${b64}`);
          wsSend(
            ws,
            'action_result',
            { ok: !!r.ok, action: 'clipboard_set', error: r.error },
            id
          );
          break;
        }

        case 'save_macros': {
          const list = Array.isArray(payload.macros)
            ? payload.macros
            : Array.isArray(payload)
              ? payload
              : null;
          if (!list) {
            wsSend(ws, 'action_result', { ok: false, error: 'Invalid macros payload' }, id);
            break;
          }
          macros = list;
          saveMacros(macros);
          broadcast('macros_updated', { macros });
          wsSend(ws, 'action_result', { ok: true, action: 'save_macros' }, id);
          break;
        }

        case 'chat': {
          const reply = await handleChat(payload.message);
          wsSend(ws, 'chat_reply', reply, id);
          break;
        }

        case 'update_config': {
          if (typeof payload.robotName === 'string' && payload.robotName.trim()) {
            config.robotName = payload.robotName.trim();
          }
          if (['auto', 'gemini', 'ollama', 'local'].includes(payload.aiProvider)) {
            config.aiProvider = payload.aiProvider;
          }
          if (typeof payload.geminiApiKey === 'string') {
            config.geminiApiKey = payload.geminiApiKey.trim();
          }
          if (typeof payload.ollamaUrl === 'string' && payload.ollamaUrl.trim()) {
            config.ollamaUrl = payload.ollamaUrl.trim();
          }
          if (typeof payload.ollamaModel === 'string' && payload.ollamaModel.trim()) {
            config.ollamaModel = payload.ollamaModel.trim();
          }
          saveConfig(config);
          broadcast('config_updated', publicConfig());
          break;
        }

        default:
          break;
      }
    } catch (err) {
      wsSend(ws, 'action_result', { ok: false, error: err.message }, id);
    }
  });

  ws.on('close', () => {
    console.log(`[WS] Tablet disconnected (${remote})`);
  });
});

// UDP LAN Discovery (Port 3839)
const udp = dgram.createSocket({ type: 'udp4', reuseAddr: true });

function buildBeaconPayload() {
  return Buffer.from(
    JSON.stringify({
      service: 'nova-robot-pc-agent',
      version: VERSION,
      hostname: os.hostname(),
      robotName: config.robotName,
      port: config.port,
      ips: getLanIPs().map((i) => i.address)
    })
  );
}

udp.on('message', (msg, rinfo) => {
  if (msg.toString('utf8').trim() === 'NOVA_DISCOVER') {
    const reply = buildBeaconPayload();
    udp.send(reply, 0, reply.length, rinfo.port, rinfo.address);
  }
});

udp.on('error', (err) => {
  console.warn('[UDP Discovery] Warning:', err.message);
});

udp.bind(config.discoveryPort, () => {
  try {
    udp.setBroadcast(true);
  } catch {}
  console.log(`[UDP] Discovery listening on port ${config.discoveryPort}`);
});

// Periodic LAN beacon every 5s
setInterval(() => {
  try {
    const beacon = buildBeaconPayload();
    udp.send(beacon, 0, beacon.length, config.discoveryPort, '255.255.255.255');
  } catch {}
}, 5000);

server.listen(config.port, '0.0.0.0', () => {
  console.log('\n================================================');
  console.log(`  NOVA ROBOT PC AGENT v${VERSION}`);
  console.log(`  WebSocket (USB):  ws://127.0.0.1:${config.port}/ws`);
  for (const ip of getLanIPs()) {
    console.log(`  WebSocket (WiFi): ws://${ip.address}:${config.port}/ws (${ip.name})`);
  }
  console.log(`  AI Provider:      ${config.aiProvider} (Ollama: ${config.ollamaModel})`);
  console.log('================================================\n');
});

process.on('SIGINT', () => {
  bridge.stop();
  process.exit(0);
});
process.on('SIGTERM', () => {
  bridge.stop();
  process.exit(0);
});
