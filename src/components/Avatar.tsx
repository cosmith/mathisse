import { useLayoutEffect, useRef, useState, type ReactNode } from 'react';
import type { Avatar as AvatarT } from '../store';

const INK = '#2b2d42';

/*
 * The avatar is drawn in a 120 x 145 box (viewBox 0 -15 120 145): body from y 30 to 116,
 * eyes at y 66, right hand at (106, 96), ground at y 123.
 * Things held in the hand, wings and pets go past that box: `wide` frames them all.
 */

function Head({ id }: { id: string | null | undefined }) {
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
          <text x="54" y="22" fontSize="12" fill="#ffd166">
            ★
          </text>
          <text x="66" y="6" fontSize="8" fill="#ffd166">
            ★
          </text>
          <text x="44" y="34" fontSize="8" fill="#ffd166">
            ★
          </text>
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
    case 'bow':
      return (
        <g transform="translate(82 36) rotate(15)">
          <path d="M0 0 L-17 -10 Q-20 0 -17 10 Z" fill="#ff5d8f" />
          <path d="M0 0 L17 -10 Q20 0 17 10 Z" fill="#ff5d8f" />
          <circle r="5" fill="#ff8fab" />
        </g>
      );
    case 'party':
      return (
        <g>
          <path d="M44 38 L60 -6 L76 38 Z" fill="#7b5cff" />
          <path d="M49 25 H71 M53 14 H67 M47 33 H73" stroke="#ffd166" strokeWidth="4" />
          <circle cx="60" cy="-7" r="5.5" fill="#ff5d8f" />
        </g>
      );
    case 'beanie':
      return (
        <g>
          <path d="M30 44 Q30 6 60 6 Q90 6 90 44 Z" fill="#ef476f" />
          <path d="M45 13 V38 M60 7 V38 M75 13 V38" stroke="rgba(0,0,0,.12)" strokeWidth="3" />
          <rect x="27" y="36" width="66" height="12" rx="6" fill="#ffd166" />
          <circle cx="60" cy="4" r="8" fill="#fff" />
        </g>
      );
    case 'pirate':
      return (
        <g>
          <path d="M20 42 Q40 32 60 32 Q80 32 100 42 Q98 18 82 14 Q72 2 60 2 Q48 2 38 14 Q22 18 20 42 Z" fill={INK} />
          <path d="M22 40 Q60 28 98 40" stroke="#ffd166" strokeWidth="3" fill="none" />
          <circle cx="60" cy="18" r="6.5" fill="#fff" />
          <circle cx="57.6" cy="17" r="1.6" fill={INK} />
          <circle cx="62.4" cy="17" r="1.6" fill={INK} />
          <path d="M55 26 L65 30 M65 26 L55 30" stroke="#fff" strokeWidth="2.2" strokeLinecap="round" />
        </g>
      );
    case 'viking':
      return (
        <g>
          <path d="M26 30 C 10 26 6 10 12 -2 C 15 12 22 18 34 22 Z" fill="#f4e7cc" stroke="#c9ad82" strokeWidth="2" />
          <path d="M94 30 C 110 26 114 10 108 -2 C 105 12 98 18 86 22 Z" fill="#f4e7cc" stroke="#c9ad82" strokeWidth="2" />
          <path d="M30 44 Q30 10 60 10 Q90 10 90 44 Z" fill="#aab3c3" />
          <path d="M60 11 V38" stroke="#8d6e4a" strokeWidth="6" />
          <rect x="28" y="37" width="64" height="9" rx="4" fill="#8d6e4a" />
          {[36, 48, 72, 84].map((x) => (
            <circle key={x} cx={x} cy="41.5" r="1.8" fill="#ffd166" />
          ))}
        </g>
      );
    case 'knight':
      return (
        <g>
          <path d="M60 10 C 64 -8 80 -14 86 -6 C 78 -6 70 0 66 12 Z" fill="#e63946" />
          <path d="M27 58 Q25 10 60 10 Q95 10 93 58 L84 58 Q84 31 60 31 Q36 31 36 58 Z" fill="#cdd5e0" stroke="#8a95a8" strokeWidth="2" />
          <path d="M60 11 V31" stroke="#8a95a8" strokeWidth="3" />
          <circle cx="31" cy="50" r="2" fill="#8a95a8" />
          <circle cx="89" cy="50" r="2" fill="#8a95a8" />
        </g>
      );
    case 'unicorn':
      return (
        <g>
          <path d="M34 42 L30 24 L46 34 Z" fill="#fff" stroke="#f4a6c9" strokeWidth="2" strokeLinejoin="round" />
          <path d="M86 42 L90 24 L74 34 Z" fill="#fff" stroke="#f4a6c9" strokeWidth="2" strokeLinejoin="round" />
          <path d="M52 34 L60 -6 L68 34 Z" fill="#fff4b8" stroke="#f4b740" strokeWidth="2" strokeLinejoin="round" />
          <path d="M54 25 L66 20 M56 15 L64 11 M57.5 6 L62.5 3" stroke="#f4b740" strokeWidth="2" />
        </g>
      );
    case 'astronaut':
      return (
        <g>
          <circle cx="60" cy="72" r="54" fill="rgba(190,235,255,.22)" stroke="#e8f6ff" strokeWidth="4" />
          <path d="M28 44 A40 40 0 0 1 58 26" stroke="#fff" strokeWidth="5" fill="none" strokeLinecap="round" opacity=".85" />
          <path d="M60 18 V4" stroke="#c9d1dc" strokeWidth="3" />
          <circle cx="60" cy="2" r="4.5" fill="#ff4d6d" />
        </g>
      );
    case 'diamond':
      return (
        <g>
          <path d="M30 40 L32 8 L45 24 L60 -2 L75 24 L88 8 L90 40 Z" fill="#eaf6ff" stroke="#8ccaff" strokeWidth="2.5" strokeLinejoin="round" />
          <path d="M60 -2 V40 M45 24 L40 40 M75 24 L80 40" stroke="#c4e6ff" strokeWidth="1.5" />
          <polygon points="60,20 67,29 60,38 53,29" fill="#4cc9f0" />
          <polygon points="40,27 45,33 40,39 35,33" fill="#f15bb5" />
          <polygon points="80,27 85,33 80,39 75,33" fill="#9b5de5" />
          <circle cx="60" cy="-2" r="3.5" fill="#fff" />
          <path d="M96 4 l2 5 l5 2 l-5 2 l-2 5 l-2 -5 l-5 -2 l5 -2z M22 14 l1.5 4 l4 1.5 l-4 1.5 l-1.5 4 l-1.5 -4 l-4 -1.5 l4 -1.5z" fill="#fff" />
        </g>
      );
    default:
      return null;
  }
}

