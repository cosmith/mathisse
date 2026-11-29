/**
 * Small FSRS-4.5 implementation (Free Spaced Repetition Scheduler).
 * Each fact has a memory state: stability S (days until recall drops to 90%)
 * and difficulty D (1..10). Every answer is turned into a grade:
 *   1 = Again (wrong / missed), 2 = Hard (slow), 3 = Good, 4 = Easy (fast).
 */
export type Grade = 1 | 2 | 3 | 4;

export interface CardState {
  s: number; // stability, days
  d: number; // difficulty 1..10
  reps: number;
  lapses: number;
  last: number; // ms timestamp of last review
  due: number; // ms timestamp
}

export const W = [
  0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246,
  1.587, 0.2272, 2.8755,
];
const DECAY = -0.5;
const FACTOR = 19 / 81;
export const RETENTION = 0.9;
const DAY = 86_400_000;
const RELEARN_DELAY = 10 * 60_000;

const clampD = (d: number) => Math.min(10, Math.max(1, d));
const initD = (g: Grade) => clampD(W[4] - (g - 3) * W[5]);

export function retrievability(c: CardState, now: number): number {
  const t = Math.max(0, (now - c.last) / DAY);
  return Math.pow(1 + (FACTOR * t) / c.s, DECAY);
}

function intervalDays(s: number): number {
  return (s / FACTOR) * (Math.pow(RETENTION, 1 / DECAY) - 1);
}

export function review(c: CardState | undefined, g: Grade, now: number): CardState {
  if (!c) {
    const s = W[g - 1];
    return {
      s,
      d: initD(g),
      reps: 1,
      lapses: g === 1 ? 1 : 0,
      last: now,
      due: g === 1 ? now + RELEARN_DELAY : now + intervalDays(s) * DAY,
    };
  }
  const r = retrievability(c, now);
  const d = clampD(W[7] * initD(4) + (1 - W[7]) * (c.d - W[6] * (g - 3)));
  let s: number;
  if (g === 1) {
    s = W[11] * Math.pow(c.d, -W[12]) * (Math.pow(c.s + 1, W[13]) - 1) * Math.exp(W[14] * (1 - r));
    s = Math.min(s, c.s);
  } else {
    const hard = g === 2 ? W[15] : 1;
    const easy = g === 4 ? W[16] : 1;
    s = c.s * (1 + Math.exp(W[8]) * (11 - c.d) * Math.pow(c.s, -W[9]) * (Math.exp(W[10] * (1 - r)) - 1) * hard * easy);
  }
  s = Math.max(0.1, s);
  return {
    s,
    d,
    reps: c.reps + 1,
    lapses: c.lapses + (g === 1 ? 1 : 0),
    last: now,
    due: g === 1 ? now + RELEARN_DELAY : now + intervalDays(s) * DAY,
  };
}

/** 0 = jamais vu, 1 = en apprentissage, 2 = connu, 3 = maîtrisé */
export type Level = 0 | 1 | 2 | 3;

export function level(c: CardState | undefined): Level {
  if (!c) return 0;
  if (c.s < 1.5) return 1;
  if (c.s < 10 || c.reps < 2) return 2;
  return 3;
}

export const LEVEL_INFO: Record<Level, { label: string; color: string }> = {
  0: { label: 'Pas encore vu', color: '#d9dde6' },
  1: { label: 'En apprentissage', color: '#ffb347' },
  2: { label: 'Connu', color: '#6ec6ff' },
  3: { label: 'Maîtrisé', color: '#5fd38d' },
};
