import { AGES, type AppData, type Profile } from './store';
import { DEFAULT_SKILL, GAME, SKILL_STEP, tuning } from './difficulty';
import { LEVEL_INFO, level, RETENTION, W } from './fsrs';
import { NEW_PER_SESSION } from './scheduler';
import { ALL_FACTS, OPS, TABLE_ORDER } from './facts';
import { tableStats, UNLOCK_RATIO, unlockedTables } from './progress';
import { GAME_MS, GAMES_PER_DAY } from './daily';

/*
 * Play log, kept on the device so that progress can be exported and the game tuned.
 * Each game ("session") has a summary in a small index, and its answers in a key of
 * its own: during a game only that small key is rewritten.
 */

/** One bubble answered or missed. */
export interface AnswerEvent {
  /** epoch ms */
  t: number;
  /** fact id, e.g. "mul:7:8" */
  f: string;
  out: 'pop' | 'miss';
  /** first encounter: the answer was shown */
  learn: boolean;
  /** first time this fact was ever tested */
  first: boolean;
  /** FSRS grade given (1 again, 2 hard, 3 good, 4 easy), null for learn bubbles */
  g: number | null;
  /** ms since the bubble appeared, or since the previous answer if that came later */
  rt: number;
  /** ms since the bubble appeared */
  age: number;
  /** ms the bubble needed to reach the top */
  rise: number;
  /** a wrong answer was typed while it was alone on screen */
  err: boolean;
  /** bubbles on screen when answered (this one included) */
  up: number;
  /** adaptive speed level (0..1) when it was spawned */
  sk: number;
  /** level before / after: 0 never seen, 1 learning, 2 known, 3 mastered */
  l0: number;
  l1: number;
}

/** A typed answer that matched nothing on screen. */
export interface WrongEvent {
  t: number;
  typed: string;
  /** facts on screen at that moment */
  on: string[];
}

export interface SessionSummary {
  id: string;
  /** profile id */
  p: string;
  start: number;
  end: number;
  /** active play time (pauses excluded) */
  activeMs: number;
  ops: string[];
  theme: string;
  age: number | null;
  skill0: number;
  skill1: number;
  served: number;
  pops: number;
  misses: number;
  wrongs: number;
  reason: 'done' | 'timeup' | 'quit';
}

const INDEX = 'mathisse:log:index';
const CHUNK = 'mathisse:log:s:';
const MAX_SESSIONS = 600;

function read<T>(key: string, fallback: T): T {
  try {
    const raw = localStorage.getItem(key);
    return raw ? (JSON.parse(raw) as T) : fallback;
  } catch {
    return fallback;
  }
}

function write(key: string, value: unknown): boolean {
  try {
    localStorage.setItem(key, JSON.stringify(value));
    return true;
  } catch {
    return false;
  }
}

function loadIndex(): SessionSummary[] {
  const idx = read<SessionSummary[]>(INDEX, []);
  return Array.isArray(idx) ? idx : [];
}

/** Drop the oldest games to stay within the cap (or when storage is full). */
function trim(idx: SessionSummary[], keep: number) {
  while (idx.length > keep) {
    const old = idx.shift()!;
    try {
      localStorage.removeItem(CHUNK + old.id);
    } catch {
      /* ignore */
    }
  }
}

export class SessionLog {
  readonly summary: SessionSummary;
  private answers: AnswerEvent[] = [];
  private wrongs: WrongEvent[] = [];
  private timer = 0;

  constructor(p: Profile, ops: string[], theme: string, skill0: number) {
    const now = Date.now();
    this.summary = {
      id: `${now.toString(36)}-${Math.random().toString(36).slice(2, 6)}`,
      p: p.id,
      start: now,
      end: now,
      activeMs: 0,
      ops,
      theme,
      age: p.age ?? null,
      skill0,
      skill1: skill0,
      served: 0,
      pops: 0,
      misses: 0,
      wrongs: 0,
      reason: 'quit',
    };
  }

  answer(e: AnswerEvent) {
    this.answers.push(e);
    if (e.out === 'pop') this.summary.pops++;
    else this.summary.misses++;
    this.later();
  }

