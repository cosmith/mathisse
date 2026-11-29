import { memo, useCallback, useEffect, useRef, useState } from 'react';
import type { Fact, Op } from '../facts';
import { level, review, type Grade } from '../fsrs';
import { unlockedTables } from '../progress';
import { newSession, pickNext } from '../scheduler';
import * as sfx from '../sound';
import type { Avatar as AvatarT, Profile, Theme } from '../store';
import { Avatar } from '../components/Avatar';
import { Dolphin, Saucer } from '../components/Spitters';
import { Particles } from '../particles';
import { bubblesOnScreen, clamp01, riseDuration, SKILL_STEP, startSkill, tuning } from '../difficulty';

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

export interface Delta {
  cardId?: string;
  card?: ReturnType<typeof review>;
  coins?: number;
  stars?: number;
  bricks?: number;
  correct?: number;
  skill?: number;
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
  const mascotRef = useRef<HTMLDivElement>(null);
  const spitterEls = useRef<(HTMLDivElement | null)[]>([]);
  const sizeRef = useRef({ w: 0, h: 0 });
  const particles = useRef(new Particles()).current;

  const profileRef = useRef(profile);
  profileRef.current = profile;
  const tune = useRef(tuning(profile.age ?? 8)).current;
  const skillRef = useRef(startSkill(profile.skill));

  const bubblesRef = useRef<Bubble[]>([]);
  const elsRef = useRef(new Map<number, HTMLDivElement>());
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
  const [paused, setPaused] = useState(false);
  const [done, setDone] = useState(false);
  const [toast, setToast] = useState<string | null>(null);

  const showToast = (t: string) => {
    setToast(t);
    window.setTimeout(() => setToast((cur) => (cur === t ? null : cur)), 1800);
  };

  /** Restart a CSS animation without a React re-render. */
  const replayClass = (el: HTMLElement | null | undefined, cls: string) => {
    if (!el) return;
    el.classList.remove(cls);
    void el.offsetWidth;
    el.classList.add(cls);
  };

  const nudgeSkill = (d: number) => {
    skillRef.current = clamp01(skillRef.current + d);
  };

  const limit = () => (sessionRef.current.relearn.length ? SESSION_SIZE + EXTRA_FOR_RELEARN : SESSION_SIZE);

  const record = (b: Bubble, g: Grade) => {
    const p = profileRef.current;
    const before = level(p.cards[b.fact.id]);
    const card = review(p.cards[b.fact.id], g, Date.now());
    const delta: Delta = { cardId: b.fact.id, card };
    if (before < 3 && level(card) === 3) {
      delta.bricks = 3;
      stats.current.bricks += 3;
      stats.current.mastered.push(b.fact);
      window.setTimeout(() => {
        sfx.fanfare();
        showToast(`${b.fact.text} = ${b.fact.answer} maîtrisé ! +3 🧱`);
      }, 400);
    }
    profileRef.current = { ...p, cards: { ...p.cards, [b.fact.id]: card } };
    return delta;
  };

  const removeLater = (b: Bubble, ms: number) =>
    window.setTimeout(() => {
      bubblesRef.current = bubblesRef.current.filter((x) => x !== b);
      rerender();
    }, ms);

