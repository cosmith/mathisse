import type { Op } from './facts';
import type { CardState } from './fsrs';

export interface Avatar {
  color: string;
  head: string | null;
  face: string | null;
  hand?: string | null;
  back?: string | null;
  pet?: string | null;
}

export interface Profile {
  id: string;
  name: string;
  /** Used to tune game speed. Asked once when missing. */
  age?: number;
  /** Adaptive speed level 0..1, see difficulty.ts */
  skill?: number;
  avatar: Avatar;
  ops: Record<Op, boolean>;
  cards: Record<string, CardState>;
  coins: number;
  /** Old second currency, turned into coins (see migrate). */
  stars?: number;
  /** Coins given for the old stars, shown once on the home screen. */
  starBonus?: number;
  bricks: number;
  owned: string[];
  house: number; // number of house stages built
  totalCorrect: number;
  /** Active game time today, see daily.ts */
  daily?: {
    day: string;
    ms: number;
    games?: number;
    /** Games a parent added for today. */
    extra?: number;
    /** Active time left in a game the child left midway (resumed next time). */
    left?: number;
  };
  createdAt: number;
}

export type Theme = 'sea' | 'space' | 'sky' | 'volcano' | 'arctic';

const THEME_IDS: Theme[] = ['sea', 'space', 'sky', 'volcano', 'arctic'];

export interface AppData {
  version: 1;
  /** Data migrations applied, see migrate(). */
  rev?: number;
  profiles: Profile[];
  muted: boolean;
  theme: Theme;
}

const REV = 2;

const KEY = 'mathisse:v1';

export const COLORS = ['#ff8fab', '#ffb703', '#6ec6ff', '#90be6d', '#c77dff', '#ff6b6b', '#4cc9f0', '#f4a261'];

/** "Adulte" in the age picker: a harder game with every table open from the start. */
export const ADULT_AGE = 18;

export const AGES = [5, 6, 7, 8, 9, 10, 11, 12, ADULT_AGE];

export const isAdult = (p: Pick<Profile, 'age'>) => (p.age ?? 0) >= ADULT_AGE;

export const ageLabel = (a: number) => (a >= ADULT_AGE ? 'Adulte' : a === 12 ? '12+' : String(a));

export function newProfile(name: string, color: string, age?: number): Profile {
  return {
    id: Math.random().toString(36).slice(2, 10),
    name,
    age,
    avatar: { color, head: null, face: null },
    ops: { add: true, mul: true, div: false },
    cards: {},
    coins: 0,
    bricks: 0,
    owned: [],
    house: 0,
    totalCorrect: 0,
    createdAt: Date.now(),
  };
}

function defaults(): AppData {
  return {
    version: 1,
    rev: REV,
    profiles: [newProfile('Sarah', '#ff8fab'), newProfile('Augustin', '#6ec6ff')],
    muted: false,
    theme: 'sea',
  };
}

/** Copy the saved data aside before changing its shape, so nothing can be lost. */
function backup(name: string, raw: string) {
  try {
    const key = `mathisse:backup:${name}`;
    if (!localStorage.getItem(key)) localStorage.setItem(key, raw);
  } catch {
    /* ignore */
  }
}

/** Fill in anything missing without touching what is there. */
function normalize(p: Profile): Profile {
  return {
    ...p,
    avatar: { ...{ color: '#ff8fab', head: null, face: null }, ...(p.avatar ?? {}) },
    ops: p.ops ?? { add: true, mul: true, div: false },
    cards: p.cards ?? {},
    coins: Number.isFinite(p.coins) ? p.coins : 0,
    bricks: Number.isFinite(p.bricks) ? p.bricks : 0,
    owned: Array.isArray(p.owned) ? p.owned : [],
    house: Number.isFinite(p.house) ? p.house : 0,
    totalCorrect: Number.isFinite(p.totalCorrect) ? p.totalCorrect : 0,
  };
}

export const COINS_PER_STAR = 10;

function migrate(d: AppData, raw: string): AppData {
  const rev = d.rev ?? 1;
  let out = { ...d, profiles: d.profiles.map(normalize) };
  if (rev < 2) {
    // Stars are gone: each one becomes 10 coins.
    backup('rev1', raw);
    out = {
      ...out,
      profiles: out.profiles.map((p) => {
        const stars = p.stars ?? 0;
        const { stars: _old, ...rest } = p;
        void _old;
        return stars > 0 ? { ...rest, coins: rest.coins + stars * COINS_PER_STAR, starBonus: stars * COINS_PER_STAR } : rest;
      }),
    };
  }
  return { ...out, rev: REV };
}

export function loadData(): AppData {
  let raw: string | null = null;
  try {
    raw = localStorage.getItem(KEY);
    if (raw) {
      const d = JSON.parse(raw) as AppData;
      if (d && d.version === 1 && Array.isArray(d.profiles)) {
        const merged = migrate({ ...defaults(), ...d, rev: d.rev }, raw);
        if (!THEME_IDS.includes(merged.theme)) merged.theme = 'sea';
        return merged;
      }
    }
  } catch {
    /* ignore */
  }
  // Unreadable data is kept aside rather than overwritten.
  if (raw) backup(`unreadable-${Date.now()}`, raw);
  return defaults();
}

export function saveData(d: AppData) {
  try {
    localStorage.setItem(KEY, JSON.stringify(d));
  } catch {
    /* ignore */
  }
}

export function enabledOps(p: Profile): Op[] {
  return (Object.keys(p.ops) as Op[]).filter((o) => p.ops[o]);
}