function Face({ id }: { id: string | null | undefined }) {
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
    case 'clown':
      return (
        <g>
          <circle cx="60" cy="77" r="7.5" fill="#ff3b3b" />
          <circle cx="57.5" cy="74.5" r="2.2" fill="#fff" opacity=".7" />
        </g>
      );
    case 'hearts':
      return (
        <g fill="rgba(255,80,140,.3)" stroke="#ff3d81" strokeWidth="3" strokeLinejoin="round">
          {[47, 73].map((x) => (
            <path key={x} transform={`translate(${x} 62) scale(1.05)`} d="M0 -3 C -5 -12 -16 -7 -12 2 C -9 8 -3 11 0 15 C 3 11 9 8 12 2 C 16 -7 5 -12 0 -3 Z" />
          ))}
          <path d="M58 64 L62 64" fill="none" />
        </g>
      );
    case 'eyepatch':
      return (
        <g>
          <path d="M22 52 L98 60" stroke={INK} strokeWidth="3" />
          <ellipse cx="73" cy="66" rx="12" ry="11" fill={INK} />
        </g>
      );
    case 'beard':
      return (
        <g>
          <path d="M34 84 Q38 122 60 130 Q82 122 86 84 Q72 96 60 92 Q48 96 34 84 Z" fill="#f6f6fa" stroke="#d6d9e4" strokeWidth="2" />
          <path d="M60 85 C 52 78 42 80 39 88 C 48 87 54 88 60 86 C 66 88 72 87 81 88 C 78 80 68 78 60 85 Z" fill="#fff" stroke="#d6d9e4" strokeWidth="1.5" />
        </g>
      );
    case 'mask':
      return (
        <g>
          <path
            fillRule="evenodd"
            d="M26 62 Q32 52 47 54 Q56 56 60 59 Q64 56 73 54 Q88 52 94 62 Q92 76 76 77 Q66 77 60 71 Q54 77 44 77 Q28 76 26 62 Z M47 66 m-8 0 a8 8 0 1 0 16 0 a8 8 0 1 0 -16 0 Z M73 66 m-8 0 a8 8 0 1 0 16 0 a8 8 0 1 0 -16 0 Z"
            fill="#e63946"
          />
          <path d="M26 62 L14 58 M26 64 L14 70" stroke="#e63946" strokeWidth="3" strokeLinecap="round" />
        </g>
      );
    case 'diving':
      return (
        <g>
          <path d="M30 62 L18 58 M90 62 L102 58" stroke={INK} strokeWidth="3" />
          <rect x="31" y="53" width="58" height="26" rx="12" fill="rgba(160,225,255,.45)" stroke="#ff9f1c" strokeWidth="5" />
          <path d="M38 58 L46 58" stroke="#fff" strokeWidth="2.5" strokeLinecap="round" opacity=".8" />
          <path d="M92 74 Q102 74 102 62 V30" stroke="#ffd166" strokeWidth="5" fill="none" strokeLinecap="round" />
          <rect x="98" y="24" width="8" height="8" rx="3" fill="#ff9f1c" />
        </g>
      );
    case 'visor':
      return (
        <g>
          <rect x="26" y="56" width="68" height="18" rx="9" fill="#1d2b3a" />
          <rect x="29" y="59" width="62" height="12" rx="6" fill="#00e5ff" opacity=".9" />
          <rect x="32" y="60.5" width="22" height="3" rx="1.5" fill="#fff" opacity=".8" />
          <path d="M94 65 L104 65" stroke="#1d2b3a" strokeWidth="3" />
          <circle cx="105" cy="65" r="2.5" fill="#ff4d6d" />
        </g>
      );
    default:
      return null;
  }
}

