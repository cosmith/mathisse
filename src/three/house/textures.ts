import { CanvasTexture, RepeatWrapping, SRGBColorSpace } from 'three';

/** Hand-drawn looking textures for the house, painted into canvases at runtime. */

function make(w: number, h: number, draw: (g: CanvasRenderingContext2D) => void, repeat: [number, number] = [1, 1]) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  draw(c.getContext('2d')!);
  const t = new CanvasTexture(c);
  t.colorSpace = SRGBColorSpace;
  t.wrapS = t.wrapT = RepeatWrapping;
  t.repeat.set(...repeat);
  t.anisotropy = 8;
  return t;
}

function seeded(seed: number) {
  let s = seed;
  return () => ((s = (s * 16807) % 2147483647) / 2147483647);
}

export function brickTexture(repeat: [number, number]) {
  return make(
    256,
    256,
    (g) => {
      const r = seeded(5);
      g.fillStyle = '#ead6b6';
      g.fillRect(0, 0, 256, 256);
      const rows = 8;
      const h = 256 / rows;
      for (let y = 0; y < rows; y++) {
        const off = y % 2 ? 32 : 0;
        for (let x = -1; x < 5; x++) {
          const l = 40 + r() * 14;
          g.fillStyle = `hsl(${22 + r() * 8}, ${68 + r() * 12}%, ${58 + r() * 8}%)`;
          const bx = x * 64 + off + 3;
          g.beginPath();
          g.roundRect(bx, y * h + 3, 58, h - 6, 4);
          g.fill();
          g.fillStyle = 'rgba(255,255,255,0.18)';
          g.fillRect(bx + 4, y * h + 5, l * 0.6, 3);
        }
      }
    },
    repeat,
  );
}

export function roofTexture(repeat: [number, number]) {
  return make(
    256,
    256,
    (g) => {
      g.fillStyle = '#b8323d';
      g.fillRect(0, 0, 256, 256);
      const rows = 8;
      const h = 256 / rows;
      for (let y = 0; y < rows; y++) {
        const off = y % 2 ? 16 : 0;
        for (let x = -1; x < 9; x++) {
          const cx = x * 32 + off + 16;
          const grad = g.createLinearGradient(0, y * h, 0, y * h + h);
          grad.addColorStop(0, '#f05a62');
          grad.addColorStop(1, '#d43d48');
          g.fillStyle = grad;
          g.beginPath();
          g.moveTo(cx - 15, y * h);
          g.lineTo(cx - 15, y * h + h * 0.55);
          g.arc(cx, y * h + h * 0.55, 15, Math.PI, 0, true);
          g.lineTo(cx + 15, y * h);
          g.fill();
          g.strokeStyle = 'rgba(120,20,30,0.35)';
          g.lineWidth = 2;
          g.stroke();
        }
      }
    },
    repeat,
  );
}

export function woodTexture() {
  return make(128, 256, (g) => {
    const r = seeded(9);
    for (let i = 0; i < 4; i++) {
      g.fillStyle = `hsl(${26 + r() * 6}, ${50 + r() * 10}%, ${34 + r() * 8}%)`;
      g.fillRect(i * 32, 0, 32, 256);
      g.strokeStyle = 'rgba(0,0,0,0.25)';
      g.lineWidth = 2;
      g.strokeRect(i * 32, 0, 32, 256);
      g.strokeStyle = 'rgba(255,255,255,0.08)';
      for (let k = 0; k < 6; k++) {
        g.beginPath();
        const x = i * 32 + 4 + r() * 24;
        g.moveTo(x, 0);
        g.bezierCurveTo(x + 4, 80, x - 4, 160, x + 2, 256);
        g.stroke();
      }
    }
  });
}

export function stoneTexture(repeat: [number, number]) {
  return make(
    256,
    128,
    (g) => {
      const r = seeded(13);
      g.fillStyle = '#8a8f9c';
      g.fillRect(0, 0, 256, 128);
      for (let y = 0; y < 2; y++) {
        let x = y ? -20 : 0;
        while (x < 256) {
          const w = 40 + r() * 40;
          g.fillStyle = `hsl(220, ${6 + r() * 8}%, ${62 + r() * 12}%)`;
          g.beginPath();
          g.roundRect(x + 3, y * 64 + 3, w - 6, 58, 10);
          g.fill();
          x += w;
        }
      }
    },
    repeat,
  );
}
