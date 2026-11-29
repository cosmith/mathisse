import { useState } from 'react';
import { factsOfTable, OP_INFO, TABLE_ORDER, tableLabel, type Op } from '../facts';
import { LEVEL_INFO, level, type Level } from '../fsrs';
import { opStats, tableStats, unlockedTables } from '../progress';
import { enabledOps, type Profile } from '../store';

const OFFSETS = [0, 28, 40, 28, 0, -28, -40, -28];

function Ring({ known, mastered }: { known: number; mastered: number }) {
  const C = 2 * Math.PI * 34;
  return (
    <svg viewBox="0 0 80 80" className="ring" aria-hidden>
      <circle cx="40" cy="40" r="34" fill="none" stroke="rgba(0,0,0,.08)" strokeWidth="7" />
      <circle cx="40" cy="40" r="34" fill="none" stroke={LEVEL_INFO[2].color} strokeWidth="7" strokeDasharray={`${(known / 10) * C} ${C}`} strokeLinecap="round" transform="rotate(-90 40 40)" />
      <circle cx="40" cy="40" r="34" fill="none" stroke={LEVEL_INFO[3].color} strokeWidth="7" strokeDasharray={`${(mastered / 10) * C} ${C}`} strokeLinecap="round" transform="rotate(-90 40 40)" />
    </svg>
  );
}

export function Tree({ profile, onBack }: { profile: Profile; onBack: () => void }) {
  const ops = enabledOps(profile);
  const [op, setOp] = useState<Op>(ops[0]);
  const unlocked = unlockedTables(profile, op);
  const [open, setOpen] = useState<number | null>(unlocked[unlocked.length - 1]);
  const total = opStats(profile, op);

  return (
    <div className="screen tree">
      <div className="topbar">
        <button className="link" onClick={onBack}>
          ← Retour
        </button>
        <b>
          {total.mastered} / {total.total} maîtrisés
        </b>
      </div>
      <h1>🌳 Mon arbre</h1>
      {ops.length > 1 && (
        <div className="tabs">
          {ops.map((o) => (
            <button key={o} className={`tab ${o === op ? 'on' : ''}`} onClick={() => setOp(o)}>
              {OP_INFO[o].symbol} {OP_INFO[o].label}
            </button>
          ))}
        </div>
      )}
      <div className="legend">
        {([0, 1, 2, 3] as Level[]).map((l) => (
          <span key={l}>
            <i style={{ background: LEVEL_INFO[l].color }} />
            {LEVEL_INFO[l].label}
          </span>
        ))}
      </div>

      <div className="path">
        {TABLE_ORDER.map((n, i) => {
          const isUnlocked = unlocked.includes(n);
          const st = tableStats(profile, op, n);
          const complete = st.mastered === 10;
          return (
            <div key={n} className="path-step">
              {i > 0 && <div className={`connector ${isUnlocked ? 'lit' : ''}`} />}
              <button
                className={`node ${isUnlocked ? '' : 'locked'} ${complete ? 'complete' : ''} ${open === n ? 'open' : ''}`}
                style={{ transform: `translateX(${OFFSETS[i % OFFSETS.length]}px)` }}
                onClick={() => isUnlocked && setOpen(open === n ? null : n)}
              >
                <Ring known={st.known} mastered={st.mastered} />
                <span className="node-label">{isUnlocked ? tableLabel(op, n) : '🔒'}</span>
                {complete && <span className="node-star">⭐</span>}
              </button>
              {open === n && isUnlocked && (
                <div className="facts card">
                  <div className="facts-title">
                    Table {tableLabel(op, n)} — {st.mastered}/10 maîtrisés
                  </div>
                  <div className="facts-grid">
                    {factsOfTable(op, n).map((f) => {
                      const l = level(profile.cards[f.id]);
                      return (
                        <div key={f.id} className={`fact lvl${l}`} style={{ background: LEVEL_INFO[l].color }} title={LEVEL_INFO[l].label}>
                          {f.text} = {l > 0 ? f.answer : '?'}
                          {l === 3 && ' ⭐'}
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}
            </div>
          );
        })}
      </div>
      <p className="hint">Une table se débloque quand tu connais bien 8 calculs de la table d'avant.</p>
    </div>
  );
}
