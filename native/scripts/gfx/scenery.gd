class_name Scenery
## Shared scenery pieces: grassy floating islands, trees, flowers, clouds, rocks.

static func rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r


## Floating island: a flat lawn (y = 0) with a soft lip hanging over the edge, tufts of grass, and
## a lumpy earthy underside. radius in world units. avoid: places kept free of tufts, as
## Vector3(x, z, radius). moon: dusty ground without grass.
static func island(parent: Node3D, radius: float, pos := Vector3.ZERO, seed_v := 1, grass := Color("#7bd85c"), avoid: Array = [], moon := false) -> Node3D:
	var n := Gfx.node(parent, pos)
	var top := MeshInstance3D.new()
	top.name = "Top"
	top.mesh = _top_mesh(radius, seed_v, moon)
	top.material_override = moon_ground(grass) if moon else Surf.grass(grass)
	n.add_child(top)
	var depth := radius * 1.05
	var under := MeshInstance3D.new()
	under.name = "Under"
	under.mesh = _under_mesh(radius, seed_v)
	under.material_override = Surf.earth(grass.darkened(0.25) if moon else Color("#c07f50"), depth)
	n.add_child(under)
	if not moon:
		tufts(n, radius * 0.95, int(radius * radius * 26), seed_v, grass, avoid)
	return n


static func _top_mesh(radius: float, seed_v: int, moon: bool) -> Mesh:
	return Gfx._cached("isl_top|%.2f|%d|%s" % [radius, seed_v, moon], func(): return _island_top(radius, seed_v, 0.25 if moon else 1.0))


static func _under_mesh(radius: float, seed_v: int) -> Mesh:
	return Gfx._cached("isl_under|%.2f|%d" % [radius, seed_v], func(): return _island_under(radius, radius * 1.05, seed_v))


## Makes the big meshes of the path and the house ahead of time, one per frame while the
## player chooses who is playing, so that these screens open without a pause.
static func warm(tree: SceneTree) -> void:
	var isles := [[4.4, 77, false], [3.6, 81, false], [4.0, 82, false], [3.6, 83, true]]
	for i in 10:
		isles.append([1.12, 60 + i, i / 2 != 1])
	var jobs: Array[Callable] = []
	for d in isles:
		jobs.append(func(): _top_mesh(d[0], d[1], d[2]))
		jobs.append(func(): _under_mesh(d[0], d[1]))
	for d in [[1.3, 2], [1.4, 3], [2.15, 5], [1.35, 3]]:
		jobs.append(func():
			var n := Node3D.new()
			Scenery.tree(n, Vector3.ZERO, d[0], d[1])
			n.free())
	for i in 9:
		jobs.append(func():
			var n := Node3D.new()
			cloud(n, Vector3.ZERO, 1.0, i)
			n.free())
	for j in jobs:
		await tree.process_frame
		j.call()


static func moon_ground(color: Color) -> ShaderMaterial:
	return Surf._m("moon|" + color.to_html(), Shaders.MOON, {"noise_tex": Surf.NOISE_TEX, "base": color})


## Smooth noise around a circle (-1..1): a few waves with random phases.
static func _wave(a: float, ph: Array, freqs: Array) -> float:
	var s := 0.0
	for i in freqs.size():
		s += sin(a * freqs[i] + ph[i]) / (i + 1.0)
	return s / 1.8


static func _phases(r: RandomNumberGenerator, n: int) -> Array:
	var out := []
	for i in n:
		out.append(r.randf() * TAU)
	return out


static func _island_top(radius: float, seed_v: int, drip: float) -> ArrayMesh:
	var r := rng(seed_v * 7 + 1)
	var ph := _phases(r, 4)
	var ph2 := _phases(r, 4)
	var k := clampf(radius / 4.0, 0.3, 1.0)
	return _polar(72, 12, func(i: int, a: float) -> Vector3:
		var edge := radius * (1.0 + 0.022 * _wave(a, ph, [3, 5, 8, 13]))
		# Tongues of grass of different lengths.
		var hang := (0.30 + 0.16 * drip * _wave(a, ph2, [11, 17, 26, 7])) * k
		match i:
			0: return Vector3.ZERO
			1: return Vector3(radius * 0.3, 0, 0)
			2: return Vector3(radius * 0.6, 0, 0)
			3: return Vector3(radius * 0.85, 0, 0)
			4: return Vector3(edge - 0.16 * k, 0, 0)
			5: return Vector3(edge - 0.07 * k, -0.015 * k, 0)
			6: return Vector3(edge, -0.06 * k, 0)
			7: return Vector3(edge + 0.035 * k, -0.13 * k, 0)
			8: return Vector3(edge + 0.03 * k, -0.6 * hang - 0.05 * k, 0)
			9: return Vector3(edge - 0.01 * k, -0.9 * hang - 0.04 * k, 0)
			10: return Vector3(edge - 0.06 * k, -hang - 0.04 * k, 0)
		return Vector3(edge - 0.2 * k, -hang + 0.02 * k, 0))


