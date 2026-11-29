import {
  AdditiveBlending,
  Color,
  DynamicDrawUsage,
  Euler,
  InstancedBufferAttribute,
  InstancedMesh,
  Matrix4,
  NormalBlending,
  PlaneGeometry,
  Quaternion,
  Vector3,
  type BufferGeometry,
  type Material,
  type Object3D,
  type Texture,
} from 'three';
import { shader } from './glsl';
import { coinTextTexture } from './textures';

/**
 * Instanced particle pools. One draw call per pool, dead particles are compacted
 * away so the GPU only draws the live ones.
 */

export interface PoolSpec {
  max: number;
  /** 'sprite' = textured quad (additive or normal blending), 'mesh' = lit 3D chunk. */
  kind: 'sprite' | 'mesh';
  geometry?: BufferGeometry;
  material?: Material;
  texture?: Texture;
  additive?: boolean;
  /** Units / s², positive pulls down. */
  gravity?: number;
  /** Fraction of the velocity kept after one second. */
  drag?: number;
  /** Scale over life. */
  curve?: 'shrink' | 'grow' | 'puff' | 'pop' | 'flat';
  /** Sprites only: fade alpha over life. */
  fade?: boolean;
  /** Sideways flutter (confetti, snow). */
  flutter?: number;
  /** Sprites keep their orientation (text). */
  upright?: boolean;
  renderOrder?: number;
}

export interface Emit {
  x: number;
  y: number;
  z?: number;
  vx?: number;
  vy?: number;
  vz?: number;
  life: number;
  size: number;
  color?: Color | number | string;
  /** Spin speed (rad/s). Random axis for meshes, z axis for sprites. */
  spin?: number;
  alpha?: number;
}

const SPRITE_VERT = /* glsl */ `
attribute float aAlpha;
varying vec2 vUv;
varying vec3 vColor;
varying float vAlpha;
void main(){
  vUv = uv;
  vColor = instanceColor;
  vAlpha = aAlpha;
  vec4 mvPosition = modelViewMatrix * instanceMatrix * vec4(position, 1.0);
  gl_Position = projectionMatrix * mvPosition;
  FOG_VERTEX
}`;

const SPRITE_FRAG = /* glsl */ `
uniform sampler2D map;
varying vec2 vUv;
varying vec3 vColor;
varying float vAlpha;
void main(){
  vec4 t = texture2D(map, vUv);
  gl_FragColor = vec4(vColor * t.rgb, t.a * vAlpha);
  if (gl_FragColor.a < 0.003) discard;
  FINISH
}`;

const _m = new Matrix4();
const _q = new Quaternion();
const _e = new Euler();
const _p = new Vector3();
const _s = new Vector3();
const _c = new Color();

export class Pool {
  mesh: InstancedMesh;
  private n = 0;
  private spec: Required<Pick<PoolSpec, 'gravity' | 'drag' | 'curve' | 'fade' | 'flutter'>> & PoolSpec;
  private pos: Float32Array;
  private vel: Float32Array;
  private rot: Float32Array;
  private spin: Float32Array;
  private axis: Float32Array;
  private life: Float32Array;
  private max: Float32Array;
  private size: Float32Array;
  private col: Float32Array;
  private a0: Float32Array;
  private alpha?: InstancedBufferAttribute;

