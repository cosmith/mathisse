import { useFrame } from '@react-three/fiber';
import { useMemo, useRef } from 'react';
import {
  AdditiveBlending,
  BackSide,
  Color,
  DoubleSide,
  Group,
  InstancedMesh,
  Matrix4,
  Mesh,
  MeshStandardMaterial,
  Object3D,
  PlaneGeometry,
  Shape,
  ExtrudeGeometry,
  SphereGeometry,
  CapsuleGeometry,
  IcosahedronGeometry,
  BufferGeometry,
  Float32BufferAttribute,
  Points,
  MeshBasicMaterial,
} from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { Backdrop, Ground, bump, rng, useDispose } from '../common';
import { radial, rand, type Fx } from '../fx';
import { NOISE, shader } from '../glsl';
import { bubbleTexture, glowTexture, ringTexture, shaftTexture, sparkleTexture } from '../textures';
import type { BodyProps, SpitState, WorldDef } from '../types';
import { displace } from './shared';
import { DriftPoints } from './kit';
import { stage } from '../stage';

/* ------------------------------------------------------------------ backdrop */

const BG = /* glsl */ `
uniform vec3 uDeep; uniform vec3 uMid; uniform vec3 uTop;
void main(){
  vec2 uv = vUv;
  float y = uv.y;
  vec3 col = mix(uDeep, uMid, smoothstep(0.0, uHorizon + 0.15, y));
  col = mix(col, uTop, smoothstep(uHorizon + 0.1, 1.05, y));
  // god rays fanning from above the screen
  vec2 src = vec2(0.32 + 0.04*sin(uTime*0.07) - uSway.x*0.02, 1.35);
  vec2 d = (uv - src) * vec2(uAspect, 1.0);
  float ang = atan(d.x, -d.y);
  float r1 = 0.5 + 0.5*sin(ang*17.0 + uTime*0.35);
  float r2 = 0.5 + 0.5*sin(ang*29.0 - uTime*0.23 + 1.3);
  float rays = pow(r1*r2, 2.2) * smoothstep(0.15, 1.0, y) * 0.45;
  col += vec3(0.55, 0.9, 1.0) * rays * 0.6;
  // shimmering surface
  float n = snoise(vec3(uv.x*uAspect*5.0, uv.y*2.5 - uTime*0.05, uTime*0.35));
  col += vec3(0.7, 0.95, 1.0) * smoothstep(0.82, 1.0, y) * pow(max(n, 0.0), 2.0) * 0.5;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

/* ------------------------------------------------------------------ sea floor */

const FLOOR_VERT = /* glsl */ `
varying vec3 vWorld;
void main(){
  vec4 wp = modelMatrix * vec4(position, 1.0);
  vWorld = wp.xyz;
  vec4 mvPosition = viewMatrix * wp;
  gl_Position = projectionMatrix * mvPosition;
  FOG_VERTEX
}`;

const FLOOR_FRAG = /* glsl */ `
uniform float uTime; uniform vec3 uSand; uniform vec3 uSandDark;
varying vec3 vWorld;
${NOISE}
float ridge(vec3 p){ return 1.0 - abs(snoise(p)); }
void main(){
  vec2 p = vWorld.xz;
  float ripples = 0.5 + 0.5*sin(p.x*2.2 + snoise(vec3(p*0.35, 0.0))*3.0);
  vec3 col = mix(uSandDark, uSand, 0.55 + 0.45*ripples);
  float c1 = pow(ridge(vec3(p*0.9, uTime*0.35)), 7.0);
  float c2 = pow(ridge(vec3(p*1.3 + 4.0, uTime*0.27 + 2.0)), 7.0);
  col += vec3(0.75, 0.95, 1.0) * (c1 + c2) * 0.45;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

function SeaFloor() {
  const mat = useMemo(
    () =>
      shader({
        vertex: FLOOR_VERT,
        fragment: FLOOR_FRAG,
        useFog: true,
        uniforms: { uTime: { value: 0 }, uSand: { value: new Color('#f3dca6') }, uSandDark: { value: new Color('#c9a66b') } },
      }),
    [],
  );
  useDispose(mat);
  useFrame((s) => (mat.uniforms.uTime.value = s.clock.elapsedTime));
  return (
    <mesh rotation-x={-Math.PI / 2} position={[0, -0.02, -25]} material={mat}>
      <planeGeometry args={[160, 90, 1, 1]} />
    </mesh>
  );
}

/* ------------------------------------------------------------------ seaweed */

const WEED_VERT = /* glsl */ `
uniform float uTime;
varying float vH;
varying vec3 vColor;
void main(){
  vec3 p = position;
  vH = uv.y;
  vColor = instanceColor;
  vec3 ip = instanceMatrix[3].xyz;
  float ph = ip.x*0.7 + ip.z*0.45;
  p.x *= 1.0 - uv.y*0.65;
  float bend = pow(uv.y, 1.6);
  p.x += sin(uTime*1.1 + ph + uv.y*2.5) * 0.45 * bend;
  p.z += cos(uTime*0.8 + ph) * 0.2 * bend;
  vec4 mvPosition = modelViewMatrix * instanceMatrix * vec4(p, 1.0);
  gl_Position = projectionMatrix * mvPosition;
  FOG_VERTEX
}`;

const WEED_FRAG = /* glsl */ `
varying float vH;
varying vec3 vColor;
void main(){
  vec3 col = vColor * (0.35 + 0.85*vH);
  col += vec3(0.1, 0.25, 0.1) * pow(vH, 3.0);
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

function Seaweed() {
  const { mesh, mat } = useMemo(() => {
    const geo = new PlaneGeometry(0.5, 1, 1, 12);
    geo.translate(0, 0.5, 0);
    const mat = shader({ vertex: WEED_VERT, fragment: WEED_FRAG, useFog: true, side: DoubleSide, uniforms: { uTime: { value: 0 } } });
    const N = 60;
    const mesh = new InstancedMesh(geo, mat, N);
    const r = rng(7);
    const o = new Object3D();
    const greens = ['#2f9e57', '#3cb371', '#1f7a45', '#5cbf60', '#8a6d2f', '#2a8f6a'];
    const c = new Color();
    for (let i = 0; i < N; i++) {
      const side = r() < 0.5 ? -1 : 1;
      const x = side * (2.5 + r() * 12) + (r() - 0.5) * 3;
      const z = -1.5 - r() * 22;
      o.position.set(x, 0, z);
      o.rotation.set(0, r() * Math.PI, 0);
      const h = 1.6 + r() * 3.4;
      o.scale.set(0.6 + r() * 0.8, h, 1);
      o.updateMatrix();
      mesh.setMatrixAt(i, o.matrix);
      mesh.setColorAt(i, c.set(greens[Math.floor(r() * greens.length)]));
    }
    mesh.frustumCulled = false;
    return { mesh, mat };
  }, []);
  useDispose(mesh.geometry, mat);
  useFrame((s) => (mat.uniforms.uTime.value = s.clock.elapsedTime));
  return <primitive object={mesh} />;
}

/* ------------------------------------------------------------------ coral, rocks, starfish */

function coralGeometry(seed: number) {
  const r = rng(seed);
  const parts: BufferGeometry[] = [];
  const branch = (x: number, y: number, z: number, ax: number, az: number, len: number, rad: number, depth: number) => {
    const g = new CapsuleGeometry(rad, len, 4, 8);
    g.translate(0, len / 2, 0);
    g.rotateX(ax);
    g.rotateZ(az);
    g.translate(x, y, z);
    parts.push(g);
    if (depth > 0) {
      const tipY = y + Math.cos(az) * Math.cos(ax) * len;
      const tipX = x - Math.sin(az) * len;
      const tipZ = z + Math.sin(ax) * len;
      const n = 2;
      for (let i = 0; i < n; i++) branch(tipX, tipY, tipZ, ax + (r() - 0.5) * 0.9, az + (i ? 1 : -1) * (0.35 + r() * 0.4), len * 0.72, rad * 0.75, depth - 1);
    }
  };
  branch(0, 0, 0, 0, 0, 0.7, 0.12, 3);
  const merged = mergeGeometries(parts.map((p) => p.toNonIndexed()))!;
  parts.forEach((p) => p.dispose());
  return merged;
}

function starfishGeometry() {
  const s = new Shape();
  for (let i = 0; i <= 10; i++) {
    const a = (i / 10) * Math.PI * 2 + Math.PI / 2;
    const rad = i % 2 === 0 ? 1 : 0.42;
    const x = Math.cos(a) * rad;
    const y = Math.sin(a) * rad;
    if (i === 0) s.moveTo(x, y);
    else s.lineTo(x, y);
  }
  const g = new ExtrudeGeometry(s, { depth: 0.12, bevelEnabled: true, bevelThickness: 0.12, bevelSize: 0.12, bevelSegments: 3 });
  g.rotateX(-Math.PI / 2);
  return g;
}

function Reef() {
  const items = useMemo(() => {
    const r = rng(11);
    const coralMat = new MeshStandardMaterial({ roughness: 0.6, metalness: 0 });
    const rockMat = new MeshStandardMaterial({ color: '#5d7a8c', roughness: 0.95, flatShading: true });
    const starMat = new MeshStandardMaterial({ roughness: 0.55 });
    const brainMat = new MeshStandardMaterial({ roughness: 0.7 });

    const coral = [coralGeometry(3), coralGeometry(9)];
    const coralColors = ['#ff6f91', '#ff9671', '#c34a8b', '#ffc75f', '#f15bb5', '#ff8fab'];
    const meshes: Object3D[] = [];
    const o = new Object3D();
    const c = new Color();

    coral.forEach((geo, gi) => {
      const N = 14;
      const m = new InstancedMesh(geo, coralMat, N);
      for (let i = 0; i < N; i++) {
        const side = (i + gi) % 2 ? -1 : 1;
        o.position.set(side * (1.8 + r() * 10), 0, -1.5 - r() * 14);
        o.rotation.set(0, r() * 6.28, 0);
        o.scale.setScalar(0.6 + r() * 1.1);
        o.updateMatrix();
        m.setMatrixAt(i, o.matrix);
        m.setColorAt(i, c.set(coralColors[Math.floor(r() * coralColors.length)]));
      }
      meshes.push(m);
    });

    const brainGeo = displace(new IcosahedronGeometry(1, 3), 3, 0.08, 6);
    brainGeo.scale(1, 0.6, 1);
    const brain = new InstancedMesh(brainGeo, brainMat, 8);
    for (let i = 0; i < 8; i++) {
      const side = i % 2 ? -1 : 1;
      o.position.set(side * (3 + r() * 9), 0, -2 - r() * 12);
      o.rotation.set(0, r() * 6, 0);
      o.scale.setScalar(0.35 + r() * 0.5);
      o.updateMatrix();
      brain.setMatrixAt(i, o.matrix);
      brain.setColorAt(i, c.set(['#9b5de5', '#00bbf9', '#f9c74f', '#90be6d'][i % 4]));
    }
    meshes.push(brain);

    const rockGeo = displace(new IcosahedronGeometry(1, 1), 5, 0.25, 1.5);
    const rocks = new InstancedMesh(rockGeo, rockMat, 12);
    for (let i = 0; i < 12; i++) {
      const side = i % 2 ? -1 : 1;
      o.position.set(side * (1.5 + r() * 13), -0.1, -1 - r() * 20);
      o.rotation.set(r() * 3, r() * 3, r() * 3);
      const sc = 0.3 + r() * 1.1;
      o.scale.set(sc * 1.4, sc * 0.7, sc);
      o.updateMatrix();
      rocks.setMatrixAt(i, o.matrix);
    }
    meshes.push(rocks);

    const starGeo = starfishGeometry();
    const stars = new InstancedMesh(starGeo, starMat, 5);
    const starPos = [
      [-3.2, -0.4],
      [3.6, -1.2],
      [-6.5, -3],
      [7.5, -2.5],
      [1.2, -4.5],
    ];
    starPos.forEach(([x, z], i) => {
      o.position.set(x, 0.02, z);
      o.rotation.set(0, r() * 6, 0);
      o.scale.setScalar(0.22 + r() * 0.12);
      o.updateMatrix();
      stars.setMatrixAt(i, o.matrix);
      stars.setColorAt(i, c.set(['#ff7b54', '#ffb26b', '#ff5d8f', '#ffd56b', '#f28482'][i]));
    });
    meshes.push(stars);
    meshes.forEach((m) => (m.frustumCulled = false));
    return { meshes, dispose: [coralMat, rockMat, starMat, brainMat, ...coral, brainGeo, rockGeo, starGeo] };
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

/* ------------------------------------------------------------------ fish */

const FISH_VERT = /* glsl */ `
uniform float uTime;
varying vec3 vN;
varying vec3 vColor;
varying float vSide;
void main(){
  vec3 p = position;
  float ph = float(gl_InstanceID) * 1.37;
  float tail = max(0.0, -p.x - 0.15);
  p.z += sin(uTime*11.0 + ph) * tail * 0.6;
  p.z += sin(uTime*11.0 + ph + 1.5) * 0.04;
  vColor = instanceColor;
  vN = normalize(normalMatrix * mat3(instanceMatrix) * normal);
  vSide = p.y;
  vec4 mvPosition = modelViewMatrix * instanceMatrix * vec4(p, 1.0);
  gl_Position = projectionMatrix * mvPosition;
  FOG_VERTEX
}`;

const FISH_FRAG = /* glsl */ `
varying vec3 vN;
varying vec3 vColor;
varying float vSide;
void main(){
  vec3 n = normalize(vN);
  float l = 0.45 + 0.55*max(dot(n, normalize(vec3(0.2, 1.0, 0.5))), 0.0);
  vec3 col = vColor * l;
  col = mix(col, vec3(1.0, 0.97, 0.9), smoothstep(0.0, -0.25, vSide) * 0.5);
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

function fishGeometry() {
  const body = new SphereGeometry(0.5, 16, 10);
  body.scale(1, 0.55, 0.28);
  const tail = new BufferGeometry();
  tail.setAttribute('position', new Float32BufferAttribute([-0.4, 0, 0, -0.85, 0.32, 0, -0.85, -0.32, 0], 3));
  tail.setAttribute('normal', new Float32BufferAttribute([0, 0, 1, 0, 0, 1, 0, 0, 1], 3));
  tail.setAttribute('uv', new Float32BufferAttribute([0, 0, 0, 0, 0, 0], 2));
  const fin = new BufferGeometry();
  fin.setAttribute('position', new Float32BufferAttribute([-0.1, 0.22, 0, 0.15, 0.25, 0, -0.25, 0.42, 0], 3));
  fin.setAttribute('normal', new Float32BufferAttribute([0, 0, 1, 0, 0, 1, 0, 0, 1], 3));
  fin.setAttribute('uv', new Float32BufferAttribute([0, 0, 0, 0, 0, 0], 2));
  const g = mergeGeometries([body.toNonIndexed(), tail, fin])!;
  body.dispose();
  return g;
}

interface School {
  y: number;
  z: number;
  speed: number;
  dir: number;
  offset: number;
  members: { dx: number; dy: number; dz: number; ph: number }[];
}

function Fish() {
  const { mesh, mat, schools } = useMemo(() => {
    const geo = fishGeometry();
    const mat = shader({ vertex: FISH_VERT, fragment: FISH_FRAG, useFog: true, side: DoubleSide, uniforms: { uTime: { value: 0 } } });
    const r = rng(5);
    const schools: School[] = [
      { y: 1.6, z: -7, speed: 1.1, dir: 1, offset: 0, members: [] },
      { y: 3.4, z: -13, speed: 0.8, dir: -1, offset: 12, members: [] },
      { y: 0.6, z: -18, speed: 0.6, dir: 1, offset: 25, members: [] },
    ];
    const palettes = [
      ['#ff9f1c', '#ffbf69', '#ff7b00'],
      ['#4cc9f0', '#4895ef', '#90e0ef'],
      ['#f15bb5', '#fee440', '#ff70a6'],
    ];
    const total = 30;
    const mesh = new InstancedMesh(geo, mat, total);
    const c = new Color();
    let k = 0;
    schools.forEach((s, si) => {
      const n = si === 0 ? 9 : si === 1 ? 12 : 9;
      for (let i = 0; i < n; i++, k++) {
        s.members.push({ dx: (r() - 0.5) * 3, dy: (r() - 0.5) * 1.4, dz: (r() - 0.5) * 2, ph: r() * 6.28 });
        mesh.setColorAt(k, c.set(palettes[si][Math.floor(r() * 3)]));
      }
    });
    mesh.frustumCulled = false;
    return { mesh, mat, schools };
  }, []);
  useDispose(mesh.geometry, mat);
  const o = useMemo(() => new Object3D(), []);

  useFrame((s) => {
    const t = s.clock.elapsedTime;
    mat.uniforms.uTime.value = t;
    let k = 0;
    for (const sc of schools) {
      const span = 34;
      const x = ((((t * sc.speed + sc.offset) % span) + span) % span) - span / 2;
      const cx = x * sc.dir;
      for (const m of sc.members) {
        o.position.set(cx + m.dx + Math.sin(t * 0.9 + m.ph) * 0.25, sc.y + m.dy + Math.sin(t * 1.3 + m.ph) * 0.15, sc.z + m.dz);
        o.rotation.set(0, sc.dir > 0 ? 0 : Math.PI, Math.sin(t * 1.3 + m.ph) * 0.1);
        o.scale.setScalar(0.55);
        o.updateMatrix();
        mesh.setMatrixAt(k++, o.matrix);
      }
    }
    mesh.instanceMatrix.needsUpdate = true;
  });
  return <primitive object={mesh} />;
}

/* ------------------------------------------------------------------ manta ray */

function Manta() {
  const { geo, mat } = useMemo(() => {
    const s = new Shape();
    s.moveTo(0, 0.9);
    s.bezierCurveTo(0.6, 0.6, 1.6, 0.2, 2.6, -0.2);
    s.bezierCurveTo(1.6, -0.3, 0.7, -0.6, 0.15, -0.9);
    s.lineTo(0.05, -2.6);
    s.lineTo(-0.05, -2.6);
    s.lineTo(-0.15, -0.9);
    s.bezierCurveTo(-0.7, -0.6, -1.6, -0.3, -2.6, -0.2);
    s.bezierCurveTo(-1.6, 0.2, -0.6, 0.6, 0, 0.9);
    const geo = new ExtrudeGeometry(s, { depth: 0.05, bevelEnabled: true, bevelThickness: 0.1, bevelSize: 0.08, bevelSegments: 2, curveSegments: 16 });
    geo.rotateX(-Math.PI / 2);
    const mat = shader({
      vertex: /* glsl */ `
        uniform float uTime;
        void main(){
          vec3 p = position;
          p.y += sin(uTime*1.4 - abs(p.x)*0.6) * pow(abs(p.x), 1.4) * 0.35;
          vec4 mvPosition = modelViewMatrix * vec4(p, 1.0);
          gl_Position = projectionMatrix * mvPosition;
          FOG_VERTEX
        }`,
      fragment: /* glsl */ `
        uniform vec3 uColor;
        void main(){ gl_FragColor = vec4(uColor, 1.0); FINISH }`,
      useFog: true,
      side: DoubleSide,
      uniforms: { uTime: { value: 0 }, uColor: { value: new Color('#123a5c') } },
    });
    return { geo, mat };
  }, []);
  useDispose(geo, mat);
  const ref = useRef<Mesh>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    mat.uniforms.uTime.value = t;
    const m = ref.current;
    if (!m) return;
    const span = 90;
    const x = ((t * 1.2 + 30) % span) - span / 2;
    m.position.set(x, stage_ground() + 7 + Math.sin(t * 0.3) * 1.2, -32);
    m.rotation.set(0.25 + Math.sin(t * 0.5) * 0.08, -Math.PI / 2, 0);
  });
  return <mesh ref={ref} geometry={geo} material={mat} scale={1.6} />;
}

