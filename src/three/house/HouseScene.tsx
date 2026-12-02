import { OrbitControls } from '@react-three/drei';
import { Canvas, useFrame, useThree } from '@react-three/fiber';
import { memo, useEffect, useLayoutEffect, useMemo, useRef, useState, type FC } from 'react';
import {
  BoxGeometry,
  CanvasTexture,
  CatmullRomCurve3,
  Color,
  ConeGeometry,
  CylinderGeometry,
  DoubleSide,
  Group,
  IcosahedronGeometry,
  InstancedMesh,
  Mesh,
  MeshBasicMaterial,
  MeshStandardMaterial,
  NeutralToneMapping,
  Object3D,
  PlaneGeometry,
  PerspectiveCamera,
  PMREMGenerator,
  Shape,
  ShapeGeometry,
  SphereGeometry,
  SRGBColorSpace,
  TorusGeometry,
  TubeGeometry,
  Vector3,
  type Material,
  type Texture,
} from 'three';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import * as sfx from '../../sound';
import { rng, useDispose } from '../common';
import { Pool, rand } from '../fx';
import { shader } from '../glsl';
import { puffTexture, sparkleTexture } from '../textures';
import { displace, facet } from '../worlds/shared';
import { cloudGeometry } from '../worlds/sky';
import { brickTexture, roofTexture, stoneTexture, woodTexture } from './textures';

/*
 * The child's house, in 3D, on a little floating island. Each of the 12 stages bought
 * with bricks is a part of the scene; the next one shows as a blue hologram, and a part
 * that was just built drops or grows into place with dust and confetti.
 */

// ------------------------------------------------------------------ layout

const HZ = -0.3; // house centre (z)
const FW = 3.3;
const FD = 2.7;
const FH = 0.22; // foundation
const WW = 3.0;
const WD = 2.4;
const WH = 1.7; // walls
const TOPW = FH + WH;
const FRONT = HZ + WD / 2;
const BACK = HZ - WD / 2;
const RISE = 1.15;
const OVER = 0.28;
const RIDGE = TOPW + RISE;
const ISLAND_R = 4.4;
const FENCE_R = 4.05;

// ------------------------------------------------------------------ shared materials

const GHOST = new MeshBasicMaterial({ color: '#7fd4ff', transparent: true, opacity: 0.35, depthWrite: false });

function std(color: string, extra: Partial<ConstructorParameters<typeof MeshStandardMaterial>[0]> = {}) {
  return new MeshStandardMaterial({ color, roughness: 0.75, ...extra });
}

/** Materials and textures, created once per scene and disposed with it. */
function useKit() {
  const kit = useMemo(() => {
    const tex = {
      brick: brickTexture([2.4, 1.6]),
      brickSmall: brickTexture([0.6, 1]),
      gable: brickTexture([2.4, 2.8]),
      roof: roofTexture([2.6, 1.6]),
      wood: woodTexture(),
      stone: stoneTexture([3, 0.4]),
    };
    const mat = {
      brick: std('#ffffff', { map: tex.brick }),
      brickSmall: std('#ffffff', { map: tex.brickSmall }),
      gable: std('#ffffff', { map: tex.gable, side: DoubleSide }),
      roof: std('#ffffff', { map: tex.roof, roughness: 0.55 }),
      roofDark: std('#8f2430'),
      wood: std('#ffffff', { map: tex.wood }),
      woodPlain: std('#9c6b3e'),
      stone: std('#ffffff', { map: tex.stone, roughness: 0.9 }),
      white: std('#fbfbff', { roughness: 0.5 }),
      glass: std('#9fdcff', { roughness: 0.05, metalness: 0.3, emissive: '#3aa0d8', emissiveIntensity: 0.25 }),
      gold: std('#ffcf3f', { roughness: 0.25, metalness: 0.7 }),
      soil: std('#6b4a2e', { roughness: 1 }),
      leaf: std('#3fae4a', { roughness: 0.8, flatShading: true }),
      leafDark: std('#2f8f3d', { roughness: 0.8, flatShading: true }),
      trunk: std('#8a5a36', { roughness: 0.9 }),
      apple: std('#ff4d4d', { roughness: 0.35 }),
      dark: std('#2b2d42', { roughness: 0.4 }),
      grey: std('#7a8090', { roughness: 0.8 }),
    };
    return { tex, mat };
  }, []);
  useEffect(
    () => () => {
      Object.values(kit.tex).forEach((t) => t.dispose());
      Object.values(kit.mat).forEach((m) => m.dispose());
    },
    [kit],
  );
  return kit;
}

type Kit = ReturnType<typeof useKit>;

// ------------------------------------------------------------------ the 12 parts

function Foundation({ kit }: { kit: Kit }) {
  return (
    <group>
      <mesh material={kit.mat.stone} position={[0, FH / 2, HZ]}>
        <boxGeometry args={[FW, FH, FD]} />
      </mesh>
      <mesh material={kit.mat.stone} position={[0, 0.06, FRONT + 0.32]}>
        <boxGeometry args={[1.0, 0.12, 0.4]} />
      </mesh>
    </group>
  );
}

