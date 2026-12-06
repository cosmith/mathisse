import { memo, useCallback, useEffect, useRef, useState } from 'react';
import type { Fact, Op } from '../facts';
import { level, review, type Grade } from '../fsrs';
import { unlockedTables } from '../progress';
import { newSession, pickNext } from '../scheduler';
import * as sfx from '../sound';
import type { Avatar as AvatarT, Profile, Theme } from '../store';
import { Avatar } from '../components/Avatar';
import { bubblesOnScreen, clamp01, GAME, gradeTime, riseDuration, SKILL_STEP, startSkill, tuning } from '../difficulty';
import { canPlayToday, GAME_MS, gamesLabel, gamesLeft, gamesToday, shortTime, unfinishedMs } from '../daily';
import { SessionLog } from '../log';
import { bumpStage, SPITTERS, stage, type Bubble } from '../three/stage';
import { worldMeta } from '../worlds';

const { sessionSize: SESSION_SIZE, extraForRelearn: EXTRA_FOR_RELEARN, spawnGapMs: SPAWN_GAP } = GAME;
const HUES = [195, 280, 330, 150, 45, 215, 10];

export interface Delta {
  cardId?: string;
  card?: ReturnType<typeof review>;
  coins?: number;
  bricks?: number;
  correct?: number;
  skill?: number;
  /** Active play time to add to today's total. */
  playedMs?: number;
  /** The first bubble of a game appeared: one of today's games is used. */
  gameStarted?: boolean;
  /** Active time left in this game, kept so that a game left midway can be finished later (0: none). */
  unfinishedMs?: number;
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
  const mascotRef = useRef<HTMLDivElement>(null);
  const sizeRef = useRef({ w: 0, h: 0 });

  const profileRef = useRef(profile);
  profileRef.current = profile;
  const tune = useRef(tuning(profile.age ?? 8)).current;
  const skillRef = useRef(startSkill(profile.skill));

  const bubblesRef = useRef<Bubble[]>([]);
  const sessionRef = useRef(newSession());
  const lastSpawnRef = useRef(-99999);
  const lastResolveRef = useRef(0);
  const keyRef = useRef(1);
  const pausedRef = useRef(false);
  const pauseStartRef = useRef(0);
  const doneRef = useRef(false);
  const typedRef = useRef('');
  const unlockedAtStart = useRef(ops.map((o) => unlockedTables(profile, o).length));

  // A game lasts GAME_MS of active play. When time is up, no new bubble comes and the
  // game ends once the bubbles on screen are gone.
  // A game left midway today goes on with the time it had left, without counting a new one.
  const resumed = useRef(unfinishedMs(profile) > 0).current;
  const activeMs = useRef(resumed ? Math.max(0, GAME_MS - unfinishedMs(profile)) : 0);
  const flushedMs = useRef(activeMs.current);
  const timeUpRef = useRef(false);
  const [timeUp, setTimeUp] = useState(false);
  /** Time left to keep for later, once the game has started (it was counted) and before time is up. */
  const unfinished = () => {
    if (!(sessionRef.current.served > 0 || resumed)) return undefined;
    const left = GAME_MS - activeMs.current;
    return !doneRef.current && !timeUpRef.current && left > 3000 ? left : 0;
  };
  const flushPlayed = () => {
    const d = activeMs.current - flushedMs.current;
    flushedMs.current = activeMs.current;
    apply({ playedMs: d > 0 ? d : 0, unfinishedMs: unfinished() });
  };
  const sessionLog = useRef<SessionLog | null>(null);
  if (!sessionLog.current) sessionLog.current = new SessionLog(profile, ops, theme, skillRef.current);

  const stats = useRef({ points: 0, coins: 0, bricks: 0, combo: 0, best: 0, missed: [] as Fact[], mastered: [] as Fact[] });

  const [, setVersion] = useState(0);
  const rerender = useCallback(() => {
    stage.bubbles = bubblesRef.current;
    bumpStage();
    setVersion((v) => v + 1);
  }, []);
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

  const logAnswer = (b: Bubble, now: number, since: number, g: Grade | null, l0: number) => {
    sessionLog.current?.answer({
      t: Date.now(),
      f: b.fact.id,
      out: b.state === 'pop' ? 'pop' : 'miss',
      learn: b.learn,
      first: b.firstTest,
      g,
      rt: Math.round(since),
      age: Math.round(now - b.spawn),
      rise: Math.round(b.duration),
      err: b.err,
      up: bubblesRef.current.filter((x) => x.state === 'up').length + 1,
      sk: Math.round(b.sk * 1000) / 1000,
      l0,
      l1: level(profileRef.current.cards[b.fact.id]),
    });
  };