/* ------------------------------------------------------------------ light shafts & plankton */

function Shafts() {
  const mats = useMemo(
    () =>
      [0, 1, 2, 3, 4].map(
        () => new MeshBasicMaterial({ map: shaftTexture(), transparent: true, blending: AdditiveBlending, depthWrite: false, fog: false, color: '#9fe8ff', opacity: 0.15 }),
      ),
    [],
  );
  useDispose(...mats);
  const shafts = useMemo(() => {
    const r = rng(21);
    return mats.map((m, i) => ({ m, x: -9 + i * 4.5 + r() * 2, z: -6 - r() * 14, w: 1.5 + r() * 2.5, rot: -0.35 + r() * 0.2, ph: r() * 6 }));
  }, [mats]);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    shafts.forEach((sh) => (sh.m.opacity = 0.08 + 0.08 * (0.5 + 0.5 * Math.sin(t * 0.4 + sh.ph))));
  });
  return (
    <>
      {shafts.map((sh, i) => (
        <mesh key={i} material={sh.m} position={[sh.x, 9, sh.z]} rotation-z={sh.rot} renderOrder={-10}>
          <planeGeometry args={[sh.w, 30]} />
        </mesh>
      ))}
    </>
  );
}

/* ------------------------------------------------------------------ scene */

