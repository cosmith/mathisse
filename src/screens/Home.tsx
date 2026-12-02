import { useEffect, useRef } from 'react';
import { OP_INFO, type Op } from '../facts';
import { dueFacts, opStats } from '../progress';
import { enabledOps, type Profile, type Theme } from '../store';
import { Avatar } from '../components/Avatar';
import { WORLDS } from '../worlds';
import { canPlayToday, GAMES_PER_DAY, gamesLabel, gamesLeft } from '../daily';

export function Currency({ p }: { p: Profile }) {
  return (
    <div className="currency">
      <span>🪙 {p.coins}</span>
      <span>🧱 {p.bricks}</span>
    </div>
  );
}

export function Home({
  profile,
  theme,
  onTheme,
  choosing,
  setChoosing,
  onPlay,
  onPath,
  onShop,
  onHouse,
  onSwitch,
  onDismissBonus,
}: {
  profile: Profile;
  theme: Theme;
  onTheme: (t: Theme) => void;
  choosing: boolean;
  setChoosing: (v: boolean) => void;
  onPlay: (ops: Op[]) => void;
  onPath: () => void;
  onShop: () => void;
  onHouse: () => void;
  onSwitch: () => void;
  onDismissBonus: () => void;
}) {
  const ops = enabledOps(profile);
  const due = dueFacts(profile, ops, Date.now()).length;

  const left = gamesLeft(profile);
  const canPlay = canPlayToday(profile);
  const worldsRef = useRef<HTMLDivElement>(null);

  // Keep the chosen world visible in the scrolling picker.
  useEffect(() => {
    const el = worldsRef.current?.querySelector<HTMLElement>('.world.on');
    el?.scrollIntoView({ block: 'nearest', inline: 'nearest', behavior: 'smooth' });
  }, [choosing, theme]);

  return (
    <div className="screen home">
      <div className="topbar">
        <button className="link pill" onClick={onSwitch}>
          ← Changer de joueur
        </button>
        <Currency p={profile} />
      </div>
      <div className="hero glass">
        <Avatar avatar={profile.avatar} size={choosing ? 100 : 150} wide className="bounce-soft" />
        <div className="hero-text">
          <h1>Salut {profile.name} !</h1>
          <p className="subtitle">
            {due > 0 ? `${due} calcul${due > 1 ? 's' : ''} à revoir aujourd\u2019hui` : 'Prêt·e pour de nouveaux calculs\u00a0?'}
          </p>
          {!choosing && (
            <div className="mini-progress">
              {ops.map((o) => {
                const s = opStats(profile, o);
                return (
                  <div key={o}>
                    <span className="op-symbol">{OP_INFO[o].symbol}</span>
                    <div className="bar">
                      <div className="bar-known" style={{ width: `${(s.known / s.total) * 100}%` }} />
                      <div className="bar-mastered" style={{ width: `${(s.mastered / s.total) * 100}%` }} />
                    </div>
                    <small>
                      {s.mastered}/{s.total}
                    </small>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>

      {!!profile.starBonus && (
        <button className="bonus glass" onClick={onDismissBonus}>
          <span className="bonus-icon">🎁</span>
          <span>
            <b>Les étoiles sont devenues des pièces !</b>
            <small>Tu as reçu {profile.starBonus} 🪙 pour tes étoiles. Va voir la boutique, il y a plein de nouveautés.</small>
          </span>
          <span className="bonus-ok">OK</span>
        </button>
      )}

      <div className="home-spacer">
        {!choosing && canPlay && (
          <div className="world-pick-home">
          <div className="world-pick-title">Choisis ton monde</div>
          <div className="world-bubbles" aria-label="Les mondes">
            {WORLDS.map((w, i) => (
              <button
                key={w.id}
                className="wbubble"
                style={{ ['--d' as string]: `${-i * 0.9}s`, ['--s' as string]: [1, 0.86, 1.08, 0.9, 0.96][i] }}
                onClick={() => {
                  onTheme(w.id);
                  setChoosing(true);
                }}
              >
                <span className="wbubble-ball" style={{ background: w.swatch }}>
                  <span>{w.emoji}</span>
                </span>
                <span className="wbubble-name">{w.name}</span>
              </button>
            ))}
          </div>
          </div>
        )}
      </div>

      {!choosing ? (
        <div className="menu">
          {canPlay ? (
            <button className="btn big play" onClick={() => setChoosing(true)}>
              ▶ Jouer
              <small>
                encore {gamesLabel(left)} aujourd'hui
              </small>
            </button>
          ) : (
            <div className="tomorrow glass">
              <span className="tomorrow-moon">🌙</span>
              <div>
                <b>À demain !</b>
                <span>Tu as joué tes {gamesLabel(GAMES_PER_DAY)} aujourd'hui. Bravo ! Tu peux encore regarder ton chemin et ta maison.</span>
              </div>
            </div>
          )}
          <div className="menu-row">
            <button className="tile" onClick={onPath}>
              <span>🗺️</span>Mon chemin
            </button>
            <button className="tile" onClick={onHouse}>
              <span>🏠</span>Ma maison
            </button>
            <button className="tile" onClick={onShop}>
              <span>🎩</span>Boutique
            </button>
          </div>
        </div>
      ) : (
        <div className="card chooser glass">
          <div className="label">Où jouer ?</div>
          <div className="worlds" ref={worldsRef} role="radiogroup" aria-label="Monde">
            {WORLDS.map((w) => (
              <button
                key={w.id}
                role="radio"
                aria-checked={theme === w.id}
                className={`world ${theme === w.id ? 'on' : ''}`}
                style={{ background: w.swatch }}
                onClick={() => onTheme(w.id)}
              >
                <span className="world-emoji">{w.emoji}</span>
                <span className="world-name">{w.name}</span>
              </button>
            ))}
          </div>
          <div className="label">Quels calculs ?</div>
          <div className="op-pick">
            {ops.map((o) => (
              <button key={o} className="btn op" onClick={() => onPlay([o])}>
                <span className="op-symbol">{OP_INFO[o].symbol}</span> {OP_INFO[o].label}
              </button>
            ))}
            {ops.length > 1 && (
              <button className="btn op mix" onClick={() => onPlay(ops)}>
                🎲 Tout mélangé
              </button>
            )}
          </div>
          <button className="link" onClick={() => setChoosing(false)}>
            Retour
          </button>
        </div>
      )}
    </div>
  );
}
