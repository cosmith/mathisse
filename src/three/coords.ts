import { Vector3, type Camera } from 'three';

const _v = new Vector3();
const _dir = new Vector3();

/** Unproject a viewport pixel onto the z = 0 plane. */
export function pxToWorld(camera: Camera, w: number, h: number, x: number, y: number, out: Vector3) {
  _v.set((x / w) * 2 - 1, -(y / h) * 2 + 1, 0.5).unproject(camera);
  _dir.copy(_v).sub(camera.position).normalize();
  const t = -camera.position.z / _dir.z;
  return out.copy(camera.position).addScaledVector(_dir, t);
}