/* ------------------------------------------------------------------ held in the right hand
 * Local coordinates: the grip is at (0, 0) and the object points up (negative y). */

interface Held {
  rot: number;
  el: ReactNode;
}

const STAR = 'M0 -9 L2.6 -3 L9 -2.8 L4 1.3 L5.6 7.6 L0 4 L-5.6 7.6 L-4 1.3 L-9 -2.8 L-2.6 -3 Z';

function held(id: string | null | undefined): Held | null {
  switch (id) {
    case 'lollipop':
      return {
        rot: 15,
        el: (
          <g>
            <rect x="-1.6" y="-30" width="3.2" height="34" rx="1.5" fill="#fff" stroke="#ddd" />
            <circle cy="-40" r="12" fill="#ff70a6" />
            <path d="M0 -40 m-7 0 a7 7 0 1 1 7 7 a4 4 0 1 1 -4 -4" stroke="#fff" strokeWidth="2.6" fill="none" />
          </g>
        ),
      };
    case 'balloon':
      return {
        rot: 6,
        el: (
          <g>
            <path d="M0 0 Q6 -20 0 -40 Q-6 -56 4 -68" stroke="#9aa0ad" fill="none" strokeWidth="1.3" />
            <ellipse cx="6" cy="-84" rx="14" ry="17" fill="#4dabf7" />
            <path d="M2 -68 L10 -68 L6 -64 Z" fill="#4dabf7" />
            <ellipse cx="1" cy="-90" rx="4" ry="6" fill="#fff" opacity=".5" />
          </g>
        ),
      };
    case 'icecream':
      return {
        rot: 10,
        el: (
          <g>
            <path d="M-8 -14 L8 -14 L0 6 Z" fill="#e0a96d" />
            <path d="M-6 -10 L4 -2 M6 -10 L-4 -2 M-3 -14 L3 -6" stroke="#b9824a" strokeWidth="1.2" />
            <circle cy="-21" r="9" fill="#ff8fab" />
            <circle cx="-2" cy="-31" r="8" fill="#fff3b0" />
            <circle cx="3" cy="-40" r="3" fill="#e63946" />
          </g>
        ),
      };
    case 'woodsword':
      return {
        rot: 25,
        el: (
          <g>
            <path d="M-3.8 -6 L-3.8 -44 L0 -51 L3.8 -44 L3.8 -6 Z" fill="#d9a066" stroke="#9c6b3e" strokeWidth="1.5" />
            <rect x="-11" y="-9" width="22" height="5" rx="2" fill="#9c6b3e" />
            <rect x="-2.6" y="-5" width="5.2" height="11" fill="#7a4e2a" />
          </g>
        ),
      };
    case 'fishing':
      return {
        rot: 8,
        el: (
          <g>
            <path d="M0 8 L6 -72" stroke="#8d5a34" strokeWidth="3" strokeLinecap="round" />
            <path d="M6 -72 Q30 -64 30 -22" stroke="#c9cdd6" strokeWidth="1" fill="none" />
            <g transform="translate(30 -16)">
              <ellipse rx="7" ry="4" fill="#ff9f1c" />
              <path d="M6 0 L11 -4 L11 4 Z" fill="#ff9f1c" />
              <circle cx="-3" cy="-1" r="1" fill={INK} />
            </g>
            <circle cx="1" cy="-6" r="4" fill="#555" />
          </g>
        ),
      };
    case 'shield':
      return {
        rot: 0,
        el: (
          <g transform="translate(4 -6)">
            <circle r="18" fill="#3a86ff" stroke="#ffd166" strokeWidth="4" />
            <circle r="11" fill="none" stroke="#a9c9ff" strokeWidth="2" />
            <path d={STAR} fill="#ffd166" />
          </g>
        ),
      };
    case 'wand':
      return {
        rot: 20,
        el: (
          <g>
            <rect x="-2" y="-40" width="4" height="46" rx="2" fill="#3c096c" />
            <rect x="-2" y="-40" width="4" height="7" fill="#fff" />
            <path d={STAR} transform="translate(0 -50) scale(1.1)" fill="#ffd166" stroke="#f4a300" strokeWidth="1" />
            <circle cx="12" cy="-58" r="1.8" fill="#ffd166" />
            <circle cx="-10" cy="-62" r="1.4" fill="#ffd166" />
            <circle cx="8" cy="-42" r="1.2" fill="#ffd166" />
          </g>
        ),
      };
    case 'guitar':
      return {
        rot: 38,
        el: (
          <g transform="translate(0 6)">
            <rect x="-2.2" y="-56" width="4.4" height="38" fill="#7a4e2a" />
            <rect x="-4" y="-64" width="8" height="10" rx="2" fill="#3d1a00" />
            <circle cy="-2" r="12" fill="#e85d04" />
            <circle cy="-16" r="9" fill="#e85d04" />
            <circle cy="-6" r="3.6" fill="#3d1a00" />
            <path d="M-1 -56 V4 M1 -56 V4" stroke="#fff" strokeWidth=".5" opacity=".8" />
          </g>
        ),
      };
    case 'trident':
      return {
        rot: 18,
        el: (
          <g>
            <rect x="-2" y="-60" width="4" height="72" rx="2" fill="#e9b949" />
            <path d="M-12 -58 Q0 -50 12 -58" stroke="#e9b949" strokeWidth="4" fill="none" />
            <path d="M-12 -58 V-72 M0 -60 V-82 M12 -58 V-72" stroke="#e9b949" strokeWidth="4" strokeLinecap="round" />
            <path d="M-15 -70 L-12 -78 L-9 -70 Z M-3 -80 L0 -88 L3 -80 Z M9 -70 L12 -78 L15 -70 Z" fill="#e9b949" />
          </g>
        ),
      };
    case 'sword':
      return {
        rot: 25,
        el: (
          <g>
            <path d="M-4.2 -8 L-4.2 -60 L0 -68 L4.2 -60 L4.2 -8 Z" fill="#e6ebf2" stroke="#9aa5b8" strokeWidth="1.5" />
            <path d="M0 -10 V-62" stroke="#c4ccd9" strokeWidth="1.2" />
            <path d="M-15 -10 Q0 -15 15 -10 L15 -6 Q0 -10 -15 -6 Z" fill="#ffc83d" />
            <rect x="-2.6" y="-6" width="5.2" height="13" fill="#6b3a2a" />
            <circle cy="9" r="3.6" fill="#ffc83d" />
            <circle cy="-9" r="2.4" fill="#e63946" />
          </g>
        ),
      };
    case 'laser':
      return {
        rot: 25,
        el: (
          <g>
            <rect x="-6" y="-74" width="12" height="68" rx="6" fill="#4cc9f0" opacity=".3" />
            <rect x="-3.6" y="-71" width="7.2" height="64" rx="3.6" fill="#4cc9f0" />
            <rect x="-1.8" y="-69" width="3.6" height="60" rx="1.8" fill="#f0fdff" />
            <rect x="-3.2" y="-8" width="6.4" height="16" rx="2" fill="#9aa5b8" />
            <rect x="-3.8" y="-3" width="7.6" height="3" fill="#2b2d42" />
          </g>
        ),
      };
    case 'firesword':
      return {
        rot: 25,
        el: (
          <g>
            <path d="M-4.6 -8 L-4.6 -60 L0 -70 L4.6 -60 L4.6 -8 Z" fill="#ff5a1f" stroke="#c43c00" strokeWidth="1.5" />
            <path d="M-4 -14 C -15 -24 -6 -32 -11 -43 C -2 -36 -4 -27 0 -21 Z M4 -28 C 15 -38 6 -46 11 -57 C 2 -50 4 -41 0 -35 Z M0 -54 C -9 -64 0 -74 -2 -82 C 7 -73 7 -63 0 -54 Z" fill="#ffd166" opacity=".95" className="avatar-flame" />
            <path d="M-14 -10 L14 -10 L11 -5 L-11 -5 Z" fill="#2b2d42" />
            <rect x="-2.6" y="-6" width="5.2" height="13" fill="#5a1a00" />
            <circle cy="9" r="3.4" fill="#ff9f1c" />
          </g>
        ),
      };
    case 'crystal':
      return {
        rot: 25,
        el: (
          <g>
            <path d="M-6.5 -8 L-6.5 -56 L0 -74 L6.5 -56 L6.5 -8 Z" fill="#8ce8ff" stroke="#38b6e6" strokeWidth="1.5" strokeLinejoin="round" />
            <path d="M0 -8 L0 -74 M-6.5 -56 L6.5 -56 M-6.5 -32 L6.5 -32" stroke="#e8fcff" strokeWidth="1.5" />
            <path d="M-16 -11 L16 -11 L12 -5 L-12 -5 Z" fill="#9b5de5" />
            <circle cx="-13" cy="-8" r="2.5" fill="#f15bb5" />
            <circle cx="13" cy="-8" r="2.5" fill="#f15bb5" />
            <rect x="-2.6" y="-5" width="5.2" height="12" fill="#3c096c" />
            <path d="M14 -70 l1.6 4 l4 1.6 l-4 1.6 l-1.6 4 l-1.6 -4 l-4 -1.6 l4 -1.6z M-14 -46 l1.2 3 l3 1.2 l-3 1.2 l-1.2 3 l-1.2 -3 l-3 -1.2 l3 -1.2z" fill="#fff" />
          </g>
        ),
      };
    default:
      return null;
  }
}

