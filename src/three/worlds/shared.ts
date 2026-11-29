import { BufferGeometry, Vector3 } from 'three';
import { mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

/** Small seeded 3D gradient noise for shaping geometry on the CPU. */
function makeNoise(seed: number) {
  const perm = new Uint8Array(512);
  const p = new Uint8Array(256);
  for (let i = 0; i < 256; i++) p[i] = i;
  let s = seed * 9301 + 49297;
  for (let i = 255; i > 0; i--) {
    s = (s * 9301 + 49297) % 233280;
    const j = Math.floor((s / 233280) * (i + 1));
    [p[i], p[j]] = [p[j], p[i]];
  }
  for (let i = 0; i < 512; i++) perm[i] = p[i & 255];
  const fade = (t: number) => t * t * t * (t * (t * 6 - 15) + 10);
  const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
  const grad = (h: number, x: number, y: number, z: number) => {
    const u = h < 8 ? x : y;
    const v = h < 4 ? y : h === 12 || h === 14 ? x : z;
    return ((h & 1) === 0 ? u : -u) + ((h & 2) === 0 ? v : -v);
  };
  return (x: number, y: number, z: number) => {
    const X = Math.floor(x) & 255;
    const Y = Math.floor(y) & 255;
    const Z = Math.floor(z) & 255;
    x -= Math.floor(x);
    y -= Math.floor(y);
    z -= Math.floor(z);
    const u = fade(x);
    const v = fade(y);
    const w = fade(z);
    const A = perm[X] + Y;
    const AA = perm[A] + Z;
    const AB = perm[A + 1] + Z;
    const B = perm[X + 1] + Y;
    const BA = perm[B] + Z;
    const BB = perm[B + 1] + Z;
    return lerp(
      lerp(lerp(grad(perm[AA] & 15, x, y, z), grad(perm[BA] & 15, x - 1, y, z), u), lerp(grad(perm[AB] & 15, x, y - 1, z), grad(perm[BB] & 15, x - 1, y - 1, z), u), v),
      lerp(
        lerp(grad(perm[AA + 1] & 15, x, y, z - 1), grad(perm[BA + 1] & 15, x - 1, y, z - 1), u),
        lerp(grad(perm[AB + 1] & 15, x, y - 1, z - 1), grad(perm[BB + 1] & 15, x - 1, y - 1, z - 1), u),
        v,
      ),
      w,
    );
  };
}

/**
 * Push vertices along their direction from the center by fractal noise.
 * Works on indexed geometry so the surface stays closed; call computeVertexNormals after.
 */
export function displace(geo: BufferGeometry, seed: number, amount: number, freq: number, craters = 0) {
  const g = mergeVertices(geo.deleteAttribute('normal').deleteAttribute('uv'));
  geo.dispose();
  const n = makeNoise(seed);
  const pos = g.attributes.position;
  const v = new Vector3();
  const cr: { c: Vector3; r: number }[] = [];
  let s = seed;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  for (let i = 0; i < craters; i++) {
    cr.push({ c: new Vector3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).normalize(), r: 0.25 + rnd() * 0.35 });
  }
  for (let i = 0; i < pos.count; i++) {
    v.fromBufferAttribute(pos, i);
    const len = v.length();
    const d = v.clone().normalize();
    let h = 0;
    let a = 1;
    let f = freq;
    for (let o = 0; o < 4; o++) {
      h += n(d.x * f, d.y * f, d.z * f) * a;
      a *= 0.5;
      f *= 2;
    }
    let crater = 0;
    for (const c of cr) {
      const dist = d.distanceTo(c.c);
      if (dist < c.r) {
        const k = dist / c.r;
        crater += (k * k - 1) * 0.18 + (k > 0.8 ? (k - 0.8) * 0.4 : 0);
      }
    }
    v.copy(d).multiplyScalar(len * (1 + h * amount + crater * c_(craters)));
    pos.setXYZ(i, v.x, v.y, v.z);
  }
  g.computeVertexNormals();
  return g;
}
const c_ = (n: number) => (n ? 1 : 0);

/** Faceted (flat-shaded) copy of a geometry. */
export function facet(geo: BufferGeometry) {
  if (!geo.index) {
    geo.computeVertexNormals();
    return geo;
  }
  const g = geo.toNonIndexed();
  geo.dispose();
  g.computeVertexNormals();
  return g;
}
