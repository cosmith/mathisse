import { CanvasTexture, LinearFilter, LinearMipmapLinearFilter, SRGBColorSpace, type Texture } from 'three';

/** All textures are drawn at runtime into canvases: nothing to download. */

function canvas(w: number, h: number) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}

function tex(c: HTMLCanvasElement, srgb = true) {
  const t = new CanvasTexture(c);
  if (srgb) t.colorSpace = SRGBColorSpace;
  t.minFilter = LinearMipmapLinearFilter;
  t.magFilter = LinearFilter;
  t.anisotropy = 4;
  return t;
}

const memo = new Map<string, Texture>();
function once(key: string, make: () => Texture) {
  let t = memo.get(key);
  if (!t) memo.set(key, (t = make()));
  return t;
}

/** Soft round glow, white. Tint with color. */
export const glowTexture = () =>
  once('glow', () => {
    const c = canvas(128, 128);
    const g = c.getContext('2d')!;
    const grad = g.createRadialGradient(64, 64, 0, 64, 64, 64);
    grad.addColorStop(0, 'rgba(255,255,255,1)');
    grad.addColorStop(0.2, 'rgba(255,255,255,0.75)');
    grad.addColorStop(0.5, 'rgba(255,255,255,0.18)');
    grad.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = grad;
    g.fillRect(0, 0, 128, 128);
    return tex(c, false);
  });

/** Thin ring with a soft edge: shockwaves and mini bubbles. */
export const ringTexture = () =>
  once('ring', () => {
    const c = canvas(128, 128);
    const g = c.getContext('2d')!;
    const grad = g.createRadialGradient(64, 64, 40, 64, 64, 62);
    grad.addColorStop(0, 'rgba(255,255,255,0)');
    grad.addColorStop(0.55, 'rgba(255,255,255,0.15)');
    grad.addColorStop(0.85, 'rgba(255,255,255,1)');
    grad.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = grad;
    g.fillRect(0, 0, 128, 128);
    return tex(c, false);
  });

/** A mini soap bubble: transparent disc, bright rim and a highlight. */
export const bubbleTexture = () =>
  once('bubble', () => {
    const c = canvas(64, 64);
    const g = c.getContext('2d')!;
    const grad = g.createRadialGradient(32, 32, 18, 32, 32, 30);
    grad.addColorStop(0, 'rgba(255,255,255,0.08)');
    grad.addColorStop(0.8, 'rgba(255,255,255,0.55)');
    grad.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = grad;
    g.beginPath();
    g.arc(32, 32, 30, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = 'rgba(255,255,255,0.95)';
    g.beginPath();
    g.ellipse(23, 22, 6, 4, -0.7, 0, Math.PI * 2);
    g.fill();
    return tex(c, false);
  });

/** Four-pointed sparkle. */
export const sparkleTexture = () =>
  once('sparkle', () => {
    const c = canvas(128, 128);
    const g = c.getContext('2d')!;
    const glow = g.createRadialGradient(64, 64, 0, 64, 64, 40);
    glow.addColorStop(0, 'rgba(255,255,255,0.9)');
    glow.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = glow;
    g.fillRect(0, 0, 128, 128);
    g.fillStyle = '#fff';
    g.beginPath();
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2;
      const r = i % 2 === 0 ? 62 : 9;
      g.lineTo(64 + Math.cos(a) * r, 64 + Math.sin(a) * r);
    }
    g.closePath();
    g.fill();
    return tex(c, false);
  });

/** Cloudy puff for smoke and snow dust. */
export const puffTexture = () =>
  once('puff', () => {
    const c = canvas(128, 128);
    const g = c.getContext('2d')!;
    for (let i = 0; i < 9; i++) {
      const x = 64 + (Math.random() - 0.5) * 40;
      const y = 64 + (Math.random() - 0.5) * 40;
      const r = 26 + Math.random() * 18;
      const grad = g.createRadialGradient(x, y, 0, x, y, r);
      grad.addColorStop(0, 'rgba(255,255,255,0.45)');
      grad.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = grad;
      g.fillRect(0, 0, 128, 128);
    }
    return tex(c, false);
  });

/** Vertical gradient strip (light shafts, beams). White at the top, transparent at the bottom. */
export const shaftTexture = () =>
  once('shaft', () => {
    const c = canvas(64, 256);
    const g = c.getContext('2d')!;
    const v = g.createLinearGradient(0, 0, 0, 256);
    v.addColorStop(0, 'rgba(255,255,255,0.9)');
    v.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = v;
    g.fillRect(0, 0, 64, 256);
    // soften the sides
    g.globalCompositeOperation = 'destination-in';
    const h = g.createLinearGradient(0, 0, 64, 0);
    h.addColorStop(0, 'rgba(0,0,0,0)');
    h.addColorStop(0.5, 'rgba(0,0,0,1)');
    h.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = h;
    g.fillRect(0, 0, 64, 256);
    return tex(c, false);
  });