function Walls({ kit }: { kit: Kit }) {
  const gable = useMemo(() => {
    const s = new Shape();
    s.moveTo(-WW / 2, 0);
    s.lineTo(WW / 2, 0);
    s.lineTo(0, RISE);
    s.closePath();
    const g = new ShapeGeometry(s);
    const uv = g.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / WW + 0.5, uv.getY(i) / WW);
    return g;
  }, []);
  useDispose(gable);
  return (
    <group>
      <mesh material={kit.mat.brick} position={[0, FH + WH / 2, HZ]}>
        <boxGeometry args={[WW, WH, WD]} />
      </mesh>
      <mesh geometry={gable} material={kit.mat.gable} position={[0, TOPW, FRONT]} />
      <mesh geometry={gable} material={kit.mat.gable} position={[0, TOPW, BACK]} rotation-y={Math.PI} />
      {/* corner trims */}
      {[-1, 1].map((sx) =>
        [-1, 1].map((sz) => (
          <mesh key={`${sx}${sz}`} material={kit.mat.white} position={[(sx * WW) / 2, FH + WH / 2, HZ + (sz * WD) / 2]}>
            <boxGeometry args={[0.12, WH, 0.12]} />
          </mesh>
        )),
      )}
    </group>
  );
}

function Door({ kit }: { kit: Kit }) {
  return (
    <group position={[0, FH, FRONT + 0.035]}>
      <mesh material={kit.mat.wood} position={[0, 0.56, 0]}>
        <boxGeometry args={[0.62, 1.12, 0.07]} />
      </mesh>
      <mesh material={kit.mat.white} position={[0, 1.17, 0.02]}>
        <boxGeometry args={[0.8, 0.1, 0.1]} />
      </mesh>
      {[-0.36, 0.36].map((x) => (
        <mesh key={x} material={kit.mat.white} position={[x, 0.58, 0.02]}>
          <boxGeometry args={[0.08, 1.16, 0.1]} />
        </mesh>
      ))}
      <mesh material={kit.mat.gold} position={[0.2, 0.55, 0.06]}>
        <sphereGeometry args={[0.05, 12, 10]} />
      </mesh>
      <mesh material={kit.mat.glass} position={[0, 0.88, 0.04]}>
        <circleGeometry args={[0.13, 20]} />
      </mesh>
      <mesh material={kit.mat.apple} position={[0, -FH + 0.13, 0.52]} rotation-x={-Math.PI / 2}>
        <planeGeometry args={[0.7, 0.36]} />
      </mesh>
    </group>
  );
}

function Window({ kit, position, rotationY = 0 }: { kit: Kit; position: [number, number, number]; rotationY?: number }) {
  return (
    <group position={position} rotation-y={rotationY}>
      <mesh material={kit.mat.white}>
        <boxGeometry args={[0.66, 0.66, 0.06]} />
      </mesh>
      <mesh material={kit.mat.glass} position-z={0.02}>
        <boxGeometry args={[0.54, 0.54, 0.06]} />
      </mesh>
      <mesh material={kit.mat.white} position-z={0.055}>
        <boxGeometry args={[0.05, 0.54, 0.02]} />
      </mesh>
      <mesh material={kit.mat.white} position-z={0.055}>
        <boxGeometry args={[0.54, 0.05, 0.02]} />
      </mesh>
      {/* shutters */}
      {[-0.46, 0.46].map((x) => (
        <mesh key={x} material={kit.mat.woodPlain} position={[x, 0, 0.02]}>
          <boxGeometry args={[0.24, 0.66, 0.04]} />
        </mesh>
      ))}
      {/* flower box */}
      <mesh material={kit.mat.woodPlain} position={[0, -0.42, 0.1]}>
        <boxGeometry args={[0.7, 0.14, 0.18]} />
      </mesh>
      {[-0.24, -0.08, 0.08, 0.24].map((x, i) => (
        <mesh key={x} position={[x, -0.32, 0.12]}>
          <sphereGeometry args={[0.065, 10, 8]} />
          <meshStandardMaterial color={['#ff6b9a', '#ffd43b', '#ff8c42', '#c77dff'][i]} roughness={0.6} />
        </mesh>
      ))}
    </group>
  );
}

function Windows({ kit }: { kit: Kit }) {
  const y = FH + 1.0;
  return (
    <group>
      <Window kit={kit} position={[-0.92, y, FRONT + 0.03]} />
      <Window kit={kit} position={[0.92, y, FRONT + 0.03]} />
      <Window kit={kit} position={[WW / 2 + 0.03, y, HZ]} rotationY={Math.PI / 2} />
      <Window kit={kit} position={[-WW / 2 - 0.03, y, HZ]} rotationY={-Math.PI / 2} />
    </group>
  );
}

/**
 * Gable roof: the ridge runs from front to back, so the brick gables of the walls
 * (front, with the round attic window, and back) close it at both ends.
 */
function Roof({ kit }: { kit: Kit }) {
  const a = Math.atan2(RISE, WW / 2);
  const span = WW / 2 + OVER; // horizontal reach of one slope, overhang included
  const L = span / Math.cos(a);
  const depth = WD + 0.5;
  const t = 0.1;
  return (
    <group>
      {[1, -1].map((side) => {
        // centre of the slope, lifted by half its thickness so it rests on the gables
        const x = side * (span / 2 + (Math.sin(a) * t) / 2);
        const y = RIDGE - (span / 2) * Math.tan(a) + (Math.cos(a) * t) / 2;
        return (
          <group key={side} position={[x, y, HZ]} rotation-z={-side * a}>
            <mesh material={kit.mat.roof}>
              <boxGeometry args={[L, t, depth]} />
            </mesh>
            {[1, -1].map((end) => (
              <mesh key={end} material={kit.mat.white} position={[0, -0.01, (end * depth) / 2]}>
                <boxGeometry args={[L + 0.02, t + 0.06, 0.07]} />
              </mesh>
            ))}
          </group>
        );
      })}
      <mesh material={kit.mat.roofDark} position={[0, RIDGE + 0.09, HZ]} rotation-x={Math.PI / 2}>
        <cylinderGeometry args={[0.09, 0.09, depth + 0.04, 12]} />
      </mesh>
      {/* attic round window, on the front gable */}
      <mesh material={kit.mat.white} position={[0, TOPW + 0.45, FRONT + 0.02]}>
        <circleGeometry args={[0.22, 24]} />
      </mesh>
      <mesh material={kit.mat.glass} position={[0, TOPW + 0.45, FRONT + 0.03]}>
        <circleGeometry args={[0.16, 24]} />
      </mesh>
    </group>
  );
}