  constructor(spec: PoolSpec) {
    this.spec = { gravity: 0, drag: 1, curve: 'shrink', fade: true, flutter: 0, ...spec };
    const N = spec.max;
    let material: Material;
    let geometry: BufferGeometry;
    if (spec.kind === 'sprite') {
      geometry = spec.geometry ?? new PlaneGeometry(1, 1);
      material = shader({
        vertex: SPRITE_VERT,
        fragment: SPRITE_FRAG,
        uniforms: { map: { value: spec.texture } },
        transparent: true,
        depthWrite: false,
        blending: spec.additive ? AdditiveBlending : NormalBlending,
        useFog: false,
      });
      this.alpha = new InstancedBufferAttribute(new Float32Array(N), 1);
      this.alpha.setUsage(DynamicDrawUsage);
      geometry.setAttribute('aAlpha', this.alpha);
    } else {
      geometry = spec.geometry!;
      material = spec.material!;
    }
    this.mesh = new InstancedMesh(geometry, material, N);
    this.mesh.instanceMatrix.setUsage(DynamicDrawUsage);
    this.mesh.instanceColor = new InstancedBufferAttribute(new Float32Array(N * 3), 3);
    this.mesh.instanceColor.setUsage(DynamicDrawUsage);
    this.mesh.count = 0;
    this.mesh.frustumCulled = false;
    this.mesh.renderOrder = spec.renderOrder ?? (spec.kind === 'sprite' ? 20 : 6);
    this.pos = new Float32Array(N * 3);
    this.vel = new Float32Array(N * 3);
    this.rot = new Float32Array(N * 3);
    this.spin = new Float32Array(N);
    this.axis = new Float32Array(N * 3);
    this.life = new Float32Array(N);
    this.max = new Float32Array(N);
    this.size = new Float32Array(N);
    this.col = new Float32Array(N * 3);
    this.a0 = new Float32Array(N);
  }

  emit(e: Emit) {
    let i = this.n;
    if (i >= this.spec.max) {
      // Recycle the oldest-looking slot.
      i = Math.floor(Math.random() * this.spec.max);
    } else this.n++;
    const i3 = i * 3;
    this.pos[i3] = e.x;
    this.pos[i3 + 1] = e.y;
    this.pos[i3 + 2] = e.z ?? 0;
    this.vel[i3] = e.vx ?? 0;
    this.vel[i3 + 1] = e.vy ?? 0;
    this.vel[i3 + 2] = e.vz ?? 0;
    this.rot[i3] = Math.random() * 6.28;
    this.rot[i3 + 1] = Math.random() * 6.28;
    this.rot[i3 + 2] = this.spec.upright ? 0 : Math.random() * 6.28;
    this.axis[i3] = Math.random() - 0.5;
    this.axis[i3 + 1] = Math.random() - 0.5;
    this.axis[i3 + 2] = Math.random() - 0.5;
    this.spin[i] = e.spin ?? 0;
    this.life[i] = 0;
    this.max[i] = e.life;
    this.size[i] = e.size;
    _c.set((e.color as Color) ?? 0xffffff);
    this.col[i3] = _c.r;
    this.col[i3 + 1] = _c.g;
    this.col[i3 + 2] = _c.b;
    this.a0[i] = e.alpha ?? 1;
  }