const FONT = "Fredoka, 'Arial Rounded MT Bold', 'Trebuchet MS', sans-serif";

/** "+1 🪙" that floats up after a pop. */
export const coinTextTexture = () =>
  once('coin', () => {
    const c = canvas(256, 96);
    const g = c.getContext('2d')!;
    const draw = () => {
      g.clearRect(0, 0, 256, 96);
      g.font = `700 64px ${FONT}`;
      g.textAlign = 'center';
      g.textBaseline = 'middle';
      g.lineJoin = 'round';
      g.lineWidth = 12;
      g.strokeStyle = 'rgba(30,20,60,0.55)';
      g.strokeText('+1 🪙', 128, 52);
      g.fillStyle = '#fff';
      g.fillText('+1 🪙', 128, 50);
    };
    draw();
    const t = tex(c);
    whenFontsReady(() => {
      draw();
      t.needsUpdate = true;
    });
    return t;
  });

let fontsLoaded = false;
const fontWaiters: (() => void)[] = [];
function whenFontsReady(fn: () => void) {
  if (fontsLoaded) return;
  fontWaiters.push(fn);
}
if (typeof document !== 'undefined' && document.fonts) {
  document.fonts
    .load(`700 100px Fredoka`)
    .then(() => document.fonts.ready)
    .then(() => {
      fontsLoaded = true;
      fontWaiters.splice(0).forEach((f) => f());
    })
    .catch(() => {});
}

export interface LabelStyle {
  fill: string;
  stroke: string;
  /** Soft glow behind the text. */
  glow?: string;
}

export interface LabelContent {
  text: string;
  /** Shown under the text for a new fact ("= 12"). */
  hint?: string;
  /** "Nouveau !" pill above. */
  badge?: boolean;
  /** Missed: the whole fact with its answer, a bit smaller. */
  full?: string;
}

export const LABEL_W = 512;
export const LABEL_H = 640;

/**
 * Label of a bubble, drawn in a canvas. The plane that shows it is 2 x 2.5 units
 * for a bubble of radius 1, so the text sits on the bubble and the badge just above it.
 */
export function labelTexture(content: LabelContent, style: LabelStyle) {
  const c = canvas(LABEL_W, LABEL_H);
  const g = c.getContext('2d')!;
  const draw = () => {
    g.clearRect(0, 0, LABEL_W, LABEL_H);
    g.textAlign = 'center';
    g.textBaseline = 'middle';
    g.lineJoin = 'round';
    const cx = LABEL_W / 2;
    const cy = LABEL_H / 2;

    const text = (s: string, y: number, size: number, fill: string, maxW: number) => {
      let px = size;
      g.font = `700 ${px}px ${FONT}`;
      const w = g.measureText(s).width;
      if (w > maxW) {
        px = Math.floor((px * maxW) / w);
        g.font = `700 ${px}px ${FONT}`;
      }
      if (style.glow) {
        g.shadowColor = style.glow;
        g.shadowBlur = px * 0.35;
      }
      g.lineWidth = px * 0.2;
      g.strokeStyle = style.stroke;
      g.strokeText(s, cx, y + px * 0.04);
      g.shadowBlur = 0;
      g.shadowColor = 'transparent';
      g.fillStyle = fill;
      g.fillText(s, cx, y);
    };

    if (content.full) {
      text(content.full, cy, 92, style.fill, LABEL_W * 0.92);
    } else {
      const y = content.hint ? cy - 34 : cy;
      text(content.text, y, 112, style.fill, LABEL_W * 0.8);
      if (content.hint) text(content.hint, cy + 72, 84, '#fff6a8', LABEL_W * 0.7);
    }

    if (content.badge) {
      const label = 'Nouveau !';
      g.font = `700 50px ${FONT}`;
      const w = g.measureText(label).width + 44;
      const h = 70;
      const y = 22;
      g.fillStyle = 'rgba(0,0,0,0.25)';
      roundRect(g, cx - w / 2, y + 6, w, h, h / 2);
      g.fill();
      g.fillStyle = '#ffd166';
      roundRect(g, cx - w / 2, y, w, h, h / 2);
      g.fill();
      g.fillStyle = '#2b2d42';
      g.fillText(label, cx, y + h / 2 + 2);
    }
  };
  draw();
  const t = tex(c);
  whenFontsReady(() => {
    draw();
    t.needsUpdate = true;
  });
  return t;
}

function roundRect(g: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  g.beginPath();
  g.moveTo(x + r, y);
  g.arcTo(x + w, y, x + w, y + h, r);
  g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r);
  g.arcTo(x, y, x + w, y, r);
  g.closePath();
}
