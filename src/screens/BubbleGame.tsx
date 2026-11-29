import { useCallback, useEffect, useRef, useState } from 'react';
import type { Fact, Op } from '../facts';
import { level, review, type Grade } from '../fsrs';
import { unlockedTables } from '../progress';
import { newSession, pickNext } from '../scheduler';
import * as sfx from '../sound';
import type { Profile, Theme } from '../store';
import { Avatar } from '../components/Avatar';
import { Dolphin, Saucer } from '../components/Spitters';

const SESSION_SIZE = 20;
const EXTRA_FOR_RELEARN = 6;
const SPAWN_GAP = 1400;
const SPITTERS = [0.17, 0.5, 0.83];
const HUES = [195, 280, 330, 150, 45, 215, 10];

interface Bubble {
  key: number;
  fact: Fact;
  learn: boolean;
  firstTest: boolean;
  spitter: number;
  targetX: number;
  spawn: number;
  duration: number;
  size: number;
  hue: number;
  state: 'up' | 'pop' | 'miss';
  err: boolean;
  px: number;
  py: number;
}

interface Particle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  r: number;
  life: number;
  max: number;
  kind: 'bubble' | 'drop' | 'spark';
  hue: number;
}

interface Float {
  key: number;
  x: number;
  y: number;
  text: string;
  cls: string;
}

export interface Delta {
  cardId?: string;
  card?: ReturnType<typeof review>;
  coins?: number;
  stars?: number;
  bricks?: number;
  correct?: number;
}

interface Props {
  profile: Profile;
  ops: Op[];
  theme: Theme;
  apply: (d: Delta) => void;
  onExit: () => void;
  onReplay: () => void;
}

