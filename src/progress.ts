import { ALL_FACTS, factsOfTable, TABLE_ORDER, type Fact, type Op } from './facts';
import { level, retrievability, type Level } from './fsrs';
import { isAdult, type Profile } from './store';

export const UNLOCK_RATIO = 0.8;

export function tableStats(p: Profile, op: Op, n: number) {
  const counts: Record<Level, number> = { 0: 0, 1: 0, 2: 0, 3: 0 };
  for (const f of factsOfTable(op, n)) counts[level(p.cards[f.id])]++;
  const known = counts[2] + counts[3];
  return { counts, known, mastered: counts[3], total: 10 };
}

/** Tables unlock in TABLE_ORDER; the next one opens when 80% of the current is known. */
export function unlockedTables(p: Profile, op: Op): number[] {
  // Adult mode: everything is open from the start.
  if (isAdult(p)) return [...TABLE_ORDER];
  const out: number[] = [];
  for (const n of TABLE_ORDER) {
    out.push(n);
    if (tableStats(p, op, n).known / 10 < UNLOCK_RATIO) break;
  }
  return out;
}

export function opStats(p: Profile, op: Op) {
  let mastered = 0;
  let known = 0;
  for (const f of ALL_FACTS[op]) {
    const l = level(p.cards[f.id]);
    if (l === 3) mastered++;
    if (l >= 2) known++;
  }
  return { mastered, known, total: ALL_FACTS[op].length };
}

export function dueFacts(p: Profile, ops: Op[], now: number): Fact[] {
  const out: Fact[] = [];
  for (const op of ops) {
    for (const f of ALL_FACTS[op]) {
      const c = p.cards[f.id];
      if (c && c.due <= now) out.push(f);
    }
  }
  return out.sort((a, b) => retrievability(p.cards[a.id], now) - retrievability(p.cards[b.id], now));
}
