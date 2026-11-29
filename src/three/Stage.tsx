import { Canvas, useFrame, useThree } from '@react-three/fiber';
import { PerformanceMonitor } from '@react-three/drei';
import { Bloom, EffectComposer, ToneMapping, Vignette } from '@react-three/postprocessing';
import { ToneMappingMode } from 'postprocessing';
import { memo, useEffect, useMemo, useRef, useState } from 'react';
import {
  Fog,
  Group,
  Mesh,
  MeshBasicMaterial,
  NeutralToneMapping,
  PerspectiveCamera,
  PlaneGeometry,
  PMREMGenerator,
  Vector3,
  type Texture,
} from 'three';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import type { Theme } from '../store';
import { worldMeta } from '../worlds';
import { easeOutBack } from './common';
import { Fx } from './fx';
import { pxToWorld } from './coords';
import { SPITTERS, spitterPx, stage, type Bubble, type StageMode } from './stage';
import { labelTexture } from './textures';
import type { Anim, SpitState, WorldDef } from './types';
import { WORLD_DEFS } from './worlds';

/** 2: full quality, 1: lower resolution, 0: no post-processing either. */
type Quality = 0 | 1 | 2;

function initialQuality(): Quality {
  try {
    const q = new URLSearchParams(location.search).get('q');
    if (q === 'low') return 0;
    if (q === 'mid') return 1;
  } catch {
    /* ignore */
  }
  return 2;
}

const DPR: Record<Quality, [number, number]> = { 2: [1, 1.75], 1: [1, 1.25], 0: [1, 1] };

if (import.meta.env.DEV) (window as unknown as { __stage: typeof stage }).__stage = stage;

/**
 * The 3D stage: a full-screen canvas behind the UI. It shows the current world on the
 * home screen and during a game, where it also draws the spitters and the projectiles.
 */
export default function Stage({ theme, mode }: { theme: Theme; mode: StageMode }) {
  stage.mode = mode;
  const [quality, setQuality] = useState<Quality>(initialQuality);
  const def = WORLD_DEFS[theme];

  useEffect(() => {
    const onMove = (e: PointerEvent) => {
      stage.pointer.x = (e.clientX / window.innerWidth) * 2 - 1;
      stage.pointer.y = -((e.clientY / window.innerHeight) * 2 - 1);
    };
    const onTilt = (e: DeviceOrientationEvent) => {
      if (e.gamma == null || e.beta == null) return;
      stage.pointer.x = Math.max(-1, Math.min(1, e.gamma / 30));
      stage.pointer.y = Math.max(-1, Math.min(1, (e.beta - 45) / 30));
    };
    window.addEventListener('pointermove', onMove, { passive: true });
    window.addEventListener('deviceorientation', onTilt, { passive: true });
    return () => {
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('deviceorientation', onTilt);
    };
  }, []);

  return (
    <div className="stage" aria-hidden>
      <Canvas
        dpr={DPR[quality]}
        gl={{ antialias: true, powerPreference: 'high-performance', toneMapping: NeutralToneMapping }}
        camera={{ fov: 50, position: [0, 0.5, 11.5], near: 0.1, far: 400 }}
      >
        <PerformanceMonitor onDecline={() => setQuality((q) => Math.max(0, q - 1) as Quality)} />
        <EnvMap />
        {import.meta.env.DEV && <DevStats />}
        <World key={theme} def={def} />
        {quality > 0 && (
          <EffectComposer multisampling={quality === 2 ? 4 : 0}>
            <Bloom mipmapBlur intensity={def.bloom.intensity} luminanceThreshold={def.bloom.threshold} luminanceSmoothing={0.25} radius={0.75} />
            <ToneMapping mode={ToneMappingMode.NEUTRAL} />
            <Vignette offset={0.3} darkness={0.45} />
          </EffectComposer>
        )}
      </Canvas>
      <div key={theme} className="stage-fade" style={{ background: worldMeta(theme).swatch }} />
    </div>
  );
}

/** Dev only: expose renderer stats for profiling. */
function DevStats() {
  const gl = useThree((s) => s.gl);
  useFrame(() => {
    (window as unknown as { __info: unknown }).__info = { calls: gl.info.render.calls, tris: gl.info.render.triangles, geos: gl.info.memory.geometries, tex: gl.info.memory.textures };
  });
  return null;
}

