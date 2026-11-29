import type { Fact } from '../facts';

/**
 * The bridge between the game logic (DOM, src/screens/BubbleGame.tsx) and the 3D stage.
 * The game writes into this plain mutable object every frame; the 3D scene reads it in
 * useFrame. No React state is involved, so nothing re-renders at 60 fps.
 */

export interface Bubble {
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
  /** Top-left corner of the bubble square, in CSS px relative to the play field. */
  px: number;
  py: number;
  /** 0..1 growth right after being spat out. */
  grow: number;
  /** Adaptive speed level when it was spawned (for the play log). */
  sk: number;
}

export type StageMode = 'home' | 'game';

/** Horizontal position of the three spitters, as a fraction of the field width. */
export const SPITTERS = [0.17, 0.5, 0.83];

export const stage = {
  mode: 'home' as StageMode,
  bubbles: [] as Bubble[],
  /** Bumped by the game whenever the bubble list changes. */
  version: 0,
  /** performance.now() of the last spit, per spitter. */
  spits: [-1e9, -1e9, -1e9],
  /** performance.now() of the last wrong answer (spitters react). */
  wrongAt: -1e9,
  /** The play field, in CSS px relative to the viewport (the canvas covers the viewport). */
  field: { x: 0, y: 0, w: 0, h: 0 },
  /** Computed by the camera rig each frame: world units per CSS px on the gameplay plane (z = 0). */
  upp: 0.01,
  /** World y of the ground line (the bottom of the play field), from the camera at rest. */
  groundY: -2.5,
  /** Screen-space height of the horizon, 0 = bottom, 1 = top. */
  horizon: 0.5,
  /** Smoothed pointer / tilt in -1..1, for parallax. */
  pointer: { x: 0, y: 0 },
};

export function bumpStage() {
  stage.version++;
}

/** Spitter width in CSS px; mirrors the old CSS: min(20vw, 110px). */
export function spitterPx() {
  return Math.min(stage.field.w * 0.2, 110);
}
