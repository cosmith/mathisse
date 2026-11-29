import { useState } from 'react';
import { OP_INFO, type Op } from '../facts';
import { dueFacts, opStats } from '../progress';
import { enabledOps, type Profile, type Theme } from '../store';
import { Avatar } from '../components/Avatar';

export function Currency({ p }: { p: Profile }) {
  return (
    <div className="currency">
      <span>🪙 {p.coins}</span>
      <span>⭐ {p.stars}</span>
      <span>🧱 {p.bricks}</span>
    </div>
  );
}

export function Home({
  profile,
  theme,
  onTheme,
  onPlay,
  onTree,
  onShop,
  onHouse,
  onSwitch,
}: {
  profile: Profile;
  theme: Theme;
  onTheme: (t: Theme) => void;
  onPlay: (ops: Op[]) => void;
  onTree: () => void;
  onShop: () => void;
  onHouse: () => void;
  onSwitch: () => void;
}) {
  const ops = enabledOps(profile);
  const [choosing, setChoosing] = useState(false);
  const due = dueFacts(profile, ops, Date.now()).length;

  return (
    <div className="screen home">
      <div className="topbar">
        <button className="link" onClick={onSwitch}>
          ← Changer de joueur
        </button>
        <Currency p={profile} />
      </div>
      <div className="hero">
        <Avatar avatar={profile.avatar} size={130} className="bounce-soft" />
        <h1>Salut {profile.name} !</h1>
        <p className="subtitle">
          {due > 0 ? `${due} calcul${due > 1 ? 's' : ''} à revoir aujourd'hui` : 'Prêt·e pour de nouveaux calculs ?'}
        </p>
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
      </div>

      {!choosing ? (
        <div className="menu">
          <button className="btn big play" onClick={() => setChoosing(true)}>
            🫧 Jouer aux bulles
          </button>
          <div className="menu-row">
            <button className="tile" onClick={onTree}>
              <span>🌳</span>Mon arbre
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
        <div className="card chooser">
          <div className="label">Où jouer ?</div>
          <div className="theme-pick">
            <button className={`theme-btn sea ${theme === 'sea' ? 'on' : ''}`} onClick={() => onTheme('sea')}>
              🐬 La mer
            </button>
            <button className={`theme-btn space ${theme === 'space' ? 'on' : ''}`} onClick={() => onTheme('space')}>
              🛸 L'espace
            </button>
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