  wrong(e: WrongEvent) {
    this.wrongs.push(e);
    this.summary.wrongs++;
    this.later();
  }

  /** Update the summary and save. Safe to call several times (last call wins). */
  end(fields: Partial<SessionSummary>) {
    Object.assign(this.summary, fields, { end: Date.now() });
    this.flush();
  }

  private later() {
    if (this.timer) return;
    this.timer = window.setTimeout(() => this.flush(), 5000);
  }

  flush() {
    window.clearTimeout(this.timer);
    this.timer = 0;
    if (!this.answers.length && !this.wrongs.length) return;
    const idx = loadIndex().filter((s) => s.id !== this.summary.id);
    idx.push({ ...this.summary, end: Date.now() });
    trim(idx, MAX_SESSIONS);
    let ok = write(CHUNK + this.summary.id, { a: this.answers, w: this.wrongs }) && write(INDEX, idx);
    // Storage full: forget the oldest games until it fits.
    while (!ok && idx.length > 1) {
      trim(idx, Math.floor(idx.length * 0.75));
      ok = write(CHUNK + this.summary.id, { a: this.answers, w: this.wrongs }) && write(INDEX, idx);
    }
  }
}

export function logStats() {
  const idx = loadIndex();
  return { sessions: idx.length, answers: idx.reduce((n, s) => n + s.pops + s.misses, 0), since: idx[0]?.start ?? null };
}

function profileSummary(p: Profile) {
  const out: Record<string, unknown> = {};
  for (const op of OPS) {
    let known = 0;
    let mastered = 0;
    for (const f of ALL_FACTS[op]) {
      const l = level(p.cards[f.id]);
      if (l >= 2) known++;
      if (l === 3) mastered++;
    }
    out[op] = {
      enabled: p.ops[op],
      known,
      mastered,
      unlockedTables: unlockedTables(p, op),
      tables: Object.fromEntries(TABLE_ORDER.map((n) => [n, tableStats(p, op, n).counts])),
    };
  }
  return out;
}

/** Everything needed to look at how the children play and learn. */
export function buildExport(data: AppData) {
  const sessions = loadIndex();
  const answers: (AnswerEvent & { s: string; p: string })[] = [];
  const wrongs: (WrongEvent & { s: string; p: string })[] = [];
  for (const s of sessions) {
    const c = read<{ a: AnswerEvent[]; w: WrongEvent[] }>(CHUNK + s.id, { a: [], w: [] });
    for (const a of c.a ?? []) answers.push({ s: s.id, p: s.p, ...a });
    for (const w of c.w ?? []) wrongs.push({ s: s.id, p: s.p, ...w });
  }
  return {
    app: 'mathisse',
    format: 2,
    dataRev: data.rev ?? 1,
    exportedAt: new Date().toISOString(),
    build: __BUILD__,
    device: { userAgent: navigator.userAgent, screen: [screen.width, screen.height], dpr: window.devicePixelRatio },
    config: {
      gamesPerDay: GAMES_PER_DAY,
      gameMs: GAME_MS,
      game: GAME,
      skillStep: SKILL_STEP,
      defaultSkill: DEFAULT_SKILL,
      tuningByAge: Object.fromEntries(AGES.map((a) => [a, tuning(a)])),
      newPerSession: NEW_PER_SESSION,
      unlockRatio: UNLOCK_RATIO,
      tableOrder: TABLE_ORDER,
      fsrs: { w: W, retention: RETENTION },
      levels: Object.fromEntries(Object.entries(LEVEL_INFO).map(([k, v]) => [k, v.label])),
    },
    profiles: data.profiles.map((p) => ({
      id: p.id,
      name: p.name,
      age: p.age ?? null,
      skill: p.skill ?? null,
      ops: p.ops,
      coins: p.coins,
      bricks: p.bricks,
      house: p.house,
      totalCorrect: p.totalCorrect,
      createdAt: p.createdAt,
      daily: p.daily ?? null,
      summary: profileSummary(p),
      cards: p.cards,
    })),
    sessions,
    answers,
    wrongs,
  };
}
