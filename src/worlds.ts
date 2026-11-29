import type { Theme } from './store';

/** DOM-side description of each world (the 3D side lives in src/three/worlds). */
export interface WorldMeta {
  id: Theme;
  name: string;
  emoji: string;
  /** Plural noun for the things you pop, used in the summary. */
  noun: string;
  /** Background of the picker button. */
  swatch: string;
}

export const WORLDS: WorldMeta[] = [
  { id: 'sea', name: 'La mer', emoji: '🐚', noun: 'bulles', swatch: 'linear-gradient(160deg, #6fe3ff 0%, #1386c9 55%, #063a6b 100%)' },
  { id: 'space', name: "L'espace", emoji: '☄️', noun: 'astéroïdes', swatch: 'linear-gradient(160deg, #7b3fe4 0%, #2a0f5e 55%, #05020f 100%)' },
  { id: 'sky', name: 'Le ciel', emoji: '🎈', noun: 'ballons', swatch: 'linear-gradient(160deg, #58b4ff 0%, #a9dcff 60%, #ffe7c2 100%)' },
  { id: 'volcano', name: 'Le volcan', emoji: '🌋', noun: 'boules de feu', swatch: 'linear-gradient(160deg, #2a0b3a 0%, #8c1c3a 55%, #ff7a2a 100%)' },
  { id: 'arctic', name: 'La banquise', emoji: '🐧', noun: 'cristaux', swatch: 'linear-gradient(160deg, #07123a 0%, #0f4d6b 55%, #49e0b5 100%)' },
];

export const THEMES = WORLDS.map((w) => w.id);

export const worldMeta = (t: Theme) => WORLDS.find((w) => w.id === t) ?? WORLDS[0];