function Chimney({ kit }: { kit: Kit }) {
  return (
    <group position={[0.85, 0, HZ - 0.55]}>
      <mesh material={kit.mat.brickSmall} position={[0, RIDGE - 0.35, 0]}>
        <boxGeometry args={[0.4, 1.1, 0.4]} />
      </mesh>
      <mesh material={kit.mat.dark} position={[0, RIDGE + 0.24, 0]}>
        <boxGeometry args={[0.5, 0.1, 0.5]} />
      </mesh>
    </group>
  );
}

function Garden({ kit }: { kit: Kit }) {
  const flowers = useMemo(() => {
    const r = rng(4);
    const stem = new CylinderGeometry(0.012, 0.012, 0.22, 4);
    stem.translate(0, 0.11, 0);
    const bloom = new IcosahedronGeometry(0.06, 1);
    bloom.translate(0, 0.24, 0);
    const N = 34;
    const stems = new InstancedMesh(stem, std('#2f9e44'), N);
    const blooms = new InstancedMesh(bloom, std('#ffffff', { roughness: 0.5 }), N);
    const o = new Object3D();
    const c = new Color();
    const cols = ['#ff6b9a', '#ffd43b', '#ff8c42', '#c77dff', '#ffffff', '#4dabf7'];
    for (let i = 0; i < N; i++) {
      const side = i % 2 ? -1 : 1;
      o.position.set(side * (0.6 + r() * 0.85), 0.1, FRONT + 0.45 + r() * 0.42);
      o.scale.setScalar(0.8 + r() * 0.5);
      o.updateMatrix();
      stems.setMatrixAt(i, o.matrix);
      blooms.setMatrixAt(i, o.matrix);
      blooms.setColorAt(i, c.set(cols[Math.floor(r() * cols.length)]));
    }
    return { stems, blooms, dispose: [stem, bloom, stems.material as Material, blooms.material as Material] };
  }, []);
  useDispose(...flowers.dispose);
  const bush = useMemo(() => facet(new IcosahedronGeometry(1, 1)), []);
  useDispose(bush);
  return (
    <group>
      {[-1, 1].map((s) => (
        <mesh key={s} material={kit.mat.soil} position={[s * 1.02, 0.05, FRONT + 0.66]}>
          <boxGeometry args={[1.0, 0.1, 0.5]} />
        </mesh>
      ))}
      <primitive object={flowers.stems} />
      <primitive object={flowers.blooms} />
      {[
        [-1.75, FRONT + 0.1, 0.34],
        [1.75, FRONT + 0.1, 0.3],
        [-1.75, BACK, 0.38],
        [1.8, BACK + 0.2, 0.32],
        [1.95, BACK - 0.3, 0.22],
      ].map(([x, z, s], i) => (
        <mesh key={i} geometry={bush} material={i % 2 ? kit.mat.leaf : kit.mat.leafDark} position={[x, s * 0.7, z]} scale={[s, s * 0.85, s]} />
      ))}
    </group>
  );
}

function BigTree({ kit }: { kit: Kit }) {
  const g = useRef<Group>(null);
  const geo = useMemo(() => {
    const trunk = new CylinderGeometry(0.12, 0.22, 1.7, 10);
    trunk.translate(0, 0.85, 0);
    const blob = facet(new IcosahedronGeometry(1, 1));
    return { trunk, blob };
  }, []);
  useDispose(geo.trunk, geo.blob);
  useFrame((s) => {
    if (g.current) g.current.rotation.z = Math.sin(s.clock.elapsedTime * 0.9) * 0.025;
  });
  const apples: [number, number, number][] = [
    [0.55, 2.0, 0.45],
    [-0.4, 2.3, 0.55],
    [0.2, 2.6, 0.6],
    [-0.65, 1.9, 0.2],
    [0.7, 2.5, -0.1],
  ];
  return (
    <group position={[-2.85, 0, 0.75]}>
      <mesh geometry={geo.trunk} material={kit.mat.trunk} />
      <group ref={g}>
        <mesh geometry={geo.blob} material={kit.mat.leaf} position={[0, 2.25, 0]} scale={0.9} />
        <mesh geometry={geo.blob} material={kit.mat.leafDark} position={[-0.5, 1.95, 0.15]} scale={0.62} />
        <mesh geometry={geo.blob} material={kit.mat.leafDark} position={[0.55, 2.0, -0.1]} scale={0.6} />
        <mesh geometry={geo.blob} material={kit.mat.leaf} position={[0.1, 2.75, -0.1]} scale={0.55} />
        {apples.map((p, i) => (
          <mesh key={i} material={kit.mat.apple} position={p}>
            <sphereGeometry args={[0.09, 12, 10]} />
          </mesh>
        ))}
      </group>
    </group>
  );
}

