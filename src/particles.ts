/**
 * Lightweight particle system for the bubble bursts.
 * Every shape is drawn once into a small offscreen canvas ("sprite") and then
 * stamped with drawImage, which is much cheaper on phones than building paths,
 * gradients and strokes for every particle on every frame.
 */

type Kind = 0 | 1 | 2 | 3; // 0 mini-bubble, 1 drop, 2 spark, 3 text

interface P {
  x: number;
  y: number;
  vx: number;
  vy: number;
  size: number;
  life: number;
  max: number;
  kind: Kind;
  sprite: HTMLCanvasElement;
}

const MAX_PARTICLES = 140;
const SPRITE = 32;

function makeCanvas(w: number, h: number) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}

let bubbleSprite: HTMLCanvasElement | null = null;
const dropSprites = new Map<number, HTMLCanvasElement>();
let sparkSprite: HTMLCanvasElement | null = null;
const textSprites = new Map<string, HTMLCanvasElement>();

function getBubbleSprite() {
  if (bubbleSprite) return bubbleSprite;
  const c = makeCanvas(SPRITE, SPRITE);
  const g = c.getContext('2d')!;
  const r = SPRITE / 2 - 2;
  g.beginPath();
  g.arc(SPRITE / 2, SPRITE / 2, r, 0, Math.PI * 2);
  g.fillStyle = 'rgba(255,255,255,.18)';
  g.fill();
  g.lineWidth = 2.5;
  g.strokeStyle = 'rgba(255,255,255,.95)';
  g.stroke();
  g.beginPath();
  g.arc(SPRITE / 2 - r * 0.35, SPRITE / 2 - r * 0.35, r * 0.28, 0, Math.PI * 2);
  g.fillStyle = '#fff';
  g.fill();
  bubbleSprite = c;
  return c;
}

function getDropSprite(hue: number) {
  let c = dropSprites.get(hue);
  if (c) return c;
  c = makeCanvas(16, 16);
  const g = c.getContext('2d')!;
  g.beginPath();
  g.arc(8, 8, 7, 0, Math.PI * 2);
  g.fillStyle = `hsl(${hue},90%,68%)`;
  g.fill();
  g.beginPath();
  g.arc(6, 6, 2, 0, Math.PI * 2);
  g.fillStyle = 'rgba(255,255,255,.8)';
  g.fill();
  dropSprites.set(hue, c);
  return c;
}

function getSparkSprite() {
  if (sparkSprite) return sparkSprite;
  const c = makeCanvas(12, 12);
  const g = c.getContext('2d')!;
  const grad = g.createRadialGradient(6, 6, 0, 6, 6, 6);
  grad.addColorStop(0, 'rgba(255,255,220,1)');
  grad.addColorStop(1, 'rgba(255,240,150,0)');
  g.fillStyle = grad;
  g.fillRect(0, 0, 12, 12);
  sparkSprite = c;
  return c;
}

function getTextSprite(text: string) {
  let c = textSprites.get(text);
  if (c) return c;
  c = makeCanvas(160, 56);
  const g = c.getContext('2d')!;
  g.font = "700 34px Fredoka, 'Arial Rounded MT Bold', sans-serif";
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.lineWidth = 6;
  g.strokeStyle = 'rgba(0,0,0,.25)';
  g.strokeText(text, 80, 30);
  g.fillStyle = '#fff';
  g.fillText(text, 80, 28);
  textSprites.set(text, c);
  return c;
}

export class Particles {
  private list: P[] = [];
  private ctx: CanvasRenderingContext2D | null = null;
  private w = 0;
  private h = 0;
  private dirty = false;

  attach(canvas: HTMLCanvasElement, w: number, h: number) {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(w * dpr);
    canvas.height = Math.round(h * dpr);
    this.ctx = canvas.getContext('2d');
    this.ctx?.setTransform(dpr, 0, 0, dpr, 0, 0);
    this.w = w;
    this.h = h;
  }

  private push(p: P) {
    if (this.list.length >= MAX_PARTICLES) this.list.shift();
    this.list.push(p);
  }

  burst(cx: number, cy: number, radius: number, hue: number) {
    const bubble = getBubbleSprite();
    const drop = getDropSprite(hue);
    const spark = getSparkSprite();
    for (let i = 0; i < 16; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 1.5 + Math.random() * 4.5;
      this.push({
        x: cx + Math.cos(a) * radius * 0.6,
        y: cy + Math.sin(a) * radius * 0.6,
        vx: Math.cos(a) * sp,
        vy: Math.sin(a) * sp - 1,
        size: 8 + Math.random() * 16,
        life: 0,
        max: 38 + Math.random() * 26,
        kind: 0,
        sprite: bubble,
      });
    }
    for (let i = 0; i < 9; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 3 + Math.random() * 5;
      this.push({ x: cx, y: cy, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 2, size: 6 + Math.random() * 6, life: 0, max: 34, kind: 1, sprite: drop });
    }
    for (let i = 0; i < 6; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 4 + Math.random() * 4;
      this.push({ x: cx, y: cy, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, size: 12, life: 0, max: 20, kind: 2, sprite: spark });
    }
  }

  text(cx: number, cy: number, text: string) {
    this.push({ x: cx, y: cy, vx: 0, vy: -1.6, size: 110, life: 0, max: 55, kind: 3, sprite: getTextSprite(text) });
  }

  /** dt is in "60fps frames" so motion is the same on 60Hz and 120Hz screens. */
  step(dt: number) {
    const g = this.ctx;
    if (!g) return;
    if (!this.list.length) {
      if (this.dirty) {
        g.clearRect(0, 0, this.w, this.h);
        this.dirty = false;
      }
      return;
    }
    g.clearRect(0, 0, this.w, this.h);
    this.dirty = true;
    const damp = Math.pow(0.95, dt);
    let n = 0;
    for (let i = 0; i < this.list.length; i++) {
      const p = this.list[i];
      p.life += dt;
      if (p.life >= p.max) continue;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= damp;
      if (p.kind === 0) p.vy = p.vy * damp - 0.06 * dt;
      else if (p.kind !== 3) p.vy += 0.25 * dt;
      g.globalAlpha = 1 - p.life / p.max;
      const s = p.size;
      if (p.kind === 3) g.drawImage(p.sprite, p.x - s / 2, p.y - (s * 56) / 160 / 2, s, (s * 56) / 160);
      else g.drawImage(p.sprite, p.x - s / 2, p.y - s / 2, s, s);
      this.list[n++] = p;
    }
    this.list.length = n;
    g.globalAlpha = 1;
  }
}