/* ------------------------------------------------------------------ in the back (drawn behind the body) */

function mirror(el: ReactNode) {
  return (
    <>
      {el}
      <g transform="translate(120 0) scale(-1 1)">{el}</g>
    </>
  );
}

function Back({ id }: { id: string | null | undefined }) {
  switch (id) {
    case 'backpack':
      return (
        <g>
          <rect x="12" y="46" width="96" height="58" rx="18" fill="#ff9f1c" />
          <rect x="10" y="66" width="12" height="26" rx="5" fill="#e8890c" />
          <path d="M46 48 Q60 30 74 48" stroke="#e8890c" strokeWidth="5" fill="none" />
        </g>
      );
    case 'cape':
      return (
        <g>
          <path d="M30 42 Q60 32 90 42 L114 122 Q60 134 6 122 Z" fill="#e63946" />
          <path d="M6 122 Q60 134 114 122 L112 114 Q60 126 8 114 Z" fill="#b51d2a" />
        </g>
      );
    case 'butterfly':
      return mirror(
        <g>
          <path d="M56 60 C 30 18 -4 28 4 58 C 8 74 36 74 56 66 Z" fill="#c77dff" stroke="#7b2cbf" strokeWidth="2" />
          <path d="M56 70 C 30 76 6 96 20 110 C 32 118 50 98 56 76 Z" fill="#ff8fab" stroke="#d6336c" strokeWidth="2" />
          <circle cx="24" cy="48" r="6" fill="#ffd166" />
          <circle cx="28" cy="96" r="4" fill="#fff" opacity=".8" />
        </g>,
      );
    case 'angel':
      return mirror(
        <path
          d="M50 62 C 20 28 -8 38 -6 62 C -12 66 -8 75 0 75 C -4 82 2 90 10 88 C 8 96 18 101 27 94 C 33 98 44 91 50 78 Z"
          fill="#fff"
          stroke="#dbe3f0"
          strokeWidth="2"
        />,
      );
    case 'jetpack':
      return (
        <g>
          {[10, 88].map((x) => (
            <g key={x}>
              <path d={`M${x + 4} 96 Q${x + 11} 126 ${x + 18} 96 Z`} fill="#ff9f1c" className="avatar-flame" />
              <path d={`M${x + 7} 96 Q${x + 11} 114 ${x + 15} 96 Z`} fill="#fff3b0" className="avatar-flame" />
              <rect x={x} y="42" width="22" height="56" rx="10" fill="#aab3c3" stroke="#7a8496" strokeWidth="2" />
              <rect x={x} y="50" width="22" height="6" fill="#e63946" />
            </g>
          ))}
        </g>
      );
    case 'dragonwings':
      return mirror(
        <g>
          <path d="M52 58 L22 20 L16 38 L2 32 L4 50 L-12 50 L0 66 L-8 78 L22 76 Z" fill="#2a9d8f" stroke="#1d6f66" strokeWidth="2" strokeLinejoin="round" />
          <path d="M50 60 L16 38 M48 64 L4 50 M46 68 L0 66" stroke="#1d6f66" strokeWidth="2" />
        </g>,
      );
    case 'phoenix':
      return mirror(
        <g className="avatar-flame">
          <path d="M54 62 C 30 30 4 30 -6 46 C 8 44 14 50 10 56 C 0 56 -10 64 -10 74 C 2 68 10 70 12 76 C 2 80 -2 90 2 98 C 12 88 26 86 34 90 C 40 82 48 74 54 70 Z" fill="#ff7b00" />
          <path d="M54 64 C 36 42 18 42 10 52 C 20 52 24 58 20 64 C 12 66 6 72 8 80 C 18 74 30 76 36 82 C 44 76 50 72 54 68 Z" fill="#ffd60a" />
        </g>,
      );
    default:
      return null;
  }
}

