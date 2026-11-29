/** The creatures that spit bubbles: dolphins in the sea, flying saucers in space. */

export function Dolphin({ color = '#5b9bd5' }: { color?: string }) {
  return (
    <svg viewBox="0 0 120 90" width="100%" height="100%" aria-hidden>
      {/* tail */}
      <path d="M18 62 L2 50 L6 66 L0 80 L20 70 Z" fill={color} />
      {/* body arching up, snout at the top-right */}
      <path
        d="M16 66 C 22 40 50 24 78 22 C 86 14 96 10 104 14 C 98 16 96 20 98 24 C 108 26 114 30 116 34 C 104 38 92 36 84 40 C 70 58 46 74 16 66 Z"
        fill={color}
      />
      {/* belly */}
      <path d="M22 66 C 46 70 68 58 82 40 C 90 38 100 38 112 35 C 100 44 84 44 78 50 C 64 66 44 74 22 66 Z" fill="#dff1ff" />
      {/* dorsal fin */}
      <path d="M48 32 C 50 20 56 12 64 10 C 60 18 60 24 62 28 Z" fill={color} />
      {/* flipper */}
      <path d="M58 54 C 56 64 50 70 44 72 C 50 64 50 58 50 54 Z" fill={color} opacity=".85" />
      <circle cx="92" cy="27" r="3" fill="#1d2b3a" />
      <circle cx="93" cy="26" r="1" fill="#fff" />
      <path d="M100 33 Q106 35 112 34" stroke="#1d2b3a" strokeWidth="1.5" fill="none" strokeLinecap="round" />
    </svg>
  );
}

export function Saucer({ color = '#9d4edd' }: { color?: string }) {
  return (
    <svg viewBox="0 0 120 80" width="100%" height="100%" aria-hidden>
      <path d="M40 46 L20 78 M80 46 L100 78" stroke="rgba(255,255,150,.0)" />
      <path d="M34 50 L14 80 L106 80 L86 50 Z" fill="rgba(255,240,150,.18)" />
      <ellipse cx="60" cy="34" rx="22" ry="20" fill="rgba(180,240,255,.55)" stroke="#fff" strokeOpacity=".6" />
      <circle cx="60" cy="34" r="9" fill="#90be6d" />
      <circle cx="56" cy="32" r="2.5" fill="#1d2b3a" />
      <circle cx="64" cy="32" r="2.5" fill="#1d2b3a" />
      <path d="M56 38 Q60 41 64 38" stroke="#1d2b3a" strokeWidth="1.5" fill="none" strokeLinecap="round" />
      <ellipse cx="60" cy="48" rx="54" ry="14" fill={color} />
      <ellipse cx="60" cy="44" rx="40" ry="6" fill="rgba(255,255,255,.3)" />
      {[18, 39, 60, 81, 102].map((x, i) => (
        <circle key={x} cx={x} cy={51} r="3.5" fill={i % 2 ? '#ffd166' : '#06d6a0'} className="saucer-light" style={{ animationDelay: `${i * 0.15}s` }} />
      ))}
    </svg>
  );
}