  const popBubble = (b: Bubble, now: number) => {
    b.state = 'pop';
    const st = sessionRef.current;
    const s = stats.current;
    const since = now - Math.max(b.spawn, lastResolveRef.current);
    lastResolveRef.current = now;
    let delta: Delta = { coins: 1, correct: 1 };

    if (b.learn) {
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 3, learn: false });
    } else {
      let g: Grade = b.err ? 1 : since < 4000 ? 4 : since < 9000 ? 3 : 2;
      if (b.firstTest && g === 4) g = 3;
      delta = { ...delta, ...record(b, g) };
      if (g === 1) st.relearn.push({ id: b.fact.id, readyAt: st.served + 4, learn: false });
      nudgeSkill(g === 4 ? SKILL_STEP.fast : g === 3 ? SKILL_STEP.good : SKILL_STEP.slow);
    }

    s.points++;
    s.coins++;
    s.combo++;
    s.best = Math.max(s.best, s.combo);
    if (s.points % 5 === 0) {
      delta.bricks = (delta.bricks ?? 0) + 1;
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
    delta.skill = skillRef.current;
    apply(delta);

    sfx.pop(0.85 + Math.random() * 0.35);
    const cx = b.px + b.size / 2;
    const cy = b.py + b.size / 2;
    particles.burst(cx, cy, b.size / 2, b.hue);
    particles.text(cx, cy, '+1 🪙');
    replayClass(mascotRef.current, 'cheer');
    removeLater(b, 260);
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
      apply({ ...record(b, 1), skill: clamp01(skillRef.current + SKILL_STEP.miss) });
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 3, learn: false });
      if (!stats.current.missed.some((f) => f.id === b.fact.id)) stats.current.missed.push(b.fact);
    }
    nudgeSkill(SKILL_STEP.miss);
    sfx.miss();
    removeLater(b, 2200);
    rerender();
  };

  const spawn = (t: number, W: number, H: number) => {
    const st = sessionRef.current;
    const up = bubblesRef.current.filter((b) => b.state === 'up');
    const pick = pickNext(profileRef.current, ops, st, new Set(up.map((b) => b.fact.id)), up.map((b) => b.fact.answer), Date.now());
    lastSpawnRef.current = t;
    if (!pick) return;
    st.served++;
    st.recent = [pick.fact.id, ...st.recent].slice(0, 3);

    const size = Math.max(92, Math.min(W * 0.29, 150, H * 0.3));
    const low = up.filter((b) => b.py > H * 0.45).map((b) => b.spitter);
    const free = SPITTERS.map((_, i) => i).filter((i) => !low.includes(i));
    const choices = free.length ? free : [0, 1, 2];
    const spitter = choices[Math.floor(Math.random() * choices.length)];
    const targetX = Math.min(Math.max(SPITTERS[spitter] + (Math.random() - 0.5) * 0.18, 0.12), 0.88);

    bubblesRef.current.push({
      key: keyRef.current++,
      fact: pick.fact,
      learn: pick.learn,
      firstTest: !pick.learn && !profileRef.current.cards[pick.fact.id],
      spitter,
      targetX,
      spawn: t,
      duration: riseDuration(tune, skillRef.current, pick.learn),
      size,
      hue: HUES[Math.floor(Math.random() * HUES.length)],
      state: 'up',
      err: false,
      px: -999,
      py: -999,
    });
    replayClass(spitterEls.current[spitter], 'spit');
    sfx.whoosh();
    rerender();
  };

  // Cache the field size (reading clientWidth every frame can force layout).
  useEffect(() => {
    const field = fieldRef.current;
    const canvas = canvasRef.current;
    if (!field || !canvas) return;
    const measure = () => {
      sizeRef.current = { w: field.clientWidth, h: field.clientHeight };
      particles.attach(canvas, sizeRef.current.w, sizeRef.current.h);
    };
    measure();
    const ro = new ResizeObserver(measure);
    ro.observe(field);
    return () => ro.disconnect();
  }, [particles]);

  // Main animation loop.
  useEffect(() => {
    let raf = 0;
    let last = performance.now();
    const loop = (t: number) => {
      raf = requestAnimationFrame(loop);
      const dt = Math.min(3, (t - last) / 16.667);
      last = t;
      if (pausedRef.current) return;
      const { w: W, h: H } = sizeRef.current;
      if (!W) return;
      const st = sessionRef.current;
      const bubbles = bubblesRef.current;
      let upCount = 0;
      for (const b of bubbles) if (b.state === 'up') upCount++;

      if (!doneRef.current && st.served < limit() && upCount < bubblesOnScreen(tune, skillRef.current, st.served) && t - lastSpawnRef.current > SPAWN_GAP) {
        spawn(t, W, H);
      }

      const spitY = H - Math.min(W * 0.2, 110) * 0.55;
      for (const b of bubbles) {
        if (b.state !== 'up') continue;
        const p = (t - b.spawn) / b.duration;
        if (p >= 1) {
          b.py = 4;
          const el = elsRef.current.get(b.key);
          if (el) el.style.transform = `translate3d(${b.px}px, 4px, 0)`;
          missBubble(b, t);
          continue;
        }
        const grow = p * 8 < 1 ? p * 8 : 1;
        const drift = p / 0.3 < 1 ? p / 0.3 : 1;
        const startX = SPITTERS[b.spitter] * W - b.size / 2;
        const endX = b.targetX * W - b.size / 2;
        const sway = Math.sin((t - b.spawn) / 700 + b.key) * 10 * drift;
        b.px = Math.min(Math.max(startX + (endX - startX) * drift + sway, 2), W - b.size - 2);
        b.py = spitY - b.size / 2 - p * (spitY + b.size * 0.25);
        const el = elsRef.current.get(b.key);
        if (el) el.style.transform = `translate3d(${b.px.toFixed(1)}px, ${b.py.toFixed(1)}px, 0) scale(${(0.2 + 0.8 * grow).toFixed(3)})`;
      }

      particles.step(dt);

      if (!doneRef.current && st.served >= limit() && bubbles.length === 0) {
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
    nudgeSkill(SKILL_STEP.wrong);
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

  const shakeRef = useRef(false);
  shakeRef.current = shake;
  const press = (k: string) => {
    if (pausedRef.current || doneRef.current || shakeRef.current) return;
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
  const stablePress = useCallback((k: string) => pressRef.current(k), []);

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
  const setSpitterEl = useCallback((i: number, el: HTMLDivElement | null) => {
    spitterEls.current[i] = el;
  }, []);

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
        <Decor theme={theme} />
        <canvas ref={canvasRef} className="particles" />
        {bubblesRef.current.map((b) => (
          <BubbleView key={b.key} b={b} state={b.state} els={elsRef.current} />
        ))}
        <Spitters theme={theme} setEl={setSpitterEl} />
        <Mascot avatar={profile.avatar} mascotRef={mascotRef} />
        {s.combo >= 2 && <div className="combo">Combo ×{s.combo}</div>}
        {toast && <div className="toast">{toast}</div>}
      </div>

      <div className={`answer ${shake ? 'shake' : ''}`}>{typed || <span className="placeholder">?</span>}</div>

      <Keypad press={stablePress} />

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

/** A bubble only re-renders when its state changes (up → pop / miss). Position is set by the loop. */
const BubbleView = memo(function BubbleView({ b, els }: { b: Bubble; state: Bubble['state']; els: Map<number, HTMLDivElement> }) {
  return (
    <div
      className={`bubble-wrap ${b.state}`}
      ref={(el) => {
        if (el) els.set(b.key, el);
        else els.delete(b.key);
      }}
      style={{
        width: b.size,
        height: b.size,
        transform: b.state === 'up' && b.px < -900 ? 'translate3d(-999px,-999px,0)' : `translate3d(${b.px}px, ${b.py}px, 0)`,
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
  );
});

const Decor = memo(function Decor({ theme }: { theme: Theme }) {
  return theme === 'sea' ? (
    <div className="decor" aria-hidden>
      <div className="sun-rays" />
      <div className="fish f1">🐠</div>
      <div className="fish f2">🐟</div>
      <div className="seaweed s1" />
      <div className="seaweed s2" />
      <div className="seaweed s3" />
      <div className="sand" />
    </div>
  ) : (
    <div className="decor" aria-hidden>
      <div className="stars" />
      <div className="stars stars2" />
      <div className="planet p1" />
      <div className="planet p2" />
      <div className="comet" />
    </div>
  );
});

const Spitters = memo(function Spitters({ theme, setEl }: { theme: Theme; setEl: (i: number, el: HTMLDivElement | null) => void }) {
  return (
    <div className="spitters">
      {SPITTERS.map((x, i) => (
        <div key={i} ref={(el) => setEl(i, el)} className="spitter" style={{ left: `${x * 100}%` }} onAnimationEnd={(e) => e.currentTarget.classList.remove('spit')}>
          {theme === 'sea' ? <Dolphin color={['#5b9bd5', '#7aa7d9', '#6c8fd6'][i]} /> : <Saucer color={['#9d4edd', '#f72585', '#4361ee'][i]} />}
        </div>
      ))}
    </div>
  );
});

const Mascot = memo(function Mascot({ avatar, mascotRef }: { avatar: AvatarT; mascotRef: React.RefObject<HTMLDivElement | null> }) {
  return (
    <div ref={mascotRef} className="mascot">
      <Avatar avatar={avatar} size={56} />
    </div>
  );
});

const KEYS = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'del', '0', 'ok'];
const Keypad = memo(function Keypad({ press }: { press: (k: string) => void }) {
  return (
    <div className="keypad">
      {KEYS.map((k) => (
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
  );
});
