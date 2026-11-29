/**
 * Game speed adapts to the child. The age sets the range (how slow / how fast bubbles
 * can be and how many at once); a skill level between 0 and 1 moves within that range:
 * it goes up with quick right answers and down after misses or mistakes.
 * The skill is saved, so the next game starts close to where the last one ended.
 */
export interface AgeTuning {
  slowMs: number; // rise time at skill 0
  fastMs: number; // rise time at skill 1
  minBubbles: number;
  maxBubbles: number;
}

export function tuning(age: number): AgeTuning {
  if (age <= 5) return { slowMs: 20000, fastMs: 13000, minBubbles: 1, maxBubbles: 2 };
  if (age === 6) return { slowMs: 18000, fastMs: 11500, minBubbles: 1, maxBubbles: 2 };
  if (age === 7) return { slowMs: 16500, fastMs: 10000, minBubbles: 1, maxBubbles: 3 };
  if (age === 8) return { slowMs: 15000, fastMs: 9000, minBubbles: 2, maxBubbles: 3 };
  if (age <= 10) return { slowMs: 13500, fastMs: 8000, minBubbles: 2, maxBubbles: 3 };
  return { slowMs: 12000, fastMs: 6500, minBubbles: 2, maxBubbles: 4 };
}

export const DEFAULT_SKILL = 0.3;

export const clamp01 = (x: number) => Math.min(1, Math.max(0, x));

/** Next game starts a little below where the last one ended (warm-up). */
export const startSkill = (saved: number | undefined) => clamp01((saved ?? DEFAULT_SKILL) - 0.08);

export function riseDuration(t: AgeTuning, skill: number, learn: boolean): number {
  const ms = t.slowMs + (t.fastMs - t.slowMs) * skill;
  return learn ? ms * 1.3 : ms;
}

export function bubblesOnScreen(t: AgeTuning, skill: number, served: number): number {
  if (served < 2) return 1; // always a gentle first bubble or two
  const span = t.maxBubbles - t.minBubbles;
  return t.minBubbles + Math.min(span, Math.floor(skill * (span + 1)));
}

export const SKILL_STEP = {
  fast: 0.05,
  good: 0.025,
  slow: 0,
  wrong: -0.05,
  miss: -0.12,
};

/** Game constants, also written into the progress export. */
export const GAME = {
  sessionSize: 20,
  extraForRelearn: 6,
  spawnGapMs: 1400,
  /** Answer time thresholds for the FSRS grade: Easy below fastMs, Good below goodMs, Hard above. */
  gradeFastMs: 4000,
  gradeGoodMs: 9000,
};
