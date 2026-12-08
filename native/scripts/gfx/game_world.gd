class_name GameWorld
extends Node3D
## A world to play in: sky, ground, scenery, ambient life, and the three "spitters" on the
## ground line that send the calculations up. The gameplay happens on the plane z = 0, seen
## by a camera looking straight ahead (so that a point of the screen maps simply to the plane).

const SPITTERS := [0.17, 0.5, 0.83]
const CAM_Z := 12.0
const FOV := 36.0

var theme := "sea"
var camera: Camera3D
var spitters: Array[Node3D] = []
var _spit_t := [9.0, 9.0, 9.0]
var _wrong_t := 9.0
var _t := 0.0
var _anim: Array = [] # [node, kind, phase, extra]
var _scenery: Node3D
var field_half_w := 3.0
var field_top := 6.0


static func make(th: String) -> GameWorld:
	var w := GameWorld.new()
	w.theme = th
	w._build()
	return w


func _build() -> void:
	add_child(Env.make(theme))
	camera = Camera3D.new()
	camera.fov = FOV
	camera.position = Vector3(0, 1.5, CAM_Z)
	camera.far = 400
	add_child(camera)
	_scenery = Node3D.new()
	add_child(_scenery)
	match theme:
		"sea": _sea()
		"space": _space()
		"sky": _sky()
		"volcano": _volcano()
		"arctic": _arctic()
	for i in 3:
		var s := Node3D.new()
		add_child(s)
		_make_spitter(s, i)
		spitters.append(s)


## Places the camera so that the bottom of the play field (fraction of the screen height,
## from the top) is the ground line y = 0. Returns nothing; read field_half_w / field_top.
func layout(field_top_frac: float, field_bottom_frac: float, aspect: float) -> void:
	var h := 2.0 * CAM_Z * tan(deg_to_rad(FOV) / 2.0)
	camera.position = Vector3(0, h * (field_bottom_frac - 0.5), CAM_Z)
	camera.rotation = Vector3.ZERO
	field_half_w = h * aspect / 2.0
	field_top = h * (field_bottom_frac - field_top_frac)
	for i in 3:
		spitters[i].position = Vector3((SPITTERS[i] - 0.5) * field_half_w * 2.0, 0, 0.6)


## World position on the gameplay plane of a point of the field given in field fractions
## (0..1 from the left, 0..1 from the top).
func field_point(u: float, v: float) -> Vector3:
	return Vector3((u - 0.5) * field_half_w * 2.0, (1.0 - v) * field_top, 0)


func spit(i: int) -> void:
	_spit_t[i] = 0.0


func wrong() -> void:
	_wrong_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	_wrong_t += delta
	for i in 3:
		_spit_t[i] += delta
		var s := spitters[i]
		var k: float = _spit_t[i]
		var bounce := 0.0
		if k < 0.5:
			bounce = sin(k / 0.5 * PI) * (1.0 - k / 0.5)
		var shake := 0.0
		if _wrong_t < 0.4:
			shake = sin(_wrong_t * 60.0) * 0.06 * (1.0 - _wrong_t / 0.4)
		s.scale = Vector3(1.0 + bounce * 0.25, 1.0 - bounce * 0.2 + sin(_t * 2.0 + i) * 0.02, 1.0 + bounce * 0.25)
		s.rotation.z = shake
		var lid := s.get_node_or_null("Lid") as Node3D
		if lid:
			lid.rotation.x = -bounce * 0.9 - 0.12 - sin(_t * 1.5 + i) * 0.05
	for a in _anim:
		var n: Node3D = a[0]
		if not is_instance_valid(n):
			continue
		match a[1]:
			"bob":
				n.position.y = a[3] + sin(_t * 1.2 + a[2]) * 0.25
			"spin":
				n.rotation.y += delta * a[3]
			"swim":
				var speed: float = a[3]
				n.position.x += speed * delta
				if n.position.x > 18:
					n.position.x = -18
				elif n.position.x < -18:
					n.position.x = 18
				n.position.y += sin(_t * 1.5 + a[2]) * 0.004
				var tail := n.get_node_or_null("Tail") as Node3D
				if tail:
					tail.rotation.y = sin(_t * 9.0 + a[2]) * 0.5
			"fly":
				var sp: float = a[3]
				n.position.x += sp * delta
				if absf(n.position.x) > 22:
					n.position.x = -signf(sp) * 22
				n.position.y += sin(_t * 2.0 + a[2]) * 0.01
				for w in n.get_children():
					if str(w.name).begins_with("W"):
						w.rotation.z = sin(_t * 12.0 + a[2]) * 0.7 * (1 if w.name == "WL" else -1)
			"sway":
				n.rotation.z = sin(_t * 0.9 + a[2]) * a[3]
			"pulse":
				var s2: float = 1.0 + sin(_t * 2.0 + a[2]) * a[3]
				n.scale = Vector3.ONE * s2
			"plume":
				# Smoke puff rising slowly, growing and fading, then starting again at the bottom.
				var d: Dictionary = a[3]
				var k := fmod(_t * d.speed + a[2], 1.0)
				n.position = Vector3(k * k * d.lean, d.y0 + k * d.rise, 0)
				n.scale = Vector3.ONE * d.size * (0.45 + k * 1.3)
				var mat := (n as MeshInstance3D).material_override as ShaderMaterial
				mat.set_shader_parameter("color", Color(0.42, 0.3, 0.34, d.alpha * smoothstep(0.0, 0.12, k) * (1.0 - k)))
			"drift":
				n.position.x += a[3] * delta
				if absf(n.position.x) > 30:
					n.position.x = -signf(a[3]) * 30


