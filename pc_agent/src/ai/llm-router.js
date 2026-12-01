function buildSystemPrompt(robotName) {
  return `You are ${robotName || 'NOVA'}, a friendly, concise desk companion robot running on a tablet next to the user's Windows PC. Reply briefly (1-3 sentences) in the user's language (Egyptian Arabic if the user writes in Arabic, otherwise English). Be warm, helpful, and direct.`;
}

async function askGemini(prompt, config) {
  if (!config.geminiApiKey) {
    throw new Error('Gemini API key is not configured');
  }
  const model = config.geminiModel || 'gemini-2.5-flash';
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(config.geminiApiKey)}`;
  const body = {
    contents: [
      {
        role: 'user',
        parts: [{ text: `${buildSystemPrompt(config.robotName)}\n\nUser: ${prompt}` }]
      }
    ]
  };

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 20000);
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      signal: controller.signal
    });
    if (!res.ok) throw new Error(`Gemini HTTP ${res.status}`);
    const data = await res.json();
    const text = data?.candidates?.[0]?.content?.parts?.[0]?.text;
    return (text || 'مفهمتش الرد، جرب تاني!').trim();
  } finally {
    clearTimeout(timeout);
  }
}

async function askOllama(prompt, config) {
  const baseUrl = (config.ollamaUrl || 'http://127.0.0.1:11434').replace(/\/+$/, '');
  const model = config.ollamaModel || 'llama3.2';
  const url = `${baseUrl}/api/chat`;

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 30000);
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model,
        stream: false,
        messages: [
          { role: 'system', content: buildSystemPrompt(config.robotName) },
          { role: 'user', content: prompt }
        ]
      }),
      signal: controller.signal
    });
    if (!res.ok) throw new Error(`Ollama HTTP ${res.status}`);
    const data = await res.json();
    const text = data?.message?.content;
    if (!text) throw new Error('Empty Ollama response');
    return text.trim();
  } finally {
    clearTimeout(timeout);
  }
}

async function checkOllamaAvailable(config) {
  const baseUrl = (config.ollamaUrl || 'http://127.0.0.1:11434').replace(/\/+$/, '');
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 1500);
  try {
    const res = await fetch(`${baseUrl}/api/tags`, { signal: controller.signal });
    if (!res.ok) return { available: false, models: [] };
    const data = await res.json();
    const models = Array.isArray(data?.models) ? data.models.map((m) => m.name) : [];
    return { available: true, models };
  } catch {
    return { available: false, models: [] };
  } finally {
    clearTimeout(timeout);
  }
}

/**
 * Routes a user prompt according to config.aiProvider:
 * - "gemini": Gemini only
 * - "ollama": Ollama local LLM only
 * - "auto":   Gemini (if API key set) -> Ollama (if running locally) -> friendly fallback
 * - "local":  Offline local PC commands only
 */
async function askLLM(prompt, config) {
  const provider = config.aiProvider || 'auto';

  if (provider === 'local') {
    return null;
  }

  if (provider === 'gemini') {
    const reply = await askGemini(prompt, config);
    return { reply, source: 'gemini', emotion: 'happy' };
  }

  if (provider === 'ollama') {
    const reply = await askOllama(prompt, config);
    return { reply, source: 'ollama', emotion: 'happy' };
  }

  // auto mode: prefer Gemini if key exists, else try local Ollama
  if (config.geminiApiKey) {
    try {
      const reply = await askGemini(prompt, config);
      return { reply, source: 'gemini', emotion: 'happy' };
    } catch (geminiErr) {
      // Fallback to Ollama if running
      const ollamaStatus = await checkOllamaAvailable(config);
      if (ollamaStatus.available) {
        const reply = await askOllama(prompt, config);
        return { reply, source: 'ollama', emotion: 'happy' };
      }
      throw geminiErr;
    }
  }

  const ollamaStatus = await checkOllamaAvailable(config);
  if (ollamaStatus.available) {
    const reply = await askOllama(prompt, config);
    return { reply, source: 'ollama', emotion: 'happy' };
  }

  return null;
}

module.exports = { askLLM, checkOllamaAvailable };