function Fence({ kit }: { kit: Kit }) {
  const gap = 0.24;
  const items = useMemo(() => {
    const board = new BoxGeometry(0.1, 0.5, 0.04);
    board.translate(0, 0.25, 0);
    const tip = new ConeGeometry(0.075, 0.1, 4);
    tip.rotateY(Math.PI / 4);
    tip.translate(0, 0.55, 0);
    const picket = mergeGeometries([board.toNonIndexed(), tip.toNonIndexed()])!;
    board.dispose();
    tip.dispose();
    const angles: number[] = [];
    const N = 64;
    for (let i = 0; i < N; i++) {
      const t = (i / N) * Math.PI * 2;
      const d = Math.atan2(Math.sin(t - Math.PI / 2), Math.cos(t - Math.PI / 2));
      if (Math.abs(d) > gap) angles.push(t);
    }
    const m = new InstancedMesh(picket, kit.mat.white, angles.length);
    const o = new Object3D();
    angles.forEach((t, i) => {
      o.position.set(Math.cos(t) * FENCE_R, 0, Math.sin(t) * FENCE_R);
      o.rotation.set(0, -t + Math.PI / 2, 0);
      o.updateMatrix();
      m.setMatrixAt(i, o.matrix);
    });
    const rail = new TorusGeometry(FENCE_R, 0.025, 6, 120, Math.PI * 2 - gap * 2);
    rail.rotateX(Math.PI / 2);
    rail.rotateY(-(Math.PI / 2 + gap));
    return { m, picket, rail };
  }, [kit]);
  useDispose(items.picket, items.rail);
  return (
    <group>
      <primitive object={items.m} />
      <mesh geometry={items.rail} material={kit.mat.white} position-y={0.16} />
      <mesh geometry={items.rail} material={kit.mat.white} position-y={0.4} />
    </group>
  );
}

const FLAG_VERT = /* glsl */ `
uniform float uTime;
varying vec2 vUv2;
varying float vShade;
void main(){
  vUv2 = uv;
  vec3 p = position;
  float w = sin(uTime * 5.0 - uv.x * 6.0) * 0.07 * uv.x;
  p.z += w;
  p.y += sin(uTime * 3.0 - uv.x * 4.0) * 0.02 * uv.x;
  vShade = 0.8 + 0.2 * cos(uTime * 5.0 - uv.x * 6.0);
  vec4 mvPosition = modelViewMatrix * vec4(p, 1.0);
  gl_Position = projectionMatrix * mvPosition;
}`;

function Flag({ kit, color }: { kit: Kit; color: string }) {
  const { geo, mat } = useMemo(() => {
    const geo = new PlaneGeometry(0.66, 0.42, 16, 4);
    geo.translate(0.33, 0, 0);
    const mat = shader({
      vertex: FLAG_VERT,
      fragment: /* glsl */ `
        uniform vec3 uColor; varying vec2 vUv2; varying float vShade;
        void main(){
          vec3 c = uColor;
          float star = smoothstep(0.12, 0.1, length((vUv2 - vec2(0.35, 0.5)) * vec2(1.6, 1.0)));
          c = mix(c, vec3(1.0), star);
          gl_FragColor = vec4(c * vShade, 1.0);
          FINISH
        }`,
      side: DoubleSide,
      uniforms: { uTime: { value: 0 }, uColor: { value: new Color(color) } },
    });
    return { geo, mat };
  }, [color]);
  useDispose(geo, mat);
  useFrame((s) => (mat.uniforms.uTime.value = s.clock.elapsedTime));
  return (
    <group position={[0, RIDGE + 0.1, HZ - 0.95]}>
      <mesh material={kit.mat.grey} position-y={0.55}>
        <cylinderGeometry args={[0.025, 0.03, 1.1, 8]} />
      </mesh>
      <mesh material={kit.mat.gold} position-y={1.12}>
        <sphereGeometry args={[0.06, 12, 10]} />
      </mesh>
      <mesh geometry={geo} material={mat} position={[0.02, 0.85, 0]} />
    </group>
  );
}

function Cat({ kit }: { kit: Kit }) {
  const root = useRef<Group>(null);
  const tail = useRef<Group>(null);
  const head = useRef<Group>(null);
  const jump = useRef(-10);
  const mats = useMemo(
    () => ({
      fur: std('#ff9f43', { roughness: 0.8 }),
      belly: std('#fff1dd', { roughness: 0.8 }),
      pink: std('#ff8fab'),
    }),
    [],
  );
  useDispose(...Object.values(mats));
  const tailGeo = useMemo(() => {
    const c = new CatmullRomCurve3([new Vector3(0, 0, 0), new Vector3(0, 0.08, -0.18), new Vector3(0.05, 0.3, -0.24), new Vector3(0.12, 0.45, -0.16)]);
    return new TubeGeometry(c, 16, 0.035, 6, false);
  }, []);
  useDispose(tailGeo);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    if (jump.current > 1e8) jump.current = t;
    if (tail.current) tail.current.rotation.z = Math.sin(t * 2.2) * 0.4;
    if (head.current) head.current.rotation.y = Math.sin(t * 0.5) * 0.5;
    if (root.current) {
      const k = (t - jump.current) / 0.5;
      root.current.position.y = k >= 0 && k <= 1 ? Math.sin(k * Math.PI) * 0.35 : 0;
    }
  });
  return (
    <group
      position={[0.78, 0, FRONT + 0.55]}
      rotation-y={-0.5}
      onClick={(e) => {
        e.stopPropagation();
        sfx.meow();
        jump.current = 1e9;
      }}
    >
      <group ref={root}>
        <mesh material={mats.fur} position={[0, 0.22, 0]} scale={[0.19, 0.23, 0.24]}>
          <sphereGeometry args={[1, 18, 14]} />
        </mesh>
        <mesh material={mats.belly} position={[0, 0.2, 0.1]} scale={[0.13, 0.17, 0.15]}>
          <sphereGeometry args={[1, 14, 10]} />
        </mesh>
        <group ref={tail} position={[0, 0.06, -0.2]}>
          <mesh geometry={tailGeo} material={mats.fur} />
        </group>
        <group ref={head} position={[0, 0.5, 0.06]}>
          <mesh material={mats.fur} scale={[0.17, 0.15, 0.15]}>
            <sphereGeometry args={[1, 18, 14]} />
          </mesh>
          {[-0.09, 0.09].map((x) => (
            <mesh key={x} material={mats.fur} position={[x, 0.13, 0]} rotation-z={-x * 3}>
              <coneGeometry args={[0.05, 0.1, 4]} />
            </mesh>
          ))}
          {[-0.06, 0.06].map((x) => (
            <mesh key={x} material={kit.mat.dark} position={[x, 0.02, 0.13]}>
              <sphereGeometry args={[0.022, 8, 6]} />
            </mesh>
          ))}
          <mesh material={mats.pink} position={[0, -0.03, 0.15]}>
            <sphereGeometry args={[0.016, 8, 6]} />
          </mesh>
        </group>
      </group>
    </group>
  );
}