func _a(n: Node3D, kind: String, extra := 0.0) -> Node3D:
	_anim.append([n, kind, randf() * TAU, extra])
	return n


func _ground(color: Color, rough := 0.9, size := 120.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	mi.mesh = pm
	mi.material_override = Gfx.mat(color, rough, 0.0, 0.0)
	mi.position = Vector3(0, 0, -size / 2 + 6)
	_scenery.add_child(mi)
	return mi


func _particles_ambient(mesh_r: float, color: Color, amount: int, box: Vector3, center: Vector3, vel: Vector3, life := 8.0, additive := true) -> void:
	var p := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = mesh_r
	sm.height = mesh_r * 2
	sm.radial_segments = 6
	sm.rings = 3
	p.mesh = sm
	p.material_override = Gfx.unshaded(color, additive)
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = vel.normalized() if vel.length() > 0 else Vector3.UP
	p.spread = 25
	p.initial_velocity_min = vel.length() * 0.6
	p.initial_velocity_max = vel.length() * 1.2
	p.gravity = Vector3.ZERO
	p.position = center
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.15, 1))
	curve.add_point(Vector2(0.85, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	_scenery.add_child(p)


# ------------------------------------------------------------------ sea

func _sea() -> void:
	var floor_mi := _ground(Color("#e9d39a"))
	floor_mi.material_override = Shaders.material(Shaders.CAUSTICS)
	var r := Scenery.rng(5)
	# Light shafts from the surface.
	for i in 5:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5, 26)
		q.mesh = qm
		q.material_override = Shaders.material(Shaders.RAYS, {"strength": 0.3})
		q.position = Vector3(-10 + i * 5.0 + r.randf_range(-1, 1), 10, -18 - i * 2)
		q.rotation_degrees = Vector3(0, 0, 18)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scenery.add_child(q)
	# Far reef walls fading into the blue.
	_ridge(-34, 3.0, 9.0, Color("#2a8ab0"), Color("#155e86"), 31, 4.0)
	_ridge(-26, 0.5, 3.0, Color("#3a9ab8"), Color("#1d6a8e"), 32, 3.0)
	# Rocks, corals and seaweed.
	var coral_cols := [Color("#ff6f91"), Color("#ff9671"), Color("#ffc75f"), Color("#c34a9b"), Color("#f9f871")]
	for i in 26:
		var x := r.randf_range(-16, 16)
		var z := r.randf_range(-26, -2.5)
		var kind := r.randi() % 4
		if kind == 0:
			Scenery.rock(_scenery, Vector3(x, 0.1, z), r.randf_range(0.4, 1.3), Color("#7d8fa3"), i)
		elif kind == 1:
			_coral(Vector3(x, 0, z), coral_cols[i % coral_cols.size()], r)
		else:
			_seaweed(Vector3(x, 0, z), r)
	# Fishes.
	for i in 9:
		var f := _fish(Color.from_hsv(r.randf(), 0.65, 1.0), r.randf_range(0.4, 0.8))
		f.position = Vector3(r.randf_range(-16, 16), r.randf_range(1.5, 7.0), r.randf_range(-22, -6))
		var sp := r.randf_range(0.6, 1.6) * (1 if r.randf() < 0.5 else -1)
		f.rotation_degrees.y = 0 if sp > 0 else 180
		_a(f, "swim", sp)
	# Little bubbles rising and floating plankton.
	_particles_ambient(0.05, Color(0.8, 0.95, 1.0, 0.5), 40, Vector3(14, 1, 8), Vector3(0, 0, -10), Vector3(0, 1.2, 0), 9.0)
	_particles_ambient(0.025, Color(0.7, 1.0, 0.9, 0.35), 60, Vector3(16, 6, 10), Vector3(0, 5, -10), Vector3(0.15, 0.05, 0), 10.0)


func _coral(pos: Vector3, col: Color, r: RandomNumberGenerator) -> void:
	var n := Gfx.node(_scenery, pos)
	var m := Gfx.mat(col, 0.7, 0.0, 0.4)
	var kind := r.randi() % 2
	if kind == 0:
		for i in 5:
			var a := r.randf() * TAU
			var h := r.randf_range(0.6, 1.4)
			var tip := Vector3(cos(a) * 0.3, h, sin(a) * 0.3)
			Gfx.tube(n, [Vector3.ZERO, tip * 0.5 + Vector3(0, 0.1, 0), tip], [0.09, 0.07, 0.05], m, 8, 4)
			Gfx.sphere(n, 0.08, m, tip, Vector3.ONE, Vector3.ZERO, 8)
	else:
		Gfx.sphere(n, r.randf_range(0.4, 0.7), m, Vector3(0, 0.25, 0), Vector3(1, 0.7, 1), Vector3.ZERO, 16)
		for i in 6:
			var a := TAU * i / 6.0
			Gfx.sphere(n, 0.12, Gfx.mat(col.lightened(0.3), 0.6), Vector3(cos(a) * 0.35, 0.45, sin(a) * 0.35), Vector3.ONE, Vector3.ZERO, 8)


func _seaweed(pos: Vector3, r: RandomNumberGenerator) -> void:
	var h := r.randf_range(1.5, 3.5)
	var m := Shaders.material(Shaders.SWAY, {"color": Color.from_hsv(r.randf_range(0.28, 0.42), 0.65, r.randf_range(0.45, 0.7)), "amount": 0.12})
	var n := Gfx.node(_scenery, pos)
	for i in 3:
		var pts := []
		var off := Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))
		for k in 6:
			pts.append(off + Vector3(sin(k * 1.3 + i) * 0.12, h * k / 5.0, 0))
		Gfx.tube(n, pts, [0.07, 0.07, 0.06, 0.05, 0.04, 0.015], m, 6, 3)


