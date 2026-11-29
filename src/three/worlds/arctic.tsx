import { useFrame } from '@react-three/fiber';
import { useMemo, useRef } from 'react';
import {
  AdditiveBlending,
  BufferGeometry,
  CanvasTexture,
  Color,
  ConeGeometry,
  CylinderGeometry,
  Float32BufferAttribute,
  Group,
  IcosahedronGeometry,
  InstancedMesh,
  Mesh,
  MeshBasicMaterial,
  MeshStandardMaterial,
  Object3D,
  OctahedronGeometry,
  PlaneGeometry,
  SphereGeometry,
  SRGBColorSpace,
  TetrahedronGeometry,
  TorusGeometry,
  RepeatWrapping,
} from 'three';
import { Backdrop, Ground, bump, missTint, rng, useDispose } from '../common';
import { radial, rand, type Fx } from '../fx';
import { NOISE, shader } from '../glsl';
import { glowTexture, puffTexture, ringTexture, sparkleTexture } from '../textures';
import type { BodyProps, SpitState, WorldDef } from '../types';
import { DriftPoints, Glow } from './kit';
import { displace, facet } from './shared';

/* ------------------------------------------------------------------ backdrop with aurora */

const BG = /* glsl */ `
uniform vec3 uTop; uniform vec3 uMid; uniform vec3 uLow; uniform vec3 uA1; uniform vec3 uA2;
void main(){
  vec2 uv = vUv;
  float h = uHorizon;
  vec3 col = mix(uLow, uMid, smoothstep(h - 0.02, h + 0.25, uv.y));
  col = mix(col, uTop, smoothstep(h + 0.2, 1.0, uv.y));
  vec2 p = (uv - 0.5) * vec2(uAspect, 1.0);
  float above = smoothstep(h, h + 0.25, uv.y);
  col += vec3(0.9, 0.95, 1.0) * (starLayer(p + uSway * 0.004, 48.0, uTime, 0.3) + starLayer(p + uSway * 0.007, 105.0, uTime * 1.4, 0.24) * 0.6) * above;
  for (int i = 0; i < 3; i++) {
    float fi = float(i);
    float x = p.x * (1.1 + fi * 0.35) + uSway.x * 0.015 * (fi + 1.0) + fi * 1.7;
    float center = h + 0.2 + fi * 0.1 + 0.06 * snoise(vec3(x * 0.8, uTime * 0.04, fi * 3.0)) + 0.03 * sin(x * 2.0 + uTime * 0.15);
    float band = uv.y - center;
    float curtain = exp(-max(band, 0.0) * (6.0 + fi * 2.0)) * smoothstep(-0.025, 0.01, band);
    float rays = 0.45 + 0.55 * snoise(vec3(x * 16.0, uTime * 0.22 + fi * 7.0, fi));
    rays = max(rays, 0.0);
    float shimmer = 0.6 + 0.4 * sin(x * 2.5 + uTime * 0.5 + fi * 2.0);
    vec3 ac = mix(uA1, uA2, smoothstep(0.0, 0.22, band) + fi * 0.25);
    col += ac * curtain * rays * shimmer * (1.0 - fi * 0.28) * 0.85;
  }
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

/* ------------------------------------------------------------------ snow ground */

const SNOW_FRAG = /* glsl */ `
uniform float uTime;
varying vec3 vWorld;
varying vec3 vView;
${NOISE}
void main(){
  vec2 p = vWorld.xz;
  float dunes = snoise(vec3(p * 0.18, 0.0)) * 0.5 + snoise(vec3(p * 0.6, 3.0)) * 0.2;
  vec3 col = mix(vec3(0.36, 0.48, 0.7), vec3(0.7, 0.8, 0.94), 0.55 + dunes * 0.6);
  vec2 g = floor(p * 6.0);
  vec2 f = fract(p * 6.0) - 0.5;
  float h = hash12(g);
  float d = length(f - (hash22(g) - 0.5) * 0.7);
  float tw = step(0.93, h) * smoothstep(0.06, 0.0, d) * max(0.0, sin(uTime * 2.5 + h * 50.0 + vView.x * 6.0));
  col += vec3(1.3, 1.4, 1.6) * tw;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

function Snowfield() {
  const mat = useMemo(
    () =>
      shader({
        vertex: /* glsl */ `
          varying vec3 vWorld; varying vec3 vView;
          void main(){ vec4 wp = modelMatrix * vec4(position, 1.0); vWorld = wp.xyz; vView = normalize(cameraPosition - wp.xyz);
            vec4 mvPosition = viewMatrix * wp; gl_Position = projectionMatrix * mvPosition; FOG_VERTEX }`,
        fragment: SNOW_FRAG,
        useFog: true,
        uniforms: { uTime: { value: 0 } },
      }),
    [],
  );
  useDispose(mat);
  useFrame((s) => (mat.uniforms.uTime.value = s.clock.elapsedTime));
  return (
    <mesh rotation-x={-Math.PI / 2} position={[0, -0.02, -30]} material={mat}>
      <planeGeometry args={[180, 100]} />
    </mesh>
  );
}

/* ------------------------------------------------------------------ mountains, icebergs, igloo */

function mountainGeometry(seed: number) {
  const g = displace(new ConeGeometry(1, 1, 10, 6), seed, 0.14, 1.6);
  const flat = facet(g);
  const p = flat.attributes.position;
  const cols: number[] = [];
  const rock = new Color('#2a3b5c');
  const snow = new Color('#c4d7f2');
  const c = new Color();
  for (let i = 0; i < p.count; i += 3) {
    const y = (p.getY(i) + p.getY(i + 1) + p.getY(i + 2)) / 3;
    const k = y > 0.0 + Math.sin(i * 0.37) * 0.08 ? 1 : y > -0.2 ? 0.55 : 0.1;
    c.copy(rock).lerp(snow, k);
    for (let j = 0; j < 3; j++) cols.push(c.r, c.g, c.b);
  }
  flat.setAttribute('color', new Float32BufferAttribute(cols, 3));
  return flat;
}

function iglooTexture() {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 128;
  const g = c.getContext('2d')!;
  g.fillStyle = '#f4f9ff';
  g.fillRect(0, 0, 256, 128);
  g.strokeStyle = '#a9c4de';
  g.lineWidth = 3;
  const rows = 6;
  for (let r = 0; r < rows; r++) {
    const y = (r / rows) * 128;
    g.beginPath();
    g.moveTo(0, y);
    g.lineTo(256, y);
    g.stroke();
    const n = 12 - r;
    for (let k = 0; k < n; k++) {
      const x = ((k + (r % 2) * 0.5) / n) * 256;
      g.beginPath();
      g.moveTo(x, y);
      g.lineTo(x, y + 128 / rows);
      g.stroke();
    }
  }
  const t = new CanvasTexture(c);
  t.colorSpace = SRGBColorSpace;
  t.wrapS = RepeatWrapping;
  return t;
}

function Landscape() {
  const items = useMemo(() => {
    const r = rng(51);
    const mountMat = new MeshStandardMaterial({ vertexColors: true, roughness: 0.9, flatShading: true });
    const iceMat = new MeshStandardMaterial({ color: '#a8e4ff', roughness: 0.08, metalness: 0.2, flatShading: true, emissive: '#2a7fb0', emissiveIntensity: 0.35, transparent: true, opacity: 0.92 });
    const iglooTex = iglooTexture();
    const iglooMat = new MeshStandardMaterial({ map: iglooTex, roughness: 0.7 });
    const doorMat = new MeshBasicMaterial({ color: '#1a2438' });
    const mounts = [mountainGeometry(3), mountainGeometry(8)];
    const ice = facet(displace(new OctahedronGeometry(1, 1), 4, 0.2, 1.2));
    const drift = new SphereGeometry(1, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2);
    const igloo = new SphereGeometry(1.4, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2);
    const tunnel = new CylinderGeometry(0.6, 0.6, 1, 20, 1, false, 0, Math.PI);
    tunnel.rotateZ(Math.PI / 2);
    tunnel.rotateY(Math.PI / 2);
    const door = new CylinderGeometry(0.42, 0.42, 0.05, 20, 1, false, 0, Math.PI);
    door.rotateZ(Math.PI / 2);
    door.rotateY(Math.PI / 2);
    const meshes: Object3D[] = [];
    const o = new Object3D();

    const peaks = [
      [-22, -46, 9, 6.5],
      [-8, -56, 12, 9],
      [10, -50, 10, 7],
      [25, -44, 8, 5],
      [36, -60, 14, 10],
      [-38, -60, 14, 8.5],
      [2, -40, 6, 3.2],
    ];
    mounts.forEach((geo, gi) => {
      const list = peaks.filter((_, i) => i % 2 === gi);
      const m = new InstancedMesh(geo, mountMat, list.length);
      list.forEach(([x, z, rad, h], i) => {
        o.position.set(x, h / 2 - 0.4, z);
        o.rotation.set(0, r() * 6, 0);
        o.scale.set(rad, h, rad);
        o.updateMatrix();
        m.setMatrixAt(i, o.matrix);
      });
      meshes.push(m);
    });

    const bergs = new InstancedMesh(ice, iceMat, 9);
    for (let i = 0; i < 9; i++) {
      const side = i % 2 ? -1 : 1;
      o.position.set(side * (3 + r() * 13), 0.2, -3 - r() * 16);
      o.rotation.set(r() * 0.4, r() * 6, r() * 0.4);
      const sc = 0.4 + r() * 1.1;
      o.scale.set(sc * 0.7, sc * (1.2 + r()), sc * 0.7);
      o.updateMatrix();
      bergs.setMatrixAt(i, o.matrix);
    }
    meshes.push(bergs);

    const drifts = new InstancedMesh(drift, new MeshStandardMaterial({ color: '#eaf4ff', roughness: 0.9 }), 10);
    for (let i = 0; i < 10; i++) {
      const side = i % 2 ? -1 : 1;
      o.position.set(side * (1.5 + r() * 14), -0.05, -1 - r() * 14);
      o.rotation.set(0, r() * 6, 0);
      const sc = 0.6 + r() * 1.6;
      o.scale.set(sc * 1.6, sc * 0.35, sc);
      o.updateMatrix();
      drifts.setMatrixAt(i, o.matrix);
    }
    meshes.push(drifts);

    const iglooGroup = new Group();
    iglooGroup.position.set(-6.2, 0, -8);
    iglooGroup.rotation.y = 0.45;
    const dome = new Mesh(igloo, iglooMat);
    const tun = new Mesh(tunnel, iglooMat);
    tun.position.set(0, 0, 1.4);
    const dr = new Mesh(door, doorMat);
    dr.position.set(0, 0, 1.92);
    iglooGroup.add(dome, tun, dr);
    meshes.push(iglooGroup);

    meshes.forEach((m) => (m.frustumCulled = false));
    return {
      meshes,
      dispose: [mountMat, iceMat, iglooMat, doorMat, iglooTex, ...mounts, ice, drift, igloo, tunnel, door, (drifts.material as MeshStandardMaterial)],
    };
  }, []);
  useDispose(...items.dispose);
  return (
    <>
      {items.meshes.map((m, i) => (
        <primitive key={i} object={m} />
      ))}
      <Glow color="#ffb05a" intensity={1.6} size={2.6} position={[-5.5, 0.4, -6.4]} />
    </>
  );
}

function Moon() {
  const mat = useMemo(() => new MeshBasicMaterial({ color: new Color('#fff6dd').multiplyScalar(1.6), fog: false }), []);
  useDispose(mat);
  return (
    <group position={[14, 16, -80]}>
      <mesh material={mat}>
        <sphereGeometry args={[2.4, 32, 24]} />
      </mesh>
      <Glow color="#cfe4ff" intensity={1.4} size={22} renderOrder={-400} />
    </group>
  );
}

function ArcticScene() {
  const uniforms = useMemo(
    () => ({
      uTop: { value: new Color('#030820') },
      uMid: { value: new Color('#0b2448') },
      uLow: { value: new Color('#1d5677') },
      uA1: { value: new Color('#38ffb4').multiplyScalar(1.3) },
      uA2: { value: new Color('#9a5cff').multiplyScalar(1.2) },
    }),
    [],
  );
  return (
    <>
      <Backdrop fragment={BG} uniforms={uniforms} />
      <hemisphereLight args={['#7396dd', '#1c2a4a', 0.8]} />
      <directionalLight position={[8, 10, 5]} intensity={1.1} color="#c4d6ff" />
      <directionalLight position={[-6, 4, -8]} intensity={0.8} color="#5cffc0" />
      <Moon />
      <Ground>
        <Snowfield />
        <Landscape />
        <DriftPoints count={320} color="#ffffff" size={1.3} box={[-16, 16, 0, 12, -22, 3]} speed={[0.12, -0.45]} additive={false} seed={9} />
      </Ground>
    </>
  );
}

/* ------------------------------------------------------------------ penguin spitter */

let pengGeo: Record<string, BufferGeometry> | null = null;
function penguinGeometries() {
  if (!pengGeo) {
    const beak = new ConeGeometry(0.075, 0.2, 12);
    beak.rotateX(Math.PI / 2);
    const flipper = new SphereGeometry(1, 16, 12);
    flipper.translate(0, -1, 0);
    pengGeo = {
      body: new SphereGeometry(1, 32, 24),
      eye: new SphereGeometry(0.085, 16, 12),
      pupil: new SphereGeometry(0.05, 12, 10),
      glint: new SphereGeometry(0.018, 8, 6),
      beak,
      flipper,
      foot: new SphereGeometry(1, 12, 8),
      scarf: new TorusGeometry(0.4, 0.08, 10, 28),
      tail: new SphereGeometry(1, 10, 8),
      pom: new SphereGeometry(0.1, 12, 10),
      hat: new SphereGeometry(0.36, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2),
    };
  }
  return pengGeo;
}

const SCARF = ['#ff4d6d', '#3ddbd9', '#ffd43b'];

function Penguin({ s }: { s: SpitState }) {
  const geo = penguinGeometries();
  const mats = useMemo(
    () => ({
      dark: new MeshStandardMaterial({ color: '#1f2a48', roughness: 0.45 }),
      belly: new MeshStandardMaterial({ color: '#f6f9ff', roughness: 0.6 }),
      orange: new MeshStandardMaterial({ color: '#ff9f1c', roughness: 0.5 }),
      white: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.3 }),
      black: new MeshStandardMaterial({ color: '#0d1020', roughness: 0.15 }),
      scarf: new MeshStandardMaterial({ color: SCARF[s.index], roughness: 0.8 }),
      cheek: new MeshStandardMaterial({ color: '#ff8fab', transparent: true, opacity: 0.7 }),
    }),
    [s.index],
  );
  useDispose(...Object.values(mats));
  const root = useRef<Group>(null);
  const left = useRef<Group>(null);
  const right = useRef<Group>(null);
  const head = useRef<Group>(null);
  const eyes = useRef<Group>(null);
  useFrame(({ clock }) => {
    const t = clock.elapsedTime;
    const sp = bump(s.spit, 0.55);
    if (root.current) {
      root.current.position.y = sp * 0.22;
      root.current.rotation.z = Math.sin(t * 2 + s.index) * 0.04;
      root.current.scale.set(1 - sp * 0.05, 1 + sp * 0.06, 1);
    }
    const flap = sp * 1.6 + Math.sin(t * 3 + s.index) * 0.06;
    if (left.current) left.current.rotation.z = -0.25 - flap;
    if (right.current) right.current.rotation.z = 0.25 + flap;
    if (head.current) head.current.rotation.y = Math.sin(s.wrong * 30) * 0.35 * bump(s.wrong, 0.5) + Math.sin(t * 0.6 + s.index * 2) * 0.12;
    if (eyes.current) eyes.current.scale.y = Math.sin(t * 0.8 + s.index * 1.9) > 0.985 ? 0.15 : sp > 0.3 ? 0.4 : 1;
  });
  return (
    <group ref={root}>
      <group position={[0, -0.6, 0]}>
        <mesh geometry={geo.body} material={mats.dark} scale={[0.5, 0.56, 0.45]} />
        <mesh geometry={geo.body} material={mats.belly} scale={[0.4, 0.46, 0.36]} position={[0, -0.06, 0.12]} />
        <mesh geometry={geo.tail} material={mats.dark} scale={[0.14, 0.08, 0.14]} position={[0, -0.48, -0.36]} />
        {[-0.17, 0.17].map((x) => (
          <mesh key={x} geometry={geo.foot} material={mats.orange} scale={[0.14, 0.05, 0.2]} position={[x, -0.55, 0.16]} />
        ))}
        <group ref={left} position={[-0.46, 0.12, 0]}>
          <mesh geometry={geo.flipper} material={mats.dark} scale={[0.07, 0.28, 0.16]} />
        </group>
        <group ref={right} position={[0.46, 0.12, 0]}>
          <mesh geometry={geo.flipper} material={mats.dark} scale={[0.07, 0.28, 0.16]} />
        </group>
        <mesh geometry={geo.scarf} material={mats.scarf} position={[0, 0.27, 0]} rotation-x={Math.PI / 2} scale={[1, 1, 0.9]} />
        <group ref={head} position={[0, 0.5, 0]}>
          <mesh geometry={geo.body} material={mats.dark} scale={0.36} />
          <mesh geometry={geo.body} material={mats.belly} scale={[0.26, 0.24, 0.2]} position={[0, -0.04, 0.2]} />
          <group ref={eyes} position={[0, 0.05, 0.3]}>
            {[-0.12, 0.12].map((x) => (
              <group key={x} position={[x, 0, 0]}>
                <mesh geometry={geo.eye} material={mats.white} />
                <mesh geometry={geo.pupil} material={mats.black} position={[0, 0, 0.05]} />
                <mesh geometry={geo.glint} material={mats.white} position={[0.02, 0.025, 0.09]} />
              </group>
            ))}
          </group>
          <mesh geometry={geo.beak} material={mats.orange} position={[0, -0.06, 0.4]} />
          {[-0.2, 0.2].map((x) => (
            <mesh key={x} geometry={geo.pom} material={mats.cheek} position={[x, -0.08, 0.27]} scale={[0.6, 0.35, 0.3]} />
          ))}
          {s.index === 1 && (
            <>
              <mesh geometry={geo.hat} material={mats.scarf} position={[0, 0.12, 0]} scale={[1, 0.9, 1]} />
              <mesh geometry={geo.pom} material={mats.white} position={[0, 0.46, 0]} />
            </>
          )}
        </group>
      </group>
    </group>
  );
}

