class_name Gfx
## 3D toolkit: materials and procedural meshes used to model everything in code (avatar,
## shop items, worlds, house). Units: about 1 = the avatar's height.

static var _mats := {}


## Soft "vinyl toy" material: a little gloss and a rim light so shapes read well on any background.
static func mat(color, rough := 0.5, metal := 0.0, rim := 0.25) -> StandardMaterial3D:
	var c: Color = color if color is Color else Color(color)
	var key := "%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, rim]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	# Soft "wrap" lighting: toys look rounder and friendlier than with plain Lambert.
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	if metal > 0.5:
		m.metallic_specular = 0.8
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.6
	if c.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


static func glow(color, energy := 2.0) -> StandardMaterial3D:
	var c: Color = color if color is Color else Color(color)
	var key := "glow|%s|%.2f" % [c.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	if c.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


static func unshaded(color, additive := false) -> StandardMaterial3D:
	var c: Color = color if color is Color else Color(color)
	var key := "flat|%s|%s" % [c.to_html(), additive]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 0.999 or additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
	m.disable_receive_shadows = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m


## Glass / crystal look.
static func glass(color, alpha := 0.45) -> StandardMaterial3D:
	var c: Color = color if color is Color else Color(color)
	var key := "glass|%s|%.2f" % [c.to_html(), alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.1
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 1.0
	m.rim_tint = 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.25
	_mats[key] = m
	return m


static func _mi(mesh: Mesh, m: Material, pos := Vector3.ZERO, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot
	return mi


static var _meshes := {}


static func _cached(key: String, make: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = make.call()
	return _meshes[key]


static func sphere(parent: Node3D, r: float, m: Material, pos := Vector3.ZERO, scl := Vector3.ONE, rot := Vector3.ZERO, seg := 32) -> MeshInstance3D:
	var mesh := _cached("s%d" % seg, func():
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = seg
		s.rings = seg / 2
		return s)
	var mi := _mi(mesh, m, pos, scl * r, rot)
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, seg := 32) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = h
	mesh.radial_segments = seg
	mesh.rings = 1
	var mi := _mi(mesh, m, pos, Vector3.ONE, rot)
	parent.add_child(mi)
	return mi


static func cone(parent: Node3D, r: float, h: float, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, seg := 32) -> MeshInstance3D:
	return cyl(parent, 0.0, r, h, m, pos, rot, seg)


static func box(parent: Node3D, size: Vector3, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := _cached("box", func():
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		return b)
	var mi := _mi(mesh, m, pos, size, rot)
	parent.add_child(mi)
	return mi


## Box with rounded edges and flat faces, for soft toy shapes. round: 0 = sharp, 1 = as round as
## the thinnest side allows (a plank with round = 1 has half-round edges).
static func rbox(parent: Node3D, size: Vector3, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, round := 0.25) -> MeshInstance3D:
	var r := clampf(round, 0.02, 1.0) * minf(size.x, minf(size.y, size.z)) * 0.5
	var key := "rbox|%s|%.4f" % [size, r]
	var mesh := _cached(key, func(): return _rounded_box_mesh(size, r))
	var mi := _mi(mesh, m, pos, Vector3.ONE, rot)
	parent.add_child(mi)
	return mi


static func _rounded_box_mesh(size: Vector3, r: float) -> ArrayMesh:
	# Each face is a small grid, dense in the corners. A point of the plain box is pulled onto a
	# sphere of radius r around the nearest point of the inner box.
	const K := 3
	var h := size / 2.0
	var core := h - Vector3.ONE * r
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for face in 6:
		var ax := face / 2
		var sg := 1.0 if face % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var base := verts.size()
		var n := 2 * (K + 1)
		for i in n:
			for j in n:
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = _edge_pos(i, K, h[u], r)
				p[v] = _edge_pos(j, K, h[v], r)
				var c := p.clamp(-core, core)
				var d := (p - c).normalized()
				verts.append(c + d * r)
				norms.append(d)
		for i in n - 1:
			for j in n - 1:
				var a := base + i * n + j
				var q := [a, a + 1, a + n, a + 1, a + n + 1, a + n] if sg > 0 else [a, a + n, a + 1, a + 1, a + n, a + n + 1]
				idx.append_array(PackedInt32Array(q))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


static func _edge_pos(i: int, k: int, h: float, r: float) -> float:
	if i <= k:
		return -h + r * (1.0 - tan(PI / 4.0 * (1.0 - float(i) / k)))
	return h - r * (1.0 - tan(PI / 4.0 * float(i - k - 1) / k))


static func capsule(parent: Node3D, r: float, h: float, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = r
	mesh.height = maxf(h, r * 2.0)
	mesh.radial_segments = 24
	mesh.rings = 8
	var mi := _mi(mesh, m, pos, Vector3.ONE, rot)
	parent.add_child(mi)
	return mi


## Round bar between two points.
static func rod(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material, seg := 10, r_end := -1.0) -> MeshInstance3D:
	var d := b - a
	var mi := cyl(parent, r_end if r_end >= 0.0 else r, r, d.length(), m, (a + b) / 2.0, Vector3.ZERO, seg)
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


## Outline of a door or window with a round top, standing on y = 0.
static func arch_pts(w: float, h: float, n := 14) -> PackedVector2Array:
	var r := w / 2.0
	var out := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
	for i in n + 1:
		var a := PI * i / n
		out.append(Vector2(cos(a) * r, h - r + sin(a) * r))
	return out


static func torus(parent: Node3D, r_in: float, r_out: float, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = r_in
	mesh.outer_radius = r_out
	mesh.rings = 32
	mesh.ring_segments = 16
	var mi := _mi(mesh, m, pos, scl, rot)
	parent.add_child(mi)
	return mi


static func prism(parent: Node3D, size: Vector3, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	var mi := _mi(mesh, m, pos, Vector3.ONE, rot)
	parent.add_child(mi)
	return mi


## Tube along a polyline (smoothed with Catmull-Rom): handles, strings, smiles, horns...
## radius can be a float or an Array of floats (one per point, for tapering).
static func tube(parent: Node3D, pts: Array, radius, m: Material, sides := 12, smooth := 6) -> MeshInstance3D:
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	var n := pts.size()
	for i in n - 1:
		var p0: Vector3 = pts[maxi(0, i - 1)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(n - 1, i + 2)]
		var r1: float = radius[i] if radius is Array else radius
		var r2: float = radius[i + 1] if radius is Array else radius
		for k in smooth:
			var t := float(k) / smooth
			var t2 := t * t
			var t3 := t2 * t
			path.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
			radii.append(lerpf(r1, r2, t))
	path.append(pts[n - 1])
	radii.append(radius[n - 1] if radius is Array else radius)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP
	var rings: Array = []
	for i in path.size():
		var tang := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if absf(tang.dot(up)) > 0.95:
			up = Vector3.RIGHT
		var side := tang.cross(up).normalized()
		var nrm := side.cross(tang).normalized()
		up = nrm
		var ring: Array = []
		for s in sides + 1:
			var a := TAU * s / sides
			var d := side * cos(a) + nrm * sin(a)
			ring.append([path[i] + d * radii[i], d])
		rings.append(ring)
	for i in path.size() - 1:
		for s in sides:
			var a0 = rings[i][s]
			var a1 = rings[i][s + 1]
			var b0 = rings[i + 1][s]
			var b1 = rings[i + 1][s + 1]
			for v in [a0, b0, a1, a1, b0, b1]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
	# Round caps.
	for end in [0, path.size() - 1]:
		var c: Vector3 = path[end]
		var dir := (path[1] - path[0]).normalized() * -1.0 if end == 0 else (path[end] - path[end - 1]).normalized()
		for s in sides:
			var v0 = rings[end][s]
			var v1 = rings[end][s + 1]
			var tip := c + dir * radii[end] * 0.6
			var tri := [v0, v1] if end != 0 else [v1, v0]
			st.set_normal(tri[0][1]); st.add_vertex(tri[0][0])
			st.set_normal(tri[1][1]); st.add_vertex(tri[1][0])
			st.set_normal(dir); st.add_vertex(tip)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	parent.add_child(mi)
	return mi


## Flat shape extruded from a 2D outline (wings, hearts, flags...). Outline in the XY plane.
static func slab(parent: Node3D, outline: PackedVector2Array, thickness: float, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mesh := _extrude(outline, thickness)
	var mi := _mi(mesh, m, pos, scl, rot)
	parent.add_child(mi)
	return mi


static func _extrude(outline: PackedVector2Array, th: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(outline)
	var h := th / 2.0
	for face in [1.0, -1.0]:
		for i in range(0, idx.size(), 3):
			var t: Array[Vector3] = []
			for k in 3:
				t.append(Vector3(outline[idx[i + k]].x, outline[idx[i + k]].y, h * face))
			_facing_tri(st, t[0], t[1], t[2], Vector3(0, 0, face))
	var n := outline.size()
	var ccw := _area(outline) > 0
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var e := (b - a).normalized()
		var nrm := Vector3(e.y, -e.x, 0) if ccw else Vector3(-e.y, e.x, 0)
		_facing_tri(st, Vector3(a.x, a.y, h), Vector3(a.x, a.y, -h), Vector3(b.x, b.y, h), nrm)
		_facing_tri(st, Vector3(b.x, b.y, h), Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), nrm)
	return st.commit()


## Adds a triangle seen from the side of its normal (Godot shows clockwise faces).
static func _facing_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var tri := [a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]
	for v in tri:
		st.set_normal(n)
		st.set_uv(Vector2(v.x, v.y))
		st.add_vertex(v)


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var j := (i + 1) % p.size()
		a += p[i].x * p[j].y - p[j].x * p[i].y
	return a / 2.0


## Outline helpers.
static func circle_pts(r: float, n := 24, c := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func heart_pts(s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		out.append(Vector2(x, y) * s / 16.0)
	return out


static func star_pts(r: float, inner := 0.45, n := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var a := PI / 2 + i * PI / n
		var rr := r if i % 2 == 0 else r * inner
		out.append(Vector2(cos(a), sin(a)) * rr)
	return out


## Smooth closed shape through control points (Catmull-Rom), for wings and leaves.
static func smooth_pts(ctrl: Array, per := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ctrl.size()
	for i in n:
		var p0: Vector2 = ctrl[(i - 1 + n) % n]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[(i + 1) % n]
		var p3: Vector2 = ctrl[(i + 2) % n]
		for k in per:
			var t := float(k) / per
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	return out


static func node(parent: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	n.scale = scl
	parent.add_child(n)
	return n


## Text floating in 3D (numbers on bubbles, labels).
static func text3d(parent: Node3D, text: String, size := 64, color := Color.WHITE, outline := Color("#1d2b4f"), pos := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font(700)
	l.font_size = size
	l.outline_size = maxi(8, size / 5)
	l.modulate = color
	l.outline_modulate = outline
	l.pixel_size = 0.004
	l.position = pos
	l.double_sided = false
	l.shaded = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(l)
	return l


## Egg-shaped body: a sphere whose lower half is a bit wider.
static func egg_mesh() -> Mesh:
	return _cached("egg", func():
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 48
		s.rings = 32
		var arr := s.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in v.size():
			var y := v[i].y
			var k := 1.0 + 0.16 * (0.5 - y) - 0.06 * pow(maxf(0.0, -y) * 2.0, 3.0)
			v[i] = Vector3(v[i].x * k, y, v[i].z * k)
			n[i] = Vector3(n[i].x / k, n[i].y + 0.08 * (n[i].x * n[i].x + n[i].z * n[i].z), n[i].z / k).normalized()
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am)


## Camera for the menus: the horizontal field of view is kept, so that portrait phones and
## tablets show the same width of the scene.
static func camera(parent: Node3D, fov_h: float, pos: Vector3, target: Vector3) -> Camera3D:
	var c := Camera3D.new()
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.fov = fov_h
	parent.add_child(c)
	c.look_at_from_position(pos, target)
	return c


## Solid of revolution around +Y from a profile of (radius, height) points, bottom to top
## (hats, cups, cones, bottles, domes). Smooth normals.
static func lathe(parent: Node3D, profile: Array, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE, segs := 40, smooth := 4) -> MeshInstance3D:
	var key := "lathe|%s|%d|%d" % [str(profile), segs, smooth]
	var mesh := _cached(key, func(): return _lathe_mesh(profile, segs, smooth))
	var mi := _mi(mesh, m, pos, scl, rot)
	parent.add_child(mi)
	return mi


static func _lathe_mesh(profile: Array, segs: int, smooth: int) -> ArrayMesh:
	# Catmull-Rom through the profile points for soft curves.
	var pts: Array[Vector2] = []
	var n := profile.size()
	for i in n - 1:
		var p0: Vector2 = profile[maxi(0, i - 1)]
		var p1: Vector2 = profile[i]
		var p2: Vector2 = profile[i + 1]
		var p3: Vector2 = profile[mini(n - 1, i + 2)]
		for k in smooth:
			var t := float(k) / smooth
			var t2 := t * t
			var t3 := t2 * t
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	pts.append(profile[n - 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		for s in segs:
			var t0 := TAU * s / segs
			var t1 := TAU * (s + 1) / segs
			var v00 := Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x)
			var v01 := Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x)
			var v10 := Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x)
			var v11 := Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x)
			# Clockwise seen from outside (Godot's front faces).
			for v in [v00, v01, v10, v01, v11, v10]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Puffy flat shape: an outline inflated like a cushion (stars, hearts, wings, leaves).
## The outline should be star-shaped around its centre.
static func puffy(parent: Node3D, outline: PackedVector2Array, thickness: float, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var key := "puffy|%s|%.3f" % [str(outline).hash(), thickness]
	var mesh := _cached(key, func(): return _puffy_mesh(outline, thickness))
	var mi := _mi(mesh, m, pos, scl, rot)
	parent.add_child(mi)
	return mi


static func _puffy_mesh(outline: PackedVector2Array, th: float) -> ArrayMesh:
	var c := Vector2.ZERO
	for p in outline:
		c += p
	c /= outline.size()
	var rings := [1.0, 0.93, 0.8, 0.6, 0.35, 0.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := outline.size()
	var h := th / 2.0
	for face in [1.0, -1.0]:
		for r in rings.size() - 1:
			var s0: float = rings[r]
			var s1: float = rings[r + 1]
			var z0: float = h * sqrt(maxf(0.0, 1.0 - s0 * s0)) * face + 0.0
			var z1: float = h * sqrt(maxf(0.0, 1.0 - s1 * s1)) * face
			# A thin rim so the edge is not razor sharp.
			z0 += 0.12 * h * face
			z1 += 0.12 * h * face
			for i in n:
				var a := outline[i]
				var b := outline[(i + 1) % n]
				var a0 := c + (a - c) * s0
				var b0 := c + (b - c) * s0
				var a1 := c + (a - c) * s1
				var b1 := c + (b - c) * s1
				var quad := [Vector3(a0.x, a0.y, z0), Vector3(a1.x, a1.y, z1), Vector3(b0.x, b0.y, z0), Vector3(b0.x, b0.y, z0), Vector3(a1.x, a1.y, z1), Vector3(b1.x, b1.y, z1)]
				var ccw := _area(outline) > 0
				if (face > 0) != ccw:
					quad = [quad[0], quad[2], quad[1], quad[3], quad[5], quad[4]]
				for v in quad:
					st.add_vertex(v)
	# Side band joining the two faces.
	var ccw2 := _area(outline) > 0
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var q := [Vector3(a.x, a.y, 0.12 * h), Vector3(a.x, a.y, -0.12 * h), Vector3(b.x, b.y, 0.12 * h), Vector3(b.x, b.y, 0.12 * h), Vector3(a.x, a.y, -0.12 * h), Vector3(b.x, b.y, -0.12 * h)]
		if not ccw2:
			q = [q[0], q[2], q[1], q[3], q[5], q[4]]
		for v in q:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