func _fish(col: Color, s: float) -> Node3D:
	var f := Gfx.node(_scenery, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * s)
	var m := Gfx.mat(col, 0.35, 0.0, 0.5)
	Gfx.sphere(f, 0.4, m, Vector3.ZERO, Vector3(1.3, 0.85, 0.45), Vector3.ZERO, 16)
	var tail := Gfx.node(f, Vector3(-0.5, 0, 0))
	tail.name = "Tail"
	Gfx.slab(tail, PackedVector2Array([Vector2(0, 0), Vector2(-0.35, 0.3), Vector2(-0.3, 0), Vector2(-0.35, -0.3)]), 0.06, Gfx.mat(col.darkened(0.15), 0.4), Vector3.ZERO)
	Gfx.slab(f, PackedVector2Array([Vector2(-0.2, 0.25), Vector2(0.1, 0.5), Vector2(0.2, 0.28)]), 0.04, Gfx.mat(col.darkened(0.15), 0.4))
	for z in [-1, 1]:
		Gfx.sphere(f, 0.07, Gfx.mat("#ffffff", 0.2), Vector3(0.3, 0.08, 0.15 * z), Vector3.ONE, Vector3.ZERO, 8)
		Gfx.sphere(f, 0.04, Gfx.mat("#111111", 0.2), Vector3(0.34, 0.08, 0.19 * z), Vector3.ONE, Vector3.ZERO, 8)
	return f


