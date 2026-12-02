import { memo, useEffect, useMemo, useRef, useState } from 'react';
import { factsOfTable, OP_INFO, TABLE_ORDER, tableLabel, type Op } from '../facts';
import { LEVEL_INFO, level, type Level } from '../fsrs';
import { opStats, tableStats, unlockedTables } from '../progress';
import { enabledOps, type Profile } from '../store';
import { Avatar } from '../components/Avatar';
import * as sfx from '../sound';

/*
 * "Mon chemin": the tables as a winding trail that climbs through the five worlds of
 * the game, from the beach (first tables) to outer space (last tables).
 * Drawn in SVG; the stops are HTML buttons placed over it.
 */

const W = 400;
const STEP = 160;
const TOP = 250;
const BOTTOM = 190;
const N = TABLE_ORDER.length;
const H = TOP + (N - 1) * STEP + BOTTOM;
const UNLOCK = 8;

const nodeY = (i: number) => H - BOTTOM - i * STEP;
const nodeX = (i: number) => 200 + 100 * Math.sin(i * 1.25 + 0.4);
const POINTS: [number, number][] = [[200, H - 30], ...TABLE_ORDER.map((_, i) => [nodeX(i), nodeY(i)] as [number, number]), [200, 118]];

/** Smooth path through points (Catmull-Rom as cubic Béziers), from point a to point b. */
function trail(a: number, b: number) {
  const P = POINTS;
  let d = `M${P[a][0].toFixed(1)} ${P[a][1].toFixed(1)}`;
  for (let i = a; i < b; i++) {
    const p0 = P[Math.max(0, i - 1)];
    const p1 = P[i];
    const p2 = P[i + 1];
    const p3 = P[Math.min(P.length - 1, i + 2)];
    const c1 = [p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6];
    const c2 = [p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6];
    d += ` C${c1[0].toFixed(1)} ${c1[1].toFixed(1)} ${c2[0].toFixed(1)} ${c2[1].toFixed(1)} ${p2[0].toFixed(1)} ${p2[1].toFixed(1)}`;
  }
  return d;
}

/** Boundary between world k and world k+1 (two tables per world). */
const band = (k: number) => (nodeY(2 * k + 1) + nodeY(2 * k + 2)) / 2;

/** Background colours from top (y = 0) to bottom (y = H). */
const SKY: [number, string][] = [
  [0, '#090420'],
  [band(3) - 140, '#241062'],
  [band(3) - 30, '#5b4bb0'],
  [band(3) + 40, '#cfe2ff'],
  [band(2) - 60, '#e9f3ff'],
  [band(2) - 10, '#ffd1a1'],
  [band(2) + 60, '#f08a4b'],
  [band(1) - 70, '#c4472f'],
  [band(1) - 10, '#ffd59e'],
  [band(1) + 40, '#b9ee8f'],
  [band(0) - 40, '#86d867'],
  [band(0) + 10, '#a4ecf7'],
  [band(0) + 70, '#5fd0f2'],
  [H, '#2fb2e6'],
];
const SKY_CSS = `linear-gradient(180deg, ${SKY.map(([y, c]) => `${c} ${((y / H) * 100).toFixed(2)}%`).join(', ')})`;

function stars(known: number, mastered: number) {
  return [known >= 4, known >= UNLOCK, mastered === 10];
}

interface Stop {
  i: number;
  n: number;
  unlocked: boolean;
  known: number;
  mastered: number;
  counts: Record<Level, number>;
}