const stage_ground = () => stage.groundY;

function SeaScene() {
  const uniforms = useMemo(
    () => ({ uDeep: { value: new Color('#04223f') }, uMid: { value: new Color('#0a6c9b') }, uTop: { value: new Color('#5fd3f0') } }),
    [],
  );
  return (
    <>
      <Backdrop fragment={BG} uniforms={uniforms} />
      <hemisphereLight args={['#bdf3ff', '#e7c98f', 1.4]} />
      <directionalLight position={[-4, 10, 6]} intensity={1.6} color="#fff6e0" />
      <Shafts />
      <Manta />
      <Ground>
        <SeaFloor />
        <Seaweed />
        <Reef />
        <Fish />
        <DriftPoints count={260} color="#d8f6ff" size={1.6} box={[-16, 16, 0, 11, -22, 2]} speed={[0.05, 0.25]} />
      </Ground>
    </>
  );
}

/* ------------------------------------------------------------------ clam spitter */

function shellGeometry(upper: boolean) {
  const g = new SphereGeometry(1, 72, 18, 0, Math.PI * 2, upper ? 0 : Math.PI / 2, Math.PI / 2);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i);
    const y = p.getY(i);
    const z = p.getZ(i);
    const a = Math.atan2(z, x);
    const ridge = Math.cos(a * 16);
    const along = Math.sqrt(x * x + z * z);
    const k = 1 + 0.05 * ridge * along;
    p.setXYZ(i, x * k, y + (upper ? 1 : -1) * 0.05 * ridge * Math.pow(along, 6), z * k);
  }
  g.computeVertexNormals();
  return g;
}

