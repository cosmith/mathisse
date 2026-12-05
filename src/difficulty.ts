/**
 * Game speed adapts to the child. The age sets the range (how slow / how fast bubbles
 * can be and how many at once); a skill level between 0 and 1 moves within that range:
 * it goes up with quick right answers and down after misses or mistakes.
 * The skill is saved, so the next game starts close to where the last one ended.
 *
 * Calibrated on the first export (December 2026, 265 answers):
 * - 6 years old: about one answer every 4.4 s, 1 to 2 bubbles. Fine, kept as is.
 * - 8 years old: skill hit the top in the second game and stayed there, with 3 bubbles
 *   rising in 9 s and an answer every 2.1 s. Most typing mistakes came with 2 or 3
 *   bubbles on screen, and games ended in a collapse. Much too fast: ages 7 and 8 now
 *   share the 6-year-old range, at most 2 bubbles, and the skill moves more slowly.
 */
export interface AgeTuning {
  slowMs: number; // rise time at skill 0
  fastMs: number; // rise time at skill 1
  minBubbles: number;
  maxBubbles: number;
  /** Pause before the next bubble, when it differs from GAME.spawnGapMs. */
  gapMs?: number;
}

export function tuning(age: number): AgeTuning {
  // Adult mode: much faster bubbles, two at once from the start, up to four, short pauses.
  if (age >= 18) return { slowMs: 9000, fastMs: 5000, minBubbles: 2, maxBubbles: 4, gapMs: 900 };
  if (age <= 5) return { slowMs: 21000, fastMs: 14000, minBubbles: 1, maxBubbles: 2 };
  if (age <= 8) return { slowMs: 18000, fastMs: 11500, minBubbles: 1, maxBubbles: 2 };
  if (age <= 10) return { slowMs: 16500, fastMs: 10500, minBubbles: 1, maxBubbles: 3 };
  return { slowMs: 15000, fastMs: 9000, minBubbles: 1, maxBubbles: 3 };
}

export const DEFAULT_SKILL = 0.3;

export const clamp01 = (x: number) => Math.min(1, Math.max(0, x));

/** Next game starts a little below where the last one ended (warm-up). */
export const startSkill = (saved: number | undefined) => clamp01((saved ?? DEFAULT_SKILL) - 0.1);

export function riseDuration(t: AgeTuning, skill: number, learn: boolean): number {
  const ms = t.slowMs + (t.fastMs - t.slowMs) * skill;
  return learn ? ms * 1.3 : ms;
}

/** Extra bubbles only come late: the 2nd from skill 0.6, a 3rd (if allowed) from 0.85. */
const EXTRA_AT = [0.6, 0.85];

export function bubblesOnScreen(t: AgeTuning, skill: number, served: number): number {
  if (served < 2) return 1; // always a gentle first bubble or two
  const span = t.maxBubbles - t.minBubbles;
  let extra = 0;
  for (let i = 0; i < span; i++) if (skill >= EXTRA_AT[Math.min(i, EXTRA_AT.length - 1)]) extra++;
  return t.minBubbles + extra;
}

export const SKILL_STEP = {
  fast: 0.03,
  good: 0.015,
  slow: -0.01,
  wrong: -0.04,
  miss: -0.1,
};

/** Game constants, also written into the progress export. */
export const GAME = {
  /** Most bubbles in one game: high enough that the clock (GAME_MS) is what ends it. */
  sessionSize: 60,
  extraForRelearn: 6,
  /** Pause before the next bubble, so the game never feels like a stream. */
  spawnGapMs: 2200,
  /** Answer time thresholds for the FSRS grade: Easy below fastMs, Good below goodMs, Hard above. */
  gradeFastMs: 4000,
  gradeGoodMs: 9000,
};

/**
 * Time used for the grade. With one bubble it is the time since it appeared. With several,
 * the child may have been busy with another one, so we take the middle between the time
 * since the previous answer and the time since it appeared (the export showed that the
 * first alone gave far too many "easy" grades).
 */
export function gradeTime(sincePrevious: number, sinceSpawn: number) {
  return (sincePrevious + sinceSpawn) / 2;
}