/** Parts of back items that show in front of the body (straps, halo). */
function BackFront({ id }: { id: string | null | undefined }) {
  switch (id) {
    case 'backpack':
    case 'jetpack':
      return <path d="M34 46 Q29 60 31 72 M86 46 Q91 60 89 72" stroke={id === 'jetpack' ? '#7a8496' : '#e8890c'} strokeWidth="5" fill="none" strokeLinecap="round" />;
    case 'cape':
      return <circle cx="60" cy="44" r="4.5" fill="#ffd166" stroke="#e0a800" strokeWidth="1.5" />;
    case 'angel':
      return <ellipse cx="60" cy="14" rx="20" ry="5" fill="none" stroke="#ffd166" strokeWidth="4" />;
    default:
      return null;
  }
}

/* ------------------------------------------------------------------ pets (stand on the ground, left of the avatar, facing it) */

function petArt(id: string | null | undefined): ReactNode {
  let el: ReactNode = null;
  switch (id) {
    case 'chick':
      el = (
        <g>
          <path d="M-4 0 V-4 M3 0 V-4" stroke="#ff9f1c" strokeWidth="1.8" />
          <ellipse cy="-11" rx="10" ry="9" fill="#ffd43b" />
          <path d="M-8 -12 Q-14 -8 -7 -5 Z" fill="#fcc419" />
          <circle cx="2" cy="-23" r="7.5" fill="#ffd43b" />
          <path d="M8 -23 L14 -21 L8 -19 Z" fill="#ff9f1c" />
          <circle cx="5" cy="-25" r="1.5" fill={INK} />
          <path d="M1 -30 Q3 -35 6 -31" stroke="#fcc419" strokeWidth="2" fill="none" />
        </g>
      );
      break;
    case 'bunny':
      el = (
        <g>
          <circle cx="-11" cy="-8" r="4.5" fill="#fff" stroke="#e3e3ec" />
          <ellipse cy="-10" rx="11" ry="10" fill="#fff" stroke="#e3e3ec" />
          <ellipse cx="0" cy="-41" rx="3.2" ry="10" fill="#fff" stroke="#e3e3ec" transform="rotate(-8 0 -41)" />
          <ellipse cx="8" cy="-40" rx="3.2" ry="10" fill="#fff" stroke="#e3e3ec" transform="rotate(14 8 -40)" />
          <ellipse cx="0" cy="-41" rx="1.4" ry="7" fill="#ffc2d6" transform="rotate(-8 0 -41)" />
          <ellipse cx="8" cy="-40" rx="1.4" ry="7" fill="#ffc2d6" transform="rotate(14 8 -40)" />
          <circle cx="4" cy="-25" r="9" fill="#fff" stroke="#e3e3ec" />
          <circle cx="7" cy="-27" r="1.6" fill={INK} />
          <circle cx="12" cy="-23" r="1.6" fill="#ff8fab" />
        </g>
      );
      break;
    case 'cat':
      el = (
        <g>
          <path d="M-10 -3 C -20 -6 -22 -18 -14 -22" stroke="#ff9f43" strokeWidth="4" fill="none" strokeLinecap="round" />
          <path d="M-10 0 Q-13 -20 0 -21 Q13 -20 10 0 Z" fill="#ff9f43" />
          <ellipse cx="1" cy="-7" rx="5" ry="6" fill="#ffe8cc" />
          <circle cy="-28" r="9.5" fill="#ff9f43" />
          <path d="M-8 -33 L-7 -43 L-1 -36 Z M8 -33 L7 -43 L1 -36 Z" fill="#ff9f43" />
          <circle cx="-3" cy="-29" r="1.6" fill={INK} />
          <circle cx="4" cy="-29" r="1.6" fill={INK} />
          <path d="M0 -25.5 l-1.5 -1.5 h3 z" fill="#ff8fab" />
          <path d="M5 -25 L13 -26 M5 -24 L13 -22" stroke="#c96f1f" strokeWidth=".8" />
        </g>
      );
      break;
    case 'dog':
      el = (
        <g>
          <path d="M-12 -12 Q-20 -18 -18 -26" stroke="#b07d4f" strokeWidth="4" fill="none" strokeLinecap="round" />
          <ellipse cy="-10" rx="13" ry="9" fill="#c8915b" />
          <rect x="-10" y="-4" width="5" height="5" rx="2" fill="#b07d4f" />
          <rect x="5" y="-4" width="5" height="5" rx="2" fill="#b07d4f" />
          <circle cx="7" cy="-25" r="10" fill="#c8915b" />
          <ellipse cx="14" cy="-22" rx="6" ry="4.5" fill="#f2d3b3" />
          <circle cx="18" cy="-23" r="2.2" fill={INK} />
          <circle cx="8" cy="-28" r="1.7" fill={INK} />
          <ellipse cx="0" cy="-26" rx="4" ry="8" fill="#8a5a33" transform="rotate(18 0 -26)" />
          <path d="M14 -18 Q15 -13 18 -14" fill="#ff6b8a" />
        </g>
      );
      break;
    case 'owl':
      el = (
        <g>
          <path d="M-4 0 V-3 M4 0 V-3" stroke="#ff9f1c" strokeWidth="2" />
          <ellipse cy="-17" rx="13" ry="17" fill="#a0784f" />
          <ellipse cy="-12" rx="8" ry="10" fill="#e8d2b0" />
          <path d="M-12 -32 L-9 -40 L-4 -32 Z M12 -32 L9 -40 L4 -32 Z" fill="#a0784f" />
          <circle cx="-5" cy="-24" r="5.5" fill="#fff" />
          <circle cx="5" cy="-24" r="5.5" fill="#fff" />
          <circle cx="-4" cy="-24" r="2.6" fill={INK} />
          <circle cx="6" cy="-24" r="2.6" fill={INK} />
          <path d="M-2 -19 L2 -19 L0 -15 Z" fill="#ff9f1c" />
        </g>
      );
      break;
    case 'robot':
      el = (
        <g>
          <circle cx="-7" cy="-3" r="3.5" fill={INK} />
          <circle cx="7" cy="-3" r="3.5" fill={INK} />
          <rect x="-10" y="-17" width="20" height="13" rx="3" fill="#aab3c3" />
          <circle cy="-11" r="3" fill="#ffd166" />
          <rect x="-12" y="-35" width="24" height="17" rx="5" fill="#cdd5e0" stroke="#8a95a8" strokeWidth="1.5" />
          <rect x="-8" y="-31" width="16" height="9" rx="3" fill="#1d2b3a" />
          <circle cx="-3.5" cy="-26.5" r="2" fill="#00e5ff" />
          <circle cx="3.5" cy="-26.5" r="2" fill="#00e5ff" />
          <path d="M0 -35 V-41" stroke="#8a95a8" strokeWidth="2" />
          <circle cy="-43" r="2.6" fill="#ff4d6d" />
        </g>
      );
      break;
    case 'unicornpet':
      el = (
        <g>
          <path d="M-15 -18 C -24 -18 -26 -8 -22 -2" stroke="#ff8fab" strokeWidth="4" fill="none" strokeLinecap="round" />
          <path d="M-15 -16 C -22 -14 -23 -6 -20 -1" stroke="#c77dff" strokeWidth="3" fill="none" strokeLinecap="round" />
          {[-11, -5, 5, 11].map((x) => (
            <rect key={x} x={x - 2} y="-12" width="4" height="12" rx="2" fill="#fff" stroke="#e3e3ec" />
          ))}
          <ellipse cy="-16" rx="16" ry="8.5" fill="#fff" stroke="#e3e3ec" />
          <path d="M9 -20 L14 -34 L22 -32 L18 -18 Z" fill="#fff" stroke="#e3e3ec" />
          <ellipse cx="21" cy="-34" rx="7" ry="5" fill="#fff" stroke="#e3e3ec" transform="rotate(20 21 -34)" />
          <path d="M18 -38 L22 -50 L23 -38 Z" fill="#ffd166" stroke="#f4a300" strokeWidth="1" />
          <path d="M14 -38 Q8 -30 10 -20" stroke="#4cc9f0" strokeWidth="3.5" fill="none" strokeLinecap="round" />
          <path d="M16 -40 Q11 -32 13 -23" stroke="#ffd166" strokeWidth="3" fill="none" strokeLinecap="round" />
          <circle cx="23" cy="-35" r="1.4" fill={INK} />
        </g>
      );
      break;
    case 'dragon':
      el = (
        <g>
          <path d="M-12 -8 C -24 -8 -28 -18 -26 -26 L-22 -22 L-21 -28 L-17 -22" fill="#3fb950" stroke="#2a8f3c" strokeWidth="1.5" strokeLinejoin="round" />
          <path d="M-4 -24 L-14 -40 L-10 -26 L-18 -32 L-8 -18 Z" fill="#9b5de5" />
          <ellipse cy="-12" rx="13" ry="11" fill="#3fb950" />
          <ellipse cx="3" cy="-9" rx="7" ry="8" fill="#ffe08a" />
          <rect x="-9" y="-4" width="5" height="5" rx="2" fill="#2a8f3c" />
          <rect x="4" y="-4" width="5" height="5" rx="2" fill="#2a8f3c" />
          <circle cx="8" cy="-28" r="10" fill="#3fb950" />
          <ellipse cx="17" cy="-25" rx="6" ry="4.5" fill="#3fb950" />
          <path d="M2 -36 L4 -43 L7 -37 M9 -37 L12 -44 L14 -36" fill="#ffd166" stroke="#f4a300" strokeWidth="1" />
          <circle cx="10" cy="-30" r="2" fill={INK} />
          <circle cx="20" cy="-26" r="1" fill="#1d6f2f" />
          <path d="M23 -24 q4 -2 6 1 q-3 1 -2 4 q-3 -1 -4 -5" fill="#ff9f1c" className="avatar-flame" />
        </g>
      );
      break;
    default:
      return null;
  }
  return el;
}

