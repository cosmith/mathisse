import { useFrame } from '@react-three/fiber';
import { useMemo, useRef } from 'react';
import {
  BufferGeometry,
  CatmullRomCurve3,
  Color,
  ConeGeometry,
  CylinderGeometry,
  DoubleSide,
  Group,
  IcosahedronGeometry,
  InstancedMesh,
  LatheGeometry,
  Mesh,
  MeshStandardMaterial,
  Object3D,
  PlaneGeometry,
  SphereGeometry,
  TorusGeometry,
  TubeGeometry,
  Vector2,
  Vector3,
  BoxGeometry,
  Float32BufferAttribute,
} from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { Backdrop, Ground, bump, missTint, rng, useDispose } from '../common';
import { radial, rand, type Fx } from '../fx';
import { shader } from '../glsl';
import { stage } from '../stage';
import { ringTexture, sparkleTexture } from '../textures';
import type { BodyProps, SpitState, WorldDef } from '../types';
import { DriftPoints } from './kit';

/* ------------------------------------------------------------------ backdrop */

const BG = /* glsl */ `
uniform vec3 uTop; uniform vec3 uMid; uniform vec3 uLow;
void main(){
  vec2 uv = vUv;
  float h = uHorizon;
  vec3 col = mix(uLow, uMid, smoothstep(h - 0.04, h + 0.28, uv.y));
  col = mix(col, uTop, smoothstep(h + 0.22, 1.1, uv.y));
  vec2 sp = vec2(0.22 - uSway.x * 0.01, 0.86);
  vec2 d = (uv - sp) * vec2(uAspect, 1.0);
  float r = length(d);
  col += vec3(1.0, 0.93, 0.72) * (smoothstep(0.07, 0.06, r) * 1.6 + exp(-r * 7.0) * 0.4 + exp(-r * 22.0) * 0.5);
  float c = fbm(vec3(uv.x * uAspect * 1.6 + uTime * 0.008, uv.y * 7.0, 1.0));
  col = mix(col, vec3(1.0), smoothstep(0.2, 0.75, c) * smoothstep(h + 0.15, 1.0, uv.y) * 0.3);
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

/* ------------------------------------------------------------------ clouds */

export function cloudGeometry(seed: number, puffs = 7) {
  const r = rng(seed);
  const parts: BufferGeometry[] = [];
  for (let i = 0; i < puffs; i++) {
    const t = i / (puffs - 1);
    const x = (t - 0.5) * 2.2;
    const rad = 0.45 + Math.sin(t * Math.PI) * 0.4 + r() * 0.12;
    const g = new IcosahedronGeometry(rad, 2);
    g.translate(x, rad * 0.55 + r() * 0.1, (r() - 0.5) * 0.4);
    parts.push(g);
  }
  const base = new SphereGeometry(1, 24, 12);
  base.scale(1.5, 0.35, 0.6);
  base.translate(0, 0.2, 0);
  parts.push(base.toNonIndexed());
  base.dispose();
  const m = mergeGeometries(parts.map((p) => p.deleteAttribute('uv')))!;
  parts.forEach((p) => p.dispose());
  return m;
}

const cloudMat = () => new MeshStandardMaterial({ color: '#ffffff', roughness: 0.95, emissive: '#cfe3ff', emissiveIntensity: 0.18 });

function Clouds() {
  const { mesh, mat, data } = useMemo(() => {
    const geo = cloudGeometry(4);
    const mat = cloudMat();
    const r = rng(9);
    const N = 14;
    const mesh = new InstancedMesh(geo, mat, N);
    const data = Array.from({ length: N }, (_, i) => ({
      x: (r() - 0.5) * 60,
      y: 3.5 + r() * 9 + (i < 4 ? 4 : 0),
      z: -14 - r() * 36,
      s: 1.2 + r() * 2.2,
      v: 0.15 + r() * 0.25,
    }));
    mesh.frustumCulled = false;
    return { mesh, mat, data };
  }, []);
  useDispose(mesh.geometry, mat);
  const o = useMemo(() => new Object3D(), []);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    data.forEach((d, i) => {
      const x = ((((d.x + t * d.v) % 70) + 105) % 70) - 35;
      o.position.set(x, d.y, d.z);
      o.scale.set(d.s, d.s * 0.85, d.s);
      o.updateMatrix();
      mesh.setMatrixAt(i, o.matrix);
    });
    mesh.instanceMatrix.needsUpdate = true;
  });
  return <primitive object={mesh} />;
}

/* ------------------------------------------------------------------ hills, trees, flowers */

function Countryside() {
  const items = useMemo(() => {
    const r = rng(23);
    const grass = new MeshStandardMaterial({ color: '#69c257', roughness: 1 });
    const hillMat = new MeshStandardMaterial({ roughness: 1 });
    const trunkMat = new MeshStandardMaterial({ color: '#8a5a3c', roughness: 0.9 });
    const leafMat = new MeshStandardMaterial({ roughness: 0.8, flatShading: true });
    const flowerMat = new MeshStandardMaterial({ roughness: 0.6, emissive: '#222222' });
    const hillGeo = new SphereGeometry(1, 48, 24, 0, Math.PI * 2, 0, Math.PI / 2);
    const trunkGeo = new CylinderGeometry(0.07, 0.1, 0.8, 8);
    trunkGeo.translate(0, 0.4, 0);
    const leafGeo = new IcosahedronGeometry(0.55, 1);
    leafGeo.translate(0, 1.05, 0);
    const flowerGeo = new IcosahedronGeometry(0.07, 0);
    const meshes: Object3D[] = [];
    const o = new Object3D();
    const c = new Color();

    const ground = new Mesh(new PlaneGeometry(200, 120), grass);
    ground.rotation.x = -Math.PI / 2;
    ground.position.set(0, -0.02, -40);
    meshes.push(ground);

    const hills = [
      [-16, -26, 13, 4.5, '#6cc35a'],
      [10, -34, 18, 6.5, '#5fb653'],
      [-2, -48, 26, 8, '#8bd47a'],
      [22, -22, 9, 3, '#7ccf65'],
      [-28, -40, 16, 7, '#9adb85'],
      [-6, -16, 7, 1.6, '#86d46f'],
    ] as const;
    const hm = new InstancedMesh(hillGeo, hillMat, hills.length);
    hills.forEach(([x, z, rad, h, col], i) => {
      o.position.set(x, -0.05, z);
      o.rotation.set(0, 0, 0);
      o.scale.set(rad, h, rad * 0.6);
      o.updateMatrix();
      hm.setMatrixAt(i, o.matrix);
      hm.setColorAt(i, c.set(col));
    });
    meshes.push(hm);

    const NT = 22;
    const trunks = new InstancedMesh(trunkGeo, trunkMat, NT);
    const leaves = new InstancedMesh(leafGeo, leafMat, NT);
    const greens = ['#2f9e44', '#40c057', '#37b24d', '#69db7c', '#2b8a3e'];
    for (let i = 0; i < NT; i++) {
      const side = i % 2 ? -1 : 1;
      const x = side * (3.5 + r() * 18);
      const z = -4 - r() * 22;
      o.position.set(x, 0, z);
      o.rotation.set(0, r() * 6, 0);
      o.scale.setScalar(0.8 + r() * 1.1);
      o.updateMatrix();
      trunks.setMatrixAt(i, o.matrix);
      leaves.setMatrixAt(i, o.matrix);
      leaves.setColorAt(i, c.set(greens[Math.floor(r() * greens.length)]));
    }
    meshes.push(trunks, leaves);

    const NF = 90;
    const flowers = new InstancedMesh(flowerGeo, flowerMat, NF);
    const fcols = ['#ff6b6b', '#ffd43b', '#ffffff', '#f783ac', '#b197fc', '#ffa94d'];
    for (let i = 0; i < NF; i++) {
      o.position.set((r() - 0.5) * 30, 0.05, 1 - r() * 12);
      o.scale.setScalar(0.7 + r() * 0.8);
      o.updateMatrix();
      flowers.setMatrixAt(i, o.matrix);
      flowers.setColorAt(i, c.set(fcols[Math.floor(r() * fcols.length)]));
    }
    meshes.push(flowers);
    meshes.forEach((m) => (m.frustumCulled = false));
    return { meshes, dispose: [grass, hillMat, trunkMat, leafMat, flowerMat, hillGeo, trunkGeo, leafGeo, flowerGeo, (meshes[0] as Mesh).geometry] };
  }, []);
  useDispose(...items.dispose);
  return (
    <>
      {items.meshes.map((m, i) => (
        <primitive key={i} object={m} />
      ))}
    </>
  );
}

/* ------------------------------------------------------------------ rainbow */

function Rainbow() {
  const { geo, mat } = useMemo(() => {
    const R = 16;
    const tube = 1.3;
    const geo = new TorusGeometry(R, tube, 2, 96, Math.PI);
    const mat = shader({
      vertex: /* glsl */ `
        varying float vT;
        void main(){
          vT = (length(position.xy) - ${(R - tube).toFixed(2)}) / ${(tube * 2).toFixed(2)};
          vec4 mvPosition = modelViewMatrix * vec4(position, 1.0);
          gl_Position = projectionMatrix * mvPosition;
        }`,
      fragment: /* glsl */ `
        varying float vT;
        void main(){
          vec3 c = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) * 0.95 + (1.0 - vT) * 0.85 + 0.05));
          float a = smoothstep(0.0, 0.12, vT) * smoothstep(1.0, 0.88, vT) * 0.38;
          gl_FragColor = vec4(c * 1.15, a);
          FINISH
        }`,
      transparent: true,
      depthWrite: false,
      side: DoubleSide,
    });
    return { geo, mat };
  }, []);
  useDispose(geo, mat);
  return <mesh geometry={geo} material={mat} position={[9, -1, -55]} scale={[1, 0.9, 1]} renderOrder={-100} />;
}

/* ------------------------------------------------------------------ birds */

function birdGeometry() {
  const g = new BufferGeometry();
  // two wings and a tiny body, flapped in the vertex shader
  const v = [0, 0, 0.12, -0.5, 0.05, -0.05, 0, 0, -0.12, 0, 0, 0.12, 0, 0, -0.12, 0.5, 0.05, -0.05];
  g.setAttribute('position', new Float32BufferAttribute(v, 3));
  g.computeVertexNormals();
  return g;
}

function Birds() {
  const { mesh, mat, data } = useMemo(() => {
    const mat = shader({
      vertex: /* glsl */ `
        uniform float uTime;
        void main(){
          vec3 p = position;
          float ph = float(gl_InstanceID) * 1.7;
          p.y += sin(uTime * 9.0 + ph) * abs(p.x) * 0.9;
          vec4 mvPosition = modelViewMatrix * instanceMatrix * vec4(p, 1.0);
          gl_Position = projectionMatrix * mvPosition;
          FOG_VERTEX
        }`,
      fragment: /* glsl */ `void main(){ gl_FragColor = vec4(vec3(0.16, 0.2, 0.32), 1.0); FINISH }`,
      useFog: true,
      side: DoubleSide,
      uniforms: { uTime: { value: 0 } },
    });
    const N = 7;
    const mesh = new InstancedMesh(birdGeometry(), mat, N);
    const r = rng(31);
    const data = Array.from({ length: N }, () => ({ dx: (r() - 0.5) * 4, dy: (r() - 0.5) * 1.5, dz: (r() - 0.5) * 3, ph: r() * 6 }));
    mesh.frustumCulled = false;
    return { mesh, mat, data };
  }, []);
  useDispose(mesh.geometry, mat);
  const o = useMemo(() => new Object3D(), []);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    mat.uniforms.uTime.value = t;
    const x = ((t * 1.6) % 60) - 30;
    data.forEach((d, i) => {
      o.position.set(x + d.dx, stage.groundY + 9 + d.dy + Math.sin(t * 0.8 + d.ph) * 0.4, -24 + d.dz);
      o.rotation.set(0, 0, Math.sin(t + d.ph) * 0.1);
      o.scale.setScalar(0.9);
      o.updateMatrix();
      mesh.setMatrixAt(i, o.matrix);
    });
    mesh.instanceMatrix.needsUpdate = true;
  });
  return <primitive object={mesh} />;
}

/* ------------------------------------------------------------------ hot air balloons */

function envelopeGeometry() {
  const pts = [
    [0.18, -1.0],
    [0.35, -0.75],
    [0.72, -0.3],
    [0.95, 0.15],
    [0.98, 0.5],
    [0.82, 0.85],
    [0.5, 1.07],
    [0, 1.14],
  ].map(([x, y]) => new Vector2(x, y));
  return new LatheGeometry(pts, 32);
}

function HotAirBalloons() {
  const { env, basket, envMat, basketMat } = useMemo(() => {
    const envMat = shader({
      vertex: /* glsl */ `
        varying vec2 vUv2; varying vec3 vN;
        void main(){ vUv2 = uv; vN = normalize(normalMatrix * normal);
          vec4 mvPosition = modelViewMatrix * vec4(position, 1.0); gl_Position = projectionMatrix * mvPosition; FOG_VERTEX }`,
      fragment: /* glsl */ `
        uniform vec3 uA; uniform vec3 uB;
        varying vec2 vUv2; varying vec3 vN;
        void main(){
          float stripe = step(0.5, fract(vUv2.x * 8.0));
          vec3 c = mix(uA, uB, stripe);
          float l = 0.55 + 0.45 * max(dot(normalize(vN), normalize(vec3(-0.4, 0.6, 0.7))), 0.0);
          gl_FragColor = vec4(c * l, 1.0);
          FINISH
        }`,
      useFog: true,
      uniforms: { uA: { value: new Color('#ff6b6b') }, uB: { value: new Color('#ffe066') } },
    });
    const basketMat = new MeshStandardMaterial({ color: '#9c6b3e', roughness: 0.9 });
    return { env: envelopeGeometry(), basket: new BoxGeometry(0.4, 0.3, 0.4), envMat, basketMat };
  }, []);
  const envMat2 = useMemo(() => {
    const m = envMat.clone();
    m.uniforms.uA = { value: new Color('#4dabf7') };
    m.uniforms.uB = { value: new Color('#ffffff') };
    return m;
  }, [envMat]);
  useDispose(env, basket, envMat, envMat2, basketMat);
  const a = useRef<Group>(null);
  const b = useRef<Group>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    if (a.current) a.current.position.set(-11 + Math.sin(t * 0.05) * 2, stage.groundY + 7 + Math.sin(t * 0.4) * 0.5, -30);
    if (b.current) b.current.position.set(13 + Math.sin(t * 0.04 + 2) * 2, stage.groundY + 11 + Math.sin(t * 0.35 + 1) * 0.6, -46);
  });
  return (
    <>
      <group ref={a} scale={1.6}>
        <mesh geometry={env} material={envMat} />
        <mesh geometry={basket} material={basketMat} position-y={-1.35} />
      </group>
      <group ref={b} scale={2}>
        <mesh geometry={env} material={envMat2} />
        <mesh geometry={basket} material={basketMat} position-y={-1.35} />
      </group>
    </>
  );
}

function SkyScene() {
  const uniforms = useMemo(
    () => ({ uTop: { value: new Color('#2f86e6') }, uMid: { value: new Color('#86c9ff') }, uLow: { value: new Color('#ffe9c9') } }),
    [],
  );
  return (
    <>
      <Backdrop fragment={BG} uniforms={uniforms} />
      <hemisphereLight args={['#cfe9ff', '#5f9f4f', 1.1]} />
      <directionalLight position={[-6, 9, 7]} intensity={1.7} color="#fff3d6" />
      <Rainbow />
      <Clouds />
      <HotAirBalloons />
      <Birds />
      <Ground>
        <Countryside />
        <DriftPoints count={70} color="#fff8d0" size={1.4} box={[-14, 14, 0.2, 9, -14, 2]} speed={[0.1, 0.12]} seed={4} />
      </Ground>
    </>
  );
}

/* ------------------------------------------------------------------ cloud spitter */

let puffyGeo: { body: BufferGeometry; eye: SphereGeometry; glint: SphereGeometry; cheek: SphereGeometry; mouth: TorusGeometry; o: SphereGeometry } | null = null;
function puffy() {
  if (!puffyGeo) {
    const parts: BufferGeometry[] = [];
    const spheres: [number, number, number, number][] = [
      [-0.62, -0.05, 0, 0.42],
      [-0.25, 0.18, 0, 0.55],
      [0.28, 0.2, 0, 0.58],
      [0.66, -0.04, 0, 0.42],
      [-0.3, -0.22, 0.12, 0.45],
      [0.32, -0.22, 0.12, 0.45],
      [0, -0.05, 0.2, 0.5],
    ];
    for (const [x, y, z, r] of spheres) {
      const g = new IcosahedronGeometry(r, 3);
      g.translate(x, y, z);
      parts.push(g.deleteAttribute('uv'));
    }
    const body = mergeGeometries(parts)!;
    parts.forEach((p) => p.dispose());
    const mouth = new TorusGeometry(0.1, 0.028, 8, 20, Math.PI);
    mouth.rotateZ(Math.PI);
    puffyGeo = {
      body,
      eye: new SphereGeometry(0.075, 16, 12),
      glint: new SphereGeometry(0.026, 8, 6),
      cheek: new SphereGeometry(0.08, 12, 8),
      mouth,
      o: new SphereGeometry(0.08, 16, 12),
    };
  }
  return puffyGeo;
}

const CLOUD_TINT = ['#fff4fb', '#f2f8ff', '#fffbe8'];

function CloudBuddy({ s }: { s: SpitState }) {
  const geo = puffy();
  const mats = useMemo(
    () => ({
      body: new MeshStandardMaterial({ color: CLOUD_TINT[s.index], roughness: 0.9, emissive: '#ffffff', emissiveIntensity: 0.12 }),
      eye: new MeshStandardMaterial({ color: '#27304a', roughness: 0.2 }),
      white: new MeshStandardMaterial({ color: '#ffffff', emissive: '#ffffff', emissiveIntensity: 0.6 }),
      cheek: new MeshStandardMaterial({ color: '#ff8fab', roughness: 0.8, transparent: true, opacity: 0.8 }),
    }),
    [s.index],
  );
  useDispose(...Object.values(mats));
  const root = useRef<Group>(null);
  const smile = useRef<Mesh>(null);
  const oh = useRef<Mesh>(null);
  const eyes = useRef<Group>(null);
  useFrame(({ clock }) => {
    const t = clock.elapsedTime;
    const sp = bump(s.spit, 0.55);
    const g = root.current;
    if (g) {
      g.position.y = -0.55 + Math.sin(t * 1.2 + s.index * 2) * 0.06;
      g.scale.set(1 + sp * 0.18, 1 - sp * 0.14, 1 + sp * 0.1);
      g.rotation.z = Math.sin(t * 0.7 + s.index) * 0.04 + Math.sin(s.wrong * 36) * 0.09 * bump(s.wrong, 0.45);
    }
    if (smile.current) smile.current.visible = sp < 0.15;
    if (oh.current) {
      oh.current.visible = sp >= 0.15;
      oh.current.scale.set(1, 0.7 + sp * 0.6, 1);
    }
    if (eyes.current) eyes.current.scale.y = Math.sin(t * 0.8 + s.index * 2.3) > 0.985 ? 0.15 : sp > 0.3 ? 0.6 : 1;
  });
  return (
    <group ref={root}>
      <mesh geometry={geo.body} material={mats.body} />
      <group ref={eyes} position={[0, 0.06, 0.66]}>
        {[-0.2, 0.2].map((x) => (
          <group key={x} position={[x, 0, 0]}>
            <mesh geometry={geo.eye} material={mats.eye} scale={[1, 1.25, 0.6]} />
            <mesh geometry={geo.glint} material={mats.white} position={[0.025, 0.035, 0.04]} />
          </group>
        ))}
      </group>
      {[-0.4, 0.4].map((x) => (
        <mesh key={x} geometry={geo.cheek} material={mats.cheek} position={[x, -0.08, 0.6]} scale={[1.3, 0.8, 0.4]} />
      ))}
      <mesh ref={smile} geometry={geo.mouth} material={mats.eye} position={[0, -0.1, 0.69]} />
      <mesh ref={oh} geometry={geo.o} material={mats.eye} position={[0, -0.12, 0.68]} scale={[1, 1, 0.4]} />
    </group>
  );
}

/* ------------------------------------------------------------------ balloon */

let balloonGeo: { body: LatheGeometry; knot: ConeGeometry; string: TubeGeometry; shine: SphereGeometry } | null = null;
function balloonGeometries() {
  if (!balloonGeo) {
    const pts = [
      [0.0, -1.06],
      [0.1, -1.0],
      [0.32, -0.86],
      [0.6, -0.6],
      [0.84, -0.25],
      [0.97, 0.1],
      [0.98, 0.42],
      [0.87, 0.72],
      [0.62, 0.96],
      [0.32, 1.08],
      [0.0, 1.12],
    ].map(([x, y]) => new Vector2(x, y));
    const knot = new ConeGeometry(0.11, 0.16, 12);
    knot.rotateZ(Math.PI);
    knot.translate(0, -1.12, 0);
    const curve = new CatmullRomCurve3([
      new Vector3(0, 0, 0),
      new Vector3(0.12, -0.42, 0),
      new Vector3(-0.1, -0.92, 0),
      new Vector3(0.08, -1.42, 0),
      new Vector3(0, -1.8, 0),
    ]);
    balloonGeo = {
      body: new LatheGeometry(pts, 48),
      knot,
      string: new TubeGeometry(curve, 24, 0.014, 5, false),
      shine: new SphereGeometry(0.16, 16, 10),
    };
  }
  return balloonGeo;
}

function Balloon({ color, anim }: BodyProps) {
  const geo = balloonGeometries();
  const mats = useMemo(
    () => ({
      base: color.clone(),
      body: new MeshStandardMaterial({ color: color.clone(), roughness: 0.22, metalness: 0.0, emissive: color.clone(), emissiveIntensity: 0.08, transparent: true }),
      string: new MeshStandardMaterial({ color: '#f8f9fa', roughness: 0.8, transparent: true }),
      shine: new MeshStandardMaterial({ color: '#ffffff', emissive: '#ffffff', emissiveIntensity: 0.9, transparent: true, opacity: 0.55, depthWrite: false }),
    }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  useDispose(mats.body, mats.string, mats.shine);
  const g = useRef<Group>(null);
  const str = useRef<Mesh>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    if (g.current) g.current.rotation.z = Math.sin(t * 1.3 + anim.seed) * 0.06;
    if (str.current) str.current.rotation.z = Math.sin(t * 2.1 + anim.seed) * 0.12;
    mats.body.opacity = mats.string.opacity = anim.opacity;
    mats.shine.opacity = 0.55 * anim.opacity;
    missTint(mats.base, anim.miss, mats.body.color);
    mats.body.emissive.copy(mats.body.color);
  });
  return (
    <group ref={g} scale={0.92} position-y={0.04}>
      <mesh geometry={geo.body} material={mats.body} renderOrder={5} />
      <mesh geometry={geo.knot} material={mats.body} renderOrder={5} />
      <mesh ref={str} geometry={geo.string} material={mats.string} position-y={-1.18} renderOrder={5} />
      <mesh geometry={geo.shine} material={mats.shine} position={[-0.42, 0.5, 0.78]} scale={[1, 1.6, 0.4]} rotation-z={0.5} renderOrder={6} />
    </group>
  );
}

/* ------------------------------------------------------------------ definition */

const confettiGeo = new PlaneGeometry(1, 0.6);
const CONFETTI = ['#ff595e', '#ffca3a', '#8ac926', '#1982c4', '#6a4c93', '#ff8fab', '#ffffff'];

export const sky: WorldDef = {
  id: 'sky',
  lookY: -1.3,
  fog: { color: '#cfe6ff', near: 30, far: 110 },
  envIntensity: 1,
  bloom: { intensity: 0.35, threshold: 1.15 },
  label: { fill: '#ffffff', stroke: 'rgba(30,30,80,0.7)', glow: 'rgba(20,20,60,0.35)' },
  color: (hue) => new Color().setHSL(hue / 360, 0.85, 0.58),
  Scene: SkyScene,
  Spitter: CloudBuddy,
  Body: Balloon,
  pools: () => ({
    confetti: {
      kind: 'mesh',
      max: 160,
      geometry: confettiGeo,
      material: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.6, side: DoubleSide, emissive: '#333333' }),
      gravity: 2.2,
      drag: 0.25,
      curve: 'pop',
      flutter: 1.4,
    },
    shreds: {
      kind: 'mesh',
      max: 40,
      geometry: confettiGeo,
      material: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.3, side: DoubleSide }),
      gravity: 5,
      drag: 0.4,
      curve: 'shrink',
    },
    sparkle: { kind: 'sprite', max: 40, texture: sparkleTexture(), additive: true, curve: 'pop', drag: 0.2 },
    ring: { kind: 'sprite', max: 8, texture: ringTexture(), additive: true, curve: 'grow' },
  }),
  burst(fx: Fx, p, r, color) {
    fx.emit('ring', { x: p.x, y: p.y, z: 0.1, life: 0.35, size: r * 4.2, color: '#ffffff' });
    for (let i = 0; i < 34; i++) {
      const v = radial(r * 7);
      fx.emit('confetti', { x: p.x, y: p.y, z: rand(-0.2, 0.6) * r, ...v, vy: v.vy + r * 2, life: rand(1.2, 2.2), size: r * rand(0.12, 0.2), spin: rand(5, 11), color: CONFETTI[i % CONFETTI.length] });
    }
    for (let i = 0; i < 7; i++) fx.emit('shreds', { x: p.x, y: p.y, z: r * 0.3, ...radial(r * 5), life: rand(0.6, 1), size: r * rand(0.25, 0.42), spin: 9, color });
    for (let i = 0; i < 6; i++) fx.emit('sparkle', { x: p.x, y: p.y, z: r, ...radial(r * 5), life: rand(0.4, 0.7), size: r * rand(0.5, 0.9), spin: 3, color: '#fff8d6' });
  },
};