/** Soft studio reflections for glossy materials, generated on the GPU (no HDR file). */
function EnvMap() {
  const { gl, scene } = useThree();
  useEffect(() => {
    const pm = new PMREMGenerator(gl);
    const env = pm.fromScene(new RoomEnvironment(), 0.04).texture;
    scene.environment = env;
    return () => {
      scene.environment = null;
      env.dispose();
      pm.dispose();
    };
  }, [gl, scene]);
  return null;
}

const World = memo(function World({ def }: { def: WorldDef }) {
  const scene = useThree((s) => s.scene);
  const fx = useMemo(() => new Fx(def.pools()), [def]);

  useEffect(() => {
    scene.fog = def.fog ? new Fog(def.fog.color, def.fog.near, def.fog.far) : null;
    scene.environmentIntensity = def.envIntensity;
    return () => {
      scene.fog = null;
    };
  }, [def, scene]);

  useEffect(() => () => fx.dispose(), [fx]);

  useFrame((s, dt) => fx.update(Math.min(dt, 0.05), s.clock.elapsedTime));

  return (
    <>
      <CameraRig def={def} />
      <def.Scene />
      {SPITTERS.map((_, i) => (
        <SpitterSlot key={i} index={i} def={def} />
      ))}
      <Projectiles def={def} fx={fx} />
      {Object.entries(fx.pools).map(([k, p]) => (
        <primitive key={k} object={p.mesh} />
      ))}
    </>
  );
});

const _a = new Vector3();
const _b = new Vector3();

function CameraRig({ def }: { def: WorldDef }) {
  const rest = useMemo(() => new PerspectiveCamera(), []);
  const cur = useRef({ z: 11.5, y: 0.5, look: def.lookY + 0.6, px: 0, py: 0, groundInit: false });

  useFrame((s, dt) => {
    const cam = s.camera as PerspectiveCamera;
    const { width: W, height: H } = s.size;
    const f = stage.field;
    if (stage.mode === 'home' || !f.w) {
      // No game on screen: use the usual layout of the play field.
      const w = Math.min(W, 760);
      Object.assign(f, { x: (W - w) / 2, y: H * 0.08, w, h: H * 0.49 });
    }

    const game = stage.mode === 'game';
    const t = s.clock.elapsedTime;
    const k = 1 - Math.exp(-Math.min(dt, 0.1) * 2.2);
    const c = cur.current;
    c.z += ((game ? 10 : 11.5) - c.z) * k;
    c.y += ((game ? 0 : 0.5) - c.y) * k;
    c.look += (def.lookY + (game ? 0 : 0.6) - c.look) * k;
    const kp = 1 - Math.exp(-Math.min(dt, 0.1) * 1.5);
    c.px += (stage.pointer.x - c.px) * kp;
    c.py += (stage.pointer.y - c.py) * kp;

    const sx = Math.sin(t * 0.21) * 0.16 + c.px * 0.35;
    const sy = Math.sin(t * 0.17) * 0.05 + c.py * 0.1;
    cam.position.set(sx, c.y + sy, c.z);
    cam.lookAt(sx * 0.4, c.look, 0);
    cam.updateMatrixWorld();

    // Pixel → world scale on the gameplay plane.
    const cx = f.x + f.w / 2;
    const cy = f.y + f.h / 2;
    pxToWorld(cam, W, H, cx, cy, _a);
    pxToWorld(cam, W, H, cx + 100, cy, _b);
    stage.upp = _a.distanceTo(_b) / 100;

    // The ground follows the bottom of the field, measured with a camera at rest so
    // that it does not wobble with the sway.
    rest.fov = cam.fov;
    rest.aspect = cam.aspect;
    rest.near = cam.near;
    rest.far = cam.far;
    rest.position.set(0, 0, 10);
    rest.lookAt(0, def.lookY, 0);
    rest.updateProjectionMatrix();
    rest.updateMatrixWorld();
    pxToWorld(rest, W, H, cx, f.y + f.h, _a);
    const kg = c.groundInit ? 1 - Math.exp(-Math.min(dt, 0.1) * 4) : 1;
    c.groundInit = true;
    stage.groundY += (_a.y - stage.groundY) * kg;

    _a.set(cam.position.x, cam.position.y, cam.position.z - 1e4).project(cam);
    stage.horizon = _a.y * 0.5 + 0.5;
  }, -2);
  return null;
}