# ------------------------------------------------------------------ space

func _space() -> void:
	var ground := _ground(Color("#8f8aa3"), 0.95)
	ground.material_override = Shaders.material(Shaders.ROCK.replace("VERTEX += NORMAL * (n - 0.5) * 0.35;", ""), {"base": Color("#9d97b5"), "seed": 3.0, "crack_glow": 0.0})
	var r := Scenery.rng(9)
	# Low hills on the horizon.
	_ridge(-60, 0.5, 4.0, Color("#8a83a8"), Color("#5a5478"), 41, 4.0)
	# Craters and rocks on the moon.
	for i in 14:
		var x := r.randf_range(-16, 16)
		var z := r.randf_range(-28, -3)
		var s := r.randf_range(0.6, 1.8)
		Gfx.torus(_scenery, s * 0.8, s, Gfx.mat("#7f7a95", 0.95), Vector3(x, 0.0, z), Vector3.ZERO, Vector3(1, 0.25, 1))
	for i in 10:
		Scenery.rock(_scenery, Vector3(r.randf_range(-16, 16), 0.1, r.randf_range(-24, -3)), r.randf_range(0.3, 0.9), Color("#6f6a88"), i)
	# A big ringed planet and a small moon.
	var planet := Gfx.node(_scenery, Vector3(-7, 17, -95), Vector3.ZERO, Vector3.ONE * 0.55)
	var pm := Shaders.material(Shaders.ROCK.replace("VERTEX += NORMAL * (n - 0.5) * 0.35;", ""), {"base": Color("#ff9a6b"), "seed": 11.0})
	Gfx.sphere(planet, 9.0, pm, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 48)
	Shaders.puff(planet, 26.0, Color(1.0, 0.6, 0.4, 0.25), Vector3(0, 0, -2), true, 2.0)
	var ring_n := Gfx.torus(planet, 11.5, 16.0, Gfx.mat(Color(1.0, 0.85, 0.7, 0.45), 0.6), Vector3.ZERO, Vector3(14, 0, -16), Vector3(1, 0.04, 1))
	ring_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_a(planet, "spin", 0.03)
	var moon := Gfx.sphere(_scenery, 2.0, Gfx.mat("#cfd8ff", 0.9), Vector3(12, 9, -45), Vector3.ONE, Vector3.ZERO, 24)
	_a(moon, "spin", 0.05)
	# Floating rocks in the distance.
	for i in 8:
		var rk := Gfx.sphere(_scenery, r.randf_range(0.3, 0.8), Shaders.material(Shaders.ROCK, {"seed": float(i), "crack_glow": 0.0}), Vector3(r.randf_range(-24, 24), r.randf_range(4, 14), r.randf_range(-50, -32)), Vector3.ONE, Vector3.ZERO, 16)
		_a(rk, "bob", 0.0)
		_anim[-1][3] = rk.position.y
	# Twinkling dust.
	_particles_ambient(0.04, Color(0.8, 0.8, 1.0, 0.8), 50, Vector3(18, 8, 10), Vector3(0, 6, -12), Vector3(-0.3, 0, 0), 12.0)


# ------------------------------------------------------------------ sky

