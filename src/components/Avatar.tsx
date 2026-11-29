import type { Avatar as AvatarT } from '../store';

const INK = '#2b2d42';

function Head({ id }: { id: string | null }) {
  switch (id) {
    case 'cap':
      return (
        <g>
          <path d="M33 42 Q60 8 87 42 Z" fill="#e63946" />
          <path d="M82 39 Q102 36 107 43 Q94 48 82 44 Z" fill="#c1121f" />
          <circle cx="60" cy="18" r="4" fill="#c1121f" />
        </g>
      );
    case 'hat':
      return (
        <g>
          <rect x="40" y="-2" width="40" height="34" rx="4" fill={INK} />
          <rect x="40" y="22" width="40" height="6" fill="#e63946" />
          <rect x="28" y="30" width="64" height="8" rx="4" fill={INK} />
        </g>
      );
    case 'crown':
      return (
        <g>
          <path d="M37 38 L39 12 L50 25 L60 6 L70 25 L81 12 L83 38 Z" fill="#ffd166" stroke="#e0a800" strokeWidth="2" strokeLinejoin="round" />
          <circle cx="60" cy="30" r="4" fill="#ef476f" />
          <circle cx="47" cy="32" r="3" fill="#06d6a0" />
          <circle cx="73" cy="32" r="3" fill="#118ab2" />
        </g>
      );
    case 'wizard':
      return (
        <g>
          <path d="M32 40 L66 -12 L88 40 Z" fill="#5a189a" />
          <ellipse cx="60" cy="40" rx="32" ry="6" fill="#3c096c" />
          <text x="54" y="22" fontSize="12" fill="#ffd166">★</text>
          <text x="66" y="6" fontSize="8" fill="#ffd166">★</text>
          <text x="44" y="34" fontSize="8" fill="#ffd166">★</text>
        </g>
      );
    case 'flower':
      return (
        <g transform="translate(80 32)">
          {[0, 72, 144, 216, 288].map((a) => (
            <ellipse key={a} cx="0" cy="-8" rx="6" ry="8" fill="#ff70a6" transform={`rotate(${a})`} />
          ))}
          <circle r="5" fill="#ffd166" />
        </g>
      );
    case 'headphones':
      return (
        <g>
          <path d="M20 66 Q20 18 60 18 Q100 18 100 66" fill="none" stroke={INK} strokeWidth="6" strokeLinecap="round" />
          <rect x="11" y="56" width="16" height="24" rx="7" fill="#ef476f" />
          <rect x="93" y="56" width="16" height="24" rx="7" fill="#ef476f" />
        </g>
      );
    default:
      return null;
  }
}

function Face({ id }: { id: string | null }) {
  switch (id) {
    case 'glasses':
      return (
        <g fill="rgba(255,255,255,.15)" stroke={INK} strokeWidth="3">
          <circle cx="47" cy="66" r="12" />
          <circle cx="73" cy="66" r="12" />
          <path d="M59 66 L61 66" />
        </g>
      );
    case 'sunglasses':
      return (
        <g>
          <rect x="33" y="57" width="26" height="17" rx="7" fill={INK} />
          <rect x="61" y="57" width="26" height="17" rx="7" fill={INK} />
          <path d="M57 63 L63 63" stroke={INK} strokeWidth="3" />
          <path d="M37 61 L43 61" stroke="#fff" strokeWidth="2" strokeLinecap="round" opacity=".7" />
        </g>
      );
    case 'mustache':
      return <path d="M60 79 C 52 74 42 76 40 83 C 48 82 54 83 60 81 C 66 83 72 82 80 83 C 78 76 68 74 60 79 Z" fill="#6b4226" />;
    default:
      return null;
  }
}

export function Avatar({ avatar, size = 120, className }: { avatar: AvatarT; size?: number; className?: string }) {
  const c = avatar.color;
  return (
    <svg className={className} viewBox="0 -15 120 145" width={size} height={(size * 145) / 120} aria-hidden>
      <ellipse cx="60" cy="123" rx="32" ry="5" fill="rgba(0,0,0,.12)" />
      <ellipse cx="44" cy="114" rx="12" ry="7" fill={c} />
      <ellipse cx="76" cy="114" rx="12" ry="7" fill={c} />
      <ellipse cx="44" cy="114" rx="12" ry="7" fill="rgba(0,0,0,.18)" />
      <ellipse cx="76" cy="114" rx="12" ry="7" fill="rgba(0,0,0,.18)" />
      <ellipse cx="19" cy="86" rx="7" ry="12" fill={c} transform="rotate(25 19 86)" />
      <ellipse cx="101" cy="86" rx="7" ry="12" fill={c} transform="rotate(-25 101 86)" />
      <path d="M60 30 C 92 30 104 58 102 84 C 100 108 82 116 60 116 C 38 116 20 108 18 84 C 16 58 28 30 60 30 Z" fill={c} />
      <ellipse cx="60" cy="94" rx="25" ry="17" fill="rgba(255,255,255,.35)" />
      <ellipse cx="38" cy="50" rx="10" ry="6" fill="rgba(255,255,255,.45)" transform="rotate(-35 38 50)" />
      <ellipse cx="47" cy="66" rx="9" ry="10" fill="#fff" />
      <ellipse cx="73" cy="66" rx="9" ry="10" fill="#fff" />
      <circle cx="48" cy="67.5" r="5.5" fill={INK} />
      <circle cx="74" cy="67.5" r="5.5" fill={INK} />
      <circle cx="50" cy="65" r="2" fill="#fff" />
      <circle cx="76" cy="65" r="2" fill="#fff" />
      <ellipse cx="35" cy="80" rx="6" ry="3.5" fill="#ff5d8f" opacity=".45" />
      <ellipse cx="85" cy="80" rx="6" ry="3.5" fill="#ff5d8f" opacity=".45" />
      <path d="M51 82 Q60 91 69 82" stroke={INK} strokeWidth="3" fill="none" strokeLinecap="round" />
      <Face id={avatar.face} />
      <Head id={avatar.head} />
    </svg>
  );
}
