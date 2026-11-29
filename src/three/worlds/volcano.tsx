import { useFrame } from '@react-three/fiber';
import { useMemo, useRef } from 'react';
import {
  AdditiveBlending,
  BufferGeometry,
  CatmullRomCurve3,
  CircleGeometry,
  Color,
  ConeGeometry,
  DoubleSide,
  Float32BufferAttribute,
  Group,
  IcosahedronGeometry,
  InstancedMesh,
  LatheGeometry,
  Mesh,
  MeshBasicMaterial,
  MeshStandardMaterial,
  Object3D,
  PlaneGeometry,
  SphereGeometry,
  TubeGeometry,
  Vector2,
  Vector3,
} from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { Backdrop, Ground, bump, rng, useDispose } from '../common';
import { Pool, radial, rand, type Fx } from '../fx';
import { NOISE, shader } from '../glsl';
import { stage } from '../stage';
import { glowTexture, puffTexture, ringTexture } from '../textures';
import type { BodyProps, SpitState, WorldDef } from '../types';
import { DriftPoints, Glow } from './kit';
import { displace, facet } from './shared';

/* ------------------------------------------------------------------ backdrop */

const BG = /* glsl */ `
uniform vec3 uTop; uniform vec3 uMid; uniform vec3 uLow;
void main(){
  vec2 uv = vUv;
  float h = uHorizon;
  vec3 col = mix(uLow, uMid, smoothstep(h - 0.05, h + 0.32, uv.y));
  col = mix(col, uTop, smoothstep(h + 0.25, 1.05, uv.y));
  float n = fbm(vec3(uv.x * uAspect * 1.4 + uTime * 0.012, uv.y * 2.6 - uTime * 0.02, 2.0));
  col = mix(col, col * 0.45, smoothstep(-0.1, 0.6, n) * smoothstep(h, 1.0, uv.y) * 0.85);
  col += vec3(1.0, 0.3, 0.08) * exp(-abs(uv.y - h) * 9.0) * 0.4;
  vec2 p = (uv - 0.5) * vec2(uAspect, 1.0);
  col += vec3(1.0, 0.85, 0.75) * starLayer(p + uSway * 0.003, 46.0, uTime, 0.22) * smoothstep(0.72, 1.0, uv.y) * 0.7;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

/* ------------------------------------------------------------------ big volcano */

const MOUNT_VERT = /* glsl */ `
varying vec3 vObj; varying vec3 vN;
void main(){
  vObj = position;
  vN = normalize(mat3(modelMatrix) * normal);
  vec4 mvPosition = modelViewMatrix * vec4(position, 1.0);
  gl_Position = projectionMatrix * mvPosition;
  FOG_VERTEX
}`;

const MOUNT_FRAG = /* glsl */ `
uniform float uTime; uniform float uTop;
varying vec3 vObj; varying vec3 vN;
${NOISE}
void main(){
  vec3 n = normalize(vN);
  float ang = atan(vObj.z, vObj.x);
  float hgt = clamp(vObj.y / uTop, 0.0, 1.0);
  float rock = fbm(vObj * 0.6);
  vec3 col = mix(vec3(0.07, 0.04, 0.05), vec3(0.2, 0.11, 0.1), 0.5 + 0.5 * rock);
  float light = 0.35 + 0.65 * max(dot(n, normalize(vec3(-0.5, 0.6, 0.6))), 0.0);
  col *= light;
  // lava rivers running down from the crater
  float wob = fbm(vec3(vObj.xz * 0.35, 1.0)) * 1.6;
  float river = abs(sin(ang * 3.5 + wob + hgt * 1.5));
  float width = mix(0.04, 0.16, hgt);
  float lava = smoothstep(width, width * 0.3, river) * smoothstep(0.05, 0.45, hgt);
  float flow = 0.65 + 0.35 * sin(vObj.y * 3.0 + uTime * 2.0 + ang * 5.0);
  col += vec3(3.0, 0.9, 0.18) * lava * flow;
  col += vec3(1.4, 0.35, 0.08) * smoothstep(0.82, 1.0, hgt) * 0.6;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

function BigVolcano() {
  const { geo, mat } = useMemo(() => {
    const prof = [
      [15, 0],
      [11, 1.0],
      [8, 2.4],
      [5.6, 4.4],
      [3.9, 6.6],
      [2.9, 8.2],
      [2.5, 8.6],
      [2.1, 8.35],
      [1.4, 7.8],
      [0, 7.6],
    ].map(([x, y]) => new Vector2(x, y));
    const geo = new LatheGeometry(prof, 72);
    const mat = shader({ vertex: MOUNT_VERT, fragment: MOUNT_FRAG, useFog: true, uniforms: { uTime: { value: 0 }, uTop: { value: 8.6 } } });
    return { geo, mat };
  }, []);
  useDispose(geo, mat);
  useFrame((s) => (mat.uniforms.uTime.value = s.clock.elapsedTime));
  return (
    <group position={[5, -0.2, -38]}>
      <mesh geometry={geo} material={mat} />
      <Glow color="#ff6a1a" intensity={2.2} size={11} position={[0, 9.5, 0]} pulse={0.06} />
      <Smoke />
    </group>
  );
}

/** Smoke rising from the crater, a small sprite pool of its own. */
function Smoke() {
  const pool = useMemo(
    () => new Pool({ kind: 'sprite', max: 40, texture: puffTexture(), curve: 'puff', gravity: -0.25, drag: 0.8, fade: true, renderOrder: -50 }),
    [],
  );
  useDispose(pool);
  const acc = useRef(0);
  useFrame((s, dt) => {
    acc.current += dt;
    while (acc.current > 0.25) {
      acc.current -= 0.25;
      pool.emit({ x: rand(-0.6, 0.6), y: 8.6, z: 0, vx: rand(0.2, 0.7), vy: rand(1.2, 1.8), life: rand(6, 8), size: rand(3, 4.5), color: '#3a2630', alpha: 0.75 });
    }
    pool.update(Math.min(dt, 0.05), s.clock.elapsedTime);
  });
  return <primitive object={pool.mesh} />;
}

/* ------------------------------------------------------------------ ground with lava cracks */

const CRACK_FRAG = /* glsl */ `
uniform float uTime;
varying vec3 vWorld;
${NOISE}
vec2 voronoi(vec2 x){
  vec2 n = floor(x); vec2 f = fract(x);
  float md = 8.0; float md2 = 8.0;
  for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){
    vec2 g = vec2(float(i), float(j));
    vec2 o = hash22(n + g);
    vec2 r = g + o - f;
    float d = dot(r, r);
    if(d < md){ md2 = md; md = d; } else if(d < md2){ md2 = d; }
  }
  return vec2(sqrt(md), sqrt(md2));
}
void main(){
  vec2 p = vWorld.xz * 0.55;
  vec2 v = voronoi(p);
  float edge = v.y - v.x;
  float crack = smoothstep(0.12, 0.0, edge);
  float pulse = 0.6 + 0.4 * sin(uTime * 1.5 + vWorld.x * 0.5 + vWorld.z * 0.3);
  vec3 rock = mix(vec3(0.05, 0.03, 0.03), vec3(0.16, 0.08, 0.07), snoise(vec3(p * 2.0, 0.0)) * 0.5 + 0.5);
  vec3 col = rock + vec3(2.6, 0.7, 0.12) * crack * pulse;
  col += vec3(0.5, 0.12, 0.03) * smoothstep(0.35, 0.0, edge) * 0.4;
  gl_FragColor = vec4(col, 1.0);
  FINISH
}`;

function LavaGround() {
  const mat = useMemo(
    () =>
      shader({
        vertex: /* glsl */ `
          varying vec3 vWorld;
          void main(){ vec4 wp = modelMatrix * vec4(position, 1.0); vWorld = wp.xyz;
            vec4 mvPosition = viewMatrix * wp; gl_Position = projectionMatrix * mvPosition; FOG_VERTEX }`,
        fragment: CRACK_FRAG,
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

/* ------------------------------------------------------------------ mountains, rocks, palms */

function Scenery() {
  const items = useMemo(() => {
    const r = rng(41);
    const mountMat = new MeshStandardMaterial({ color: '#2a1424', roughness: 1, flatShading: true });
    const rockMat = new MeshStandardMaterial({ color: '#2b1f22', roughness: 0.95, flatShading: true });
    const mountGeo = facet(displace(new ConeGeometry(1, 1, 9, 4), 2, 0.12, 1.5));
    const rockGeo = facet(displace(new IcosahedronGeometry(1, 1), 8, 0.3, 1.4));
    const meshes: Object3D[] = [];
    const o = new Object3D();
    const mounts = [
      [-20, -30, 9, 7],
      [-9, -26, 6, 4.5],
      [22, -28, 10, 6],
      [32, -40, 12, 9],
      [-32, -42, 13, 9],
    ];
    const mm = new InstancedMesh(mountGeo, mountMat, mounts.length);
    mounts.forEach(([x, z, rad, h], i) => {
      o.position.set(x, h / 2 - 0.3, z);
      o.rotation.set(0, r() * 6, 0);
      o.scale.set(rad, h, rad);
      o.updateMatrix();
      mm.setMatrixAt(i, o.matrix);
    });
    meshes.push(mm);
    const NR = 16;
    const rocks = new InstancedMesh(rockGeo, rockMat, NR);
    for (let i = 0; i < NR; i++) {
      const side = i % 2 ? -1 : 1;
      o.position.set(side * (2 + r() * 13), 0, -1.5 - r() * 16);
      o.rotation.set(r() * 3, r() * 3, r() * 3);
      const sc = 0.25 + r() * 0.9;
      o.scale.set(sc * 1.3, sc * 0.8, sc);
      o.updateMatrix();
      rocks.setMatrixAt(i, o.matrix);
    }
    meshes.push(rocks);
    meshes.forEach((m) => (m.frustumCulled = false));
    return { meshes, dispose: [mountMat, rockMat, mountGeo, rockGeo] };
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

function palmGeometry() {
  const curve = new CatmullRomCurve3([new Vector3(0, 0, 0), new Vector3(0.35, 1.5, 0), new Vector3(0.3, 3, 0), new Vector3(-0.1, 4.3, 0)]);
  const trunk = new TubeGeometry(curve, 16, 0.16, 7, false);
  const leaves: BufferGeometry[] = [];
  for (let i = 0; i < 8; i++) {
    const g = new PlaneGeometry(2.4, 0.42, 10, 1);
    const p = g.attributes.position;
    for (let k = 0; k < p.count; k++) {
      const x = p.getX(k) + 1.2;
      const y = p.getY(k) * (1 - x / 2.6);
      p.setXYZ(k, x, -x * x * 0.22, y);
    }
    g.rotateY((i / 8) * Math.PI * 2 + 0.2);
    g.translate(-0.1, 4.3, 0);
    leaves.push(g);
  }
  const all = mergeGeometries([trunk.toNonIndexed().deleteAttribute('uv'), ...leaves.map((l) => l.toNonIndexed().deleteAttribute('uv'))])!;
  trunk.dispose();
  leaves.forEach((l) => l.dispose());
  all.computeVertexNormals();
  return all;
}

function Palms() {
  const { geo, mat } = useMemo(() => ({ geo: palmGeometry(), mat: new MeshStandardMaterial({ color: '#160c12', roughness: 1, side: DoubleSide }) }), []);
  useDispose(geo, mat);
  const g = useRef<Group>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    g.current?.children.forEach((c, i) => (c.rotation.z = Math.sin(t * 0.7 + i) * 0.03 + (i % 2 ? 0.12 : -0.12)));
  });
  const spots: [number, number, number, number][] = [
    [-7.5, -6, 1.1, 0],
    [-9.5, -9, 0.9, 1],
    [8.5, -7, 1.15, 2],
    [11, -12, 1, 3],
  ];
  return (
    <group ref={g}>
      {spots.map(([x, z, s, ry], i) => (
        <mesh key={i} geometry={geo} material={mat} position={[x, 0, z]} scale={s} rotation-y={ry} />
      ))}
    </group>
  );
}

/* ------------------------------------------------------------------ pterodactyls */

function pteroGeometry() {
  const v = [
    // left wing
    0, 0, 0.25, -1.2, 0.1, -0.1, 0, 0, -0.3,
    // right wing
    0, 0, 0.25, 0, 0, -0.3, 1.2, 0.1, -0.1,
    // head + crest
    0, 0, 0.25, 0.08, 0.05, 0.75, -0.08, 0.05, 0.75, 0, 0.05, 0.7, 0, 0.35, 0.35, 0, 0.0, 0.45,
    // tail
    0, 0, -0.3, 0.06, 0, -0.9, -0.06, 0, -0.9,
  ];
  const g = new BufferGeometry();
  g.setAttribute('position', new Float32BufferAttribute(v, 3));
  return g;
}

function Pterodactyls() {
  const { mesh, mat } = useMemo(() => {
    const mat = shader({
      vertex: /* glsl */ `
        uniform float uTime;
        void main(){
          vec3 p = position;
          float ph = float(gl_InstanceID) * 2.1;
          p.y += sin(uTime * 3.2 + ph) * pow(abs(p.x), 1.3) * 0.55;
          vec4 mvPosition = modelViewMatrix * instanceMatrix * vec4(p, 1.0);
          gl_Position = projectionMatrix * mvPosition;
          FOG_VERTEX
        }`,
      fragment: /* glsl */ `void main(){ gl_FragColor = vec4(vec3(0.06, 0.02, 0.05), 1.0); FINISH }`,
      useFog: true,
      side: DoubleSide,
      uniforms: { uTime: { value: 0 } },
    });
    const mesh = new InstancedMesh(pteroGeometry(), mat, 3);
    mesh.frustumCulled = false;
    return { mesh, mat };
  }, []);
  useDispose(mesh.geometry, mat);
  const o = useMemo(() => new Object3D(), []);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    mat.uniforms.uTime.value = t;
    for (let i = 0; i < 3; i++) {
      const a = t * (0.12 + i * 0.03) + i * 2.2;
      const R = 9 + i * 3;
      o.position.set(4 + Math.cos(a) * R, stage.groundY + 10 + i * 1.5 + Math.sin(t * 0.6 + i) * 0.8, -36 + Math.sin(a) * R * 0.5);
      o.rotation.set(0.1, Math.atan2(-Math.sin(a), Math.cos(a) * 0.5), Math.sin(t * 0.5 + i) * 0.3);
      o.scale.setScalar(1.1 - i * 0.15);
      o.updateMatrix();
      mesh.setMatrixAt(i, o.matrix);
    }
    mesh.instanceMatrix.needsUpdate = true;
  });
  return <primitive object={mesh} />;
}

function VolcanoScene() {
  const uniforms = useMemo(
    () => ({ uTop: { value: new Color('#14061f') }, uMid: { value: new Color('#4c1235') }, uLow: { value: new Color('#b43a1e') } }),
    [],
  );
  return (
    <>
      <Backdrop fragment={BG} uniforms={uniforms} />
      <hemisphereLight args={['#6a3a7a', '#ff6a2a', 1.1]} />
      <directionalLight position={[-6, 8, 6]} intensity={1.1} color="#ffb38a" />
      <pointLight position={[0, 1.5, 2]} intensity={14} distance={14} color="#ff6a1a" />
      <Pterodactyls />
      <Ground>
        <BigVolcano />
        <Scenery />
        <Palms />
        <LavaGround />
        <DriftPoints count={160} color="#ff9b3d" size={1.5} box={[-16, 16, 0, 12, -24, 2]} speed={[0.1, 0.7]} seed={6} />
      </Ground>
    </>
  );
}

/* ------------------------------------------------------------------ mini volcano spitter */

let miniGeo: { cone: BufferGeometry; lava: CircleGeometry; eye: SphereGeometry; pupil: SphereGeometry; glow: PlaneGeometry; drip: SphereGeometry } | null = null;
function miniGeometries() {
  if (!miniGeo) {
    const prof = [
      [1.05, -1.05],
      [0.92, -0.85],
      [0.7, -0.5],
      [0.48, -0.18],
      [0.36, -0.02],
      [0.3, 0.0],
      [0.25, -0.06],
      [0, -0.08],
    ].map(([x, y]) => new Vector2(x, y));
    const cone = new LatheGeometry(prof, 14);
    const p = cone.attributes.position;
    const cols: number[] = [];
    const lo = new Color('#3b2320');
    const hi = new Color('#7a3b25');
    const c = new Color();
    for (let i = 0; i < p.count; i++) {
      const y = p.getY(i);
      c.copy(lo).lerp(hi, Math.min(1, Math.max(0, (y + 1.05) / 1.05)));
      cols.push(c.r, c.g, c.b);
    }
    cone.setAttribute('color', new Float32BufferAttribute(cols, 3));
    const lava = new CircleGeometry(0.27, 20);
    lava.rotateX(-Math.PI / 2);
    miniGeo = {
      cone: facet(cone),
      lava,
      eye: new SphereGeometry(0.13, 16, 12),
      pupil: new SphereGeometry(0.075, 12, 10),
      glow: new PlaneGeometry(1, 1),
      drip: new SphereGeometry(0.07, 10, 8),
    };
  }
  return miniGeo;
}

function MiniVolcano({ s }: { s: SpitState }) {
  const geo = miniGeometries();
  const mats = useMemo(
    () => ({
      cone: new MeshStandardMaterial({ vertexColors: true, roughness: 0.9, flatShading: true }),
      lava: new MeshBasicMaterial({ color: new Color('#ff7a1a').multiplyScalar(2.5) }),
      white: new MeshStandardMaterial({ color: '#ffffff', roughness: 0.3, emissive: '#ffffff', emissiveIntensity: 0.2 }),
      black: new MeshStandardMaterial({ color: '#160b0b', roughness: 0.2 }),
      glow: new MeshBasicMaterial({ map: glowTexture(), color: new Color('#ff7a1a').multiplyScalar(2), transparent: true, blending: AdditiveBlending, depthWrite: false }),
      drip: new MeshBasicMaterial({ color: new Color('#ff8a2a').multiplyScalar(2) }),
    }),
    [],
  );
  useDispose(...Object.values(mats));
  const root = useRef<Group>(null);
  const glow = useRef<Mesh>(null);
  const eyes = useRef<Group>(null);
  useFrame(({ clock }) => {
    const t = clock.elapsedTime;
    const sp = bump(s.spit, 0.5);
    const g = root.current;
    if (g) {
      const shake = sp * 0.04 + bump(s.wrong, 0.45) * 0.05;
      g.position.set(Math.sin(t * 60) * shake, Math.sin(t * 50) * shake * 0.5, 0);
      g.scale.set(1 + sp * 0.1, 1 - sp * 0.08, 1 + sp * 0.1);
    }
    if (glow.current) glow.current.scale.setScalar(1.3 + sp * 2.2 + Math.sin(t * 3 + s.index) * 0.1);
    mats.lava.color.set('#ff7a1a').multiplyScalar(2.2 + sp * 3 + Math.sin(t * 4 + s.index) * 0.3);
    if (eyes.current) eyes.current.scale.y = Math.sin(t * 0.85 + s.index * 2.7) > 0.985 ? 0.15 : sp > 0.3 ? 0.5 : 1;
  });
  return (
    <group ref={root}>
      <mesh geometry={geo.cone} material={mats.cone} />
      <mesh geometry={geo.lava} material={mats.lava} position-y={-0.03} />
      <mesh ref={glow} geometry={geo.glow} material={mats.glow} position={[0, 0.1, 0.2]} renderOrder={3} />
      <mesh geometry={geo.drip} material={mats.drip} position={[0.22, -0.2, 0.32]} scale={[1, 2.2, 1]} rotation-z={0.6} />
      <mesh geometry={geo.drip} material={mats.drip} position={[-0.3, -0.32, 0.36]} scale={[1, 3, 1]} rotation-z={-0.55} />
      <group ref={eyes} position={[0, -0.5, 0.62]} rotation-x={-0.3}>
        {[-0.2, 0.2].map((x) => (
          <group key={x} position={[x, 0, 0]}>
            <mesh geometry={geo.eye} material={mats.white} />
            <mesh geometry={geo.pupil} material={mats.black} position={[0, 0, 0.08]} />
          </group>
        ))}
      </group>
    </group>
  );
}

/* ------------------------------------------------------------------ fireball */

const FIRE_VERT = /* glsl */ `
uniform float uTime; uniform float uSeed;
varying vec3 vObj; varying vec3 vN; varying vec3 vV;
void main(){
  vObj = position;
  vec4 mv = modelViewMatrix * vec4(position, 1.0);
  vN = normalize(normalMatrix * normal);
  vV = normalize(-mv.xyz);
  gl_Position = projectionMatrix * mv;
}`;

const FIRE_FRAG = /* glsl */ `
uniform float uTime; uniform float uSeed; uniform vec3 uColor; uniform float uOpacity; uniform float uMiss;
varying vec3 vObj; varying vec3 vN; varying vec3 vV;
${NOISE}
void main(){
  vec3 n = normalize(vN);
  vec3 v = normalize(vV);
  vec3 q = vObj * 1.8 + vec3(uSeed, uSeed * 0.3, 0.0);
  float a = fbm(q + vec3(0.0, -uTime * 0.5, uTime * 0.2));
  float b = fbm(q * 2.2 - vec3(0.0, uTime * 0.8, 0.0));
  float cracks = smoothstep(0.1, 0.0, abs(a)) + smoothstep(0.06, 0.0, abs(b)) * 0.6;
  vec3 crust = mix(vec3(0.06, 0.02, 0.02), vec3(0.22, 0.07, 0.03), smoothstep(-0.4, 0.5, b));
  float diff = 0.35 + 0.65 * max(dot(n, normalize(vec3(-0.4, 0.6, 0.7))), 0.0);
  vec3 hot = mix(uColor * 2.6, vec3(3.2, 2.4, 1.0), 0.35);
  float fr = pow(1.0 - max(dot(n, v), 0.0), 2.2);
  float pulse = 0.85 + 0.15 * sin(uTime * 6.0 + uSeed);
  vec3 col = crust * diff + hot * cracks * pulse + hot * fr * 0.7;
  float l = dot(col, vec3(0.3, 0.59, 0.11));
  col = mix(col, vec3(min(l, 0.6)), uMiss * 0.85);
  gl_FragColor = vec4(col, uOpacity);
  FINISH
}`;

const fireGeo = new SphereGeometry(1, 48, 32);
const haloGeo = new PlaneGeometry(1, 1);

function Fireball({ color, anim }: BodyProps) {
  const mats = useMemo(
    () => ({
      fire: shader({
        vertex: FIRE_VERT,
        fragment: FIRE_FRAG,
        transparent: true,
        uniforms: { uTime: { value: 0 }, uSeed: { value: anim.seed }, uColor: { value: color }, uOpacity: { value: 1 }, uMiss: { value: 0 } },
      }),
      halo: new MeshBasicMaterial({ map: glowTexture(), color: color.clone().multiplyScalar(1.3), transparent: true, blending: AdditiveBlending, depthWrite: false }),
    }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  useDispose(mats.fire, mats.halo);
  const halo = useRef<Mesh>(null);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    const u = mats.fire.uniforms;
    u.uTime.value = t;
    u.uOpacity.value = anim.opacity;
    u.uMiss.value = anim.miss;
    mats.halo.opacity = anim.opacity * (1 - anim.miss * 0.85);
    if (halo.current) halo.current.scale.setScalar(3.4 + Math.sin(t * 5 + anim.seed) * 0.15);
  });
  return (
    <>
      <mesh ref={halo} geometry={haloGeo} material={mats.halo} position-z={-0.8} renderOrder={4} />
      <mesh geometry={fireGeo} material={mats.fire} renderOrder={5} scale={0.92} />
    </>
  );
}

/* ------------------------------------------------------------------ definition */

const FIRE: Record<number, string> = { 195: '#ff7a1a', 280: '#ff3d6e', 330: '#ff4fa0', 150: '#ffb01f', 45: '#ffd21f', 215: '#ff5a00', 10: '#ff3d1f' };
const blobGeo = new IcosahedronGeometry(1, 1);

export const volcano: WorldDef = {
  id: 'volcano',
  lookY: -1.25,
  fog: { color: '#5e1a2c', near: 14, far: 60 },
  envIntensity: 0.35,
  bloom: { intensity: 0.95, threshold: 0.88 },
  label: { fill: '#ffffff', stroke: 'rgba(50,8,10,0.85)', glow: 'rgba(0,0,0,0.5)' },
  color: (hue) => new Color(FIRE[hue] ?? '#ff7a1a'),
  Scene: VolcanoScene,
  Spitter: MiniVolcano,
  Body: Fireball,
  pools: () => ({
    blobs: { kind: 'mesh', max: 70, geometry: blobGeo, material: new MeshBasicMaterial({ color: '#ffffff' }), gravity: 7, drag: 0.5, curve: 'shrink' },
    embers: { kind: 'sprite', max: 200, texture: glowTexture(), additive: true, gravity: -0.6, drag: 0.35, curve: 'shrink', flutter: 0.6 },
    smoke: { kind: 'sprite', max: 30, texture: puffTexture(), gravity: -0.5, drag: 0.5, curve: 'puff' },
    ring: { kind: 'sprite', max: 8, texture: ringTexture(), additive: true, curve: 'grow' },
    flash: { kind: 'sprite', max: 6, texture: glowTexture(), additive: true, curve: 'pop' },
  }),
  burst(fx: Fx, p, r, color) {
    const hot = color.clone().multiplyScalar(2.6);
    fx.emit('flash', { x: p.x, y: p.y, z: r, life: 0.3, size: r * 6, color: new Color('#ffc46b').multiplyScalar(2.4) });
    fx.emit('ring', { x: p.x, y: p.y, z: 0.2, life: 0.5, size: r * 5.2, color: hot });
    for (let i = 0; i < 5; i++) fx.emit('smoke', { x: p.x, y: p.y, z: -0.3, ...radial(r * 1.4), life: rand(1.2, 1.8), size: r * rand(1.3, 2.2), color: '#3d2a30', alpha: 0.6 });
    for (let i = 0; i < 14; i++) {
      const v = radial(r * 6.5);
      fx.emit('blobs', { x: p.x, y: p.y, z: r * 0.3, ...v, vy: v.vy + r * 3, life: rand(0.7, 1.2), size: r * rand(0.08, 0.18), color: hot });
    }
    for (let i = 0; i < 26; i++) fx.emit('embers', { x: p.x, y: p.y, z: r * 0.5, ...radial(r * 8), life: rand(0.5, 1.2), size: r * rand(0.12, 0.26), color: i % 2 ? new Color('#ffb347').multiplyScalar(2.2) : hot });
  },
  trail(fx, p, r, color, dt) {
    if (Math.random() < dt * 28)
      fx.emit('embers', {
        x: p.x + rand(-0.5, 0.5) * r,
        y: p.y - r * 0.75,
        z: -0.4,
        vy: -r * rand(0.4, 1),
        vx: rand(-0.3, 0.3) * r,
        life: rand(0.4, 0.7),
        size: r * rand(0.1, 0.2),
        color: color.clone().multiplyScalar(2),
      });
  },
};
