import { lazy, Suspense, useEffect, useRef, useState } from 'react';
import { HOUSE_STAGES } from '../items';
import type { Profile } from '../store';
import { Avatar } from '../components/Avatar';
import { Currency } from './Home';
import * as sfx from '../sound';

// three.js scene, loaded on demand (shares its chunk with the game stage).
const HouseScene = lazy(() => import('../three/house/HouseScene'));

export function House({ profile, update, onBack }: { profile: Profile; update: (fn: (p: Profile) => Profile) => void; onBack: () => void }) {
  const next = HOUSE_STAGES[profile.house];
  const canBuild = !!next && profile.bricks >= next.cost;
  const [built, setBuilt] = useState<{ index: number } | null>(null);
  const [hint, setHint] = useState(true);
  const avatarRef = useRef<HTMLDivElement>(null);
  const [avatarSvg, setAvatarSvg] = useState('');

  // The 3D scene draws the avatar from its SVG markup.
  useEffect(() => {
    setAvatarSvg(avatarRef.current?.innerHTML ?? '');
  }, [profile.avatar]);

  useEffect(() => {
    const id = window.setTimeout(() => setHint(false), 4000);
    return () => window.clearTimeout(id);
  }, []);

  const build = () => {
    if (!next || !canBuild) return;
    sfx.fanfare();
    setBuilt({ index: profile.house });
    update((p) => ({ ...p, bricks: p.bricks - next.cost, house: p.house + 1 }));
  };

  const done = profile.house >= HOUSE_STAGES.length;

  return (
    <div className="house-screen">
      <div ref={avatarRef} hidden>
        <Avatar avatar={profile.avatar} size={384} wide />
      </div>
      <Suspense fallback={<div className="house-canvas house-loading" />}>
        <HouseScene stage={profile.house} built={built} avatarSvg={avatarSvg} flagColor={profile.avatar.color} />
      </Suspense>

      <div className="house-ui">
        <div className="topbar">
          <button className="link pill" onClick={onBack}>
            ← Retour
          </button>
          <Currency p={profile} />
        </div>
        <div className="house-title">La maison de {profile.name}</div>
        <div className={`house-hint ${hint ? '' : 'gone'}`}>👆 Fais tourner la maison avec ton doigt</div>

        <div className="house-card glass">
          {done ? (
            <div className="center">
              <h2>🎉 Ta maison est finie !</h2>
              <p className="hint">Touche le chat… et toi-même 😉</p>
            </div>
          ) : (
            <>
              <div className="house-steps" aria-label={`Étape ${profile.house + 1} sur ${HOUSE_STAGES.length}`}>
                {HOUSE_STAGES.map((s, i) => (
                  <i key={s.name} className={i < profile.house ? 'on' : i === profile.house ? 'next' : ''} />
                ))}
              </div>
              <div className="house-next">
                <div>
                  <small>
                    Étape {profile.house + 1}/{HOUSE_STAGES.length} · en bleu sur l'île
                  </small>
                  <b>{next.name}</b>
                </div>
                <span className="house-cost">🧱 {Math.min(profile.bricks, next.cost)}/{next.cost}</span>
              </div>
              <div className="bar wide">
                <div className="bar-mastered" style={{ width: `${Math.min(1, profile.bricks / next.cost) * 100}%` }} />
              </div>
              <button className="btn big build" disabled={!canBuild} onClick={build}>
                {canBuild ? '🔨 Construire !' : `Encore ${next.cost - profile.bricks} 🧱`}
              </button>
              {!canBuild && <p className="hint">1 brique toutes les 5 réponses justes, 3 briques par calcul maîtrisé.</p>}
            </>
          )}
        </div>
      </div>
    </div>
  );
}