/* ------------------------------------------------------------------ ice crystal */

const crystalGeo = (() => {
  const g = new IcosahedronGeometry(1, 1);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) p.setY(i, p.getY(i) * 1.12);
  g.computeVertexNormals();
  return g;
})();
const plane = new PlaneGeometry(1, 1);

function Crystal({ color, anim }: BodyProps) {
  const mats = useMemo(
    () => ({
      base: color.clone().lerp(new Color('#ffffff'), 0.12),
      ice: new MeshStandardMaterial({
        color: color.clone().lerp(new Color('#ffffff'), 0.12),
        roughness: 0.08,
        metalness: 0.15,
        flatShading: true,
        transparent: true,
        opacity: 0.9,
        emissive: color.clone(),
        emissiveIntensity: 0.4,
      }),
      core: new MeshBasicMaterial({ map: glowTexture(), color: color.clone().multiplyScalar(1.6), transparent: true, blending: AdditiveBlending, depthWrite: false }),
      spark: new MeshBasicMaterial({ map: sparkleTexture(), color: new Color('#ffffff').multiplyScalar(2), transparent: true, blending: AdditiveBlending, depthWrite: false }),
    }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  useDispose(mats.ice, mats.core, mats.spark);
  const spin = useRef<Group>(null);
  const spark = useRef<Mesh>(null);
  useFrame((s, dt) => {
    const t = s.clock.elapsedTime;
    if (spin.current) {
      spin.current.rotation.y += Math.min(dt, 0.05) * 0.5;
      spin.current.rotation.x = Math.sin(t * 0.7 + anim.seed) * 0.25;
    }
    mats.ice.opacity = 0.9 * anim.opacity;
    missTint(mats.base, anim.miss, mats.ice.color);
    mats.ice.emissiveIntensity = 0.4 * (1 - anim.miss);
    mats.core.opacity = anim.opacity * (1 - anim.miss * 0.8);
    if (spark.current) {
      const k = (t * 0.6 + anim.seed) % 1;
      spark.current.scale.setScalar(Math.sin(k * Math.PI) * 0.7);
      spark.current.rotation.z = t;
      mats.spark.opacity = anim.opacity * (1 - anim.miss);
    }
  });
  return (
    <>
      <mesh geometry={plane} material={mats.core} scale={3} position-z={-0.7} renderOrder={4} />
      <group ref={spin} scale={0.92}>
        <mesh geometry={crystalGeo} material={mats.ice} renderOrder={5} />
      </group>
      <mesh ref={spark} geometry={plane} material={mats.spark} position={[0.5, 0.55, 0.9]} renderOrder={6} />
    </>
  );
}

/* ------------------------------------------------------------------ definition */

const shardGeo = new TetrahedronGeometry(1, 0);

export const arctic: WorldDef = {
  id: 'arctic',
  lookY: -1.1,
  fog: { color: '#12355a', near: 18, far: 80 },
  envIntensity: 0.6,
  bloom: { intensity: 0.8, threshold: 0.92 },
  label: { fill: '#ffffff', stroke: 'rgba(6,18,52,0.85)', glow: 'rgba(0,8,30,0.55)' },
  color: (hue) => new Color().setHSL(hue / 360, 0.75, 0.55),
  Scene: ArcticScene,
  Spitter: Penguin,
  Body: Crystal,
  pools: () => ({
    shards: {
      kind: 'mesh',
      max: 80,
      geometry: shardGeo,
      material: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.05, metalness: 0.4, flatShading: true, emissive: '#5ab8ff', emissiveIntensity: 0.25 }),
      gravity: 5,
      drag: 0.45,
      curve: 'shrink',
    },
    snow: { kind: 'sprite', max: 40, texture: puffTexture(), gravity: -0.2, drag: 0.4, curve: 'puff' },
    sparkle: { kind: 'sprite', max: 60, texture: sparkleTexture(), additive: true, curve: 'pop', drag: 0.2 },
    ring: { kind: 'sprite', max: 8, texture: ringTexture(), additive: true, curve: 'grow' },
  }),
  burst(fx: Fx, p, r, color) {
    const light = color.clone().lerp(new Color('#ffffff'), 0.5);
    fx.emit('ring', { x: p.x, y: p.y, z: 0.2, life: 0.45, size: r * 4.6, color: new Color('#bdf4ff').multiplyScalar(1.6) });
    for (let i = 0; i < 6; i++) fx.emit('snow', { x: p.x, y: p.y, z: 0, ...radial(r * 1.8), life: rand(0.9, 1.4), size: r * rand(1.1, 1.8), color: '#ffffff', alpha: 0.75 });
    for (let i = 0; i < 18; i++) {
      const v = radial(r * 7);
      fx.emit('shards', { x: p.x, y: p.y, z: r * 0.3, ...v, vy: v.vy + r * 2, life: rand(0.8, 1.4), size: r * rand(0.1, 0.22), spin: rand(5, 10), color: light });
    }
    for (let i = 0; i < 9; i++) fx.emit('sparkle', { x: p.x, y: p.y, z: r, ...radial(r * 6), life: rand(0.4, 0.8), size: r * rand(0.4, 0.8), spin: 3, color: color.clone().multiplyScalar(1.8) });
  },
  trail(fx, p, r, color, dt) {
    if (Math.random() < dt * 7)
      fx.emit('sparkle', { x: p.x + rand(-0.6, 0.6) * r, y: p.y - r * rand(0.3, 0.9), z: 0.2, vy: -r * 0.3, life: 0.6, size: r * rand(0.2, 0.35), spin: 2, color: color.clone().multiplyScalar(1.4) });
  },
};