func _sky() -> void:
	var r := Scenery.rng(13)
	# A sea of clouds as the ground.
	for i in 40:
		Scenery.cloud(_scenery, Vector3(r.randf_range(-22, 22), r.randf_range(-1.6, -0.4), r.randf_range(-30, 3)), r.randf_range(1.5, 3.2), i)
	# Big soft cloud banks far away, for depth.
	for i in 7:
		Scenery.cloud(_scenery, Vector3(-36 + i * 12 + r.randf_range(-3, 3), r.randf_range(-1, 2), r.randf_range(-75, -60)), r.randf_range(5, 8), 70 + i, Color("#fff4ea"))
	# Floating islands with trees.
	for i in 4:
		var x := -12.0 + i * 8.0 + r.randf_range(-2, 2)
		var pos := Vector3(x, r.randf_range(2.0, 6.0), r.randf_range(-30, -18))
		var isl := Scenery.island(_scenery, r.randf_range(1.2, 2.2), pos, i + 30)
		Scenery.tree(isl, Vector3(0.2, 0, 0), r.randf_range(1.2, 1.8), i)
		_a(isl, "bob", pos.y)
	# Hot-air balloons far away.
	for i in 3:
		var b := Gfx.node(_scenery, Vector3(r.randf_range(-14, 14), r.randf_range(5, 11), r.randf_range(-40, -25)))
		var c := Color.from_hsv(r.randf(), 0.6, 1.0)
		Gfx.sphere(b, 1.2, Gfx.mat(c, 0.5), Vector3.ZERO, Vector3(1, 1.15, 1), Vector3.ZERO, 24)
		Gfx.box(b, Vector3(0.5, 0.4, 0.5), Gfx.mat("#8a5a3b", 0.8), Vector3(0, -1.9, 0))
		for s in [-1, 1]:
			Gfx.cyl(b, 0.02, 0.02, 0.8, Gfx.mat("#555", 0.8), Vector3(0.22 * s, -1.4, 0))
		_a(b, "bob", b.position.y)
		_a(b, "drift", r.randf_range(0.2, 0.4))
	# Birds.
	for i in 5:
		var bird := Gfx.node(_scenery, Vector3(r.randf_range(-18, 18), r.randf_range(4, 9), r.randf_range(-20, -10)))
		Gfx.sphere(bird, 0.12, Gfx.mat("#ffffff", 0.6), Vector3.ZERO, Vector3(1.4, 0.8, 0.8), Vector3.ZERO, 8)
		for s in ["WL", "WR"]:
			var w := Gfx.node(bird, Vector3.ZERO)
			w.name = s
			Gfx.box(w, Vector3(0.05, 0.02, 0.3), Gfx.mat("#ffffff", 0.6), Vector3(0, 0, 0.17 * (1 if s == "WL" else -1)))
		_a(bird, "fly", r.randf_range(1.0, 2.0))


# ------------------------------------------------------------------ volcano

