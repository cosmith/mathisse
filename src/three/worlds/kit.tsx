import { useFrame } from '@react-three/fiber';
import { useMemo, useRef } from 'react';
import { AdditiveBlending, BufferGeometry, Color, Float32BufferAttribute, Mesh, MeshBasicMaterial, PlaneGeometry, Points, type ColorRepresentation } from 'three';
import { rng, useDispose } from '../common';
import { shader } from '../glsl';
import { glowTexture } from '../textures';

/** GPU-animated drifting points: plankton, embers, snow. No per-frame CPU work. */
export function DriftPoints({
  count,
  color,
  size,
  box,
  speed,
  additive = true,
  seed = 1,
}: {
  count: number;
  color: string;
  size: number;
  box: [number, number, number, number, number, number];
  speed: [number, number];
  additive?: boolean;
  seed?: number;
}) {
  const { geo, mat } = useMemo(() => {
    const r = rng(seed);
    const pos = new Float32Array(count * 3);
    const rnd = new Float32Array(count);
    const [x0, x1, y0, y1, z0, z1] = box;
    for (let i = 0; i < count; i++) {
      pos[i * 3] = x0 + r() * (x1 - x0);
      pos[i * 3 + 1] = y0 + r() * (y1 - y0);
      pos[i * 3 + 2] = z0 + r() * (z1 - z0);
      rnd[i] = r();
    }
    const geo = new BufferGeometry();
    geo.setAttribute('position', new Float32BufferAttribute(pos, 3));
    geo.setAttribute('aRnd', new Float32BufferAttribute(rnd, 1));
    const mat = shader({
      vertex: /* glsl */ `
        uniform float uTime; uniform float uSize; uniform vec2 uSpeed; uniform vec2 uY; uniform float uPR;
        attribute float aRnd;
        varying float vA;
        void main(){
          vec3 p = position;
          float h = uY.y - uY.x;
          p.y = uY.x + mod(p.y - uY.x + uTime*uSpeed.y*(0.6+aRnd*0.8), h);
          p.x += sin(uTime*0.6 + aRnd*30.0)*0.4 + uTime*uSpeed.x;
          vec4 mvPosition = modelViewMatrix * vec4(p, 1.0);
          gl_Position = projectionMatrix * mvPosition;
          gl_PointSize = uSize * uPR * (0.5 + aRnd) * (20.0 / -mvPosition.z);
          float edge = smoothstep(0.0, 0.08, (p.y-uY.x)/h) * smoothstep(1.0, 0.85, (p.y-uY.x)/h);
          vA = (0.4 + 0.6*fract(aRnd*7.3)) * edge;
          FOG_VERTEX
        }`,
      fragment: /* glsl */ `
        uniform vec3 uColor;
        varying float vA;
        void main(){
          float d = length(gl_PointCoord - 0.5);
          float a = smoothstep(0.5, 0.0, d) * vA;
          gl_FragColor = vec4(uColor, a);
          FINISH
        }`,
      useFog: !additive,
      transparent: true,
      depthWrite: false,
      ...(additive ? { blending: AdditiveBlending } : {}),
      uniforms: {
        uTime: { value: 0 },
        uSize: { value: size },
        uSpeed: { value: speed },
        uY: { value: [y0, y1] },
        uColor: { value: new Color(color) },
        uPR: { value: Math.min(window.devicePixelRatio || 1, 2) },
      },
    });
    return { geo, mat };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  useDispose(geo, mat);
  const ref = useRef<Points>(null);
  useFrame((s) => (mat.uniforms.uTime.value = s.clock.elapsedTime));
  return <points ref={ref} geometry={geo} material={mat} frustumCulled={false} renderOrder={5} />;
}


const glowGeo = new PlaneGeometry(1, 1);

/** Additive soft glow quad. Use color values above 1 for bloom. */
export function Glow({
  color,
  intensity = 1,
  size = 1,
  position,
  renderOrder = 0,
  fog = false,
  pulse = 0,
}: {
  color: ColorRepresentation;
  intensity?: number;
  size?: number;
  position?: [number, number, number];
  renderOrder?: number;
  fog?: boolean;
  pulse?: number;
}) {
  const mat = useMemo(
    () =>
      new MeshBasicMaterial({
        map: glowTexture(),
        color: new Color(color).multiplyScalar(intensity),
        transparent: true,
        depthWrite: false,
        blending: AdditiveBlending,
        fog,
      }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [],
  );
  useDispose(mat);
  const ref = useRef<Mesh>(null);
  useFrame((s) => {
    if (pulse && ref.current) ref.current.scale.setScalar(size * (1 + Math.sin(s.clock.elapsedTime * 2.1) * pulse));
  });
  return <mesh ref={ref} geometry={glowGeo} material={mat} position={position} scale={size} renderOrder={renderOrder} />;
}