function Rainbow() {
  const { geo, mat } = useMemo(() => {
    const R = 6.4;
    const tube = 0.55;
    const geo = new TorusGeometry(R, tube, 2, 96, Math.PI);
    const mat = shader({
      vertex: /* glsl */ `
        varying float vT;
        void main(){
          vT = (length(position.xy) - ${(R - tube).toFixed(2)}) / ${(tube * 2).toFixed(2)};
          gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
        }`,
      fragment: /* glsl */ `
        varying float vT;
        void main(){
          vec3 c = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) * 0.95 + (1.0 - vT) * 0.85 + 0.05));
          float a = smoothstep(0.0, 0.1, vT) * smoothstep(1.0, 0.9, vT) * 0.75;
          gl_FragColor = vec4(c * 1.1, a);
          FINISH
        }`,
      transparent: true,
      depthWrite: false,
      side: DoubleSide,
    });
    return { geo, mat };
  }, []);
  useDispose(geo, mat);
  return <mesh geometry={geo} material={mat} position={[0, -0.6, -3.6]} />;
}

interface PartDef {
  C: FC<{ kit: Kit; color: string }>;
  anim: 'drop' | 'grow';
  anchor: [number, number, number];
}

const PARTS: PartDef[] = [
  { C: Foundation, anim: 'grow', anchor: [0, 0.1, HZ] },
  { C: Walls, anim: 'grow', anchor: [0, FH, HZ] },
  { C: Door, anim: 'drop', anchor: [0, FH, FRONT + 0.2] },
  { C: Windows, anim: 'drop', anchor: [0, 1.1, FRONT + 0.2] },
  { C: Roof, anim: 'drop', anchor: [0, TOPW, HZ] },
  { C: Chimney, anim: 'drop', anchor: [0.85, RIDGE - 0.4, HZ - 0.55] },
  { C: Garden, anim: 'grow', anchor: [0, 0.1, FRONT + 0.6] },
  { C: BigTree, anim: 'grow', anchor: [-2.85, 0.1, 0.75] },
  { C: Fence, anim: 'grow', anchor: [0, 0.2, FENCE_R] },
  { C: Flag, anim: 'drop', anchor: [0, RIDGE, HZ - 0.95] },
  { C: Cat, anim: 'drop', anchor: [0.78, 0.1, FRONT + 0.55] },
  { C: Rainbow, anim: 'grow', anchor: [0, 2, -3.6] },
];

const easeOutBounce = (x: number) => {
  const n1 = 7.5625;
  const d1 = 2.75;
  if (x < 1 / d1) return n1 * x * x;
  if (x < 2 / d1) return n1 * (x -= 1.5 / d1) * x + 0.75;
  if (x < 2.5 / d1) return n1 * (x -= 2.25 / d1) * x + 0.9375;
  return n1 * (x -= 2.625 / d1) * x + 0.984375;
};
const easeOutElastic = (x: number) => (x <= 0 ? 0 : x >= 1 ? 1 : Math.pow(2, -9 * x) * Math.sin(((x * 10 - 0.75) * 2 * Math.PI) / 3) + 1);

/** One stage of the house, real or as a hologram of what comes next. */
const Part = memo(function Part({
  def,
  kit,
  color,
  ghost,
  building,
  onLand,
}: {
  def: PartDef;
  kit: Kit;
  color: string;
  ghost: boolean;
  building: boolean;
  onLand: (anchor: [number, number, number]) => void;
}) {
  const g = useRef<Group>(null);
  const start = useRef(building ? -1 : -2);
  const landed = useRef(false);

  useLayoutEffect(() => {
    g.current?.traverse((o) => {
      const m = o as Mesh;
      if (!m.isMesh) return;
      if (ghost) {
        m.material = GHOST;
        m.castShadow = m.receiveShadow = false;
        m.raycast = () => {};
      } else {
        m.castShadow = true;
        m.receiveShadow = true;
      }
    });
  }, [ghost]);

  useFrame((s) => {
    const grp = g.current;
    if (!grp || start.current === -2) return;
    if (start.current === -1) start.current = s.clock.elapsedTime;
    const k = Math.min(1, (s.clock.elapsedTime - start.current) / (def.anim === 'drop' ? 0.9 : 1.1));
    if (def.anim === 'drop') {
      grp.position.y = (1 - easeOutBounce(k)) * 3.4;
      if (!landed.current && k > 0.37) {
        landed.current = true;
        onLand(def.anchor);
      }
    } else {
      const e = easeOutElastic(k);
      grp.scale.set(1, Math.max(0.001, e), 1);
      if (!landed.current && k > 0.12) {
        landed.current = true;
        onLand(def.anchor);
      }
    }
    if (k >= 1) {
      start.current = -2;
      grp.position.y = 0;
      grp.scale.set(1, 1, 1);
    }
  });

  return (
    <group ref={g}>
      <def.C kit={kit} color={color} />
    </group>
  );
});