let clamGeo: { top: SphereGeometry; bottom: SphereGeometry; eye: SphereGeometry; pupil: SphereGeometry; pearl: SphereGeometry } | null = null;
function clamGeometries() {
  if (!clamGeo)
    clamGeo = {
      top: shellGeometry(true),
      bottom: shellGeometry(false),
      eye: new SphereGeometry(0.15, 20, 14),
      pupil: new SphereGeometry(0.085, 16, 12),
      pearl: new SphereGeometry(0.24, 32, 20),
    };
  return clamGeo;
}

const CLAM_COLORS = ['#ff8fb1', '#b892ff', '#ffa877'];

function Clam({ s }: { s: SpitState }) {
  const geo = clamGeometries();
  const mats = useMemo(() => {
    const c = CLAM_COLORS[s.index];
    return {
      shell: new MeshStandardMaterial({ color: c, roughness: 0.45, metalness: 0.05 }),
      inner: new MeshStandardMaterial({ color: '#fff0f6', roughness: 0.2, metalness: 0.35, side: BackSide }),
      white: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.3 }),
      black: new MeshStandardMaterial({ color: '#1d2b3a', roughness: 0.2 }),
      pearl: new MeshStandardMaterial({ color: '#fff6fb', roughness: 0.08, metalness: 0.15, emissive: '#ffd9ec', emissiveIntensity: 0.25 }),
    };
  }, [s.index]);
  useDispose(...Object.values(mats));
  const root = useRef<Group>(null);
  const hinge = useRef<Group>(null);
  const eyes = useRef<Group>(null);

  useFrame(({ clock }) => {
    const t = clock.elapsedTime;
    const sp = bump(s.spit, 0.6);
    const open = 0.2 + 0.06 * Math.sin(t * 1.4 + s.index * 2) + sp * 0.75;
    if (hinge.current) hinge.current.rotation.x = -open;
    if (root.current) {
      root.current.position.y = -0.62 + Math.sin(t * 1.1 + s.index * 2) * 0.025 + sp * 0.06;
      const w = bump(s.wrong, 0.45);
      root.current.rotation.z = Math.sin(s.wrong * 38) * 0.07 * w;
      root.current.scale.set(1 + sp * 0.08, 1 - sp * 0.05, 1);
    }
    if (eyes.current) {
      const blink = Math.sin(t * 0.9 + s.index * 3.1) > 0.985 ? 0.15 : 1;
      eyes.current.scale.y = sp > 0.3 ? 0.4 : blink;
    }
  });

  return (
    <group ref={root}>
      <group scale={[1, 0.42, 0.8]}>
        <mesh geometry={geo.bottom} material={mats.shell} />
        <mesh geometry={geo.bottom} material={mats.inner} />
      </group>
      <mesh geometry={geo.pearl} material={mats.pearl} position={[0, -0.12, 0.12]} />
      <group ref={hinge} position={[0, 0, -0.78]}>
        <group position={[0, 0, 0.78]}>
          <group scale={[1, 0.5, 0.8]}>
            <mesh geometry={geo.top} material={mats.shell} />
            <mesh geometry={geo.top} material={mats.inner} />
          </group>
          <group ref={eyes} position={[0, 0.34, 0.5]}>
            {[-0.3, 0.3].map((x) => (
              <group key={x} position={[x, 0, 0]}>
                <mesh geometry={geo.eye} material={mats.white} />
                <mesh geometry={geo.pupil} material={mats.black} position={[0, -0.01, 0.1]} />
              </group>
            ))}
          </group>
        </group>
      </group>
    </group>
  );
}