static func _island_under(radius: float, depth: float, seed_v: int) -> ArrayMesh:
	var r := rng(seed_v * 13 + 5)
	var ph := _phases(r, 4)
	var ph2 := _phases(r, 4)
	var ph3 := _phases(r, 4)
	var rings := 14
	return _polar(48, rings, func(i: int, a: float) -> Vector3:
		var t := float(i) / (rings - 1)
		# Bulges near the top, then narrows to a blunt lump, off-centre and uneven.
		var prof := pow(maxf(0.0, 1.0 - pow(t, 1.35)), 0.8) * 0.955
		var bumps := 0.10 * _wave(a + t * 0.8, ph, [3, 5, 7, 11]) + 0.06 * _wave(a - t * 1.7, ph2, [4, 6, 9, 13])
		var steps := 0.035 * sin(t * 19.0 + 1.5 * _wave(a, ph3, [2, 3, 5, 7]))
		var fade := smoothstep(0.0, 0.22, t)
		var rad := radius * prof * (1.0 + (bumps + steps) * fade)
		var y := -0.1 - t * depth * (1.0 + 0.10 * _wave(a, ph3, [2, 3, 5, 7]) * (1.0 - t))
		return Vector3(rad, y, 0))


## Surface from rings around +Y, from the centre (or the top) outwards. f(ring, angle) gives
## (radius, height). Shared vertices: smooth normals.
static func _polar(segs: int, rings: int, f: Callable) -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in rings:
		for s in segs:
			var a := TAU * s / segs
			var p: Vector3 = f.call(i, a)
			v.append(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	for i in rings - 1:
		for s in segs:
			var s1 := (s + 1) % segs
			var a0 := i * segs + s
			var a1 := i * segs + s1
			var b0 := (i + 1) * segs + s
			var b1 := (i + 1) * segs + s1
			idx.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
	return _smooth_mesh(v, idx)


static func _smooth_mesh(v: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var n := PackedVector3Array()
	n.resize(v.size())
	for t in range(0, idx.size(), 3):
		var c := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
		for k in 3:
			n[idx[t + k]] += c
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length_squared() > 1e-14 else Vector3.UP
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Little tufts of grass on a round lawn, drawn in one go.
static func tufts(parent: Node3D, radius: float, count: int, seed_v: int, grass: Color, avoid: Array = [], size := 1.0) -> MultiMeshInstance3D:
	var r := rng(seed_v * 31 + 9)
	var xf: Array[Transform3D] = []
	for i in count:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * radius
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var free := true
		for z in avoid:
			if Vector2(p.x - z.x, p.z - z.y).length() < z.z:
				free = false
				break
		if not free:
			continue
		var s := r.randf_range(0.55, 1.1) * size
		xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.7, 1.15), s)), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Gfx._cached("tuft", _tuft_mesh)
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Tufts"
	mi.multimesh = mm
	mi.material_override = Surf.tuft(grass)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [[-0.035, -0.5, 0.10, 0.3], [0.0, 0.05, 0.14, 1.4], [0.035, 0.5, 0.11, 2.6], [0.01, -0.25, 0.09, 4.0]]:
		var side := Vector3(cos(b[3]), 0, sin(b[3])) * 0.014
		var o := Vector3(b[0], 0, sin(b[3]) * 0.03)
		var mid := o + Vector3(b[1] * 0.03, b[2] * 0.6, 0)
		var tip := o + Vector3(b[1] * 0.1, b[2], 0)
		for q in [[o - side, 0.0], [o + side, 0.0], [mid + side * 0.7, 0.6], [o - side, 0.0], [mid + side * 0.7, 0.6], [mid - side * 0.7, 0.6], [mid - side * 0.7, 0.6], [mid + side * 0.7, 0.6], [tip, 1.0]]:
			st.set_uv(Vector2(0.5, q[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
	return st.commit()


## Lumpy ball used for foliage, clouds and rocks: several balls merged in one mesh, with
## uneven surfaces. balls: Array of [centre, radius].
static func blob(balls: Array, seed_v: int, rough := 0.06, freq := 3.0, seg := 20, squash := 1.0) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 1.0
	noise.fractal_octaves = 2
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = seg
	sm.rings = seg / 2
	var src := sm.get_mesh_arrays()
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for b in balls:
		var c: Vector3 = b[0]
		var rad: float = b[1]
		var base := v.size()
		for p in sv:
			var q := c + p * rad
			var k := 1.0 + noise.get_noise_3dv(q * freq / maxf(rad, 0.001) * 0.35) * rough * 2.2
			v.append(c + Vector3(p.x, p.y * squash, p.z) * rad * k)
		for i in si:
			idx.append(base + i)
	var am := _smooth_mesh(v, idx)
	# The sphere's seam has doubled vertices: join their normals.
	var arr := am.surface_get_arrays(0)
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var seen := {}
	for i in v.size():
		var key := (v[i] * 5000.0).round()
		seen[key] = seen.get(key, Vector3.ZERO) + nn[i]
	for i in v.size():
		nn[i] = (seen[(v[i] * 5000.0).round()] as Vector3).normalized()
	arr[Mesh.ARRAY_NORMAL] = nn
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


static func tree(parent: Node3D, pos: Vector3, h := 1.6, seed_v := 1, leaf := Color("#4cbb5e")) -> Node3D:
	var r := rng(seed_v)
	var n := Gfx.node(parent, pos, Vector3(0, r.randf() * 360, 0))
	Surf.contact(n, Vector3(0, 0.012, 0), Vector2.ONE * h * 0.95, 0.38)
	# Trunk widening at the roots, two branches going into the leaves.
	var bark := Surf.wood("#8f6242")
	Gfx.lathe(n, [Vector2(0.155 * h, -0.01), Vector2(0.10 * h, 0.06 * h), Vector2(0.075 * h, 0.2 * h), Vector2(0.065 * h, 0.55 * h)], bark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 14, 3)
	for s in [-1, 1]:
		Gfx.tube(n, [Vector3(0, h * 0.3, 0), Vector3(s * h * 0.1, h * 0.42, 0.02 * h), Vector3(s * h * 0.2, h * 0.56, 0.03 * h)], [0.04 * h, 0.032 * h, 0.02 * h], bark, 8, 3)
	var balls := [[Vector3(0, h * 0.75, 0), h * 0.33]]
	for i in 5:
		var a := TAU * i / 5.0 + r.randf() * 0.5
		balls.append([Vector3(cos(a) * h * 0.25, h * r.randf_range(0.58, 0.72), sin(a) * h * 0.25), h * r.randf_range(0.19, 0.25)])
	for i in 3:
		var a := TAU * i / 3.0 + r.randf()
		balls.append([Vector3(cos(a) * h * 0.14, h * r.randf_range(0.9, 0.98), sin(a) * h * 0.14), h * r.randf_range(0.16, 0.21)])
	var crown := MeshInstance3D.new()
	crown.name = "Leaves"
	crown.mesh = Gfx._cached("crown|%.2f|%d" % [h, seed_v], func(): return blob(balls, seed_v, 0.1, 6.0, 20))
	crown.material_override = Surf.leaf(leaf, h * 0.42, h * 1.12, 1.15 / maxf(h, 0.8))
	n.add_child(crown)
	return n


## Fir tree: skirts of branches with a wavy, drooping edge; snow lies on top of each one.
static func pine(parent: Node3D, pos: Vector3, h := 1.6, col := Color("#2f9e6a"), snow := false) -> Node3D:
	var n := Gfx.node(parent, pos, Vector3(0, fposmod(pos.x * 91.0 + pos.z * 47.0, 360.0), 0))
	Surf.contact(n, Vector3(0, 0.012, 0), Vector2.ONE * h * 0.85, 0.35)
	Gfx.lathe(n, [Vector2(0.10 * h, -0.01), Vector2(0.065 * h, 0.06 * h), Vector2(0.055 * h, 0.3 * h)], Surf.wood("#7a4f33"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 10, 2)
	var needles := MeshInstance3D.new()
	needles.name = "Leaves"
	needles.mesh = Gfx._cached("pine", func(): return _skirts(1.0, 0.0))
	needles.scale = Vector3.ONE * h
	needles.material_override = Surf.leaf(col, 0.2, 1.1, 1.5)
	n.add_child(needles)
	if snow:
		var sn := MeshInstance3D.new()
		sn.name = "Snow"
		sn.mesh = Gfx._cached("pine_snow", func(): return _skirts(0.66, 0.022))
		sn.scale = Vector3.ONE * h
		sn.material_override = Gfx.mat("#f3f9ff", 0.8, 0.0, 0.1)
		n.add_child(sn)
	return n


## The four skirts of a fir of height 1. cover: how far down each skirt goes (snow covers only
## the top part), lift: how far above the branches it lies.
static func _skirts(cover: float, lift: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var segs := 40
	for k in 4:
		var y_top: float = [0.60, 0.77, 0.94, 1.12][k]
		var y_low: float = [0.20, 0.42, 0.62, 0.80][k]
		var rad: float = [0.36, 0.295, 0.225, 0.15][k]
		var ph := k * 1.9
		# From the tip down to the edge, then back up underneath to close it.
		var prof := [[0.0, 0.0], [0.25, 0.32], [0.55, 0.62], [0.85, 0.88], [1.0, 1.0]]
		var rings := prof.size() + 1
		var base := v.size()
		for i in rings:
			for s in segs:
				var a := TAU * s / segs
				var star := 1.0 + 0.09 * cos(a * 8.0 + ph) + 0.03 * cos(a * 5.0 + ph * 2.0)
				if cover < 1.0:
					star = 1.0 + 0.16 * cos(a * 8.0 + ph) + 0.08 * cos(a * 3.0 + ph)
				var pr: float
				var py: float
				if i < prof.size():
					var t: float = prof[i][1] * cover
					pr = prof[i][0] * cover
					py = lerpf(y_top, y_low, t) - (0.03 * (star - 1.0) * 8.0 * t if cover >= 1.0 else 0.0)
				else:
					pr = (1.0 if cover >= 1.0 else cover) * 0.8
					py = lerpf(y_top, y_low, cover) + (0.07 if cover >= 1.0 else -0.01)
				var rr := pr * rad * lerpf(1.0, star, minf(1.0, pr))
				if lift > 0.0 and i < prof.size():
					rr += lift * 0.6
					py += lift
				if i == 0:
					rr = 0.0
				v.append(Vector3(cos(a) * rr, py, sin(a) * rr))
		for i in rings - 1:
			for s in segs:
				var s1 := (s + 1) % segs
				var a0 := base + i * segs + s
				var a1 := base + i * segs + s1
				var b0 := base + (i + 1) * segs + s
				var b1 := base + (i + 1) * segs + s1
				idx.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
	return _smooth_mesh(v, idx)


static func flower(parent: Node3D, pos: Vector3, col: Color, s := 1.0) -> Node3D:
	var n := Gfx.node(parent, pos, Vector3(0, fposmod(pos.x * 137.0 + pos.z * 61.0, 360.0), 0), Vector3.ONE * s)
	var green := Gfx.mat("#4fa84f", 0.8, 0.0, 0.05)
	Gfx.tube(n, [Vector3.ZERO, Vector3(0.012, 0.1, 0.0), Vector3(0.0, 0.2, 0.0)], [0.013, 0.011, 0.01], green, 6, 3)
	for sd in [-1, 1]:
		Gfx.sphere(n, 0.045, green, Vector3(0.04 * sd, 0.045 + 0.02 * sd, 0), Vector3(1.0, 0.22, 0.5), Vector3(0, 0, 32 * sd), 10)
	# Head tilted towards the sun; five round petals and a domed heart.
	var head := Gfx.node(n, Vector3(0, 0.205, 0), Vector3(24, 0, 0))
	var pm := Gfx.mat(col, 0.6, 0.0, 0.1)
	for i in 5:
		var a := TAU * i / 5.0
		Gfx.sphere(head, 0.05, pm, Vector3(cos(a) * 0.056, 0.004, sin(a) * 0.056), Vector3(1.0, 0.32, 0.86), Vector3(0, -rad_to_deg(a), 14), 12)
	Gfx.sphere(head, 0.034, Gfx.mat("#ffc21f" if col.s < 0.75 or col.h > 0.2 or col.h < 0.08 else "#fff3d6", 0.6, 0.0, 0.05), Vector3(0, 0.014, 0), Vector3(1, 0.7, 1), Vector3.ZERO, 12)
	return n


## Smooth boulder with a few flat sides, half sunk in the ground.
static func rock(parent: Node3D, pos: Vector3, s := 0.4, col := Color("#9aa3b5"), seed_v := 1) -> MeshInstance3D:
	var r := rng(seed_v)
	var mi := MeshInstance3D.new()
	mi.mesh = Gfx._cached("rock%d" % (seed_v % 6), func(): return _rock_mesh(seed_v % 6))
	mi.material_override = Surf._m("rock|" + col.to_html(), Shaders.STONE, {"noise_tex": Surf.NOISE_TEX, "base": col})
	mi.position = pos
	mi.scale = Vector3(1.0, r.randf_range(0.7, 0.95), r.randf_range(0.8, 1.1)) * s
	mi.rotation_degrees = Vector3(0, r.randf() * 360, 0)
	parent.add_child(mi)
	return mi


static func _rock_mesh(seed_v: int) -> ArrayMesh:
	var r := rng(seed_v + 200)
	var planes := []
	for i in 11:
		planes.append([Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.68, 0.9)])
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 14
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		# Cut by planes, softly: flat faces with rounded edges.
		for q in planes:
			var over: float = p.dot(q[0]) - q[1]
			if over > 0.0:
				p -= q[0] * over * 0.88
		v[i] = p
	var out := _smooth_mesh(v, arr[Mesh.ARRAY_INDEX])
	return out


## Puffy cartoon cloud: one mesh of merged balls, flat underneath.
static func cloud(parent: Node3D, pos: Vector3, s := 1.0, seed_v := 1, col := Color("#ffffff"), shade := Color("#aecbee")) -> Node3D:
	var n := Gfx.node(parent, pos, Vector3.ZERO, Vector3.ONE * s)
	var mi := MeshInstance3D.new()
	mi.mesh = Gfx._cached("cloud%d" % (seed_v % 9), func(): return _cloud_mesh(seed_v % 9))
	mi.material_override = Surf.cloud(col, shade)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n


static func _cloud_mesh(seed_v: int) -> ArrayMesh:
	var r := rng(seed_v + 77)
	var balls := []
	var count := 5 + seed_v % 3
	for i in count:
		var u := (i - (count - 1) / 2.0) / (count / 2.0)
		var rr := (0.62 - 0.34 * u * u) * r.randf_range(0.85, 1.12)
		balls.append([Vector3(u * 1.35, rr * 0.55 + 0.05, r.randf_range(-0.12, 0.12)), rr])
		if absf(u) < 0.75:
			balls.append([Vector3(u * 1.2 + r.randf_range(-0.2, 0.2), rr * 0.3, r.randf_range(0.2, 0.4)), rr * 0.68])
	var am := blob(balls, seed_v, 0.07, 5.0, 24)
	# Flatten the bottom.
	var arr := am.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		if v[i].y < 0.0:
			v[i].y *= 0.35
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## Sunny meadow on a floating island with trees, flowers and clouds: the menus' backdrop.
static func lobby(parent: Node3D, radius := 4.0) -> Node3D:
	var n := Gfx.node(parent)
	n.name = "Lobby"
	island(n, radius, Vector3.ZERO, 3)
	var r := rng(7)
	var cols := [Color("#ff6fa8"), Color("#ffd23f"), Color("#ffffff"), Color("#a78bfa"), Color("#ff8a5b")]
	# A half circle of trees at the back, their crowns side by side but not inside each other.
	for i in 5:
		var a := PI * 1.5 + (i - 2) * 0.6
		tree(n, Vector3(cos(a) * (radius - 0.8), 0, sin(a) * (radius - 0.8) - 0.2), [1.75, 1.95, 1.7, 2.0, 1.8][i], i + 1)
	# Rocks only at the back and on the sides, never in front of the players.
	for i in 3:
		var a: float = PI * 1.5 + [-0.84, 0.28, 0.84][i]
		rock(n, Vector3(cos(a) * (radius - 0.6), 0.05, sin(a) * (radius - 0.6)), r.randf_range(0.18, 0.3), Color("#a9b4c4"), i)
	# Flowers around the players, never under their feet, in a tree or on top of each other.
	var taken: Array[Vector3] = []
	for c in n.get_children():
		if c.position.length() > 0.5:
			taken.append(Vector3(c.position.x, c.position.z, 0.42))
	for i in 90:
		var a := r.randf() * TAU
		var d := r.randf_range(1.2, radius - 0.25)
		var q := Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(q.x) < 2.3 and q.z > -0.7 and q.z < 1.75:
			continue
		if taken.any(func(t): return Vector2(t.x - q.x, t.y - q.z).length() < t.z):
			continue
		taken.append(Vector3(q.x, q.z, 0.4))
		flower(n, q, cols[i % cols.size()], r.randf_range(0.8, 1.3))
	island(n, 1.6, Vector3(-7.5, 1.6, -9.0), 11)
	tree(n, Vector3(-7.5, 1.6, -9.0), 1.8, 4)
	island(n, 1.1, Vector3(7.0, 3.2, -11.0), 12)
	pine(n, Vector3(7.0, 3.2, -11.0), 1.5)
	for i in 6:
		cloud(n, Vector3(r.randf_range(-14, 14), r.randf_range(2.5, 7.0), r.randf_range(-22, -12)), r.randf_range(1.2, 2.4), i + 20)
	return n