// ------------------------------------------------------------------ island & surroundings

function Island() {
  const geo = useMemo(() => {
    const grass = new CylinderGeometry(ISLAND_R, ISLAND_R - 0.12, 0.4, 72, 1);
    const p = grass.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i);
      const z = p.getZ(i);
      const r = Math.hypot(x, z);
      if (r > 1) {
        const a = Math.atan2(z, x);
        const k = 1 + Math.sin(a * 7) * 0.012 + Math.sin(a * 13 + 1) * 0.008;
        p.setXYZ(i, x * k, p.getY(i), z * k);
      }
    }
    grass.computeVertexNormals();
    const dirt = facet(displace(new CylinderGeometry(ISLAND_R - 0.1, ISLAND_R - 0.8, 1.0, 28, 2), 6, 0.05, 1.5));
    const rock = facet(displace(new ConeGeometry(ISLAND_R - 0.8, 3.4, 12, 4).rotateX(Math.PI), 3, 0.12, 1.2));
    const pebble = facet(displace(new IcosahedronGeometry(1, 1), 9, 0.25, 1.4));
    const stone = new CylinderGeometry(0.28, 0.3, 0.06, 10);
    return { grass, dirt, rock, pebble, stone };
  }, []);
  const mats = useMemo(
    () => ({
      grass: std('#76c84f', { roughness: 0.95 }),
      dirt: std('#a26f42', { roughness: 1, flatShading: true }),
      rock: std('#8b7364', { roughness: 1, flatShading: true }),
      pebble: std('#9aa0ad', { roughness: 0.9, flatShading: true }),
      stone: std('#c9ccd6', { roughness: 0.85 }),
    }),
    [],
  );
  useDispose(...Object.values(geo), ...Object.values(mats));
  const stones = useMemo(() => {
    const r = rng(2);
    return [1.55, 2.15, 2.75, 3.35, 3.95].map((z) => [(r() - 0.5) * 0.25, 0.01, FRONT + z - 0.9, r() * 3] as const);
  }, []);
  return (
    <group>
      <mesh geometry={geo.grass} material={mats.grass} position-y={-0.2} receiveShadow />
      <mesh geometry={geo.dirt} material={mats.dirt} position-y={-0.9} />
      <mesh geometry={geo.rock} material={mats.rock} position-y={-1.4 - 1.7} />
      {stones.map(([x, y, z, ry], i) => (
        <mesh key={i} geometry={geo.stone} material={mats.stone} position={[x, y, z]} rotation-y={ry} receiveShadow />
      ))}
      {[
        [3.3, -2.2, 0.18],
        [-3.6, 1.8, 0.14],
        [2.4, 2.9, 0.12],
        [-2.2, -3.2, 0.2],
      ].map(([x, z, s], i) => (
        <mesh key={i} geometry={geo.pebble} material={mats.pebble} position={[x, s * 0.4, z]} scale={s} castShadow />
      ))}
    </group>
  );
}

function Sky() {
  const mat = useMemo(
    () =>
      shader({
        vertex: /* glsl */ `varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 1.0, 1.0); }`,
        fragment: /* glsl */ `
          varying vec2 vUv;
          uniform float uAspect;
          void main(){
            vec3 top = vec3(0.16, 0.45, 0.92);
            vec3 mid = vec3(0.45, 0.72, 0.98);
            vec3 low = vec3(0.98, 0.9, 0.82);
            float y = vUv.y;
            vec3 c = mix(low, mid, smoothstep(0.0, 0.45, y));
            c = mix(c, top, smoothstep(0.45, 1.0, y));
            float r = length((vUv - vec2(0.8, 0.88)) * vec2(uAspect, 1.0));
            c += vec3(1.0, 0.92, 0.7) * (exp(-r * 9.0) * 0.6 + smoothstep(0.05, 0.04, r));
            gl_FragColor = vec4(c, 1.0);
            FINISH
          }`,
        depthWrite: false,
        depthTest: false,
        uniforms: { uAspect: { value: 1 } },
      }),
    [],
  );
  useDispose(mat);
  useFrame((s) => (mat.uniforms.uAspect.value = s.size.width / Math.max(1, s.size.height)));
  return (
    <mesh frustumCulled={false} renderOrder={-1000} material={mat}>
      <planeGeometry args={[2, 2]} />
    </mesh>
  );
}

