export type Op = 'add' | 'mul' | 'div';

export const OPS: Op[] = ['add', 'mul', 'div'];

export const OP_INFO: Record<Op, { label: string; symbol: string; hard?: boolean }> = {
  add: { label: 'Addition', symbol: '+' },
  mul: { label: 'Multiplication', symbol: '×' },
  div: { label: 'Division', symbol: '÷', hard: true },
};

/** Order in which tables unlock: easiest first. */
export const TABLE_ORDER = [1, 2, 10, 5, 3, 4, 9, 6, 7, 8];

export interface Fact {
  id: string;
  op: Op;
  table: number;
  k: number;
  text: string;
  answer: number;
}

function make(op: Op, n: number, k: number): Fact {
  if (op === 'add') return { id: `add:${n}:${k}`, op, table: n, k, text: `${n} + ${k}`, answer: n + k };
  if (op === 'mul') return { id: `mul:${n}:${k}`, op, table: n, k, text: `${n} × ${k}`, answer: n * k };
  return { id: `div:${n}:${k}`, op, table: n, k, text: `${n * k} ÷ ${n}`, answer: k };
}

export const ALL_FACTS: Record<Op, Fact[]> = { add: [], mul: [], div: [] };
export const FACT_BY_ID = new Map<string, Fact>();

for (const op of OPS) {
  for (const n of TABLE_ORDER) {
    for (let k = 1; k <= 10; k++) {
      const f = make(op, n, k);
      ALL_FACTS[op].push(f);
      FACT_BY_ID.set(f.id, f);
    }
  }
}

export function factsOfTable(op: Op, n: number): Fact[] {
  return ALL_FACTS[op].filter((f) => f.table === n);
}

export function tableLabel(op: Op, n: number): string {
  if (op === 'div') return `÷ ${n}`;
  return `${OP_INFO[op].symbol} ${n}`;
}
