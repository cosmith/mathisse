import { HOUSE_STAGES } from '../items';
import type { Profile } from '../store';
import { Avatar } from '../components/Avatar';
import { Currency } from './Home';
import * as sfx from '../sound';

function HouseArt({ stage }: { stage: number }) {
  const has = (i: number) => stage > i;
  return (
    <svg viewBox="0 0 320 240" className="house-art" aria-hidden>
      <rect width="320" height="240" fill="#bfe9ff" />
      {has(11) && (
        <g opacity=".75" fill="none" strokeWidth="9">
          {['#ff595e', '#ffca3a', '#8ac926', '#1982c4', '#6a4c93'].map((c, i) => (
            <path key={c} d={`M${10 + i * 9} 200 A ${150 - i * 9} ${150 - i * 9} 0 0 1 ${310 - i * 9} 200`} stroke={c} />
          ))}
        </g>
      )}
      <circle cx="275" cy="40" r="22" fill="#ffd166" />
      <ellipse cx="60" cy="45" rx="30" ry="12" fill="#fff" />
      <ellipse cx="80" cy="38" rx="20" ry="12" fill="#fff" />
      <rect y="196" width="320" height="44" fill="#8fd16a" />
      {has(0) && <rect x="90" y="186" width="140" height="12" fill="#9c8b7a" rx="2" />}
      {has(1) && (
        <g>
          <rect x="100" y="116" width="120" height="72" fill="#f4a261" />
          {[0, 1, 2, 3, 4, 5].map((r) => (
            <path key={r} d={`M100 ${128 + r * 12} H220`} stroke="#d8834a" strokeWidth="1.5" />
          ))}
        </g>
      )}
      {has(2) && (
        <g>
          <rect x="147" y="146" width="26" height="42" rx="12" fill="#8d5524" />
          <circle cx="167" cy="168" r="2.5" fill="#ffd166" />
        </g>
      )}
      {has(3) && (
        <g fill="#cdeffd" stroke="#fff" strokeWidth="3">
          <rect x="112" y="132" width="24" height="22" />
          <rect x="184" y="132" width="24" height="22" />
        </g>
      )}
      {has(4) && <path d="M90 118 L160 66 L230 118 Z" fill="#e63946" />}
      {has(5) && (
        <g>
          <rect x="190" y="70" width="16" height="32" fill="#9c6644" />
          <circle cx="202" cy="58" r="6" fill="#fff" opacity=".8" />
          <circle cx="210" cy="46" r="8" fill="#fff" opacity=".6" />
        </g>
      )}
      {has(6) &&
        [70, 82, 240, 252, 264].map((x, i) => (
          <g key={x}>
            <path d={`M${x} 200 V190`} stroke="#2d6a4f" strokeWidth="2" />
            <circle cx={x} cy={188} r="5" fill={['#ff70a6', '#ffd166', '#ff9770', '#c77dff', '#ff70a6'][i]} />
          </g>
        ))}
      {has(7) && (
        <g>
          <rect x="34" y="140" width="12" height="58" fill="#8d5524" />
          <circle cx="40" cy="128" r="28" fill="#2d9a4f" />
          <circle cx="24" cy="142" r="18" fill="#38b360" />
          <circle cx="58" cy="140" r="18" fill="#38b360" />
        </g>
      )}
      {has(8) && (
        <g fill="#fff" stroke="#ddd">
          {Array.from({ length: 14 }, (_, i) => (i < 5 || i > 8 ? <rect key={i} x={6 + i * 22} y="200" width="10" height="26" rx="3" /> : null))}
          <rect x="0" y="208" width="100" height="5" />
          <rect x="200" y="208" width="120" height="5" />
        </g>
      )}
      {has(9) && (
        <g>
          <path d="M160 66 V36" stroke="#555" strokeWidth="2" />
          <path d="M160 36 L182 43 L160 50 Z" fill="#06d6a0" />
        </g>
      )}
      {has(10) && <text x="236" y="196" fontSize="26">🐈</text>}
    </svg>
  );
}

export function House({ profile, update, onBack }: { profile: Profile; update: (fn: (p: Profile) => Profile) => void; onBack: () => void }) {
  const next = HOUSE_STAGES[profile.house];
  const canBuild = next && profile.bricks >= next.cost;

  const build = () => {
    if (!next || !canBuild) return;
    sfx.fanfare();
    update((p) => ({ ...p, bricks: p.bricks - next.cost, house: p.house + 1 }));
  };

  return (
    <div className="screen house">
      <div className="topbar">
        <button className="link" onClick={onBack}>
          ← Retour
        </button>
        <Currency p={profile} />
      </div>
      <h1>🏠 La maison de {profile.name}</h1>
      <div className="house-wrap card">
        <HouseArt stage={profile.house} />
        {profile.house >= 3 && (
          <div className="house-avatar">
            <Avatar avatar={profile.avatar} size={54} />
          </div>
        )}
      </div>
      {next ? (
        <div className="card center">
          <p>
            Prochaine étape : <b>{next.name}</b>
          </p>
          <div className="bar wide">
            <div className="bar-mastered" style={{ width: `${Math.min(1, profile.bricks / next.cost) * 100}%` }} />
          </div>
          <p>
            🧱 {Math.min(profile.bricks, next.cost)} / {next.cost}
          </p>
          <button className="btn big" disabled={!canBuild} onClick={build}>
            {canBuild ? '🔨 Construire !' : 'Pas encore assez de briques'}
          </button>
          <p className="hint">Tu gagnes des briques en jouant (1 toutes les 5 bulles) et 3 briques à chaque calcul maîtrisé.</p>
        </div>
      ) : (
        <div className="card center">
          <h2>🎉 Ta maison est finie !</h2>
        </div>
      )}
    </div>
  );
}