function Clouds() {
  const { mesh, mat, data } = useMemo(() => {
    const geo = cloudGeometry(8);
    const mat = new MeshStandardMaterial({ color: '#ffffff', roughness: 0.95, emissive: '#dbe9ff', emissiveIntensity: 0.25, transparent: true, opacity: 0.95 });
    const r = rng(12);
    const N = 10;
    const mesh = new InstancedMesh(geo, mat, N);
    // Behind the island, and a few below it so it really floats.
    const data = Array.from({ length: N }, (_, i) => {
      const low = i % 3 === 0;
      return {
        x: (r() - 0.5) * 50,
        y: low ? -4.5 - r() * 1.5 : -1 + r() * 7,
        z: low ? -4 + r() * 6 : -10 - r() * 16,
        s: low ? 1.4 + r() * 0.8 : 1 + r() * 1.6,
        v: 0.15 + r() * 0.25,
      };
    });
    mesh.frustumCulled = false;
    return { mesh, mat, data };
  }, []);
  useDispose(mesh.geometry, mat);
  const o = useMemo(() => new Object3D(), []);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    data.forEach((d, i) => {
      const x = ((((d.x + t * d.v) % 50) + 75) % 50) - 25;
      o.position.set(x, d.y + Math.sin(t * 0.3 + i) * 0.2, d.z);
      o.scale.set(d.s, d.s * 0.8, d.s);
      o.updateMatrix();
      mesh.setMatrixAt(i, o.matrix);
    });
    mesh.instanceMatrix.needsUpdate = true;
  });
  return <primitive object={mesh} />;
}

function EnvMap() {
  const { gl, scene } = useThree();
  useEffect(() => {
    const pm = new PMREMGenerator(gl);
    const env = pm.fromScene(new RoomEnvironment(), 0.04).texture;
    scene.environment = env;
    scene.environmentIntensity = 0.45;
    return () => {
      scene.environment = null;
      env.dispose();
      pm.dispose();
    };
  }, [gl, scene]);
  return null;
}

/** The child's avatar, drawn from its SVG, standing in the garden. */
function AvatarSprite({ svg, cheer }: { svg: string; cheer: { current: number } }) {
  const [tex, setTex] = useState<Texture | null>(null);
  useEffect(() => {
    if (!svg) return;
    let alive = true;
    const markup = svg.includes('xmlns=') ? svg : svg.replace('<svg', '<svg xmlns="http://www.w3.org/2000/svg"');
    const img = new Image();
    img.onload = () => {
      if (!alive) return;
      const c = document.createElement('canvas');
      // Wide avatar frame: 194 x 164 units, the body is 120 units wide.
      c.width = 388;
      c.height = 328;
      c.getContext('2d')!.drawImage(img, 0, 0, 388, 328);
      const t = new CanvasTexture(c);
      t.colorSpace = SRGBColorSpace;
      setTex((old) => {
        old?.dispose();
        return t;
      });
    };
    img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(markup);
    return () => {
      alive = false;
    };
  }, [svg]);
  useEffect(() => () => tex?.dispose(), [tex]);
  const g = useRef<Group>(null);
  const shadow = useMemo(() => new MeshBasicMaterial({ color: '#000000', transparent: true, opacity: 0.18, depthWrite: false }), []);
  useDispose(shadow);
  useFrame((s) => {
    const t = s.clock.elapsedTime;
    if (!g.current) return;
    const k = (t - cheer.current) / 0.6;
    const hop = k >= 0 && k <= 1 ? Math.sin(k * Math.PI) * 0.6 : 0;
    g.current.position.y = Math.abs(Math.sin(t * 2)) * 0.04 + hop;
  });
  if (!tex) return null;
  return (
    <group position={[-1.05, 0, FRONT + 1.05]}>
      <mesh material={shadow} rotation-x={-Math.PI / 2} position-y={0.02}>
        <circleGeometry args={[0.32, 20]} />
      </mesh>
      <group ref={g}>
        <sprite
          position-y={0.625}
          scale={[1.617, 1.367, 1]}
          onClick={(e) => {
            e.stopPropagation();
            cheer.current = 1e9;
            sfx.star();
          }}
        >
          <spriteMaterial map={tex} transparent alphaTest={0.05} />
        </sprite>
      </group>
    </group>
  );
}

/** Dust, sparkles and confetti for the building moments. */
class Celebration {
  dust = new Pool({ kind: 'sprite', max: 60, texture: puffTexture(), curve: 'puff', drag: 0.25, gravity: -0.3 });
  sparkle = new Pool({ kind: 'sprite', max: 60, texture: sparkleTexture(), additive: true, curve: 'pop', drag: 0.4, gravity: 0.5 });
  confetti = new Pool({
    kind: 'mesh',
    max: 140,
    geometry: new PlaneGeometry(0.12, 0.07),
    material: new MeshStandardMaterial({ color: '#ffffff', side: DoubleSide, roughness: 0.6, emissive: '#333333' }),
    gravity: 2.4,
    drag: 0.3,
    curve: 'pop',
    flutter: 1.2,
  });
  burst([x, y, z]: [number, number, number], big: boolean) {
    for (let i = 0; i < 16; i++) {
      const a = (i / 16) * Math.PI * 2;
      const sp = rand(1.5, 2.6);
      this.dust.emit({ x, y: y + 0.1, z, vx: Math.cos(a) * sp, vy: rand(0.2, 0.6), vz: Math.sin(a) * sp, life: rand(0.8, 1.3), size: rand(0.5, 0.9), color: '#f3e6d0', alpha: 0.85 });
    }
    for (let i = 0; i < 12; i++)
      this.sparkle.emit({ x: x + rand(-0.8, 0.8), y: y + rand(0.2, 1.2), z: z + rand(-0.4, 0.8), vy: rand(0.5, 1.5), life: rand(0.5, 0.9), size: rand(0.2, 0.4), spin: 3, color: new Color('#fff3b0').multiplyScalar(1.5) });
    const n = big ? 120 : 40;
    const cols = ['#ff595e', '#ffca3a', '#8ac926', '#1982c4', '#6a4c93', '#ff8fab'];
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = rand(1, big ? 4 : 2.5);
      this.confetti.emit({ x, y: y + 0.5, z, vx: Math.cos(a) * sp, vy: rand(3, big ? 7 : 5), vz: Math.sin(a) * sp, life: rand(1.6, 2.6), size: 1, spin: rand(5, 10), color: cols[i % cols.length] });
    }
  }
  update(dt: number, t: number) {
    this.dust.update(dt, t);
    this.sparkle.update(dt, t);
    this.confetti.update(dt, t);
  }
  dispose() {
    this.dust.dispose();
    this.sparkle.dispose();
    this.confetti.dispose();
  }
}

