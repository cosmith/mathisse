// All sounds are synthesised with WebAudio: no audio files to download.
let ctx: AudioContext | null = null;
let muted = false;

export function setMuted(m: boolean) {
  muted = m;
}

function ac(): AudioContext | null {
  if (muted) return null;
  try {
    if (!ctx) {
      const C = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      ctx = new C();
    }
    if (ctx.state === 'suspended') void ctx.resume();
    return ctx;
  } catch {
    return null;
  }
}

function tone(c: AudioContext, type: OscillatorType, f0: number, f1: number, start: number, dur: number, vol: number) {
  const o = c.createOscillator();
  const g = c.createGain();
  o.type = type;
  o.frequency.setValueAtTime(f0, start);
  o.frequency.exponentialRampToValueAtTime(f1, start + dur);
  g.gain.setValueAtTime(0.0001, start);
  g.gain.exponentialRampToValueAtTime(vol, start + 0.01);
  g.gain.exponentialRampToValueAtTime(0.0001, start + dur);
  o.connect(g).connect(c.destination);
  o.start(start);
  o.stop(start + dur + 0.02);
}

function noise(c: AudioContext, start: number, dur: number, freq: number, vol: number, type: BiquadFilterType = 'bandpass') {
  const len = Math.floor(c.sampleRate * dur);
  const buf = c.createBuffer(1, len, c.sampleRate);
  const data = buf.getChannelData(0);
  for (let i = 0; i < len; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / len);
  const src = c.createBufferSource();
  src.buffer = buf;
  const f = c.createBiquadFilter();
  f.type = type;
  f.frequency.value = freq;
  const g = c.createGain();
  g.gain.value = vol;
  src.connect(f).connect(g).connect(c.destination);
  src.start(start);
}

/** "Plouf": a water-drop blip followed by a soft splash. */
export function pop(pitch = 1) {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  noise(c, t, 0.04, 2500, 0.5);
  tone(c, 'sine', 380 * pitch, 1300 * pitch, t, 0.09, 0.45);
  tone(c, 'sine', 900 * pitch, 260 * pitch, t + 0.07, 0.16, 0.25);
  noise(c, t + 0.06, 0.22, 900, 0.25, 'lowpass');
}

export function tap() {
  const c = ac();
  if (!c) return;
  tone(c, 'triangle', 700, 600, c.currentTime, 0.05, 0.08);
}

export function wrong() {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  tone(c, 'triangle', 300, 200, t, 0.15, 0.2);
  tone(c, 'triangle', 220, 150, t + 0.12, 0.18, 0.2);
}

export function miss() {
  const c = ac();
  if (!c) return;
  noise(c, c.currentTime, 0.35, 600, 0.2, 'lowpass');
  tone(c, 'sine', 500, 250, c.currentTime, 0.3, 0.1);
}

export function star() {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  [784, 988, 1175, 1568].forEach((f, i) => tone(c, 'triangle', f, f, t + i * 0.08, 0.2, 0.18));
}

export function fanfare() {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  [523, 659, 784, 1047, 784, 1047].forEach((f, i) => tone(c, 'square', f, f, t + i * 0.12, 0.16, 0.07));
}

/** Low thump + rumble: an asteroid breaking apart. */
function boom(pitch: number) {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  tone(c, 'sine', 150 * pitch, 38, t, 0.4, 0.55);
  noise(c, t, 0.45, 700 * pitch, 0.55, 'lowpass');
  noise(c, t, 0.08, 3200, 0.25, 'highpass');
  for (let i = 0; i < 4; i++) noise(c, t + 0.05 + Math.random() * 0.2, 0.03, 2000 + Math.random() * 2000, 0.12);
}

/** Sharp rubber snap: a balloon popping. */
function balloon(pitch: number) {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  noise(c, t, 0.06, 2600 * pitch, 0.9);
  noise(c, t, 0.12, 900, 0.3, 'lowpass');
  tone(c, 'triangle', 1500 * pitch, 300, t, 0.05, 0.2);
  [784, 1047].forEach((f, i) => tone(c, 'sine', f * pitch, f * pitch, t + 0.05 + i * 0.06, 0.12, 0.06));
}

/** Whoomp of fire with crackling embers. */
function fire(pitch: number) {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  const len = Math.floor(c.sampleRate * 0.5);
  const buf = c.createBuffer(1, len, c.sampleRate);
  const d = buf.getChannelData(0);
  for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 2);
  const src = c.createBufferSource();
  src.buffer = buf;
  const f = c.createBiquadFilter();
  f.type = 'lowpass';
  f.frequency.setValueAtTime(300, t);
  f.frequency.exponentialRampToValueAtTime(2400 * pitch, t + 0.08);
  f.frequency.exponentialRampToValueAtTime(400, t + 0.45);
  const g = c.createGain();
  g.gain.value = 0.7;
  src.connect(f).connect(g).connect(c.destination);
  src.start(t);
  tone(c, 'sine', 110 * pitch, 50, t, 0.25, 0.3);
  for (let i = 0; i < 6; i++) noise(c, t + 0.05 + Math.random() * 0.35, 0.015, 3000 + Math.random() * 3000, 0.18, 'highpass');
}

/** Glassy tinkles: an ice crystal shattering. */
function shatter(pitch: number) {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  noise(c, t, 0.12, 5500, 0.45, 'highpass');
  for (let i = 0; i < 7; i++) {
    const f = (1800 + Math.random() * 3200) * pitch;
    tone(c, 'sine', f, f * 0.98, t + Math.random() * 0.22, 0.18 + Math.random() * 0.2, 0.07);
  }
  tone(c, 'triangle', 1200 * pitch, 2400 * pitch, t, 0.06, 0.12);
}

/** The sound of popping something, depending on the world. */
export function burst(theme: string, pitch = 1) {
  if (theme === 'space') boom(pitch);
  else if (theme === 'sky') balloon(pitch);
  else if (theme === 'volcano') fire(pitch);
  else if (theme === 'arctic') shatter(pitch);
  else pop(pitch);
}

/** A part of the house landing. */
export function thud() {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  tone(c, 'sine', 160, 45, t, 0.25, 0.5);
  noise(c, t, 0.18, 500, 0.35, 'lowpass');
  [988, 1319].forEach((f, i) => tone(c, 'triangle', f, f, t + 0.08 + i * 0.07, 0.14, 0.08));
}

/** The cat. */
export function meow() {
  const c = ac();
  if (!c) return;
  const t = c.currentTime;
  const o = c.createOscillator();
  const g = c.createGain();
  const f = c.createBiquadFilter();
  o.type = 'sawtooth';
  o.frequency.setValueAtTime(520, t);
  o.frequency.linearRampToValueAtTime(820, t + 0.12);
  o.frequency.linearRampToValueAtTime(480, t + 0.45);
  f.type = 'bandpass';
  f.frequency.setValueAtTime(900, t);
  f.frequency.linearRampToValueAtTime(1800, t + 0.15);
  f.frequency.linearRampToValueAtTime(700, t + 0.45);
  f.Q.value = 3;
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(0.25, t + 0.05);
  g.gain.exponentialRampToValueAtTime(0.0001, t + 0.5);
  o.connect(f).connect(g).connect(c.destination);
  o.start(t);
  o.stop(t + 0.52);
}

export function whoosh() {
  const c = ac();
  if (!c) return;
  noise(c, c.currentTime, 0.18, 1200, 0.12);
}