function Pet({ id }: { id: string | null | undefined }) {
  const el = petArt(id);
  if (!el) return null;
  return (
    <g transform="translate(-12 124)">
      <g className="avatar-pet">{el}</g>
    </g>
  );
}

export function Avatar({ avatar, size = 120, className, wide }: { avatar: AvatarT; size?: number; className?: string; wide?: boolean }) {
  const vb = wide ? '-40 -34 194 164' : '0 -15 120 145';
  const ratio = wide ? 164 / 194 : 145 / 120;
  return (
    <svg className={className} viewBox={vb} width={size} height={size * ratio} style={{ overflow: 'visible' }} aria-hidden>
      <AvatarBody avatar={avatar} />
    </svg>
  );
}

function AvatarBody({ avatar }: { avatar: AvatarT }) {
  const c = avatar.color;
  const hand = held(avatar.hand);
  return (
    <>
      <Back id={avatar.back} />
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
      <BackFront id={avatar.back} />
      <Face id={avatar.face} />
      <Head id={avatar.head} />
      {hand && (
        <>
          <g transform={`translate(106 96) rotate(${hand.rot})`}>{hand.el}</g>
          <ellipse cx="106" cy="96" rx="6.5" ry="6" fill={c} />
          <ellipse cx="106" cy="96" rx="6.5" ry="6" fill="rgba(0,0,0,.08)" />
        </>
      )}
      <Pet id={avatar.pet} />
    </>
  );
}

