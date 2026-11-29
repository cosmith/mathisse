import type { Op } from './facts';
import type { CardState } from './fsrs';

export interface Avatar {
  color: string;
  head: string | null;
  face: string | null;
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
  stars: number;
  bricks: number;
  owned: string[];
  house: number; // number of house stages built
  totalCorrect: number;
  /** Active game time today, see daily.ts */
  daily?: { day: string; ms: number };
  createdAt: number;
}

export type Theme = 'sea' | 'space' | 'sky' | 'volcano' | 'arctic';

const THEME_IDS: Theme[] = ['sea', 'space', 'sky', 'volcano', 'arctic'];

export interface AppData {
  version: 1;
  profiles: Profile[];
  muted: boolean;
  theme: Theme;
}

const KEY = 'mathisse:v1';

export const COLORS = ['#ff8fab', '#ffb703', '#6ec6ff', '#90be6d', '#c77dff', '#ff6b6b', '#4cc9f0', '#f4a261'];

export const AGES = [5, 6, 7, 8, 9, 10, 11, 12];

export function newProfile(name: string, color: string, age?: number): Profile {
  return {
    id: Math.random().toString(36).slice(2, 10),
    name,
    age,
    avatar: { color, head: null, face: null },
    ops: { add: true, mul: true, div: false },
    cards: {},
    coins: 0,
    stars: 0,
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
    profiles: [newProfile('Sarah', '#ff8fab'), newProfile('Augustin', '#6ec6ff')],
    muted: false,
    theme: 'sea',
  };
}

export function loadData(): AppData {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) {
      const d = JSON.parse(raw) as AppData;
      if (d && d.version === 1 && Array.isArray(d.profiles)) {
        const merged = { ...defaults(), ...d };
        if (!THEME_IDS.includes(merged.theme)) merged.theme = 'sea';
        return merged;
      }
    }
  } catch {
    /* ignore */
  }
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
