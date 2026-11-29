import { useFrame } from '@react-three/fiber';
import { useMemo, useRef } from 'react';
import {
  AdditiveBlending,
  BackSide,
  Color,
  DoubleSide,
  Group,
  IcosahedronGeometry,
  InstancedMesh,
  LatheGeometry,
  Mesh,
  MeshBasicMaterial,
  MeshStandardMaterial,
  Object3D,
  OctahedronGeometry,
  PlaneGeometry,
  RingGeometry,
  SphereGeometry,
  TorusGeometry,
  CylinderGeometry,
  ConeGeometry,
  Vector2,
  Vector3,
  BufferGeometry,
} from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { Backdrop, Ground, bump, missTint, rng, useDispose } from '../common';
import { radial, rand, type Fx } from '../fx';
import { NOISE, shader } from '../glsl';
import { stage } from '../stage';
import { glowTexture, puffTexture, ringTexture, shaftTexture } from '../textures';
import type { BodyProps, SpitState, WorldDef } from '../types';
import { Glow } from './kit';
import { displace, facet } from './shared';

const SUN_DIR = new Vector3(0.75, 0.55, 0.45).normalize();

/* ------------------------------------------------------------------ backdrop */

const BG = /* glsl */ `
uniform vec3 uA; uniform vec3 uB; uniform vec3 uC;
void main(){
  vec2 uv = vUv;
  vec2 p = (uv - 0.5) * vec2(uAspect, 1.0) + uSway * 0.012;
  vec3 col = mix(vec3(0.004, 0.002, 0.018), vec3(0.03, 0.012, 0.07), uv.y);
  float n1 = fbm(vec3(p * 1.4 + vec2(0.3, 0.1), uTime * 0.008));
  float n2 = fbm(vec3(p * 2.2 + 5.0, uTime * 0.012 + 3.0));
  float n3 = fbm(vec3(p * 3.5 - 2.0, 7.0));
  col += uA * pow(smoothstep(-0.15, 0.75, n1), 2.2) * 0.75;
  col += uB * pow(smoothstep(-0.05, 0.85, n2), 2.4) * 0.6;
  col += uC * pow(smoothstep(0.2, 0.9, n3), 3.0) * 0.35;
  col *= 0.7 + 0.3 * smoothstep(-0.5, 0.4, snoise(vec3(p * 4.0, 1.0)));
  float s = starLayer(p + uSway * 0.004, 38.0, uTime, 0.32)
          + starLayer(p + uSway * 0.008, 85.0, uTime * 1.3, 0.28) * 0.7
          + starLayer(p + uSway * 0.002, 16.0, uTime * 0.7, 0.18) * 1.6;
  col += vec3(1.0, 0.95, 0.88) * s;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

/* ------------------------------------------------------------------ planets */

const PLANET_VERT = /* glsl */ `
varying vec3 vN; varying vec3 vObj; varying vec3 vView;
void main(){
  vObj = position;
  vN = normalize(mat3(modelMatrix) * normal);
  vec4 wp = modelMatrix * vec4(position, 1.0);
  vView = normalize(cameraPosition - wp.xyz);
  gl_Position = projectionMatrix * viewMatrix * wp;
}`;

/** Big alien world filling the bottom of the screen. */
const WORLD_FRAG = /* glsl */ `
uniform vec3 uSun; uniform float uTime;
varying vec3 vN; varying vec3 vObj; varying vec3 vView;
${NOISE}
void main(){
  vec3 n = normalize(vN);
  vec3 d = normalize(vObj);
  float land = fbm(d * 3.2);
  float clouds = fbm(d * 6.0 + vec3(uTime * 0.01, 0.0, 0.0));
  vec3 ocean = mix(vec3(0.05, 0.12, 0.42), vec3(0.08, 0.32, 0.65), smoothstep(-0.4, 0.1, land));
  vec3 ground = mix(vec3(0.42, 0.22, 0.62), vec3(0.85, 0.55, 0.75), smoothstep(0.1, 0.5, land));
  vec3 col = mix(ocean, ground, smoothstep(0.05, 0.12, land));
  col = mix(col, vec3(0.95), smoothstep(0.15, 0.6, clouds) * 0.7);
  float diff = max(dot(n, uSun), 0.0);
  float wrap = smoothstep(-0.25, 0.6, dot(n, uSun));
  col *= 0.12 + 0.95 * wrap;
  float fr = pow(1.0 - max(dot(n, normalize(vView)), 0.0), 3.0);
  col += vec3(0.35, 0.6, 1.0) * fr * (0.4 + diff);
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

const ATMO_FRAG = /* glsl */ `
uniform vec3 uSun; uniform vec3 uColor;
varying vec3 vN; varying vec3 vObj; varying vec3 vView;
void main(){
  vec3 n = normalize(vN);
  float fr = pow(1.0 - abs(dot(n, normalize(vView))), 2.5);
  float lit = 0.35 + 0.65 * smoothstep(-0.4, 0.6, dot(n, uSun));
  gl_FragColor = vec4(uColor * fr * lit * 1.6, fr);
  FINISH
}`;

const GIANT_FRAG = /* glsl */ `
uniform vec3 uSun; uniform float uTime;
varying vec3 vN; varying vec3 vObj; varying vec3 vView;
${NOISE}
void main(){
  vec3 n = normalize(vN);
  vec3 d = normalize(vObj);
  float b = d.y * 9.0 + snoise(d * vec3(2.0, 6.0, 2.0) + vec3(uTime * 0.02, 0.0, 0.0)) * 0.9;
  vec3 c1 = vec3(0.95, 0.72, 0.45);
  vec3 c2 = vec3(0.75, 0.38, 0.25);
  vec3 c3 = vec3(1.0, 0.9, 0.75);
  vec3 col = mix(c1, c2, 0.5 + 0.5 * sin(b));
  col = mix(col, c3, smoothstep(0.6, 1.0, sin(b * 0.37 + 1.0)) * 0.6);
  float wrap = smoothstep(-0.2, 0.7, dot(n, uSun));
  col *= 0.05 + wrap;
  float fr = pow(1.0 - max(dot(n, normalize(vView)), 0.0), 3.0);
  col += vec3(1.0, 0.7, 0.4) * fr * wrap * 0.5;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

const RING_FRAG = /* glsl */ `
uniform vec3 uSun;
varying vec2 vUv2;
${NOISE}
void main(){
  float r = vUv2.x;
  float bands = 0.5 + 0.5 * sin(r * 60.0) * sin(r * 23.0 + 1.0);
  float a = smoothstep(0.0, 0.08, r) * smoothstep(1.0, 0.85, r) * (0.35 + 0.65 * bands);
  a *= 1.0 - smoothstep(0.42, 0.46, r) * smoothstep(0.52, 0.48, r) * 0.9;
  vec3 col = mix(vec3(0.85, 0.7, 0.55), vec3(1.0, 0.92, 0.8), bands);
  gl_FragColor = vec4(col * 0.9, a * 0.85);
  FINISH
}`;

function Planets() {
  const mats = useMemo(() => {
    const sun = { value: SUN_DIR };
    const time = { value: 0 };
    const world = shader({ vertex: PLANET_VERT, fragment: WORLD_FRAG, uniforms: { uSun: sun, uTime: time } });
    const atmo = shader({
      vertex: PLANET_VERT,
      fragment: ATMO_FRAG,
      uniforms: { uSun: sun, uColor: { value: new Color('#5aa8ff') } },
      transparent: true,
      depthWrite: false,
      blending: AdditiveBlending,
      side: BackSide,
    });
    const giant = shader({ vertex: PLANET_VERT, fragment: GIANT_FRAG, uniforms: { uSun: sun, uTime: time } });
    const ring = shader({
      vertex: /* glsl */ `
        varying vec2 vUv2;
        void main(){
          float r = length(position.xy);
          vUv2 = vec2((r - 4.4) / 3.4, 0.0);
          gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
        }`,
      fragment: RING_FRAG,
      uniforms: { uSun: sun },
      transparent: true,
      depthWrite: false,
      side: DoubleSide,
    });
    const moon = new MeshStandardMaterial({ color: '#9aa3b8', roughness: 1, flatShading: true });
    return { world, atmo, giant, ring, moon, time };
  }, []);
  const geos = useMemo(
    () => ({
      world: new SphereGeometry(1, 96, 64),
      giant: new SphereGeometry(1, 64, 48),
      ring: new RingGeometry(4.4, 7.8, 96, 1),
      moon: displace(new IcosahedronGeometry(1, 3), 4, 0.06, 2.5, 7),
    }),
    [],
  );
  useDispose(...Object.values(geos), mats.world, mats.atmo, mats.giant, mats.ring, mats.moon);
  const giant = useRef<Group>(null);
  const world = useRef<Mesh>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    mats.time.value = t;
    if (world.current) world.current.rotation.y = t * 0.006;
    if (giant.current) giant.current.position.y = stage.groundY + 10.5 + Math.sin(t * 0.05) * 0.3;
  });
  const R = 60;
  return (
    <>
      <Ground>
        <group position={[0, -R + 0.2, -R * 0.42 - 6]} rotation={[0.4, 0, 0.12]}>
          <mesh ref={world} geometry={geos.world} material={mats.world} scale={R} />
          <mesh geometry={geos.world} material={mats.atmo} scale={R * 1.035} />
        </group>
      </Ground>
      <group ref={giant} position={[-9, 10, -42]}>
        <mesh geometry={geos.giant} material={mats.giant} scale={3.4} rotation-z={0.35} />
        <mesh geometry={geos.ring} material={mats.ring} rotation={[1.25, 0.15, 0.35]} />
      </group>
      <mesh geometry={geos.moon} material={mats.moon} position={[9, 4.5, -30]} scale={1.3} />
      <Glow color="#ffe7b8" intensity={2.2} size={22} position={[22, 14, -70]} renderOrder={-500} />
      <Glow color="#fff7e8" intensity={4} size={4} position={[22, 14, -70]} renderOrder={-499} />
    </>
  );
}

/* ------------------------------------------------------------------ rocks */

let rockVariants: BufferGeometry[] | null = null;
/** A few lumpy asteroid shapes, generated once. */
function asteroidGeometries() {
  if (!rockVariants) {
    rockVariants = [0, 1, 2, 3, 4].map((i) => {
      const g = displace(new IcosahedronGeometry(1, 3), 11 + i * 7, 0.22, 1.1 + i * 0.15, 5);
      g.scale(1, 0.88 + (i % 3) * 0.05, 0.92);
      return facet(g);
    });
  }
  return rockVariants;
}

let crystalVariants: BufferGeometry[] | null = null;
/** Glowing crystals stuck on the asteroid surface, merged into one geometry per variant. */
function crystalGeometries() {
  if (!crystalVariants) {
    const r = rng(3);
    crystalVariants = [0, 1, 2, 3, 4].map(() => {
      const parts: BufferGeometry[] = [];
      const n = 4 + Math.floor(r() * 3);
      for (let i = 0; i < n; i++) {
        const g = new OctahedronGeometry(1, 0);
        const len = 0.14 + r() * 0.12;
        g.scale(len * 0.45, len * 1.4, len * 0.45);
        g.translate(0, len * 0.8, 0);
        const dir = new Vector3(r() - 0.5, r() - 0.5, r() * 0.5 + 0.1).normalize();
        const o = new Object3D();
        o.quaternion.setFromUnitVectors(new Vector3(0, 1, 0), dir);
        o.position.copy(dir).multiplyScalar(0.82);
        o.updateMatrix();
        g.applyMatrix4(o.matrix);
        parts.push(g);
      }
      const m = mergeGeometries(parts)!;
      parts.forEach((p) => p.dispose());
      return facet(m);
    });
  }
  return crystalVariants;
}

function AsteroidField() {
  const { mesh, mat, data } = useMemo(() => {
    const geo = asteroidGeometries()[2];
    const mat = new MeshStandardMaterial({ color: '#6e6470', roughness: 0.95, flatShading: true });
    const N = 46;
    const mesh = new InstancedMesh(geo, mat, N);
    const r = rng(17);
    const data = Array.from({ length: N }, () => ({
      x: (r() - 0.5) * 60,
      y: -1 + r() * 13,
      z: -9 - r() * 32,
      s: 0.1 + r() * 0.45,
      rx: r() * 6,
      ry: r() * 6,
      w: 0.1 + r() * 0.4,
      v: 0.15 + r() * 0.35,
    }));
    mesh.frustumCulled = false;
    return { mesh, mat, data };
  }, []);
  useDispose(mat);
  const o = useMemo(() => new Object3D(), []);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    data.forEach((d, i) => {
      const x = ((((d.x - t * d.v) % 60) + 90) % 60) - 30;
      o.position.set(x, stage.groundY + d.y + Math.sin(t * 0.2 + i) * 0.2, d.z);
      o.rotation.set(d.rx + t * d.w, d.ry + t * d.w * 0.7, 0);
      o.scale.setScalar(d.s);
      o.updateMatrix();
      mesh.setMatrixAt(i, o.matrix);
    });
    mesh.instanceMatrix.needsUpdate = true;
  });
  return <primitive object={mesh} />;
}

function ShootingStar() {
  const mat = useMemo(
    () => new MeshBasicMaterial({ map: shaftTexture(), color: new Color('#cfe3ff').multiplyScalar(2), transparent: true, blending: AdditiveBlending, depthWrite: false }),
    [],
  );
  useDispose(mat);
  const ref = useRef<Mesh>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime % 9;
    const m = ref.current;
    if (!m) return;
    const k = t / 1.2;
    m.visible = k < 1;
    if (!m.visible) return;
    m.position.set(-14 + k * 30, stage.groundY + 13 - k * 7, -40);
    mat.opacity = Math.sin(k * Math.PI);
  });
  return (
    <mesh ref={ref} material={mat} rotation-z={Math.atan2(7, 30) + Math.PI / 2} renderOrder={-400}>
      <planeGeometry args={[0.25, 7]} />
    </mesh>
  );
}

function SpaceScene() {
  const uniforms = useMemo(
    () => ({ uA: { value: new Color('#b0207a') }, uB: { value: new Color('#2a49c9') }, uC: { value: new Color('#22c7b8') } }),
    [],
  );
  return (
    <>
      <Backdrop fragment={BG} uniforms={uniforms} />
      <ambientLight intensity={0.25} color="#8b7bff" />
      <directionalLight position={SUN_DIR.clone().multiplyScalar(20).toArray()} intensity={3} color="#fff1dc" />
      <directionalLight position={[-8, -2, -6]} intensity={1.6} color="#7a5cff" />
      <Planets />
      <AsteroidField />
      <ShootingStar />
    </>
  );
}

/* ------------------------------------------------------------------ saucer */

let saucerGeo: Record<string, BufferGeometry> | null = null;
function saucerGeometries() {
  if (!saucerGeo) {
    const prof = [
      [0, -0.3],
      [0.35, -0.29],
      [0.62, -0.22],
      [0.9, -0.08],
      [1.0, 0.0],
      [0.94, 0.07],
      [0.62, 0.16],
      [0.44, 0.19],
      [0, 0.2],
    ].map(([x, y]) => new Vector2(x, y));
    saucerGeo = {
      body: new LatheGeometry(prof, 48),
      band: new TorusGeometry(0.985, 0.045, 10, 64),
      dome: new SphereGeometry(0.46, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2),
      head: new SphereGeometry(0.24, 24, 18),
      eye: new SphereGeometry(0.075, 14, 10),
      glint: new SphereGeometry(0.025, 8, 6),
      light: new SphereGeometry(0.06, 10, 8),
      stalk: new CylinderGeometry(0.012, 0.012, 0.2, 6),
      beam: new ConeGeometry(0.75, 1.6, 32, 1, true),
    };
    saucerGeo.beam.translate(0, -0.8, 0);
  }
  return saucerGeo;
}

const SAUCER = ['#c77dff', '#ff4fa3', '#4dc3ff'];
const LIGHT_N = 10;

function Saucer({ s }: { s: SpitState }) {
  const geo = saucerGeometries();
  const tint = SAUCER[s.index];
  const mats = useMemo(
    () => ({
      body: new MeshStandardMaterial({ color: '#c9cfe0', metalness: 0.85, roughness: 0.25 }),
      band: new MeshStandardMaterial({ color: tint, emissive: tint, emissiveIntensity: 0.6, metalness: 0.3, roughness: 0.4 }),
      dome: new MeshStandardMaterial({ color: '#bff3ff', transparent: true, opacity: 0.35, roughness: 0.05, metalness: 0.2, depthWrite: false }),
      alien: new MeshStandardMaterial({ color: '#7ee06a', roughness: 0.5 }),
      eye: new MeshStandardMaterial({ color: '#111522', roughness: 0.15 }),
      white: new MeshBasicMaterial({ color: '#ffffff' }),
      tip: new MeshBasicMaterial({ color: new Color('#ffe066').multiplyScalar(2) }),
      light: new MeshBasicMaterial({ color: '#ffffff' }),
      beam: new MeshBasicMaterial({ map: glowTexture(), color: new Color(tint), transparent: true, opacity: 0.25, blending: AdditiveBlending, depthWrite: false, side: DoubleSide }),
    }),
    [tint],
  );
  useDispose(...Object.values(mats));
  const lights = useMemo(() => {
    const m = new InstancedMesh(geo.light, mats.light, LIGHT_N);
    const o = new Object3D();
    for (let i = 0; i < LIGHT_N; i++) {
      const a = (i / LIGHT_N) * Math.PI * 2;
      o.position.set(Math.cos(a) * 0.82, -0.12, Math.sin(a) * 0.82);
      o.updateMatrix();
      m.setMatrixAt(i, o.matrix);
      m.setColorAt(i, new Color('#ffffff'));
    }
    return m;
  }, [geo, mats]);
  const root = useRef<Group>(null);
  const alien = useRef<Group>(null);
  const c = useMemo(() => new Color(), []);
  const colA = useMemo(() => new Color('#ffd166').multiplyScalar(2.2), []);
  const colB = useMemo(() => new Color('#06d6a0').multiplyScalar(2.2), []);

  useFrame(({ clock }) => {
    const t = clock.elapsedTime;
    const sp = bump(s.spit, 0.5);
    const g = root.current;
    if (g) {
      g.position.y = -0.62 + Math.sin(t * 1.6 + s.index * 2) * 0.06 - sp * 0.1;
      g.rotation.z = Math.sin(t * 0.9 + s.index) * 0.06 + Math.sin(s.wrong * 40) * 0.08 * bump(s.wrong, 0.4);
      g.rotation.x = 0.18 - sp * 0.2;
      g.rotation.y = t * 0.4;
    }
    if (alien.current) {
      alien.current.rotation.y = -t * 0.4 + Math.sin(t * 0.7 + s.index) * 0.5;
      alien.current.position.y = 0.3 + sp * 0.08;
    }
    for (let i = 0; i < LIGHT_N; i++) {
      const on = (Math.floor(t * 8) + i) % 3 === 0 || sp > 0.2;
      lights.setColorAt(i, on ? (i % 2 ? colA : colB) : c.set('#3a3550'));
    }
    lights.instanceColor!.needsUpdate = true;
    mats.beam.opacity = 0.18 + sp * 0.6;
    mats.band.emissiveIntensity = 0.6 + sp * 2.5;
  });

  return (
    <group ref={root}>
      <mesh geometry={geo.body} material={mats.body} />
      <mesh geometry={geo.band} material={mats.band} rotation-x={Math.PI / 2} />
      <primitive object={lights} />
      <group ref={alien} position={[0, 0.3, 0]}>
        <mesh geometry={geo.head} material={mats.alien} />
        {[-0.09, 0.09].map((x) => (
          <group key={x} position={[x, 0.03, 0.19]}>
            <mesh geometry={geo.eye} material={mats.eye} />
            <mesh geometry={geo.glint} material={mats.white} position={[0.025, 0.03, 0.06]} />
          </group>
        ))}
        {[-0.1, 0.1].map((x) => (
          <group key={x} position={[x, 0.26, 0]} rotation-z={-x * 2}>
            <mesh geometry={geo.stalk} material={mats.alien} />
            <mesh geometry={geo.light} material={mats.tip} position={[0, 0.11, 0]} scale={0.8} />
          </group>
        ))}
      </group>
      <mesh geometry={geo.dome} material={mats.dome} position-y={0.18} renderOrder={4} />
      <mesh geometry={geo.beam} material={mats.beam} position-y={-0.2} renderOrder={3} />
    </group>
  );
}

/* ------------------------------------------------------------------ asteroid */

const haloGeo = new PlaneGeometry(1, 1);

function Asteroid({ b, color, anim }: BodyProps) {
  const v = b.key % 5;
  const rock = asteroidGeometries()[v];
  const crystals = crystalGeometries()[v];
  const mats = useMemo(() => {
    const base = new Color().setHSL(0.07 + (b.key % 3) * 0.02, 0.12, 0.42 + (b.key % 2) * 0.08);
    return {
      base,
      rock: new MeshStandardMaterial({ color: base.clone(), roughness: 0.92, metalness: 0.05, flatShading: true, transparent: true }),
      crystal: new MeshStandardMaterial({ color, emissive: color, emissiveIntensity: 1.8, roughness: 0.2, flatShading: true, transparent: true }),
      halo: new MeshBasicMaterial({ map: glowTexture(), color: color.clone().multiplyScalar(0.9), transparent: true, blending: AdditiveBlending, depthWrite: false }),
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  useDispose(mats.rock, mats.crystal, mats.halo);
  const spin = useRef<Group>(null);
  const axis = useMemo(() => new Vector3(Math.random() - 0.5, Math.random() - 0.5, Math.random() * 0.3).normalize(), []);
  const speed = useMemo(() => 0.35 + Math.random() * 0.5, []);
  useFrame((_, dt) => {
    spin.current?.rotateOnAxis(axis, speed * Math.min(dt, 0.05));
    mats.rock.opacity = mats.crystal.opacity = anim.opacity;
    mats.halo.opacity = anim.opacity * (1 - anim.miss * 0.8);
    missTint(mats.base, anim.miss, mats.rock.color);
    mats.crystal.emissiveIntensity = 1.8 * (1 - anim.miss);
  });
  return (
    <>
      <mesh geometry={haloGeo} material={mats.halo} scale={3.6} position-z={-0.6} renderOrder={4} />
      <group ref={spin} scale={0.9}>
        <mesh geometry={rock} material={mats.rock} renderOrder={5} />
        <mesh geometry={crystals} material={mats.crystal} renderOrder={5} />
      </group>
    </>
  );
}

/* ------------------------------------------------------------------ definition */

const chunkGeo = new IcosahedronGeometry(1, 0);
const shardGeo = new OctahedronGeometry(1, 0);

export const space: WorldDef = {
  id: 'space',
  lookY: -0.9,
  envIntensity: 0.35,
  bloom: { intensity: 0.9, threshold: 0.85 },
  label: { fill: '#ffffff', stroke: 'rgba(16,6,44,0.85)', glow: 'rgba(0,0,0,0.55)' },
  color: (hue) => new Color().setHSL(hue / 360, 0.9, 0.6),
  Scene: SpaceScene,
  Spitter: Saucer,
  Body: Asteroid,
  pools: () => ({
    rocks: {
      kind: 'mesh',
      max: 90,
      geometry: chunkGeo,
      material: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.9, flatShading: true }),
      drag: 0.55,
      curve: 'shrink',
    },
    shards: { kind: 'mesh', max: 60, geometry: shardGeo, material: new MeshBasicMaterial({ color: '#ffffff' }), drag: 0.4, curve: 'shrink' },
    sparks: { kind: 'sprite', max: 160, texture: glowTexture(), additive: true, drag: 0.3, curve: 'shrink' },
    dust: { kind: 'sprite', max: 30, texture: puffTexture(), curve: 'puff', drag: 0.4 },
    ring: { kind: 'sprite', max: 8, texture: ringTexture(), additive: true, curve: 'grow' },
    flash: { kind: 'sprite', max: 6, texture: glowTexture(), additive: true, curve: 'pop' },
  }),
  burst(fx: Fx, p, r, color) {
    const hot = color.clone().multiplyScalar(2.4);
    fx.emit('flash', { x: p.x, y: p.y, z: r, life: 0.3, size: r * 6, color: new Color('#fff1c9').multiplyScalar(2.5) });
    fx.emit('ring', { x: p.x, y: p.y, z: 0.2, life: 0.55, size: r * 5.5, color: hot });
    for (let i = 0; i < 6; i++) fx.emit('dust', { x: p.x, y: p.y, z: -0.2, ...radial(r * 1.6), life: rand(1, 1.6), size: r * rand(1.2, 2), color: '#7b6a96', alpha: 0.5 });
    const rock = new Color('#8f8580');
    for (let i = 0; i < 11; i++) fx.emit('rocks', { x: p.x, y: p.y, z: rand(-0.3, 0.3) * r, ...radial(r * 5.5), life: rand(1.2, 1.9), size: r * rand(0.14, 0.3), spin: rand(2, 5), color: rock });
    for (let i = 0; i < 9; i++) fx.emit('shards', { x: p.x, y: p.y, z: r * 0.3, ...radial(r * 7), life: rand(0.7, 1.2), size: r * rand(0.08, 0.16), spin: 7, color: hot });
    for (let i = 0; i < 18; i++) fx.emit('sparks', { x: p.x, y: p.y, z: r * 0.5, ...radial(r * 10), life: rand(0.35, 0.8), size: r * rand(0.18, 0.32), color: i % 3 ? new Color('#ffc46b').multiplyScalar(2) : hot });
  },
  trail(fx, p, r, color, dt) {
    if (Math.random() < dt * 22)
      fx.emit('sparks', {
        x: p.x + rand(-0.45, 0.45) * r,
        y: p.y - r * 0.8,
        z: -0.3,
        vy: -r * rand(0.6, 1.2),
        vx: rand(-0.2, 0.2) * r,
        life: rand(0.35, 0.6),
        size: r * rand(0.12, 0.22),
        color: color.clone().multiplyScalar(1.2),
      });
  },
};