func _volcano() -> void:
	var ground := _ground(Color("#2e2124"), 0.95)
	ground.material_override = Shaders.material(Shaders.BASALT)
	var r := Scenery.rng(17)
	# Far mountain ranges, hazy at the back, darker in front: depth without detail.
	_ridge(-150, 7.0, 15.0, Color("#6a3a4a"), Color("#3a1e2c"), 3)
	_ridge(-70, 1.5, 5.0, Color("#3a2428"), Color("#1f1416"), 4, 3.0)
	# The big volcano, far back, with a calm glow in the crater and a slow plume of smoke.
	var v := Gfx.node(_scenery, Vector3(5, -0.5, -105))
	var vh := 17.0
	var vm := Shaders.material(Shaders.VOLCANO, {"height": vh, "base": Color("#2a1a22"), "high": Color("#5a3438")})
	Gfx.lathe(v, [Vector2(34, 0), Vector2(22, 3.5), Vector2(13, 9), Vector2(7, 14.5), Vector2(4.8, 16.6), Vector2(4.4, vh), Vector2(3.6, 16.7), Vector2(0.5, 16.2)], vm, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 64, 4)
	Gfx.cyl(v, 3.5, 3.5, 0.2, Gfx.glow("#ff6a1a", 3.0), Vector3(0, 16.55, 0), Vector3.ZERO, 32)
	Shaders.puff(v, 16, Color(1.0, 0.4, 0.12, 0.3), Vector3(0, vh + 0.5, 2), true, 2.4)
	for i in 9:
		var pf := Shaders.puff(v, 1.0, Color(0.25, 0.14, 0.16, 0.0), Vector3(0, vh + 1.0, 0), false, 1.4)
		_anim.append([pf, "plume", float(i) / 9.0, {"y0": vh + 1.0, "rise": 22.0, "lean": 9.0, "size": r.randf_range(7.0, 10.0), "alpha": 0.42, "speed": 1.0 / 60.0}])
	# Lava river across the scene, lit softly.
	var lava := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 2.2)
	pm.subdivide_width = 10
	lava.mesh = pm
	lava.material_override = Shaders.material(Shaders.LAVA)
	lava.position = Vector3(0, 0.02, -9)
	lava.rotation_degrees.y = 6
	_scenery.add_child(lava)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ff6a1a")
	lamp.light_energy = 2.0
	lamp.omni_range = 9
	lamp.position = Vector3(0, 1.5, -8)
	_scenery.add_child(lamp)
	# Basalt columns and rocks on the sides, never in the middle of the play field.
	var colm := Gfx.mat("#3a2b2e", 0.9, 0.0, 0.15)
	var topm := Gfx.mat("#55403f", 0.85, 0.0, 0.15)
	for c in [Vector3(-7.5, 0, -14), Vector3(8.5, 0, -18), Vector3(-12, 0, -26), Vector3(13, 0, -30)]:
		for k in 6:
			var h := r.randf_range(1.0, 3.6)
			var rr := r.randf_range(0.35, 0.55)
			var pos: Vector3 = c + Vector3(r.randf_range(-1.4, 1.4), h / 2.0, r.randf_range(-1.0, 1.0))
			Gfx.cyl(_scenery, rr, rr, h, colm, pos, Vector3(0, r.randf() * 60, 0), 6)
			Gfx.cyl(_scenery, rr * 0.98, rr * 0.98, 0.06, topm, pos + Vector3(0, h / 2.0 + 0.02, 0), Vector3(0, r.randf() * 60, 0), 6)
	for i in 16:
		var x := r.randf_range(4.5, 16) * (1 if i % 2 else -1)
		var rk := Gfx.sphere(_scenery, r.randf_range(0.4, 1.2), Shaders.material(Shaders.ROCK, {"base": Color("#4a3438"), "seed": float(i), "crack_glow": 0.25}), Vector3(x, 0.1, r.randf_range(-30, -3)), Vector3(1.0, r.randf_range(0.5, 0.75), r.randf_range(0.8, 1.1)), Vector3(0, r.randf() * 360, 0), 16)
		rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Small vents with a wisp of steam.
	var rockm := Gfx.mat("#4a3436", 0.95)
	for i in 4:
		var pos := Vector3(r.randf_range(5, 14) * (1 if i % 2 else -1), 0, r.randf_range(-24, -12))
		Gfx.cyl(_scenery, 0.5, 1.6, 1.4, rockm, pos + Vector3(0, 0.7, 0), Vector3.ZERO, 16)
		Gfx.cyl(_scenery, 0.45, 0.45, 0.1, Gfx.glow("#ff6a1a", 2.5), pos + Vector3(0, 1.42, 0), Vector3.ZERO, 16)
		Shaders.puff(_scenery, 2.2, Color(1.0, 0.45, 0.15, 0.25), pos + Vector3(0, 1.8, 0), true, 2.0)
	# A few slow embers.
	_particles_ambient(0.035, Color(1.0, 0.55, 0.15, 0.9), 28, Vector3(16, 1, 10), Vector3(0, 0.5, -12), Vector3(0.15, 0.7, 0), 10.0)