/* ------------------------------------------------------------------ bubble */

const BUBBLE_VERT = /* glsl */ `
uniform float uTime; uniform float uSeed;
varying vec3 vN; varying vec3 vV; varying vec3 vPos;
void main(){
  vec3 p = position;
  float w = sin(uTime*2.6 + p.y*3.0 + uSeed)*0.03 + sin(uTime*3.3 + p.x*3.5 + uSeed*1.7)*0.022;
  p += normal * w;
  vec4 mv = modelViewMatrix * vec4(p, 1.0);
  vN = normalize(normalMatrix * normal);
  vV = normalize(-mv.xyz);
  vPos = p;
  gl_Position = projectionMatrix * mv;
}`;

const BUBBLE_FRAG = /* glsl */ `
uniform vec3 uColor; uniform float uTime; uniform float uOpacity; uniform float uMiss;
varying vec3 vN; varying vec3 vV; varying vec3 vPos;
void main(){
  vec3 n = normalize(vN);
  vec3 v = normalize(vV);
  float fr = 1.0 - max(dot(n, v), 0.0);
  float rim = pow(fr, 2.0);
  vec3 irid = 0.5 + 0.5*cos(6.2831*(vec3(0.0, 0.33, 0.67) + fr*1.3 + vPos.y*0.2 + uTime*0.06));
  vec3 col = mix(uColor, irid, 0.4);
  vec3 l1 = normalize(vec3(-0.55, 0.65, 0.55));
  float spec = pow(max(dot(reflect(-l1, n), v), 0.0), 36.0);
  vec3 l2 = normalize(vec3(0.6, -0.55, 0.6));
  float spec2 = pow(max(dot(reflect(-l2, n), v), 0.0), 14.0) * 0.4;
  vec3 c = col * (0.28 + rim*1.6) + vec3(1.0)*(spec*1.8 + spec2);
  float l = dot(c, vec3(0.3, 0.59, 0.11));
  c = mix(c, vec3(l), uMiss*0.85);
  float a = clamp(0.16 + rim*0.85 + spec, 0.0, 1.0);
  gl_FragColor = vec4(c, a * uOpacity);
  FINISH
}`;

