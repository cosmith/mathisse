import { factsOfTable, FACT_BY_ID, type Fact, type Op } from './facts';
import { retrievability } from './fsrs';
import { dueFacts, unlockedTables } from './progress';
import { isAdult, type Profile } from './store';

export const NEW_PER_SESSION = 6;
/** Adults see many new facts per game, without the answer shown first. */
export const NEW_PER_SESSION_ADULT = 20;

export interface SessionState {
  served: number;
  newIntroduced: number;
  introduced: Set<string>;
  relearn: { id: string; readyAt: number; learn: boolean }[];
  recent: string[];
}

export function newSession(): SessionState {
  return { served: 0, newIntroduced: 0, introduced: new Set(), relearn: [], recent: [] };
}

export interface Pick {
  fact: Fact;
  /** learn = first encounter: the answer is shown so the child can memorise it */
  learn: boolean;
}

/** Answers on screen must not be prefixes of each other (typing "2" must not pop the bubble for "24"). */
function compatible(answer: number, onScreen: number[]) {
  const a = String(answer);
  return onScreen.every((o) => {
    const b = String(o);
    return !a.startsWith(b) && !b.startsWith(a);
  });
}

const rand = <T,>(arr: T[], n = arr.length) => arr[Math.floor(Math.random() * Math.min(n, arr.length))];

export function pickNext(
  p: Profile,
  ops: Op[],
  st: SessionState,
  exclude: Set<string>,
  onScreen: number[],
  now: number,
): Pick | null {
  const ok = (f: Fact) => !exclude.has(f.id) && compatible(f.answer, onScreen);
  const notRecent = (f: Fact) => !st.recent.includes(f.id);

  // 1. Facts failed (or just introduced) earlier in this session come back quickly.
  const ready = st.relearn.find((r) => r.readyAt <= st.served && ok(FACT_BY_ID.get(r.id)!));
  if (ready) {
    st.relearn = st.relearn.filter((r) => r !== ready);
    return { fact: FACT_BY_ID.get(ready.id)!, learn: ready.learn };
  }

  const pending = new Set(st.relearn.map((r) => r.id));
  const pool: Fact[] = [];
  for (const op of ops) for (const n of unlockedTables(p, op)) pool.push(...factsOfTable(op, n));
  const poolIds = new Set(pool.map((f) => f.id));

  // 2. Due reviews (FSRS), weakest first.
  const due = dueFacts(p, ops, now).filter((f) => ok(f) && notRecent(f) && !pending.has(f.id));
  // 3. New facts from unlocked tables, in order.
  const fresh = pool.filter((f) => !p.cards[f.id] && !st.introduced.has(f.id) && ok(f));
  const adult = isAdult(p);
  const canNew = st.newIntroduced < (adult ? NEW_PER_SESSION_ADULT : NEW_PER_SESSION) && fresh.length > 0;

  if (due.length && (!canNew || Math.random() < 0.65)) return { fact: rand(due, 3), learn: false };
  if (canNew) {
    // Adults: any table, not the easy ones first.
    const f = rand(fresh, adult ? fresh.length : 2);
    st.newIntroduced++;
    st.introduced.add(f.id);
    return { fact: f, learn: !adult };
  }

  // 4. Nothing due: practise the least solid known facts.
  const seen = pool
    .filter((f) => p.cards[f.id] && ok(f) && notRecent(f) && !pending.has(f.id) && poolIds.has(f.id))
    .sort((a, b) => retrievability(p.cards[a.id], now) - retrievability(p.cards[b.id], now));
  if (seen.length) return { fact: rand(seen, 6), learn: false };

  const any = pool.filter(ok);
  if (!any.length) return null;
  const f = rand(any);
  return { fact: f, learn: !adult && !p.cards[f.id] };
}