  update(dt: number, t: number) {
    const { gravity, drag, curve, fade, flutter, kind } = this.spec;
    const damp = Math.pow(drag, dt);
    const mesh = this.mesh;
    const colors = mesh.instanceColor!;
    let n = 0;
    for (let i = 0; i < this.n; i++) {
      const l = (this.life[i] += dt);
      const lm = this.max[i];
      if (l >= lm) continue;
      // compact: move particle i into slot n
      if (n !== i) this.move(i, n);
      const j = n++;
      const j3 = j * 3;
      this.vel[j3 + 1] -= gravity * dt;
      this.vel[j3] *= damp;
      this.vel[j3 + 1] *= damp;
      this.vel[j3 + 2] *= damp;
      this.pos[j3] += this.vel[j3] * dt + (flutter ? Math.sin(t * 5 + j * 1.7) * flutter * dt : 0);
      this.pos[j3 + 1] += this.vel[j3 + 1] * dt;
      this.pos[j3 + 2] += this.vel[j3 + 2] * dt;
      const k = l / lm;
      let s = this.size[j];
      if (curve === 'shrink') s *= 1 - k * k;
      else if (curve === 'grow') s *= 0.2 + k * 0.8;
      else if (curve === 'puff') s *= 0.4 + Math.sqrt(k) * 0.9;
      else if (curve === 'pop') s *= k < 0.15 ? k / 0.15 : 1 - ((k - 0.15) / 0.85) ** 2;
      const sp = this.spin[j] * dt;
      if (kind === 'mesh') {
        this.rot[j3] += sp * this.axis[j3] * 2;
        this.rot[j3 + 1] += sp * this.axis[j3 + 1] * 2;
        this.rot[j3 + 2] += sp * this.axis[j3 + 2] * 2;
        _e.set(this.rot[j3], this.rot[j3 + 1], this.rot[j3 + 2]);
      } else {
        this.rot[j3 + 2] += sp;
        _e.set(0, 0, this.rot[j3 + 2]);
      }
      _q.setFromEuler(_e);
      _p.set(this.pos[j3], this.pos[j3 + 1], this.pos[j3 + 2]);
      _s.set(s, s, s);
      _m.compose(_p, _q, _s);
      mesh.setMatrixAt(j, _m);
      colors.setXYZ(j, this.col[j3], this.col[j3 + 1], this.col[j3 + 2]);
      if (this.alpha) this.alpha.setX(j, this.a0[j] * (fade ? (curve === 'grow' ? 1 - k : Math.min(1, (1 - k) * 1.6)) : 1));
    }
    this.n = n;
    mesh.count = n;
    if (n) {
      mesh.instanceMatrix.needsUpdate = true;
      colors.needsUpdate = true;
      if (this.alpha) this.alpha.needsUpdate = true;
    }
  }

  private move(from: number, to: number) {
    const f3 = from * 3;
    const t3 = to * 3;
    for (let k = 0; k < 3; k++) {
      this.pos[t3 + k] = this.pos[f3 + k];
      this.vel[t3 + k] = this.vel[f3 + k];
      this.rot[t3 + k] = this.rot[f3 + k];
      this.axis[t3 + k] = this.axis[f3 + k];
      this.col[t3 + k] = this.col[f3 + k];
    }
    this.spin[to] = this.spin[from];
    this.life[to] = this.life[from];
    this.max[to] = this.max[from];
    this.size[to] = this.size[from];
    this.a0[to] = this.a0[from];
  }

  dispose() {
    this.mesh.geometry.dispose();
    (this.mesh.material as Material).dispose();
    this.mesh.dispose();
  }
}

export type PoolMap = Record<string, Pool>;

/** The particle pools of a world plus the floating "+1" text, which every world has. */
export class Fx {
  pools: PoolMap = {};
  constructor(specs: Record<string, PoolSpec>) {
    for (const [k, s] of Object.entries(specs)) this.pools[k] = new Pool(s);
    this.pools.text = new Pool({
      kind: 'sprite',
      max: 8,
      geometry: new PlaneGeometry(1, 0.375),
      texture: coinTextTexture(),
      curve: 'flat',
      fade: true,
      drag: 0.5,
      upright: true,
      renderOrder: 30,
    });
  }
  emit(pool: string, e: Emit) {
    this.pools[pool]?.emit(e);
  }
  coin(x: number, y: number, r: number) {
    this.pools.text.emit({ x, y, z: r, vy: r * 1.6, life: 1.1, size: r * 1.9 });
  }
  update(dt: number, t: number) {
    for (const p of Object.values(this.pools)) p.update(dt, t);
  }
  attach(parent: Object3D) {
    for (const p of Object.values(this.pools)) parent.add(p.mesh);
  }
  dispose() {
    for (const p of Object.values(this.pools)) {
      p.mesh.removeFromParent();
      p.dispose();
    }
  }
}

/** Random helpers used by the burst recipes. */
export const rand = (a: number, b: number) => a + Math.random() * (b - a);
export function radial(speed: number) {
  const a = Math.random() * Math.PI * 2;
  const s = speed * (0.4 + Math.random() * 0.6);
  return { vx: Math.cos(a) * s, vy: Math.sin(a) * s, vz: rand(-0.3, 0.3) * s };
}
