"""Looks for 3D mistakes in a screen: things going through each other, and surfaces lying exactly
on top of each other (they flicker on a phone).

  godot --path native ... -- --seed=kid --house=34 --tour='house@1!meshes=/tmp/m.json'
  python3 tools/check_overlaps.py /tmp/m.json [min depth, default 0.03]

A "thing" is a group of meshes made together: a direct child node of an island part or of the
scenery (a tree, a hen, the windmill...). Contacts with the ground are expected and not reported.
"""
import base64
import json
import sys
from collections import defaultdict

import numpy as np
import trimesh

SKIP = ("Contact", "Shadow", "Tufts", "Env/", "Sky")
GROUND = ("Top", "Under", "Ground")


def load(path):
    out = []
    for m in json.load(open(path)):
        if m["fx"] or any(s in m["path"] for s in SKIP):
            continue
        t = np.frombuffer(base64.b64decode(m["tris"]), np.float32).reshape(-1, 3, 3).astype(float)
        area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
        t = t[area > 1e-9]
        if len(t):
            out.append({"path": m["path"], "mat": m["mat"], "t": t, "lo": t.min((0, 1)), "hi": t.max((0, 1))})
    return out


def thing(path):
    p = path.split("/")
    for i, x in enumerate(p):
        if x.startswith("Part") or x in ("Lobby", "Scenery"):
            if len(p) > i + 2:
                return "/".join(p[i:i + 2])
            return p[i] + "/" + ("base" if x.startswith("Part") else p[-1])
    return "/".join(p[:3])


def z_fights(ms):
    """Pairs of coplanar, overlapping, same-facing triangles of different materials."""
    rows = []
    for k, m in enumerate(ms):
        t = m["t"]
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        a = np.linalg.norm(n, axis=1)
        keep = (a > 4e-4) & (n[:, 1] < 0.9 * a)  # (clockwise faces: this normal points inwards)
        n = n[keep] / a[keep, None]
        for tri, nn, aa in zip(t[keep], n, a[keep]):
            rows.append((k, nn, float(nn @ tri[0]), tri, aa))
    buckets = defaultdict(list)
    for i, (k, n, d, tri, a) in enumerate(rows):
        buckets[tuple(np.round(n * 20).astype(int)) + (round(d / 0.004),)].append(i)
    found = {}
    for key, ids in buckets.items():
        ids = ids + buckets.get(key[:3] + (key[3] + 1,), [])
        if len(ids) > 1500:
            ids = ids[:1500]
        for x in range(len(ids)):
            kx, nx, dx, tx, ax = rows[ids[x]]
            for y in range(x + 1, len(ids)):
                ky, ny, dy, ty, ay = rows[ids[y]]
                if kx == ky or ms[kx]["mat"] == ms[ky]["mat"] or nx @ ny < 0.9995:
                    continue
                if np.abs((ty - tx[0]) @ nx).max() > 0.0025:
                    continue
                u = tx[1] - tx[0]; u /= np.linalg.norm(u); v = np.cross(nx, u)
                A = np.c_[tx @ u, tx @ v]; B = np.c_[ty @ u, ty @ v]
                s = sat(A, B)
                if s > 0.02:
                    pr = tuple(sorted((ms[kx]["path"], ms[ky]["path"])))
                    found[pr] = max(found.get(pr, (0,)), (s, np.round(tx.mean(0), 2).tolist(), np.round(nx, 1).tolist()))
    return found


def sat(A, B):
    """Overlap depth of two 2D triangles (0 when they are apart)."""
    best = 9.0
    for P in (A, B):
        for i in range(3):
            e = P[(i + 1) % 3] - P[i]
            ln = np.hypot(*e)
            if ln < 1e-6:
                continue
            ax = np.array([-e[1], e[0]]) / ln
            a, b = A @ ax, B @ ax
            best = min(best, min(a.max(), b.max()) - max(a.min(), b.min()))
            if best <= 0:
                return 0.0
    return best


def crossings(ms, depth):
    meshes = {}

    def mesh(i):
        if i not in meshes:
            t = ms[i]["t"]
            tm = trimesh.Trimesh(t.reshape(-1, 3), np.arange(len(t) * 3).reshape(-1, 3), process=True)
            tm.merge_vertices(merge_norm=True, merge_tex=True)
            meshes[i] = tm
        return meshes[i]

    worst = {}
    n = len(ms)
    lo = np.array([m["lo"] for m in ms]); hi = np.array([m["hi"] for m in ms])
    names = [thing(m["path"]) for m in ms]
    for i in range(n):
        if ms[i]["path"].split("/")[-1] in GROUND:
            continue
        near = np.where(np.all(hi - depth > lo[i], 1) & np.all(lo + depth < hi[i], 1))[0]
        for j in near:
            if names[i] == names[j] or ms[j]["path"].split("/")[-1] in GROUND:
                continue
            v = mesh(i).vertices
            v = v[np.all(v > lo[j], 1) & np.all(v < hi[j], 1)]
            if not len(v):
                continue
            if len(v) > 150:
                v = v[:: len(v) // 150]
            sd = trimesh.proximity.signed_distance(mesh(j), v)
            k = int(np.argmax(sd))
            if sd[k] > depth:
                pr = tuple(sorted((names[i], names[j])))
                if sd[k] > worst.get(pr, (0,))[0]:
                    worst[pr] = (float(sd[k]), ms[i]["path"].split("/")[-1], ms[j]["path"].split("/")[-1], np.round(v[k], 2).tolist())
    return worst


if __name__ == "__main__":
    ms = load(sys.argv[1])
    depth = float(sys.argv[2]) if len(sys.argv) > 2 else 0.03
    zf = z_fights(ms)
    print(f"{len(ms)} meshes. Flickering surfaces: {len(zf)}")
    for (a, b), s in sorted(zf.items(), key=lambda x: -x[1][0])[:60]:
        print(f"  {s[0]:.2f}  {a}  |  {b}   at {s[1]} facing {s[2]}")
    cr = crossings(ms, depth)
    print(f"Things going through each other: {len(cr)}")
    for (a, b), (d, x, y, p) in sorted(cr.items(), key=lambda x: -x[1][0])[:80]:
        print(f"  {d:.2f}  {a} | {b}   at {p}")
