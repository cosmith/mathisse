import { useFrame } from '@react-three/fiber';
import { useEffect, useMemo, useRef, type ReactNode } from 'react';
import { BufferGeometry, Color, Group, Vector2, type IUniform, type Material } from 'three';
import { NOISE, STARS, shader } from './glsl';
import { stage } from './stage';

const BACKDROP_VERT = /* glsl */ `
varying vec2 vUv;
void main(){
  vUv = uv;
  gl_Position = vec4(position.xy, 1.0, 1.0);
}`;

/**
 * Full-screen background drawn by a fragment shader (one draw call).
 * The shader gets: vUv, uTime, uHorizon (screen y of the horizon, 0..1),
 * uAspect and uSway (camera offset, for parallax), plus NOISE and STARS helpers.
 * It must write gl_FragColor and end with FINISH.
 */
export function Backdrop({ fragment, uniforms }: { fragment: string; uniforms?: Record<string, IUniform> }) {
  const mat = useMemo(
    () =>
      shader({
        vertex: BACKDROP_VERT,
        fragment: `uniform float uTime; uniform float uHorizon; uniform float uAspect; uniform vec2 uSway; varying vec2 vUv;\n${NOISE}\n${STARS}\n${fragment}`,
        uniforms: {
          uTime: { value: 0 },
          uHorizon: { value: 0.5 },
          uAspect: { value: 1 },
          uSway: { value: new Vector2() },
          ...uniforms,
        },
        depthWrite: false,
        depthTest: false,
      }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  useDispose(mat);
  useFrame((s) => {
    mat.uniforms.uTime.value = s.clock.elapsedTime;
    mat.uniforms.uHorizon.value = stage.horizon;
    mat.uniforms.uAspect.value = s.size.width / Math.max(1, s.size.height);
    mat.uniforms.uSway.value.set(s.camera.position.x, s.camera.position.y);
  });
  return (
    <mesh frustumCulled={false} renderOrder={-1000} material={mat}>
      <planeGeometry args={[2, 2]} />
    </mesh>
  );
}

/** Children are placed relative to the ground line (the bottom of the play field). */
export function Ground({ children }: { children: ReactNode }) {
  const g = useRef<Group>(null);
  useFrame(() => {
    if (g.current) g.current.position.y = stage.groundY;
  });
  return <group ref={g}>{children}</group>;
}

export function useDispose(...items: (Material | BufferGeometry | { dispose(): void } | null | undefined)[]) {
  useEffect(
    () => () => items.forEach((i) => i?.dispose()),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
}

/** Seeded pseudo random, so decor is the same every time. */
export function rng(seed = 1) {
  let s = seed >>> 0 || 1;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

export const tmpColor = new Color();

/** Grey-out helper for bodies after a miss. */
export function missTint(base: Color, miss: number, out: Color) {
  const l = base.r * 0.3 + base.g * 0.59 + base.b * 0.11;
  return out.setRGB(base.r + (l - base.r) * miss * 0.85, base.g + (l - base.g) * miss * 0.85, base.b + (l - base.b) * miss * 0.85);
}

export const easeOutBack = (x: number) => {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * Math.pow(x - 1, 3) + c1 * Math.pow(x - 1, 2);
};

/** 0 → 1 → 0 bump over `dur` seconds, for spit reactions. */
export const bump = (t: number, dur: number) => (t < 0 || t > dur ? 0 : Math.sin((t / dur) * Math.PI));