## A far mountain range: a flat silhouette with a smooth random skyline.
func _ridge(z: float, y_min: float, y_max: float, top: Color, bottom: Color, seed_v: int, step := 5.0, width := 260.0) -> void:
	var r := Scenery.rng(seed_v)
	var n := int(width / step)
	var h: Array[float] = []
	for i in n + 1:
		h.append(r.randf())
	for pass_i in 2:
		var sm: Array[float] = []
		for i in n + 1:
			sm.append((h[maxi(i - 1, 0)] + h[i] * 2.0 + h[mini(i + 1, n)]) / 4.0)
		h = sm
	var lo: float = h.min()
	var hi: float = h.max()
	var pts := PackedVector2Array()
	pts.append(Vector2(-width / 2.0, -4))
	for i in n + 1:
		pts.append(Vector2(-width / 2.0 + i * step, lerpf(y_min, y_max, (h[i] - lo) / maxf(hi - lo, 0.001))))
	pts.append(Vector2(width / 2.0, -4))
	var m := Shaders.material(Shaders.RIDGE, {"top": top, "bottom": bottom, "y0": 0.0, "y1": y_max})
	var mi := Gfx.slab(_scenery, pts, 0.5, m, Vector3(0, 0, z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ arctic

func _arctic() -> void:
	var snow := _ground(Color("#eaf4ff"), 0.6)
	var r := Scenery.rng(23)
	# Open water with ice floes.
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 30)
	water.mesh = pm
	water.material_override = Shaders.material(Shaders.WATER, {"deep": Color("#06223f"), "shallow": Color("#1f5f85")})
	water.position = Vector3(0, 0.03, -30)
	_scenery.add_child(water)
	snow.position.z = -2
	(snow.mesh as PlaneMesh).size = Vector2(80, 28)
	snow.position = Vector3(0, 0, -8)
	for i in 8:
		var floe := Gfx.cyl(_scenery, r.randf_range(0.8, 2.2), r.randf_range(0.9, 2.4), 0.25, Gfx.mat("#f4faff", 0.5, 0.0, 0.3), Vector3(r.randf_range(-20, 20), 0.08, r.randf_range(-40, -24)), Vector3.ZERO, 7)
		floe.name = "Floe%d" % i
	# Snowy mountains on the horizon.
	_ridge(-110, 5.0, 14.0, Color("#b8d4f0"), Color("#4a6f9a"), 51, 6.0)
	# Icebergs.
	for i in 5:
		var pos := Vector3(-18 + i * 9 + r.randf_range(-2, 2), 0, r.randf_range(-60, -45))
		var berg := Gfx.node(_scenery, pos)
		var ice := Gfx.mat("#dff3ff", 0.35, 0.0, 0.5)
		for k in 4:
			Gfx.cone(berg, r.randf_range(2.5, 4.5), r.randf_range(5, 11), ice, Vector3(r.randf_range(-3, 3), 2.5, r.randf_range(-1, 1)), Vector3(0, r.randf() * 360, 0), 6)
	# Igloo and penguins.
	var ig := Gfx.node(_scenery, Vector3(-6, 0, -12))
	Gfx.sphere(ig, 1.8, Gfx.mat("#ffffff", 0.5, 0.0, 0.3), Vector3.ZERO, Vector3(1, 0.85, 1), Vector3.ZERO, 24)
	Gfx.cyl(ig, 0.6, 0.6, 1.0, Gfx.mat("#ffffff", 0.5), Vector3(0, 0.4, 1.6), Vector3(90, 0, 0))
	Gfx.cyl(ig, 0.45, 0.45, 1.02, Gfx.mat("#16233f", 0.9), Vector3(0, 0.38, 1.62), Vector3(90, 0, 0))
	for i in 5:
		var pg := _penguin()
		pg.position = Vector3(r.randf_range(-12, 12), 0, r.randf_range(-16, -5))
		pg.rotation_degrees.y = r.randf_range(-40, 40)
		_a(pg, "sway", 0.12)
	for i in 10:
		Scenery.pine(_scenery, Vector3(r.randf_range(-18, 18), 0, r.randf_range(-24, -14)), r.randf_range(1.5, 3.0), Color("#2f7a6a"), true)
	# Snowfall.
	_particles_ambient(0.05, Color(1, 1, 1, 0.9), 120, Vector3(16, 1, 10), Vector3(0, 12, -6), Vector3(0.2, -1.0, 0), 12.0, false)


func _penguin() -> Node3D:
	var p := Gfx.node(_scenery, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.9)
	var black := Gfx.mat("#1d2233", 0.5)
	Gfx.sphere(p, 0.35, black, Vector3(0, 0.45, 0), Vector3(1, 1.35, 0.9), Vector3.ZERO, 20)
	Gfx.sphere(p, 0.27, Gfx.mat("#ffffff", 0.6), Vector3(0, 0.4, 0.12), Vector3(1, 1.3, 0.8), Vector3.ZERO, 16)
	Gfx.cone(p, 0.06, 0.15, Gfx.mat("#ffa21f", 0.4), Vector3(0, 0.78, 0.33), Vector3(90, 0, 0), 8)
	for s in [-1, 1]:
		Gfx.sphere(p, 0.04, Gfx.mat("#ffffff", 0.2), Vector3(0.1 * s, 0.85, 0.26), Vector3.ONE, Vector3.ZERO, 8)
		Gfx.sphere(p, 0.022, Gfx.mat("#111111", 0.2), Vector3(0.1 * s, 0.85, 0.29), Vector3.ONE, Vector3.ZERO, 8)
		Gfx.sphere(p, 0.12, black, Vector3(0.33 * s, 0.45, 0), Vector3(0.3, 1.0, 0.6), Vector3(0, 0, 20 * s), 8)
		Gfx.sphere(p, 0.09, Gfx.mat("#ffa21f", 0.5), Vector3(0.12 * s, 0.03, 0.12), Vector3(1, 0.4, 1.5), Vector3.ZERO, 8)
	return p


# ------------------------------------------------------------------ spitters

func _make_spitter(s: Node3D, i: int) -> void:
	match theme:
		"sea":
			# A giant clam that opens to let the bubble out.
			var shell := Gfx.mat(Color("#ffb3c7").lerp(Color("#ffd6a5"), i * 0.4), 0.5, 0.0, 0.4)
			Gfx.sphere(s, 0.75, shell, Vector3(0, 0.15, 0), Vector3(1, 0.4, 0.85), Vector3.ZERO, 24)
			var lid := Gfx.node(s, Vector3(0, 0.22, -0.55))
			lid.name = "Lid"
			Gfx.sphere(lid, 0.75, shell, Vector3(0, 0.0, 0.55), Vector3(1, 0.35, 0.85), Vector3.ZERO, 24)
			Gfx.sphere(s, 0.18, Gfx.mat("#ffffff", 0.05, 0.3, 0.8), Vector3(0, 0.3, 0.1), Vector3.ONE, Vector3.ZERO, 16)
		"space":
			# A little launch crater with a glowing core.
			Gfx.torus(s, 0.45, 0.85, Gfx.mat("#7f7a95", 0.9), Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
			Gfx.cyl(s, 0.45, 0.45, 0.06, Gfx.glow("#9b6bff", 3.0), Vector3(0, 0.05, 0), Vector3.ZERO, 24)
			Shaders.puff(s, 1.8, Color(0.6, 0.4, 1.0, 0.45), Vector3(0, 0.3, 0.2), true)
		"sky":
			Scenery.cloud(s, Vector3(0, 0.1, 0), 0.75, 50 + i)
		"volcano":
			Gfx.cyl(s, 0.35, 0.95, 0.75, Gfx.mat("#4a3436", 0.95, 0.0, 0.15), Vector3(0, 0.37, 0), Vector3.ZERO, 24)
			Gfx.torus(s, 0.28, 0.4, Gfx.mat("#5a4244", 0.9), Vector3(0, 0.75, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			Gfx.cyl(s, 0.3, 0.3, 0.06, Gfx.glow("#ff6a1a", 2.6), Vector3(0, 0.74, 0), Vector3.ZERO, 24)
			Shaders.puff(s, 1.6, Color(1.0, 0.45, 0.1, 0.5), Vector3(0, 0.9, 0.2), true)
		"arctic":
			# A hole in the ice.
			Gfx.torus(s, 0.5, 0.85, Gfx.mat("#ffffff", 0.5, 0.0, 0.4), Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			Gfx.cyl(s, 0.55, 0.55, 0.04, Gfx.glass("#2a7fb0", 0.9), Vector3(0, 0.05, 0), Vector3.ZERO, 24)
			Gfx.cone(s, 0.15, 0.4, Gfx.mat("#dff3ff", 0.3, 0.0, 0.5), Vector3(0.6, 0.2, -0.2), Vector3(0, 0, -15), 6)
