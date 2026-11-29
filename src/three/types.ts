import type { FC } from 'react';
import type { Color, Vector3 } from 'three';
import type { Theme } from '../store';
import type { Fx, PoolSpec } from './fx';
import type { Bubble } from './stage';
import type { LabelStyle } from './textures';

/** Animation state of a projectile, shared with its body component. */
export interface Anim {
  state: Bubble['state'];
  /** Seconds since the state changed. */
  t: number;
  /** 0..1, used while fading out after a miss. */
  opacity: number;
  /** 0 → 1 right after a miss: bodies turn grey. */
  miss: number;
  seed: number;
}

export interface BodyProps {
  b: Bubble;
  color: Color;
  anim: Anim;
}

/** Live state of a spitter, updated every frame by its slot. */
export interface SpitState {
  index: number;
  /** Seconds since this spitter last spat. */
  spit: number;
  /** Seconds since the last wrong answer. */
  wrong: number;
}

export interface WorldDef {
  id: Theme;
  /** Where the camera looks: lower values raise the horizon. */
  lookY: number;
  fog?: { color: string; near: number; far: number };
  /** Strength of the studio reflections on glossy materials. */
  envIntensity: number;
  bloom: { intensity: number; threshold: number };
  label: LabelStyle;
  /** Projectile color from the bubble hue. */
  color: (hue: number) => Color;
  /** Background, lights and decor. */
  Scene: FC;
  /** Model of a spitter. Unit: 2 units wide, the mouth (spawn point) at the origin. */
  Spitter: FC<{ s: SpitState }>;
  /** Projectile body, radius 1. */
  Body: FC<BodyProps>;
  pools: () => Record<string, PoolSpec>;
  burst: (fx: Fx, p: Vector3, r: number, color: Color) => void;
  /** Called every frame while a projectile rises. */
  trail?: (fx: Fx, p: Vector3, r: number, color: Color, dt: number) => void;
}
