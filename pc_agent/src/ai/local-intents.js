async function handleLocalIntent(text, { bridge, getStats, refreshStats }) {
  const t = String(text || '').toLowerCase().trim();
  if (!t) return null;

  // Exact volume set (e.g. "خلي الصوت 50" or "volume 40")
  const volMatch = t.match(/(?:صوت|volume|vol)\D*(\d{1,3})/i);
  if (volMatch) {
    const pct = Math.max(0, Math.min(100, parseInt(volMatch[1], 10)));
    await bridge.send(`vol_set ${pct}`);
    return {
      reply: `تم ضبط الصوت على ${pct}% 🔊`,
      emotion: 'happy',
      executed: `vol_set ${pct}`,
      refreshStats: true
    };
  }

  if (/كتم|اسكت|mute|silent/.test(t)) {
    const r = await bridge.send('vol_mute');
    return {
      reply: r.muted ? 'تم كتم الصوت 🔇' : 'تم إلغاء كتم الصوت 🔊',
      emotion: 'happy',
      executed: 'vol_mute',
      refreshStats: true
    };
  }

  if (/علي الصوت|ارفع الصوت|زود الصوت|volume up|louder/.test(t)) {
    await bridge.send('vol_up');
    await bridge.send('vol_up');
    return {
      reply: 'رفعت الصوت على اللاب 🔊',
      emotion: 'happy',
      executed: 'vol_up',
      refreshStats: true
    };
  }

  if (/وطي الصوت|قلل الصوت|اخفض الصوت|volume down|quieter/.test(t)) {
    await bridge.send('vol_down');
    await bridge.send('vol_down');
    return {
      reply: 'وطيت الصوت على اللاب 🔉',
      emotion: 'happy',
      executed: 'vol_down',
      refreshStats: true
    };
  }

  if (/شغل|وقف|ايقاف|pause|play|resume/.test(t) && !/افتح|open/.test(t)) {
    await bridge.send('media_playpause');
    return {
      reply: 'تمام، شغّلت/وقّفت الميديا ⏯️',
      emotion: 'vibing',
      executed: 'media_playpause'
    };
  }

  if (/التالي|اللي بعد|next|skip/.test(t)) {
    await bridge.send('media_next');
    return {
      reply: 'نقلت على التراك اللي بعده ⏭️',
      emotion: 'vibing',
      executed: 'media_next'
    };
  }

  if (/السابق|اللي فات|prev|previous|back/.test(t)) {
    await bridge.send('media_prev');
    return {
      reply: 'رجعت للتراك اللي قبله ⏮️',
      emotion: 'vibing',
      executed: 'media_prev'
    };
  }

  if (/يوتيوب|youtube/.test(t)) {
    await bridge.send('action open_youtube');
    return { reply: 'فتحتلك YouTube على اللاب 📺', emotion: 'happy', executed: 'open_youtube' };
  }

  if (/سبوتيفاي|spotify/.test(t)) {
    await bridge.send('action open_spotify');
    return { reply: 'فتحتلك Spotify على اللاب 🎵', emotion: 'vibing', executed: 'open_spotify' };
  }

  if (/كروم|chrome/.test(t)) {
    await bridge.send('action open_chrome');
    return { reply: 'فتحت Google Chrome على اللاب 🌐', emotion: 'happy', executed: 'open_chrome' };
  }

  if (/كود|vscode|vs code/.test(t)) {
    await bridge.send('action open_vscode');
    return { reply: 'فتحت VS Code على اللاب 💻', emotion: 'focused', executed: 'open_vscode' };
  }

  if (/تيرمينال|terminal|powershell/.test(t)) {
    await bridge.send('action open_terminal');
    return { reply: 'فتحت الـ Terminal على اللاب ⌨️', emotion: 'focused', executed: 'open_terminal' };
  }

  if (/سكرين|لقطة|screenshot|snip/.test(t)) {
    await bridge.send('action screenshot');
    return { reply: 'فتحت أداة لقطة الشاشة 📸', emotion: 'happy', executed: 'screenshot' };
  }

  if (/اقفل الشاشة|قفل اللاب|lock/.test(t)) {
    await bridge.send('action lock_pc');
    return { reply: 'قفلتلك اللاب توب 🔒', emotion: 'focused', executed: 'lock_pc' };
  }

  if (/ديسكتوب|سطح المكتب|desktop|minimize/.test(t)) {
    await bridge.send('action minimize_all');
    return { reply: 'نزّلت كل النوافذ وعرضت سطح المكتب 🖥️', emotion: 'happy', executed: 'minimize_all' };
  }

  if (/حالة|رام|معالج|بطارية|status|cpu|ram|battery/.test(t)) {
    await refreshStats();
    const s = getStats();
    return {
      reply: `حالة اللاب حالياً:\n• المعالج (CPU): ${s.cpu}%\n• الرام: ${s.ramUsedGB}/${s.ramTotalGB} GB (${s.ramPct}%)\n• البطارية: ${s.battery}% ${s.charging ? '(بيشحن ⚡)' : ''}\n• الصوت: ${s.muted ? 'مكتوم' : s.volume + '%'}`,
      emotion: s.cpu > 75 ? 'alert' : 'happy',
      executed: 'stats'
    };
  }

  return null;
}

module.exports = { handleLocalIntent };