export function PathMap({ profile, onBack }: { profile: Profile; onBack: () => void }) {
  const ops = enabledOps(profile);
  const [op, setOp] = useState<Op>(ops[0]);
  const [open, setOpen] = useState<number | null>(null);
  const unlocked = unlockedTables(profile, op);
  const total = opStats(profile, op);
  const currentRef = useRef<HTMLButtonElement>(null);

  const stops: Stop[] = TABLE_ORDER.map((n, i) => {
    const st = tableStats(profile, op, n);
    return { i, n, unlocked: unlocked.includes(n), known: st.known, mastered: st.mastered, counts: st.counts };
  });
  const lastOpen = unlocked.length - 1;
  const allDone = stops.every((s) => s.mastered === 10);
  const current = allDone ? -1 : lastOpen;

  // Show where the child is on the trail.
  useEffect(() => {
    currentRef.current?.scrollIntoView({ block: 'center' });
  }, [op]);

  const sheet = open !== null ? stops[open] : null;

  return (
    <div className="screen path-screen">
      <div className="path-head">
        <div className="path-head-row">
          <button className="link pill" onClick={onBack}>
            ← Retour
          </button>
          <h1>Mon chemin</h1>
          <div className="pill path-total" title="Calculs maîtrisés">
            🏆 {total.mastered}/{total.total}
          </div>
        </div>
        {ops.length > 1 && (
          <div className="seg">
            {ops.map((o) => (
              <button
                key={o}
                className={o === op ? 'on' : ''}
                onClick={() => {
                  sfx.tap();
                  setOp(o);
                  setOpen(null);
                }}
              >
                <span className="seg-sym">{OP_INFO[o].symbol}</span> {OP_INFO[o].label}
              </button>
            ))}
          </div>
        )}
      </div>

      <div className="trail-wrap" style={{ background: SKY_CSS }}>
        <div className="trail" style={{ aspectRatio: `${W} / ${H}` }}>
          <TrailArt litTo={allDone ? POINTS.length - 1 : lastOpen + 1} />
          {stops.map((s) => {
            const [x, y] = POINTS[s.i + 1];
            const done = s.mastered === 10;
            const isCurrent = s.i === current;
            const st = stars(s.known, s.mastered);
            return (
              <button
                key={s.n}
                ref={isCurrent ? currentRef : undefined}
                className={`pnode ${s.unlocked ? '' : 'locked'} ${done ? 'done' : ''} ${isCurrent ? 'current' : ''}`}
                style={{ left: `${(x / W) * 100}%`, top: `${(y / H) * 100}%` }}
                onClick={() => {
                  sfx.tap();
                  setOpen(s.i);
                }}
                aria-label={`Table ${tableLabel(op, s.n)}${s.unlocked ? '' : ', fermée'}`}
              >
                <ProgressRing known={s.known} mastered={s.mastered} />
                <span className="disc">{s.unlocked ? tableLabel(op, s.n) : <Lock />}</span>
                {s.unlocked && (
                  <span className="pstars">
                    {st.map((on, k) => (
                      <StarIcon key={k} on={on} />
                    ))}
                  </span>
                )}
                {isCurrent && (
                  <span className={`here ${x < 200 ? 'right' : 'left'}`}>
                    <Avatar avatar={profile.avatar} size={84} wide />
                    <span className="here-tag">Tu es ici</span>
                  </span>
                )}
              </button>
            );
          })}
          <div className={`finish ${allDone ? 'won' : ''}`} style={{ left: '50%', top: `${(POINTS[POINTS.length - 1][1] / H) * 100}%` }}>
            <Trophy />
            <span>{allDone ? 'Toutes les tables !' : 'Le trésor'}</span>
          </div>
        </div>
      </div>

      {sheet && (
        <div className="overlay sheet-overlay" onClick={() => setOpen(null)}>
          <div className="sheet" onClick={(e) => e.stopPropagation()}>
            <div className="sheet-grip" />
            <StopDetails profile={profile} op={op} stop={sheet} prev={sheet.i > 0 ? stops[sheet.i - 1] : null} />
            <button className="btn ghost" onClick={() => setOpen(null)}>
              Fermer
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

function StopDetails({ profile, op, stop, prev }: { profile: Profile; op: Op; stop: Stop; prev: Stop | null }) {
  const label = tableLabel(op, stop.n);
  if (!stop.unlocked) {
    const need = Math.max(0, UNLOCK - (prev?.known ?? 0));
    return (
      <div className="sheet-body center">
        <div className="sheet-lock">
          <Lock />
        </div>
        <h2>Table {label}</h2>
        {prev && prev.unlocked ? (
          <>
            <p>
              Elle s'ouvre quand tu connais bien <b>{UNLOCK} calculs</b> de la table {tableLabel(op, prev.n)}.
            </p>
            <div className="bar wide">
              <div className="bar-known" style={{ width: `${(Math.min(prev.known, UNLOCK) / UNLOCK) * 100}%` }} />
            </div>
            <p className="hint">
              {Math.min(prev.known, UNLOCK)} / {UNLOCK} — encore {need} !
            </p>
          </>
        ) : (
          <p>Avance sur le chemin pour l'atteindre.</p>
        )}
      </div>
    );
  }
  const st = stars(stop.known, stop.mastered);
  return (
    <div className="sheet-body">
      <div className="sheet-title">
        <span className={`sheet-badge ${stop.mastered === 10 ? 'done' : ''}`}>{label}</span>
        <div>
          <h2>Table {label}</h2>
          <div className="sheet-stars">
            {st.map((on, k) => (
              <StarIcon key={k} on={on} big />
            ))}
          </div>
        </div>
      </div>
      <p className="sheet-sub">
        {stop.known} calcul{stop.known > 1 ? 's' : ''} connu{stop.known > 1 ? 's' : ''} sur 10, dont {stop.mastered} maîtrisé{stop.mastered > 1 ? 's' : ''}.
      </p>
      <div className="ptiles">
        {factsOfTable(op, stop.n).map((f) => {
          const l = level(profile.cards[f.id]);
          return (
            <div key={f.id} className={`ptile lvl${l}`} style={{ ['--c' as string]: LEVEL_INFO[l].color }} title={LEVEL_INFO[l].label}>
              <span className="ptile-q">{f.text} =</span>
              <span className="ptile-a">{l > 0 ? f.answer : '?'}</span>
              <span className="pips">
                {[1, 2, 3].map((k) => (
                  <i key={k} className={k <= l ? 'on' : ''} />
                ))}
              </span>
            </div>
          );
        })}
      </div>
      <div className="legend">
        {([0, 1, 2, 3] as Level[]).map((l) => (
          <span key={l}>
            <i style={{ background: LEVEL_INFO[l].color }} />
            {LEVEL_INFO[l].label}
          </span>
        ))}
      </div>
      <p className="hint">⭐ 4 calculs connus · ⭐⭐ 8 connus (la table suivante s'ouvre) · ⭐⭐⭐ tout maîtrisé</p>
    </div>
  );
}

/* ------------------------------------------------------------------ small pieces */

function ProgressRing({ known, mastered }: { known: number; mastered: number }) {
  const r = 46;
  const C = 2 * Math.PI * r;
  return (
    <svg viewBox="0 0 108 108" className="pring" aria-hidden>
      <circle cx="54" cy="54" r={r} fill="none" stroke="rgba(255,255,255,.55)" strokeWidth="9" />
      <circle cx="54" cy="54" r={r} fill="none" stroke={LEVEL_INFO[2].color} strokeWidth="9" strokeDasharray={`${(known / 10) * C} ${C}`} strokeLinecap="round" transform="rotate(-90 54 54)" />
      <circle cx="54" cy="54" r={r} fill="none" stroke={LEVEL_INFO[3].color} strokeWidth="9" strokeDasharray={`${(mastered / 10) * C} ${C}`} strokeLinecap="round" transform="rotate(-90 54 54)" />
    </svg>
  );
}

const STAR = 'M12 1.8l2.9 6.2 6.8.8-5 4.6 1.3 6.7L12 16.8 6 20.1l1.3-6.7-5-4.6 6.8-.8z';

function StarIcon({ on, big }: { on: boolean; big?: boolean }) {
  const s = big ? 26 : 18;
  return (
    <svg viewBox="0 0 24 22" width={s} height={s} className={on ? 'star on' : 'star'} aria-hidden>
      <path d={STAR} />
    </svg>
  );
}

function Lock() {
  return (
    <svg viewBox="0 0 24 24" width="30" height="30" aria-hidden>
      <path d="M7 10V7.5a5 5 0 0 1 10 0V10" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" />
      <rect x="4.5" y="10" width="15" height="11" rx="3" fill="currentColor" />
      <circle cx="12" cy="15.2" r="1.7" fill="#fff" />
    </svg>
  );
}

function Trophy() {
  return (
    <svg viewBox="0 0 120 120" width="110" height="110" aria-hidden>
      <defs>
        <radialGradient id="tg" cx="40%" cy="30%" r="70%">
          <stop offset="0" stopColor="#fff7c2" />
          <stop offset=".5" stopColor="#ffd23f" />
          <stop offset="1" stopColor="#e69500" />
        </radialGradient>
      </defs>
      <circle cx="60" cy="56" r="52" fill="#ffd23f" opacity=".18" className="trophy-glow" />
      <path d="M38 24h44v14c0 18-10 30-22 30S38 56 38 38z" fill="url(#tg)" stroke="#c97f00" strokeWidth="3" />
      <path d="M38 30H24c0 14 8 20 16 21M82 30h14c0 14-8 20-16 21" fill="none" stroke="#e6a100" strokeWidth="5" strokeLinecap="round" />
      <rect x="54" y="66" width="12" height="14" fill="#e6a100" />
      <rect x="40" y="80" width="40" height="12" rx="4" fill="#8d5a34" />
      <rect x="44" y="92" width="32" height="7" rx="3" fill="#6f4426" />
      <path d={STAR} transform="translate(48 30) scale(1)" fill="#fff" opacity=".9" />
    </svg>
  );
}

/* ------------------------------------------------------------------ the illustrated map */

function seeded(seed: number) {
  let s = seed;
  return () => ((s = (s * 16807) % 2147483647) / 2147483647);
}

const TrailArt = memo(function TrailArt({ litTo }: { litTo: number }) {
  const full = useMemo(() => trail(0, POINTS.length - 1), []);
  const lit = useMemo(() => (litTo > 0 ? trail(0, litTo) : ''), [litTo]);
  const sky = useMemo(() => {
    const r = seeded(7);
    return Array.from({ length: 70 }, () => ({ x: r() * W, y: r() * (band(3) + 30), s: 0.6 + r() * 1.8, d: r() * 3 }));
  }, []);
  const flakes = useMemo(() => {
    const r = seeded(3);
    return Array.from({ length: 26 }, () => ({ x: r() * W, y: band(3) + 40 + r() * (band(2) - band(3) - 60), s: 2 + r() * 3 }));
  }, []);
  const y = nodeY;

  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="trail-art" aria-hidden>
      <defs>
        <radialGradient id="planet" cx="35%" cy="35%" r="70%">
          <stop offset="0" stopColor="#ffd9a8" />
          <stop offset="1" stopColor="#e2683c" />
        </radialGradient>
        <radialGradient id="moon" cx="35%" cy="35%" r="70%">
          <stop offset="0" stopColor="#ffffff" />
          <stop offset="1" stopColor="#b9c3e6" />
        </radialGradient>
        <linearGradient id="lava" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#ffe066" />
          <stop offset="1" stopColor="#ff4d1a" />
        </linearGradient>
        <filter id="soft" x="-20%" y="-20%" width="140%" height="140%">
          <feGaussianBlur stdDeviation="6" />
        </filter>
      </defs>

      {/* ---------- space ---------- */}
      {sky.map((s, i) => (
        <circle key={i} cx={s.x} cy={s.y} r={s.s} fill="#fff" className="twinkle" style={{ animationDelay: `${s.d}s` }} />
      ))}
      <g transform={`translate(330 ${y(8) - 30})`}>
        <circle r="34" fill="url(#planet)" />
        <ellipse rx="56" ry="12" fill="none" stroke="#ffe3b8" strokeWidth="5" transform="rotate(-18)" opacity=".85" />
        <path d="M-30 -8 Q0 -14 30 -4" stroke="#c9552f" strokeWidth="4" fill="none" opacity=".5" />
      </g>
      <g transform={`translate(300 ${y(9) + 10})`}>
        <circle r="18" fill="url(#moon)" />
        <circle cx="-5" cy="-4" r="4" fill="#a8b3d9" />
        <circle cx="6" cy="6" r="3" fill="#a8b3d9" />
      </g>
      <g transform={`translate(62 ${y(9) - 70}) rotate(30)`} className="bob">
        <path d="M0 -34 C12 -22 12 6 8 18 H-8 C-12 6 -12 -22 0 -34Z" fill="#f1f3f9" />
        <circle cy="-8" r="6" fill="#4cc9f0" stroke="#90a0c8" strokeWidth="2" />
        <path d="M-8 8 L-18 22 L-8 18Z M8 8 L18 22 L8 18Z" fill="#ef476f" />
        <path d="M-6 18 Q0 38 6 18Z" fill="#ffb703" className="flame" />
      </g>
      <g transform={`translate(330 ${y(8) + 80})`} className="bob" style={{ animationDelay: '-1.5s' }}>
        <ellipse cy="4" rx="26" ry="8" fill="#9d4edd" />
        <path d="M-12 2 A12 12 0 0 1 12 2Z" fill="#bff3ff" opacity=".85" />
        <circle cy="-2" r="4.5" fill="#7ee06a" />
      </g>

      {/* ---------- arctic ---------- */}
      <g transform={`translate(80 ${y(6) + 50})`}>
        <path d="M-90 0 L-30 -110 L30 0Z" fill="#8fb0dc" />
        <path d="M-30 -110 L-52 -70 L-42 -76 L-34 -62 L-24 -76 L-10 -68Z" fill="#fff" />
        <path d="M-20 0 L40 -80 L100 0Z" fill="#a9c6ea" />
        <path d="M40 -80 L24 -58 L34 -62 L42 -52 L50 -62 L58 -56Z" fill="#fff" />
      </g>
      <g transform={`translate(70 ${y(7) + 30})`}>
        <path d="M-34 0 A34 30 0 0 1 34 0Z" fill="#f4f9ff" stroke="#c4d8ee" strokeWidth="2" />
        <path d="M-30 -12 H30 M-22 -22 H22 M-10 -29 H10" stroke="#c4d8ee" strokeWidth="2" />
        <path d="M-10 0 A10 10 0 0 1 10 0Z" fill="#2a3a5a" />
      </g>
      <g transform={`translate(345 ${y(7) + 20})`} className="waddle">
        <ellipse cy="-18" rx="14" ry="19" fill="#1f2a48" />
        <ellipse cy="-15" rx="9" ry="14" fill="#fff" />
        <circle cx="-4" cy="-26" r="2" fill="#1f2a48" />
        <circle cx="4" cy="-26" r="2" fill="#1f2a48" />
        <path d="M-3 -22 L3 -22 L0 -18Z" fill="#ff9f1c" />
        <path d="M-8 0 h6 M2 0 h6" stroke="#ff9f1c" strokeWidth="3" strokeLinecap="round" />
        <path d="M-12 -24 Q0 -30 12 -24" stroke="#ff4d6d" strokeWidth="4" fill="none" />
      </g>
      {flakes.map((f, i) => (
        <circle key={i} cx={f.x} cy={f.y} r={f.s} fill="#fff" opacity=".85" />
      ))}

      {/* ---------- volcano ---------- */}
      <g transform={`translate(325 ${y(4) + 40})`}>
        <circle cy="-120" r="18" fill="#6b5560" opacity=".5" className="smoke" />
        <circle cx="10" cy="-145" r="24" fill="#6b5560" opacity=".35" className="smoke" style={{ animationDelay: '-1.2s' }} />
        <path d="M-80 0 L-22 -90 L22 -90 L80 0Z" fill="#5a2f2a" />
        <path d="M-22 -90 L22 -90 L16 -82 L-16 -82Z" fill="url(#lava)" />
        <ellipse cy="-92" rx="26" ry="10" fill="#ff7a1a" filter="url(#soft)" className="lava-glow" />
        <path d="M-6 -84 Q-10 -60 -20 -40 Q-24 -28 -30 -18" stroke="url(#lava)" strokeWidth="6" fill="none" strokeLinecap="round" />
        <path d="M8 -84 Q12 -64 18 -50" stroke="url(#lava)" strokeWidth="5" fill="none" strokeLinecap="round" />
      </g>
      <g transform={`translate(60 ${y(5) + 30})`}>
        <ellipse rx="40" ry="10" fill="#ff6a1a" filter="url(#soft)" className="lava-glow" />
        <ellipse rx="30" ry="7" fill="url(#lava)" />
        <path d="M-50 4 q10 -22 26 -8 q8 -14 20 0" fill="#4a2a26" />
      </g>
      <g transform={`translate(345 ${y(5) + 10})`}>
        <path d="M-22 0 C-24 -18 -10 -26 4 -24 C12 -34 26 -30 26 -20 C26 -12 18 -10 14 -12 L12 0 H6 L4 -10 H-8 L-10 0 H-16 Z" fill="#3ca35b" />
        <path d="M-22 -6 C-34 -6 -40 -14 -44 -20 C-36 -14 -30 -14 -22 -14Z" fill="#3ca35b" />
        <circle cx="18" cy="-24" r="2" fill="#13261a" />
        <path d="M-6 -24 l3 -6 l3 6 M2 -26 l3 -6 l3 6" fill="#ffd166" />
      </g>

      {/* ---------- meadow / sky ---------- */}
      <ellipse cx="350" cy={y(3) + 60} rx="120" ry="50" fill="#6cc35a" />
      <ellipse cx="40" cy={y(2) + 40} rx="110" ry="46" fill="#79cc63" />
      <Tree x={345} y={y(3) + 20} s={1.1} />
      <Tree x={300} y={y(3) + 50} s={0.8} />
      <Tree x={50} y={y(2) + 10} s={1} />
      <Cloud x={70} y={y(3) - 20} s={1} />
      <Cloud x={330} y={y(2) - 50} s={0.8} />
      <g transform={`translate(335 ${y(2) + 30})`} className="bob" style={{ animationDelay: '-0.7s' }}>
        <path d="M0 -34 C-20 -34 -22 -10 -6 4 H6 C22 -10 20 -34 0 -34Z" fill="#ff6b6b" />
        <path d="M0 -34 C-8 -34 -9 -10 -3 4 H3 C9 -10 8 -34 0 -34Z" fill="#ffe066" />
        <path d="M-5 4 L-4 12 M5 4 L4 12" stroke="#7a5230" strokeWidth="1.5" />
        <rect x="-6" y="12" width="12" height="8" rx="2" fill="#9c6b3e" />
      </g>
      {[
        [300, y(2) + 70, '#ff6b6b'],
        [318, y(2) + 76, '#ffd43b'],
        [90, y(3) + 70, '#f783ac'],
        [110, y(3) + 64, '#ffffff'],
        [26, y(2) + 60, '#b197fc'],
        [380, y(3) + 70, '#ffd43b'],
      ].map(([fx, fy, c], i) => (
        <g key={i} transform={`translate(${fx} ${fy})`}>
          <path d="M0 0 V8" stroke="#2b8a3e" strokeWidth="2" />
          <circle r="4.5" fill={c as string} />
          <circle r="1.6" fill="#ffd43b" />
        </g>
      ))}

      {/* ---------- beach & sea ---------- */}
      <ellipse cx="200" cy={H + 10} rx="420" ry="95" fill="#f6dfa4" />
      <ellipse cx="200" cy={H + 18} rx="380" ry="72" fill="#f9e8b8" />
      {[0, 1, 2].map((k) => (
        <path
          key={k}
          d={`M-410 ${y(0) + 40 + k * 26} q 25 -10 50 0` + ' t 50 0'.repeat(25)}
          stroke="#fff"
          strokeWidth="3"
          fill="none"
          opacity={0.5 - k * 0.12}
          className="wave"
          style={{ animationDelay: `${-k * 0.8}s` }}
        />
      ))}
      <g transform={`translate(70 ${y(1) + 40})`}>
        <ellipse rx="52" ry="14" fill="#f6dfa4" />
        <path d="M-2 0 C 0 -20 6 -40 14 -58" stroke="#8d5a34" strokeWidth="6" fill="none" strokeLinecap="round" />
        {[-150, -110, -60, -20, 20].map((a) => (
          <path key={a} d="M0 0 Q 18 -14 38 -2 Q 18 -6 0 0Z" fill="#2fa84f" transform={`translate(14 -58) rotate(${a + 90})`} />
        ))}
        <circle cx="12" cy="-54" r="4" fill="#7a4a2a" />
        <circle cx="18" cy="-52" r="4" fill="#7a4a2a" />
      </g>
      <g transform={`translate(340 ${y(0) + 30})`} className="bob">
        <path d="M-26 0 H26 L18 12 H-18Z" fill="#ef476f" />
        <path d="M0 -2 V-46 L24 -6Z" fill="#fff" />
        <path d="M-2 -6 V-38 L-20 -6Z" fill="#ffe066" />
      </g>
      <g transform={`translate(110 ${y(0) + 70})`} className="jump">
        <ellipse rx="12" ry="6" fill="#ff9f1c" />
        <path d="M-10 0 L-20 -7 L-20 7Z" fill="#ff9f1c" />
        <circle cx="6" cy="-1" r="1.5" fill="#222" />
      </g>
      <g transform={`translate(285 ${H - 60})`}>
        <path d="M0 -9 L2.6 -3 L9 -2.5 L4 1.6 L5.6 8 L0 4.5 L-5.6 8 L-4 1.6 L-9 -2.5 L-2.6 -3Z" fill="#ff7b54" />
      </g>
      <g transform={`translate(320 ${H - 30})`}>
        <path d="M-10 6 A10 10 0 0 1 10 6Z" fill="#ffb3c6" />
        <path d="M0 6 L-6 -2 M0 6 L0 -4 M0 6 L6 -2" stroke="#ff8fab" strokeWidth="1.5" />
      </g>
      <g transform={`translate(112 ${H - 34})`}>
        <rect x="-3" y="-44" width="6" height="44" fill="#8d5a34" />
        <path d="M-34 -58 H30 L40 -47 L30 -36 H-34Z" fill="#c98b52" stroke="#8d5a34" strokeWidth="2" />
        <text x="-2" y="-41" textAnchor="middle" className="sign-text">
          Départ
        </text>
      </g>

      {/* ---------- the trail ---------- */}
      <path d={full} stroke="rgba(40,30,20,.18)" strokeWidth="50" fill="none" strokeLinecap="round" transform="translate(0 6)" />
      <path d={full} stroke="#e7c58a" strokeWidth="48" fill="none" strokeLinecap="round" />
      <path d={full} stroke="#fff4d9" strokeWidth="38" fill="none" strokeLinecap="round" />
      <path d={full} stroke="#d9c9a4" strokeWidth="7" fill="none" strokeLinecap="round" strokeDasharray="1 20" />
      {lit && (
        <>
          <path d={lit} stroke="#ffd166" strokeWidth="38" fill="none" strokeLinecap="round" opacity=".35" />
          <path d={lit} stroke="#ffb703" strokeWidth="9" fill="none" strokeLinecap="round" strokeDasharray="1 20" className="march" />
        </>
      )}
    </svg>
  );
});

function Tree({ x, y, s }: { x: number; y: number; s: number }) {
  return (
    <g transform={`translate(${x} ${y}) scale(${s})`}>
      <rect x="-4" y="-22" width="8" height="24" rx="3" fill="#8d5a34" />
      <circle cy="-34" r="20" fill="#2f9e44" />
      <circle cx="-12" cy="-26" r="13" fill="#37b24d" />
      <circle cx="12" cy="-27" r="13" fill="#40c057" />
      <circle cx="-6" cy="-42" r="6" fill="#69db7c" opacity=".7" />
    </g>
  );
}

function Cloud({ x, y, s }: { x: number; y: number; s: number }) {
  return (
    <g transform={`translate(${x} ${y}) scale(${s})`} className="drift" opacity=".95">
      <ellipse cx="0" cy="0" rx="34" ry="12" fill="#fff" />
      <circle cx="-12" cy="-6" r="13" fill="#fff" />
      <circle cx="8" cy="-10" r="16" fill="#fff" />
    </g>
  );
}