/**
 * Frames the island for any screen shape: wider lens and more distance in portrait,
 * and the picture is shifted up so the house sits between the title and the card.
 */
function CameraFit() {
  const { camera, size, controls } = useThree();
  useEffect(() => {
    const cam = camera as PerspectiveCamera;
    const aspect = size.width / Math.max(1, size.height);
    cam.fov = aspect < 0.8 ? 46 : aspect < 1.2 ? 40 : 34;
    const half = Math.tan(((cam.fov / 2) * Math.PI) / 180);
    const dist = Math.min(30, Math.max(13, Math.max(4.9 / (half * aspect), 5.6 / half)));
    cam.setViewOffset(size.width, size.height, 0, size.height * 0.07, size.width, size.height);
    const ctl = controls as unknown as { target: Vector3; minDistance: number; maxDistance: number; update(): void } | null;
    const target = ctl?.target ?? new Vector3(0, 0.9, 0);
    const dir = cam.position.clone().sub(target).normalize();
    cam.position.copy(target).addScaledVector(dir, dist);
    cam.updateProjectionMatrix();
    if (ctl) {
      ctl.minDistance = dist * 0.6;
      ctl.maxDistance = dist * 1.2;
      ctl.update();
    }
  }, [camera, size, controls]);
  return null;
}

function Ghostlight() {
  useFrame((s) => {
    GHOST.opacity = 0.22 + 0.16 * (0.5 + 0.5 * Math.sin(s.clock.elapsedTime * 3));
  });
  return null;
}

function World({ stage, built, avatarSvg, flagColor }: { stage: number; built: { index: number } | null; avatarSvg: string; flagColor: string }) {
  const kit = useKit();
  const fx = useMemo(() => new Celebration(), []);
  useEffect(() => () => fx.dispose(), [fx]);
  const island = useRef<Group>(null);
  const squash = useRef(-10);
  const cheer = useRef(-10);
  const clock = useThree((s) => s.clock);

  const onLand = useMemo(
    () => (anchor: [number, number, number]) => {
      fx.burst(anchor, stage >= PARTS.length);
      sfx.thud();
      squash.current = clock.elapsedTime;
      cheer.current = clock.elapsedTime + 0.1;
    },
    [fx, clock, stage],
  );

  useFrame((s, dt) => {
    const t = s.clock.elapsedTime;
    fx.update(Math.min(dt, 0.05), t);
    if (cheer.current > 1e8) cheer.current = t;
    const g = island.current;
    if (!g) return;
    const k = (t - squash.current) / 0.35;
    const sq = k >= 0 && k <= 1 ? Math.sin(k * Math.PI) * 0.035 : 0;
    g.position.y = Math.sin(t * 0.7) * 0.08;
    g.rotation.y = Math.sin(t * 0.15) * 0.05;
    g.scale.set(1 + sq, 1 - sq, 1 + sq);
  });

  return (
    <>
      <group ref={island}>
        <Island />
        {PARTS.map((p, i) =>
          i < stage ? (
            <Part key={`${i}-real`} def={p} kit={kit} color={flagColor} ghost={false} building={built?.index === i} onLand={onLand} />
          ) : i === stage ? (
            <Part key={`${i}-ghost`} def={p} kit={kit} color={flagColor} ghost building={false} onLand={onLand} />
          ) : null,
        )}
        <AvatarSprite svg={avatarSvg} cheer={cheer} />
      </group>
      <primitive object={fx.dust.mesh} />
      <primitive object={fx.sparkle.mesh} />
      <primitive object={fx.confetti.mesh} />
    </>
  );
}

export default function HouseScene(props: { stage: number; built: { index: number } | null; avatarSvg: string; flagColor: string }) {
  return (
    <div className="house-canvas">
      <Canvas
        shadows
        dpr={[1, 1.75]}
        gl={{ antialias: true, toneMapping: NeutralToneMapping }}
        camera={{ fov: 36, position: [3.2, 5.4, 13.5], near: 0.1, far: 200 }}
      >
        <Sky />
        <EnvMap />
        <Ghostlight />
        <CameraFit />
        <hemisphereLight args={['#d6ecff', '#7da05a', 1.1]} />
        <directionalLight
          castShadow
          position={[6, 11, 7]}
          intensity={2.3}
          color="#fff4e0"
          shadow-mapSize={[1024, 1024]}
          shadow-camera-left={-7}
          shadow-camera-right={7}
          shadow-camera-top={7}
          shadow-camera-bottom={-7}
          shadow-camera-near={1}
          shadow-camera-far={30}
          shadow-bias={-0.0005}
          shadow-normalBias={0.03}
        />
        <Clouds />
        <World {...props} />
        <OrbitControls
          makeDefault
          target={[0, 0.9, 0]}
          enablePan={false}
          enableDamping
          dampingFactor={0.08}
          minPolarAngle={0.55}
          maxPolarAngle={1.42}
          minAzimuthAngle={-1.2}
          maxAzimuthAngle={1.2}
          rotateSpeed={0.7}
        />
      </Canvas>
    </div>
  );
}

