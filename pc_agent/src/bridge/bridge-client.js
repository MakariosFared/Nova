const path = require('path');
const { spawn } = require('child_process');

class WinBridgeClient {
  constructor() {
    this.queue = [];
    this.buffer = '';
    this.ready = false;
    this.proc = null;
    this.stopped = false;
    this.start();
  }

  start() {
    if (this.stopped) return;
    const scriptPath = path.join(__dirname, 'win-bridge.ps1');
    this.proc = spawn(
      'powershell.exe',
      ['-NoProfile', '-NoLogo', '-ExecutionPolicy', 'Bypass', '-File', scriptPath],
      { stdio: ['pipe', 'pipe', 'pipe'], windowsHide: true }
    );

    this.proc.stdout.setEncoding('utf8');
    this.proc.stdout.on('data', (chunk) => {
      this.buffer += chunk;
      let idx;
      while ((idx = this.buffer.indexOf('\n')) >= 0) {
        const line = this.buffer.slice(0, idx).trim();
        this.buffer = this.buffer.slice(idx + 1);
        if (!line) continue;
        try {
          const msg = JSON.parse(line);
          if (msg.ready) {
            this.ready = true;
            console.log('[WinBridge] Ready');
            this.flush();
            continue;
          }
          const pending = this.queue.shift();
          if (pending) pending.resolve(msg);
          this.flush();
        } catch {
          // Ignore non-JSON stdout lines
        }
      }
    });

    this.proc.stderr.on('data', (d) => {
      const s = d.toString().trim();
      if (s) console.error('[WinBridge stderr]', s);
    });

    this.proc.on('exit', () => {
      this.ready = false;
      while (this.queue.length) {
        this.queue.shift().reject(new Error('WinBridge restarted'));
      }
      if (!this.stopped) {
        console.log('[WinBridge] Exited, restarting in 2s...');
        setTimeout(() => this.start(), 2000);
      }
    });
  }

  flush() {
    if (!this.ready || this.queue.length === 0) return;
    const current = this.queue[0];
    if (!current.sent) {
      current.sent = true;
      this.proc.stdin.write(current.line + '\n');
    }
  }

  send(line) {
    return new Promise((resolve, reject) => {
      this.queue.push({ line, resolve, reject, sent: false });
      this.flush();
    });
  }

  stop() {
    this.stopped = true;
    if (this.proc) {
      try {
        this.proc.kill();
      } catch {}
    }
  }
}

module.exports = { WinBridgeClient };