function SpitterSlot({ index, def }: { index: number; def: WorldDef }) {
  const g = useRef<Group>(null);
  const st = useRef<SpitState>({ index, spit: 99, wrong: 99 }).current;
  const appear = useRef({ p: 0, delay: 0 });

  useFrame((s, dt) => {
    const grp = g.current;
    if (!grp) return;
    const f = stage.field;
    const spw = spitterPx();
    pxToWorld(s.camera, s.size.width, s.size.height, f.x + SPITTERS[index] * f.w, f.y + f.h - spw * 0.55, grp.position);
    const a = appear.current;
    if (stage.mode === 'game') {
      a.delay += dt;
      if (a.delay > 0.35 + index * 0.12) a.p = Math.min(1, a.p + dt * 2.2);
    } else {
      a.delay = 0;
      a.p = Math.max(0, a.p - dt * 3);
    }
    const now = performance.now();
    st.spit = (now - stage.spits[index]) / 1000;
    st.wrong = (now - stage.wrongAt) / 1000;
    const sc = ((spw * stage.upp) / 2) * easeOutBack(a.p);
    grp.visible = a.p > 0.001;
    grp.scale.setScalar(Math.max(sc, 1e-4));
  }, -1);

  return (
    <group ref={g}>
      <def.Spitter s={st} />
    </group>
  );
}

function Projectiles({ def, fx }: { def: WorldDef; fx: Fx }) {
  const [, force] = useState(0);
  const ver = useRef(-1);
  useFrame(() => {
    if (stage.version !== ver.current) {
      ver.current = stage.version;
      force((v) => v + 1);
    }
  });
  const list = stage.mode === 'game' ? stage.bubbles : [];
  return (
    <>
      {list.map((b) => (
        <Projectile key={b.key} b={b} def={def} fx={fx} missed={b.state === 'miss'} />
      ))}
    </>
  );
}

const labelGeo = new PlaneGeometry(2, 2.5);

const Projectile = memo(function Projectile({ b, def, fx, missed }: { b: Bubble; def: WorldDef; fx: Fx; missed: boolean }) {
  const group = useRef<Group>(null);
  const label = useRef<Mesh>(null);
  const color = useMemo(() => def.color(b.hue), [def, b.hue]);
  const anim = useRef<Anim>({ state: b.state, t: 0, opacity: 1, miss: 0, seed: Math.random() * 100 }).current;

  const texture = useMemo<Texture>(
    () =>
      labelTexture(
        missed ? { text: b.fact.text, full: `${b.fact.text} = ${b.fact.answer}` } : { text: b.fact.text, hint: b.learn ? `= ${b.fact.answer}` : undefined, badge: b.learn },
        def.label,
      ),
    [missed, b, def],
  );
  const labelMat = useMemo(() => new MeshBasicMaterial({ transparent: true, depthWrite: false, depthTest: false, toneMapped: false }), []);
  labelMat.map = texture;
  useEffect(() => () => texture.dispose(), [texture]);
  useEffect(() => () => labelMat.dispose(), [labelMat]);

  useFrame((s, dt) => {
    const g = group.current;
    if (!g) return;
    if (b.px < -900) {
      g.visible = false;
      return;
    }
    g.visible = true;
    const f = stage.field;
    pxToWorld(s.camera, s.size.width, s.size.height, f.x + b.px + b.size / 2, f.y + b.py + b.size / 2, g.position);
    const r = (b.size / 2) * stage.upp;

    if (anim.state !== b.state) {
      anim.state = b.state;
      anim.t = 0;
      if (b.state === 'pop') {
        def.burst(fx, g.position, r, color);
        fx.coin(g.position.x, g.position.y + r * 0.3, r);
      }
    } else anim.t += Math.min(dt, 0.05);

    let sc = 0.2 + 0.8 * b.grow;
    let lo = 1;
    if (b.state === 'pop') {
      const k = anim.t / 0.1;
      sc *= 1 + 0.2 * Math.min(k, 1);
      g.visible = k < 1;
    } else if (b.state === 'miss') {
      const k = anim.t / 2.2;
      anim.miss = Math.min(1, anim.t / 0.4);
      const fade = k < 0.75 ? 1 : Math.max(0, 1 - (k - 0.75) / 0.25);
      anim.opacity = fade;
      lo = fade;
      if (k > 0.75) {
        g.position.y += (k - 0.75) * 4 * r * 0.5;
        sc *= 1 - (k - 0.75) * 0.8;
      }
    }
    g.scale.setScalar(Math.max(1e-4, r * sc));
    labelMat.opacity = lo;
    if (b.state === 'up' && def.trail) def.trail(fx, g.position, r * sc, color, Math.min(dt, 0.05));
  }, -1);

  return (
    <group ref={group} visible={false}>
      <def.Body b={b} color={color} anim={anim} />
      <mesh ref={label} geometry={labelGeo} material={labelMat} position-z={1.05} renderOrder={10} />
    </group>
  );
});