const bubbleGeo = new SphereGeometry(1, 48, 32);

function Bubble({ color, anim }: BodyProps) {
  const mat = useMemo(
    () =>
      shader({
        vertex: BUBBLE_VERT,
        fragment: BUBBLE_FRAG,
        transparent: true,
        depthWrite: false,
        uniforms: { uTime: { value: 0 }, uSeed: { value: anim.seed }, uColor: { value: color }, uOpacity: { value: 1 }, uMiss: { value: 0 } },
      }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  useDispose(mat);
  useFrame((s) => {
    mat.uniforms.uTime.value = s.clock.elapsedTime;
    mat.uniforms.uOpacity.value = anim.opacity;
    mat.uniforms.uMiss.value = anim.miss;
  });
  return <mesh geometry={bubbleGeo} material={mat} renderOrder={5} />;
}

/* ------------------------------------------------------------------ definition */

export const sea: WorldDef = {
  id: 'sea',
  lookY: -1.0,
  fog: { color: '#0a5e8a', near: 10, far: 42 },
  envIntensity: 0.9,
  bloom: { intensity: 0.55, threshold: 0.92 },
  label: { fill: '#ffffff', stroke: 'rgba(6,38,84,0.6)' },
  color: (hue) => new Color().setHSL(hue / 360, 0.85, 0.6),
  Scene: SeaScene,
  Spitter: Clam,
  Body: Bubble,
  pools: () => ({
    bubbles: { kind: 'sprite', max: 140, texture: bubbleTexture(), gravity: -1.6, drag: 0.2, curve: 'pop', flutter: 0.8 },
    drops: { kind: 'sprite', max: 90, texture: glowTexture(), additive: true, gravity: 1.5, drag: 0.15, curve: 'shrink' },
    ring: { kind: 'sprite', max: 8, texture: ringTexture(), additive: true, curve: 'grow' },
    sparkle: { kind: 'sprite', max: 40, texture: sparkleTexture(), additive: true, curve: 'pop', drag: 0.1 },
  }),
  burst(fx: Fx, p, r, color) {
    fx.emit('ring', { x: p.x, y: p.y, z: 0.1, life: 0.45, size: r * 4.4, color: '#bff4ff' });
    for (let i = 0; i < 20; i++) {
      const v = radial(r * 6);
      fx.emit('bubbles', { x: p.x + v.vx * 0.12, y: p.y + v.vy * 0.12, z: rand(0, r), ...v, life: rand(0.8, 1.6), size: r * rand(0.12, 0.38) });
    }
    for (let i = 0; i < 12; i++) fx.emit('drops', { x: p.x, y: p.y, z: r * 0.5, ...radial(r * 8), life: rand(0.4, 0.7), size: r * rand(0.2, 0.4), color });
    for (let i = 0; i < 5; i++) fx.emit('sparkle', { x: p.x, y: p.y, z: r, ...radial(r * 4), life: rand(0.4, 0.7), size: r * rand(0.5, 0.9), spin: 3, color: '#ffffff' });
  },
  trail(fx, p, r, _c, dt) {
    if (Math.random() < dt * 5) fx.emit('bubbles', { x: p.x + rand(-0.5, 0.5) * r, y: p.y - r * 0.9, z: 0, vy: r * 0.4, life: rand(0.8, 1.3), size: r * rand(0.06, 0.14) });
  },
};