  const popBubble = (b: Bubble, now: number) => {
    b.state = 'pop';
    const st = sessionRef.current;
    const s = stats.current;
    const since = now - Math.max(b.spawn, lastResolveRef.current);
    lastResolveRef.current = now;
    let delta: Delta = { coins: 1, correct: 1 };
    const l0 = level(profileRef.current.cards[b.fact.id]);
    let grade: Grade | null = null;

    if (b.learn) {
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 3, learn: false });
    } else {
      const gt = gradeTime(since, now - b.spawn);
      let g: Grade = b.err ? 1 : gt < GAME.gradeFastMs ? 4 : gt < GAME.gradeGoodMs ? 3 : 2;
      if (b.firstTest && g === 4) g = 3;
      grade = g;
      delta = { ...delta, ...record(b, g) };
      if (g === 1) st.relearn.push({ id: b.fact.id, readyAt: st.served + 4, learn: false });
      nudgeSkill(g === 4 ? SKILL_STEP.fast : g === 3 ? SKILL_STEP.good : SKILL_STEP.slow);
    }
    logAnswer(b, now, since, grade, l0);

    s.points++;
    s.coins++;
    s.combo++;
    s.best = Math.max(s.best, s.combo);
    if (s.points % 5 === 0) {
      delta.bricks = (delta.bricks ?? 0) + 1;
      s.bricks++;
    }
    if (s.combo % 5 === 0) {
      window.setTimeout(() => {
        sfx.star();
        showToast(`🔥 ${s.combo} d'affilée ! Super !`);
      }, 150);
    }
    delta.skill = skillRef.current;
    apply(delta);

    sfx.burst(theme, 0.85 + Math.random() * 0.35);
    replayClass(mascotRef.current, 'cheer');
    removeLater(b, 260);
    rerender();
  };

  const missBubble = (b: Bubble, now: number) => {
    b.state = 'miss';
    const since = now - Math.max(b.spawn, lastResolveRef.current);
    lastResolveRef.current = now;
    const st = sessionRef.current;
    stats.current.combo = 0;
    const l0 = level(profileRef.current.cards[b.fact.id]);
    if (b.learn) {
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 2, learn: true });
    } else {
      apply({ ...record(b, 1), skill: clamp01(skillRef.current + SKILL_STEP.miss) });
      st.relearn.push({ id: b.fact.id, readyAt: st.served + 3, learn: false });
      if (!stats.current.missed.some((f) => f.id === b.fact.id)) stats.current.missed.push(b.fact);
    }
    logAnswer(b, now, since, b.learn ? null : 1, l0);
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
    if (st.served === 1) {
      apply({ gameStarted: !resumed, unfinishedMs: unfinished() });
      if (resumed) showToast(`On reprend ta partie ! Encore ${shortTime(GAME_MS - activeMs.current)}`);
    }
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
      grow: 0,
      sk: skillRef.current,
    });
    stage.spits[spitter] = performance.now();
    sfx.whoosh();
    rerender();
  };

  // Cache the field size and position (reading layout every frame can be slow).
  // The 3D stage uses the position to draw the bubbles exactly over the field.
  useEffect(() => {
    const field = fieldRef.current;
    if (!field) return;
    const measure = () => {
      const r = field.getBoundingClientRect();
      sizeRef.current = { w: r.width, h: r.height };
      Object.assign(stage.field, { x: r.left, y: r.top, w: r.width, h: r.height });
    };
    measure();
    const ro = new ResizeObserver(measure);
    ro.observe(field);
    window.addEventListener('resize', measure);
    stage.bubbles = bubblesRef.current;
    stage.spits = [-1e9, -1e9, -1e9];
    bumpStage();
    return () => {
      ro.disconnect();
      window.removeEventListener('resize', measure);
      stage.bubbles = [];
      bumpStage();
    };
  }, []);

  // Main animation loop.
  useEffect(() => {
    let raf = 0;
    let lastT = performance.now();
    const loop = (t: number) => {
      raf = requestAnimationFrame(loop);
      const dt = Math.min(250, Math.max(0, t - lastT));
      lastT = t;
      if (pausedRef.current) return;
      const { w: W, h: H } = sizeRef.current;
      if (!W) return;
      const st = sessionRef.current;
      const bubbles = bubblesRef.current;
      let upCount = 0;
      for (const b of bubbles) if (b.state === 'up') upCount++;

      if (!doneRef.current && !document.hidden) {
        activeMs.current += dt;
        if (activeMs.current - flushedMs.current > 5000) flushPlayed();
        if (!timeUpRef.current && activeMs.current >= GAME_MS) {
          timeUpRef.current = true;
          setTimeUp(true);
          apply({ unfinishedMs: unfinished() });
          if (st.served > 0) showToast('⏳ Dernières bulles !');
        }
      }

      if (!doneRef.current && !timeUpRef.current && st.served < limit() && upCount < bubblesOnScreen(tune, skillRef.current, st.served) && t - lastSpawnRef.current > (tune.gapMs ?? SPAWN_GAP)) {
        spawn(t, W, H);
      }

      const spitY = H - Math.min(W * 0.2, 110) * 0.55;
      for (const b of bubbles) {
        if (b.state !== 'up') continue;
        const p = (t - b.spawn) / b.duration;
        if (p >= 1) {
          b.py = 4;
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
        b.grow = grow;
      }

      if (!doneRef.current && (st.served >= limit() || timeUpRef.current) && bubbles.length === 0) {
        doneRef.current = true;
        flushPlayed();
        sessionLog.current?.end({
          reason: timeUpRef.current ? 'timeup' : 'done',
          activeMs: Math.round(activeMs.current),
          skill1: skillRef.current,
          served: st.served,
        });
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

  // Leaving mid-game: save the time played and close the log.
  useEffect(
    () => () => {
      flushPlayed();
      if (!doneRef.current)
        sessionLog.current?.end({ reason: 'quit', activeMs: Math.round(activeMs.current), skill1: skillRef.current, served: sessionRef.current.served });
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );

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
    stage.wrongAt = performance.now();
    sessionLog.current?.wrong({
      t: Date.now(),
      typed: typedRef.current,
      on: bubblesRef.current.filter((b) => b.state === 'up').map((b) => b.fact.id),
    });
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
  const newlyUnlocked = done && ops.some((o, i) => unlockedTables(profile, o).length > unlockedAtStart.current[i]);
  const world = worldMeta(theme);
  // Out of time for today (or so little left that another game would stop at once).
  const dayOver = done && !canPlayToday(profile);

  return (
    <div className={`game theme-${theme}`}>
      <div className="game-top">
        <button className="icon-btn" onClick={() => setPause(true)} aria-label="Pause">
          ⏸
        </button>
        <TimeBar elapsed={() => activeMs.current} />
        <div className="game-score">
          <TimeLeft left={() => GAME_MS - activeMs.current} />
          <span>🪙 {profile.coins}</span>
        </div>
      </div>

      <div className="field" ref={fieldRef}>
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
            <Avatar avatar={profile.avatar} size={130} wide className="bounce" />
            <h2>Bravo {profile.name} !</h2>
            {dayOver && (
              <div className="day-over">
                <b>🌙 C'est fini pour aujourd'hui !</b>
                <span>Tu as joué tes {gamesLabel(gamesToday(profile))}. Reviens demain pour continuer ton chemin.</span>
              </div>
            )}
            <div className="summary-stats">
              <div>
                <b>{s.points}</b>
                <span>{world.noun}</span>
              </div>
              <div>
                <b>+{s.coins}</b>
                <span>🪙 pièces</span>
              </div>
              <div>
                <b>+{s.bricks}</b>
                <span>🧱 briques</span>
              </div>
            </div>
            {newlyUnlocked && <p className="unlock">🔓 Nouvelle table débloquée sur ton chemin !</p>}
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
            {dayOver ? (
              <button className="btn big" onClick={onExit}>
                À demain ! 👋
              </button>
            ) : (
              <>
                <button className="btn big" onClick={onReplay}>
                  {world.emoji} Rejouer
                </button>
                <p className="hint">Encore {gamesLabel(gamesLeft(profile))} aujourd'hui</p>
                <button className="btn ghost" onClick={onExit}>
                  Retour
                </button>
              </>
            )}
          </div>
        </div>
      )}
    </div>
  );
}

const Mascot = memo(function Mascot({ avatar, mascotRef }: { avatar: AvatarT; mascotRef: React.RefObject<HTMLDivElement | null> }) {
  return (
    <div ref={mascotRef} className="mascot">
      <Avatar avatar={avatar} size={84} wide />
    </div>
  );
});

/** Countdown shown during the last seconds of a game. */
function TimeLeft({ left }: { left: () => number }) {
  const fn = useRef(left);
  fn.current = left;
  const [ms, setMs] = useState(left);
  useEffect(() => {
    const id = window.setInterval(() => setMs(fn.current()), 500);
    return () => window.clearInterval(id);
  }, []);
  if (ms > 10_000) return null;
  const sec = Math.max(0, Math.ceil(ms / 1000));
  return <span className={`time-left ${sec === 0 ? 'out' : ''}`}>⏳ {sec > 0 ? `0:${String(sec).padStart(2, '0')}` : 'fini'}</span>;
}

/** The game's time bar: fills up over GAME_MS of active play (drawn every frame, no re-render). */
function TimeBar({ elapsed }: { elapsed: () => number }) {
  const fill = useRef<HTMLDivElement>(null);
  const fn = useRef(elapsed);
  fn.current = elapsed;
  useEffect(() => {
    let raf = 0;
    const tick = () => {
      raf = requestAnimationFrame(tick);
      const k = Math.min(1, fn.current() / GAME_MS);
      if (fill.current) {
        fill.current.style.width = `${k * 100}%`;
        fill.current.classList.toggle('late', k > 0.8);
      }
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, []);
  return (
    <div className="game-progress" aria-label="Temps de la partie">
      <div ref={fill} className="time-fill" />
    </div>
  );
}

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