export function BubbleGame({ profile, ops, theme, apply, onExit, onReplay }: Props) {
  const fieldRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const profileRef = useRef(profile);
  profileRef.current = profile;

  const bubblesRef = useRef<Bubble[]>([]);
  const elsRef = useRef(new Map<number, HTMLDivElement>());
  const particlesRef = useRef<Particle[]>([]);
  const sessionRef = useRef(newSession());
  const lastSpawnRef = useRef(-99999);
  const lastResolveRef = useRef(0);
  const keyRef = useRef(1);
  const pausedRef = useRef(false);
  const pauseStartRef = useRef(0);
  const doneRef = useRef(false);
  const typedRef = useRef('');
  const unlockedAtStart = useRef(ops.map((o) => unlockedTables(profile, o).length));

  const stats = useRef({ points: 0, coins: 0, stars: 0, bricks: 0, combo: 0, best: 0, missed: [] as Fact[], mastered: [] as Fact[] });

  const [, setVersion] = useState(0);
  const rerender = useCallback(() => setVersion((v) => v + 1), []);
  const [typed, setTyped] = useState('');
  const [shake, setShake] = useState(false);
  const [floats, setFloats] = useState<Float[]>([]);
  const [spitting, setSpitting] = useState<number | null>(null);
  const [cheer, setCheer] = useState(0);
  const [paused, setPaused] = useState(false);
  const [done, setDone] = useState(false);
  const [toast, setToast] = useState<string | null>(null);

  const showToast = (t: string) => {
    setToast(t);
    window.setTimeout(() => setToast((cur) => (cur === t ? null : cur)), 1800);
  };

  const addFloat = (x: number, y: number, text: string, cls = '') => {
    const key = keyRef.current++;
    setFloats((f) => [...f, { key, x, y, text, cls }]);
    window.setTimeout(() => setFloats((f) => f.filter((g) => g.key !== key)), 1100);
  };

  const burst = (b: Bubble) => {
    const cx = b.px + b.size / 2;
    const cy = b.py + b.size / 2;
    const P = particlesRef.current;
    for (let i = 0; i < 26; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 1.5 + Math.random() * 5;
      P.push({
        x: cx + Math.cos(a) * b.size * 0.4,
        y: cy + Math.sin(a) * b.size * 0.4,
        vx: Math.cos(a) * sp,
        vy: Math.sin(a) * sp - 1,
        r: 3 + Math.random() * 9,
        life: 0,
        max: 40 + Math.random() * 30,
        kind: 'bubble',
        hue: b.hue,
      });
    }
    for (let i = 0; i < 14; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 3 + Math.random() * 6;
      P.push({ x: cx, y: cy, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 2, r: 2 + Math.random() * 3, life: 0, max: 35, kind: 'drop', hue: b.hue });
    }
    for (let i = 0; i < 10; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 4 + Math.random() * 4;
      P.push({ x: cx, y: cy, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: 2, life: 0, max: 22, kind: 'spark', hue: 50 });
    }
  };

  const limit = () => {
    const st = sessionRef.current;
    return st.relearn.length ? SESSION_SIZE + EXTRA_FOR_RELEARN : SESSION_SIZE;
  };

  const maxOnScreen = (served: number) => (served < 3 ? 1 : served < 10 ? 2 : 3);

  const record = (b: Bubble, g: Grade) => {
    const p = profileRef.current;
    const before = level(p.cards[b.fact.id]);
    const card = review(p.cards[b.fact.id], g, Date.now());
    const after = level(card);
    const delta: Delta = { cardId: b.fact.id, card };
    if (before < 3 && after === 3) {
      delta.bricks = 3;
      stats.current.bricks += 3;
      stats.current.mastered.push(b.fact);
      window.setTimeout(() => {
        sfx.fanfare();
        showToast(`${b.fact.text} = ${b.fact.answer} maîtrisé ! +3 🧱`);
      }, 400);
    }
    // Keep the ref fresh so the scheduler sees the new state immediately.
    profileRef.current = { ...p, cards: { ...p.cards, [b.fact.id]: card } };
    apply(delta);
  };

  const popBubble = (b: Bubble, now: number) => {
    b.state = 'pop';
    const st = sessionRef.current;
    const s = stats.current;
    const since = now - Math.max(b.spawn, lastResolveRef.current);
    lastResolveRef.current = now;

    if (b.learn) {
      // First encounter: the child copied the answer. Test it for real a bit later.
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 3, learn: false });
    } else {
      let g: Grade = b.err ? 1 : since < 4000 ? 4 : since < 9000 ? 3 : 2;
      if (b.firstTest && g === 4) g = 3;
      record(b, g);
      if (g === 1) st.relearn.push({ id: b.fact.id, readyAt: st.served + 4, learn: false });
    }

    s.points++;
    s.coins++;
    s.combo++;
    s.best = Math.max(s.best, s.combo);
    const delta: Delta = { coins: 1, correct: 1 };
    const totalCorrect = s.points;
    if (totalCorrect % 5 === 0) {
      delta.bricks = 1;
      s.bricks++;
    }
    if (s.combo % 5 === 0) {
      delta.stars = 1;
      s.stars++;
      window.setTimeout(() => {
        sfx.star();
        showToast(`⭐ ${s.combo} d'affilée ! Super !`);
      }, 150);
    }
    apply(delta);

    sfx.pop(0.85 + Math.random() * 0.35);
    burst(b);
    addFloat(b.px + b.size / 2, b.py + b.size / 2, '+1 🪙');
    setCheer((c) => c + 1);
    window.setTimeout(() => {
      bubblesRef.current = bubblesRef.current.filter((x) => x !== b);
      rerender();
    }, 260);
    rerender();
  };

  const missBubble = (b: Bubble, now: number) => {
    b.state = 'miss';
    lastResolveRef.current = now;
    const st = sessionRef.current;
    stats.current.combo = 0;
    if (b.learn) {
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 2, learn: true });
    } else {
      record(b, 1);
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 3, learn: false });
      if (!stats.current.missed.some((f) => f.id === b.fact.id)) stats.current.missed.push(b.fact);
    }
    sfx.miss();
    window.setTimeout(() => {
      bubblesRef.current = bubblesRef.current.filter((x) => x !== b);
      rerender();
    }, 2200);
    rerender();
  };

  const spawn = (t: number, W: number, H: number) => {
    const st = sessionRef.current;
    const up = bubblesRef.current.filter((b) => b.state === 'up');
    const pick = pickNext(
      profileRef.current,
      ops,
      st,
      new Set(up.map((b) => b.fact.id)),
      up.map((b) => b.fact.answer),
      Date.now(),
    );
    lastSpawnRef.current = t;
    if (!pick) return;
    st.served++;
    st.recent = [pick.fact.id, ...st.recent].slice(0, 3);

    const size = Math.max(92, Math.min(W * 0.29, 150, H * 0.3));
    // Choose the spitter furthest from bubbles still low on screen.
    const low = up.filter((b) => b.py > H * 0.45).map((b) => b.spitter);
    const free = SPITTERS.map((_, i) => i).filter((i) => !low.includes(i));
    const spitter = (free.length ? free : [0, 1, 2])[Math.floor(Math.random() * (free.length || 3))];
    const targetX = Math.min(Math.max(SPITTERS[spitter] + (Math.random() - 0.5) * 0.18, 0.12), 0.88);
    const speed = 1 - Math.min(0.25, st.served * 0.01);

    bubblesRef.current.push({
      key: keyRef.current++,
      fact: pick.fact,
      learn: pick.learn,
      firstTest: !pick.learn && !profileRef.current.cards[pick.fact.id],
      spitter,
      targetX,
      spawn: t,
      duration: (pick.learn ? 16000 : 12500) * speed,
      size,
      hue: HUES[Math.floor(Math.random() * HUES.length)],
      state: 'up',
      err: false,
      px: -999,
      py: -999,
    });
    setSpitting(spitter);
    window.setTimeout(() => setSpitting((s) => (s === spitter ? null : s)), 450);
    sfx.whoosh();
    rerender();
  };

  // Main animation loop.
  useEffect(() => {
    let raf = 0;
    const loop = (t: number) => {
      raf = requestAnimationFrame(loop);
      const field = fieldRef.current;
      const canvas = canvasRef.current;
      if (!field || !canvas || pausedRef.current) return;
      const W = field.clientWidth;
      const H = field.clientHeight;
      const st = sessionRef.current;
      const up = bubblesRef.current.filter((b) => b.state === 'up');

      if (!doneRef.current && st.served < limit() && up.length < maxOnScreen(st.served) && t - lastSpawnRef.current > SPAWN_GAP) {
        spawn(t, W, H);
      }

      const spitY = H - Math.min(W * 0.2, 110) * 0.55;
      for (const b of bubblesRef.current) {
        if (b.state !== 'up') continue;
        const p = (t - b.spawn) / b.duration;
        if (p >= 1) {
          b.py = 4;
          missBubble(b, t);
          continue;
        }
        const grow = Math.min(1, p * 8); // bubble inflates as it leaves the mouth
        const drift = Math.min(1, p / 0.3);
        const startX = SPITTERS[b.spitter] * W - b.size / 2;
        const endX = b.targetX * W - b.size / 2;
        const sway = Math.sin((t - b.spawn) / 700 + b.key) * 10 * drift;
        b.px = Math.min(Math.max(startX + (endX - startX) * drift + sway, 2), W - b.size - 2);
        b.py = spitY - b.size / 2 - p * (spitY + b.size * 0.25);
        const el = elsRef.current.get(b.key);
        if (el) el.style.transform = `translate(${b.px}px, ${b.py}px) scale(${0.2 + 0.8 * grow})`;
      }

      // Particles
      const dpr = window.devicePixelRatio || 1;
      if (canvas.width !== Math.round(W * dpr) || canvas.height !== Math.round(H * dpr)) {
        canvas.width = Math.round(W * dpr);
        canvas.height = Math.round(H * dpr);
      }
      const ctx = canvas.getContext('2d')!;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.clearRect(0, 0, W, H);
      const P = particlesRef.current;
      for (let i = P.length - 1; i >= 0; i--) {
        const q = P[i];
        q.life++;
        q.x += q.vx;
        q.y += q.vy;
        q.vx *= 0.95;
        if (q.kind === 'bubble') q.vy = q.vy * 0.95 - 0.06;
        else q.vy += 0.25;
        const a = 1 - q.life / q.max;
        if (a <= 0) {
          P.splice(i, 1);
          continue;
        }
        ctx.globalAlpha = a;
        if (q.kind === 'bubble') {
          ctx.beginPath();
          ctx.arc(q.x, q.y, q.r, 0, Math.PI * 2);
          ctx.fillStyle = `hsla(${q.hue},90%,85%,.25)`;
          ctx.fill();
          ctx.lineWidth = 1.5;
          ctx.strokeStyle = 'rgba(255,255,255,.9)';
          ctx.stroke();
          ctx.beginPath();
          ctx.arc(q.x - q.r * 0.35, q.y - q.r * 0.35, q.r * 0.25, 0, Math.PI * 2);
          ctx.fillStyle = '#fff';
          ctx.fill();
        } else if (q.kind === 'drop') {
          ctx.beginPath();
          ctx.arc(q.x, q.y, q.r, 0, Math.PI * 2);
          ctx.fillStyle = `hsla(${q.hue},90%,65%,.9)`;
          ctx.fill();
        } else {
          ctx.fillStyle = '#fff6a8';
          ctx.fillRect(q.x - 1.5, q.y - 1.5, 3, 3);
        }
      }
      ctx.globalAlpha = 1;

      if (!doneRef.current && st.served >= limit() && bubblesRef.current.length === 0) {
        doneRef.current = true;
        window.setTimeout(() => {
          sfx.fanfare();
          setDone(true);
        }, 500);
      }
    };
    raf = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(raf);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const setPause = (v: boolean) => {
    if (v === pausedRef.current || doneRef.current) return;
    pausedRef.current = v;
    setPaused(v);
    const now = performance.now();
    if (v) pauseStartRef.current = now;
    else {
      const d = now - pauseStartRef.current;
      for (const b of bubblesRef.current) b.spawn += d;
      lastSpawnRef.current += d;
      lastResolveRef.current += d;
    }
  };

  useEffect(() => {
    const onVis = () => {
      if (document.hidden) setPause(true);
    };
    document.addEventListener('visibilitychange', onVis);
    return () => document.removeEventListener('visibilitychange', onVis);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const wrongInput = () => {
    sfx.wrong();
    stats.current.combo = 0;
    const up = bubblesRef.current.filter((b) => b.state === 'up');
    if (up.length === 1 && !up[0].learn) up[0].err = true;
    setShake(true);
    window.setTimeout(() => {
      setShake(false);
      typedRef.current = '';
      setTyped('');
    }, 350);
  };

  const evaluate = (submit: boolean) => {
    const s = typedRef.current;
    if (!s) return;
    const up = bubblesRef.current.filter((b) => b.state === 'up');
    if (!up.length) {
      if (submit) {
        typedRef.current = '';
        setTyped('');
      }
      return;
    }
    const n = Number(s);
    const hit = up.find((b) => b.fact.answer === n);
    if (hit) {
      popBubble(hit, performance.now());
      typedRef.current = '';
      setTyped('');
      return;
    }
    if (submit || !up.some((b) => String(b.fact.answer).startsWith(s))) wrongInput();
  };

  const press = (k: string) => {
    if (pausedRef.current || doneRef.current || shake) return;
    if (k === 'del') {
      typedRef.current = typedRef.current.slice(0, -1);
      setTyped(typedRef.current);
      sfx.tap();
      return;
    }
    if (k === 'ok') {
      evaluate(true);
      return;
    }
    if (typedRef.current.length >= 3) return;
    sfx.tap();
    typedRef.current += k;
    setTyped(typedRef.current);
    evaluate(false);
  };

  const pressRef = useRef(press);
  pressRef.current = press;
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (/^[0-9]$/.test(e.key)) pressRef.current(e.key);
      else if (e.key === 'Backspace') pressRef.current('del');
      else if (e.key === 'Enter') pressRef.current('ok');
      else if (e.key === 'Escape') setPause(!pausedRef.current);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const s = stats.current;
  const st = sessionRef.current;
  const progress = Math.min(1, st.served / SESSION_SIZE);
  const newlyUnlocked = done && ops.some((o, i) => unlockedTables(profile, o).length > unlockedAtStart.current[i]);

  return (
    <div className={`game theme-${theme}`}>
      <div className="game-top">
        <button className="icon-btn" onClick={() => setPause(true)} aria-label="Pause">
          ⏸
        </button>
        <div className="game-progress">
          <div style={{ width: `${progress * 100}%` }} />
        </div>
        <div className="game-score">
          <span>🪙 {profile.coins}</span>
          <span>⭐ {profile.stars}</span>
        </div>
      </div>

      <div className="field" ref={fieldRef}>
        {theme === 'sea' ? <SeaDecor /> : <SpaceDecor />}
        <canvas ref={canvasRef} className="particles" />
        {bubblesRef.current.map((b) => (
          <div
            key={b.key}
            className={`bubble-wrap ${b.state}`}
            ref={(el) => {
              if (el) elsRef.current.set(b.key, el);
              else elsRef.current.delete(b.key);
            }}
            style={{
              width: b.size,
              height: b.size,
              transform: b.state === 'up' ? 'translate(-999px,-999px)' : `translate(${b.px}px, ${b.py}px)`,
            }}
          >
            <div className="bubble" style={{ ['--h' as string]: b.hue, fontSize: b.size * 0.21 }}>
              {b.state === 'miss' ? (
                <span className="bubble-text small">
                  {b.fact.text} = <b>{b.fact.answer}</b>
                </span>
              ) : (
                <>
                  <span className="bubble-text">{b.fact.text}</span>
                  {b.learn && <span className="bubble-hint">= {b.fact.answer}</span>}
                </>
              )}
              {b.learn && b.state === 'up' && <span className="badge-new">Nouveau !</span>}
            </div>
          </div>
        ))}
        <div className="spitters">
          {SPITTERS.map((x, i) => (
            <div key={i} className={`spitter ${spitting === i ? 'spit' : ''}`} style={{ left: `${x * 100}%` }}>
              {theme === 'sea' ? <Dolphin color={['#5b9bd5', '#7aa7d9', '#6c8fd6'][i]} /> : <Saucer color={['#9d4edd', '#f72585', '#4361ee'][i]} />}
            </div>
          ))}
        </div>
        <div key={cheer} className="mascot">
          <Avatar avatar={profile.avatar} size={56} />
        </div>
        {floats.map((f) => (
          <div key={f.key} className={`float ${f.cls}`} style={{ left: f.x, top: f.y }}>
            {f.text}
          </div>
        ))}
        {s.combo >= 2 && <div className="combo">Combo ×{s.combo}</div>}
        {toast && <div className="toast">{toast}</div>}
      </div>

      <div className={`answer ${shake ? 'shake' : ''}`}>{typed || <span className="placeholder">?</span>}</div>

      <div className="keypad">
        {['1', '2', '3', '4', '5', '6', '7', '8', '9', 'del', '0', 'ok'].map((k) => (
          <button
            key={k}
            className={`key ${k === 'ok' ? 'key-ok' : k === 'del' ? 'key-del' : ''}`}
            onPointerDown={(e) => {
              e.preventDefault();
              press(k);
            }}
          >
            {k === 'del' ? '⌫' : k === 'ok' ? 'OK' : k}
          </button>
        ))}
      </div>

      {paused && !done && (
        <div className="overlay">
          <div className="card center">
            <h2>Pause</h2>
            <button className="btn big" onClick={() => setPause(false)}>
              ▶ Continuer
            </button>
            <button className="btn ghost" onClick={onExit}>
              Quitter la partie
            </button>
          </div>
        </div>
      )}

      {done && (
        <div className="overlay">
          <div className="card center summary">
            <Avatar avatar={profile.avatar} size={90} className="bounce" />
            <h2>Bravo {profile.name} !</h2>
            <div className="summary-stats">
              <div>
                <b>{s.points}</b>
                <span>bulles</span>
              </div>
              <div>
                <b>+{s.coins}</b>
                <span>🪙 pièces</span>
              </div>
              <div>
                <b>+{s.stars}</b>
                <span>⭐ étoiles</span>
              </div>
              <div>
                <b>+{s.bricks}</b>
                <span>🧱 briques</span>
              </div>
            </div>
            {newlyUnlocked && <p className="unlock">🔓 Nouvelle table débloquée dans ton arbre !</p>}
            {s.mastered.length > 0 && (
              <p>
                ✅ Maîtrisés : <b>{s.mastered.map((f) => `${f.text} = ${f.answer}`).join(', ')}</b>
              </p>
            )}
            {s.missed.length > 0 && (
              <div className="review-list">
                <p>À revoir (ils reviendront bientôt) :</p>
                <div>
                  {s.missed.map((f) => (
                    <span key={f.id} className="chip">
                      {f.text} = {f.answer}
                    </span>
                  ))}
                </div>
              </div>
            )}
            <button className="btn big" onClick={onReplay}>
              🫧 Rejouer
            </button>
            <button className="btn ghost" onClick={onExit}>
              Retour
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

function SeaDecor() {
  return (
    <div className="decor" aria-hidden>
      <div className="sun-rays" />
      <div className="fish f1">🐠</div>
      <div className="fish f2">🐟</div>
      <div className="seaweed s1" />
      <div className="seaweed s2" />
      <div className="seaweed s3" />
      <div className="sand" />
    </div>
  );
}

function SpaceDecor() {
  return (
    <div className="decor" aria-hidden>
      <div className="stars" />
      <div className="stars stars2" />
      <div className="planet p1" />
      <div className="planet p2" />
      <div className="comet" />
    </div>
  );
}
