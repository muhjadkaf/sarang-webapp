// Efek suara ringan berbasis Web Audio API (tanpa dependency baru).
let ctx = null;
function getContext() {
  if (ctx) return ctx;
  try { ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch { ctx = null; }
  return ctx;
}

function tone(freq, duration = 0.18, type = 'sine', gain = 0.12, delay = 0) {
  const c = getContext();
  if (!c) return;
  const start = c.currentTime + delay;
  const osc = c.createOscillator();
  const g = c.createGain();
  osc.type = type;
  osc.frequency.setValueAtTime(freq, start);
  g.gain.setValueAtTime(0, start);
  g.gain.linearRampToValueAtTime(gain, start + 0.02);
  g.gain.exponentialRampToValueAtTime(0.0001, start + duration);
  osc.connect(g).connect(c.destination);
  osc.start(start);
  osc.stop(start + duration + 0.05);
}

export function unlock() {
  const c = getContext();
  if (c && c.state === 'suspended') c.resume();
}

export function playGift() {
  tone(660, 0.12, 'triangle', 0.14);
  tone(880, 0.16, 'triangle', 0.12, 0.1);
  tone(1100, 0.2, 'sine', 0.1, 0.2);
}

export function playCoin() {
  tone(988, 0.1, 'square', 0.1);
  tone(1318, 0.14, 'square', 0.08, 0.08);
}

export function playClick() {
  tone(440, 0.06, 'sine', 0.06);
}

export function playSuccess() {
  tone(523, 0.12, 'sine', 0.1);
  tone(659, 0.12, 'sine', 0.1, 0.1);
  tone(784, 0.18, 'sine', 0.1, 0.2);
}