/** Frames its content tightly, whatever its size, by measuring it once drawn. */
function Fit({ children, size, k }: { children: ReactNode; size: number; k: string }) {
  const g = useRef<SVGGElement>(null);
  const [vb, setVb] = useState('-40 -100 80 120');
  useLayoutEffect(() => {
    const b = g.current?.getBBox();
    if (!b || !b.width) return;
    const side = Math.max(b.width, b.height) * 1.08;
    setVb(`${b.x + b.width / 2 - side / 2} ${b.y + b.height / 2 - side / 2} ${side} ${side}`);
  }, [k]);
  return (
    <svg viewBox={vb} width={size} height={size} aria-hidden>
      <g ref={g}>{children}</g>
    </svg>
  );
}

/**
 * Shop thumbnail: the item alone (things held, pets) or on a close-up of the avatar
 * (hats, faces, things worn in the back), so it reads well at small sizes.
 */
export function ItemArt({ slot, id, color, size = 84 }: { slot: string; id: string; color: string; size?: number }) {
  if (slot === 'hand') {
    const h = held(id);
    return (
      <Fit size={size} k={id}>
        <g transform={`rotate(${(h?.rot ?? 0) * 0.6})`}>{h?.el}</g>
      </Fit>
    );
  }
  if (slot === 'pet') {
    return (
      <Fit size={size} k={id}>
        {petArt(id)}
      </Fit>
    );
  }
  const avatar: AvatarT = { color, head: null, face: null, [slot]: id };
  const vb = slot === 'back' ? '-16 -16 152 152' : slot === 'face' ? '16 30 88 88' : '4 -20 112 112';
  return (
    <svg viewBox={vb} width={size} height={size} aria-hidden>
      <AvatarBody avatar={avatar} />
    </svg>
  );
}
