class_name GameWorld
extends Node3D
## A world to play in: sky, ground, scenery, ambient life, and the three "spitters" on the
## ground line that send the calculations up. The gameplay happens on the plane z = 0, seen
## by a camera looking straight ahead (so that a point of the screen maps simply to the plane).

const SPITTERS := [0.17, 0.5, 0.83]
const CAM_Z := 12.0
const FOV := 36.0
const SPIT_Z := -1.0
const PERCH_Z := -3.2
## The cloud world is lit from above, so that each cloud stands out from the one behind it.
const CLOUD_SUN := Vector3(0.35, 0.9, -0.25)

var theme := "sea"
var camera: Camera3D
var spitters: Array[Node3D] = []
var _spit_t := [9.0, 9.0, 9.0]
var _wrong_t := 9.0
var _t := 0.0
var _anim: Array = [] # [node, kind, phase, extra]
var _scenery: Node3D
var _taken: Array = [] # Vector3(x, z, radius) of what already stands on the ground
var perch: Node3D # where the mascot stands
var perch_top := 0.5
var field_half_w := 3.0
var field_top := 6.0
var _spit_scale := 1.0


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
	perch = Node3D.new()
	add_child(perch)
	_make_perch(perch)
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
	# The spitters stand a little behind the gameplay plane, so that the keypad never cuts them;
	# on a phone they are smaller, to leave some ground between them.
	var back := (CAM_Z - SPIT_Z) / CAM_Z
	_spit_scale = clampf(field_half_w / 2.6, 0.62, 1.0)
	for i in 3:
		spitters[i].position = Vector3((SPITTERS[i] - 0.5) * field_half_w * 2.0 * back, 0, SPIT_Z)
	# The mascot watches from the left, its pet beside it, both inside the screen.
	perch.position = Vector3(-(field_half_w * (CAM_Z - PERCH_Z) / CAM_Z - 1.12), 0, PERCH_Z)


## Where the mascot's feet go.
func mascot_spot() -> Vector3:
	return perch.position + Vector3(0.2, perch_top, 0.05)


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
		s.scale = Vector3(1.0 + bounce * 0.25, 1.0 - bounce * 0.2 + sin(_t * 2.0 + i) * 0.02, 1.0 + bounce * 0.25) * _spit_scale
		s.rotation.z = shake
		var lid := s.get_node_or_null("Lid") as Node3D
		if lid:
			lid.rotation.x = -bounce * 0.8 - 0.36 - sin(_t * 1.5 + i) * 0.05
	for a in _anim:
		var n: Node3D = a[0]
		if not is_instance_valid(n):
			continue
		match a[1]:
			"bob":
				n.position.y = a[3] + sin(_t * 0.7 + a[2]) * 0.18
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
						w.rotation.x = (0.15 + sin(_t * 5.0 + a[2]) * 0.5) * (-1 if w.name == "WL" else 1)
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


## Ground running from under the camera to the horizon (nothing of its edge shows behind the
## keypad).
func _ground(m: Material, z_far := -120.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 13.0 - z_far)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(0, 0, (13.0 + z_far) / 2.0)
	_scenery.add_child(mi)
	return mi


## Half of the width seen by a phone at this depth.
static func _half(z: float) -> float:
	return (CAM_Z - z) * 0.147


## Free places on the ground, seen by the camera, that do not touch each other. side: smallest
## distance from the middle, as a fraction of the half screen.
func _spots(r: RandomNumberGenerator, count: int, z_near: float, z_far: float, gap: float, side := 0.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for attempt in count * 14:
		if out.size() >= count:
			break
		var z := lerpf(z_near, z_far, r.randf())
		var x := r.randf_range(side, 1.9) * _half(z) * (1 if r.randf() < 0.5 else -1)
		if _free(x, z, gap):
			out.append(_take(x, z, gap))
	return out


func _free(x: float, z: float, gap: float) -> bool:
	for q in _taken:
		if Vector2(q.x - x, q.y - z).length() < q.z + gap:
			return false
	return true


func _take(x: float, z: float, gap: float) -> Vector3:
	_taken.append(Vector3(x, z, gap))
	return Vector3(x, 0, z)


## Slowly drifting specks: soft round dots that always face the camera.
func _motes(size: float, color: Color, amount: int, box: Vector3, center: Vector3, vel: Vector3, life := 10.0, soft := true, additive := false) -> void:
	var p := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * size
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.albedo_texture = _dot(soft)
	m.disable_fog = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	p.material_override = m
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
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	p.position = center
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.85, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = g
	_scenery.add_child(p)


static var _dots := {}
static func _dot(soft: bool) -> GradientTexture2D:
	if not _dots.has(soft):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0] if soft else [0.55, 0.95])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_dots[soft] = t
	return _dots[soft]


# ------------------------------------------------------------------ sea

func _sea() -> void:
	_ground(Shaders.material(Shaders.CAUSTICS, {"noise_tex": Surf.NOISE_TEX}), -90.0)
	var r := Scenery.rng(5)
	# Light shafts from the surface.
	for i in 5:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5, 26)
		q.mesh = qm
		q.material_override = Shaders.material(Shaders.RAYS, {"strength": 0.24})
		q.position = Vector3(-10 + i * 5.0 + r.randf_range(-1, 1), 10, -18 - i * 2)
		q.rotation_degrees = Vector3(0, 0, 18)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scenery.add_child(q)
	# Far reef walls fading into the blue.
	_ridge(-34, 1.5, 6.5, Color("#2a8ab0"), Color("#155e86"), 31, 4.0)
	_ridge(-24, 0.3, 2.4, Color("#3a9ab8"), Color("#1d6a8e"), 32, 3.0)
	# Two reefs, one on each side, and a few things in between, all low.
	var coral_cols := [Color("#ff6f91"), Color("#ff9a5c"), Color("#ffcf5a"), Color("#d763b8"), Color("#9d7bff")]
	_reef(Vector3(1.75, 0, -7.0), 1.0, coral_cols, r)
	_reef(Vector3(-3.4, 0, -11.5), 1.3, coral_cols, r)
	_reef(Vector3(4.6, 0, -14.0), 1.4, coral_cols, r)
	var n := 0
	for q in _spots(r, 30, -4.6, -21.0, 0.62):
		match n % 4:
			0: Scenery.rock(_scenery, q, r.randf_range(0.25, 0.5), Color("#8fa6b8"), n)
			1: _coral(q, coral_cols[n % 5], r, r.randf_range(0.7, 1.1))
			2: _seaweed(q, r, r.randf_range(0.9, 1.9))
			3: _starfish(q, coral_cols[(n + 2) % 5], r)
		n += 1
	# Fishes, small and far.
	for i in 9:
		var kind := [[Color("#ff9a2e"), Color("#fff4e0"), 3.0], [Color("#ffd93f"), Color("#fffbe0"), 0.0], [Color("#4cc9f0"), Color("#e6fbff"), 2.0], [Color("#ff7eb6"), Color("#fff0f7"), 0.0]][i % 4] as Array
		var f := _fish(kind[0], kind[1], kind[2], r.randf_range(0.4, 0.62))
		f.position = Vector3(r.randf_range(-16, 16), 2.4 + i * 0.75, -9.0 - (i * 5 % 9) * 1.4)
		var sp := r.randf_range(0.35, 0.8) * (1 if i % 2 else -1)
		f.rotation_degrees.y = 0 if sp > 0 else 180
		_a(f, "swim", sp)
	# Little bubbles rising and floating plankton.
	_motes(0.1, Color(0.85, 0.97, 1.0, 0.5), 30, Vector3(10, 1, 7), Vector3(0, 0, -10), Vector3(0, 0.9, 0), 9.0, false)
	_motes(0.07, Color(0.75, 1.0, 0.95, 0.5), 50, Vector3(12, 6, 8), Vector3(0, 5, -10), Vector3(0.12, 0.05, 0), 10.0)


## A heap of rocks with corals growing around and seaweed behind.
func _reef(at: Vector3, s: float, cols: Array, r: RandomNumberGenerator) -> void:
	_take(at.x, at.z, 1.9 * s)
	var stone := Color("#8fa6b8")
	Scenery.rock(_scenery, at, 0.78 * s, stone, int(at.z * -3))
	Scenery.rock(_scenery, at + Vector3(0.95, 0, 0.35) * s, 0.42 * s, stone, 2)
	Scenery.rock(_scenery, at + Vector3(-0.9, 0, 0.15) * s, 0.36 * s, stone, 4)
	for k in 5:
		var a := 0.35 + k * 0.62
		_coral(at + Vector3(cos(a) * 1.35, 0, sin(a) * 1.15 + 0.1) * s, cols[(k + int(at.z * -1)) % 5], r, r.randf_range(0.7, 1.0) * s)
	for k in 3:
		_seaweed(at + Vector3(-0.8 + k * 0.8, 0, -1.25) * s, r, r.randf_range(1.6, 2.3) * s)


var _coral_kind := 0
func _coral(pos: Vector3, col: Color, r: RandomNumberGenerator, s := 1.0) -> void:
	var n := Gfx.node(_scenery, pos, Vector3(0, r.randf() * 360, 0), Vector3.ONE * s)
	var m := Surf._m("coral|" + col.to_html(), Shaders.CORAL, {"noise_tex": Surf.NOISE_TEX, "base": col})
	Surf.contact(n, Vector3(0, 0.015, 0), Vector2(0.95, 0.95), 0.3)
	_coral_kind += 1
	match _coral_kind % 3:
		0: # Branches.
			for i in 6:
				var a := TAU * i / 6.0 + r.randf() * 0.4
				var h := r.randf_range(0.45, 0.85)
				var out := Vector3(cos(a), 0, sin(a))
				Gfx.tube(n, [Vector3(0, -0.02, 0), out * 0.12 + Vector3(0, h * 0.45, 0), out * 0.26 + Vector3(0, h, 0)], [0.075, 0.062, 0.052], m, 10, 4)
				Gfx.sphere(n, 0.054, m, out * 0.26 + Vector3(0, h, 0), Vector3.ONE, Vector3.ZERO, 12)
				if i % 2 == 0:
					Gfx.tube(n, [out * 0.12 + Vector3(0, h * 0.45, 0), out * 0.3 + Vector3(0, h * 0.62, 0)], [0.045, 0.038], m, 8, 3)
					Gfx.sphere(n, 0.039, m, out * 0.3 + Vector3(0, h * 0.62, 0), Vector3.ONE, Vector3.ZERO, 10)
		1: # Brain coral.
			Gfx.sphere(n, 0.36, m, Vector3(0, 0.1, 0), Vector3(1, 0.8, 1), Vector3.ZERO, 28)
		2: # Tubes with a dark opening.
			for i in 5:
				var a := TAU * i / 5.0
				var h: float = [0.62, 0.4, 0.52, 0.34, 0.46][i]
				var c := Vector3(cos(a) * 0.16, 0, sin(a) * 0.16)
				Gfx.lathe(n, [Vector2(0.075, -0.02), Vector2(0.08, h * 0.6), Vector2(0.105, h), Vector2(0.075, h + 0.015), Vector2(0.06, h - 0.06), Vector2(0.0, h - 0.08)], m, c, Vector3(sin(a) * 10, 0, -cos(a) * 10), Vector3.ONE, 16, 3)


func _seaweed(pos: Vector3, r: RandomNumberGenerator, h: float) -> void:
	var m := Shaders.material(Shaders.SWAY, {"color": Color.from_hsv(r.randf_range(0.30, 0.42), 0.62, r.randf_range(0.5, 0.72)), "amount": 0.1, "height": h})
	var n := Gfx.node(_scenery, pos)
	Surf.contact(n, Vector3(0, 0.014, 0), Vector2(0.7, 0.7), 0.3)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		var hh: float = h * [1.0, 0.72, 0.86, 0.55][i]
		var pts := []
		for k in 7:
			var t := k / 6.0
			pts.append(Vector3(cos(a), 0, sin(a)) * (0.06 + t * 0.16) + Vector3(sin(k * 1.5 + i) * 0.05 * t, hh * t - 0.02, 0))
		var blade := Gfx.tube(n, pts, [0.035, 0.06, 0.07, 0.065, 0.05, 0.03, 0.004], m, 8, 3)
		blade.scale = Vector3(1, 1, 0.45)


func _starfish(pos: Vector3, col: Color, r: RandomNumberGenerator) -> void:
	Surf.contact(_scenery, pos + Vector3(0, 0.013, 0), Vector2(0.7, 0.7), 0.3)
	Gfx.puffy(_scenery, Gfx.star_pts(0.26, 0.5), 0.13, Surf._m("coral|" + col.to_html(), Shaders.CORAL, {"noise_tex": Surf.NOISE_TEX, "base": col}), pos + Vector3(0, 0.04, 0), Vector3(-90, r.randf() * 72, 0))


func _fish(col: Color, belly: Color, stripes: float, s: float) -> Node3D:
	var f := Gfx.node(_scenery, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * s)
	var m := Surf._m("fish|%s|%s" % [col.to_html(), stripes], Shaders.FISH, {"col": col, "belly": belly, "stripes": stripes})
	var fin := Gfx.mat(col.darkened(0.12), 0.5, 0.0, 0.15)
	Gfx.sphere(f, 0.4, m, Vector3.ZERO, Vector3(1.3, 0.92, 0.55), Vector3.ZERO, 28)
	var tail := Gfx.node(f, Vector3(-0.46, 0, 0))
	tail.name = "Tail"
	Gfx.puffy(tail, Gfx.smooth_pts([Vector2(0.05, 0.05), Vector2(-0.32, 0.3), Vector2(-0.24, 0), Vector2(-0.32, -0.3), Vector2(0.05, -0.05)], 5), 0.08, fin)
	Gfx.puffy(f, Gfx.smooth_pts([Vector2(-0.26, 0.28), Vector2(-0.14, 0.5), Vector2(0.14, 0.44), Vector2(0.2, 0.28)], 5), 0.08, fin)
	for z in [-1, 1]:
		Gfx.sphere(f, 0.11, fin, Vector3(0.0, -0.1, 0.23 * z), Vector3(1.1, 0.6, 0.3), Vector3(0, 25 * z, -25), 12)
		Gfx.sphere(f, 0.085, Gfx.mat("#ffffff", 0.2, 0.0, 0.0), Vector3(0.3, 0.09, 0.145 * z), Vector3(1, 1, 0.6), Vector3(0, -28 * z, 0), 16)
		Gfx.sphere(f, 0.05, Gfx.mat("#16233f", 0.15, 0.0, 0.0), Vector3(0.325, 0.09, 0.18 * z), Vector3(1, 1, 0.6), Vector3(0, -28 * z, 0), 14)
	return f


# ------------------------------------------------------------------ space

func _space() -> void:
	_ground(Scenery.moon_ground(Color("#a79fd6")))
	var r := Scenery.rng(9)
	# Low hills on the horizon.
	_ridge(-80, 1.0, 5.5, Color("#8a80bd"), Color("#5c5490"), 41, 5.0)
	_ridge(-50, 0.2, 2.2, Color("#a096d2"), Color("#7068a6"), 42, 4.0)
	# Craters, rocks and crystals.
	var n := 0
	for q in _spots(r, 26, -4.8, -30.0, 0.9):
		match n % 4:
			0, 2:
				var s := r.randf_range(0.45, 0.85)
				Gfx.torus(_scenery, s * 0.72, s * 1.15, Scenery.moon_ground(Color("#b4acdf")), q, Vector3.ZERO, Vector3(1, 0.34, 1))
				Surf.contact(_scenery, q + Vector3(0, 0.014, 0), Vector2.ONE * s * 1.9, 0.45, Vector2(0.45, 0.45))
			1: Scenery.rock(_scenery, q, r.randf_range(0.25, 0.6), Color("#8d86b8"), n)
			3: crystals(_scenery, q, r.randf_range(0.8, 1.3), n)
		n += 1
	# A ringed planet, a blue world and a small moon.
	var planet := Gfx.node(_scenery, Vector3(5.5, 19, -95), Vector3(0, 0, -14))
	Shaders.puff(planet, 17.0, Color(1.0, 0.6, 0.45, 0.22), Vector3(0, 0, -6), true, 2.0)
	var ball := Gfx.sphere(planet, 4.6, House3D._planet("#ffb27a", "#f0784f"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 56)
	_a(ball, "spin", 0.02)
	var ring := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2.ONE * 19.0
	ring.mesh = rm
	ring.material_override = Shaders.material(Shaders.RING)
	ring.rotation_degrees = Vector3(14, 0, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet.add_child(ring)
	var blue := Gfx.sphere(_scenery, 1.7, House3D._planet("#4fa8f0", "#7fe0c0"), Vector3(-8.5, 25, -90), Vector3.ONE, Vector3(0, 0, 18), 40)
	_a(blue, "spin", 0.03)
	Gfx.sphere(_scenery, 0.7, House3D._planet("#dfe4f7", "#b7bdd8"), Vector3(-4.8, 14.5, -90), Vector3.ONE, Vector3.ZERO, 28)
	# A few floating rocks in the distance.
	for i in 5:
		var rk := Scenery.rock(_scenery, Vector3([-7.0, 6.9, -3.2, 10.5, -10.0][i], [6.6, 15.6, 5.6, 6.0, 12.0][i], -46.0 - i), r.randf_range(0.4, 0.75), Color("#8d86b8"), i + 2)
		rk.rotation_degrees = Vector3(r.randf() * 360, r.randf() * 360, 0)
		_a(rk, "bob", rk.position.y)
	_motes(0.08, Color(0.85, 0.85, 1.0, 0.7), 36, Vector3(12, 7, 8), Vector3(0, 6, -12), Vector3(-0.2, 0, 0), 12.0, true, true)


static func crystals(parent: Node3D, at: Vector3, s: float, seed_v: int) -> void:
	var r := Scenery.rng(seed_v)
	var n := Gfx.node(parent, at, Vector3.ZERO, Vector3.ONE * s)
	Surf.contact(n, Vector3(0, 0.014, 0), Vector2(0.9, 0.9), 0.35)
	for k in 4:
		var a := TAU * k / 3.0 + r.randf() * 0.5
		var h: float = [0.72, 0.46, 0.38, 0.3][k]
		var lean := 0.0 if k == 0 else 22.0
		var c := Gfx.node(n, Vector3.ZERO if k == 0 else Vector3(cos(a), 0, sin(a)) * 0.15, Vector3(sin(a) * lean, 0, -cos(a) * lean))
		var m := Surf._m("gem|%d" % (seed_v % 3), Shaders.GEM, {"tint": [Color("#b18cff"), Color("#6fd3ff"), Color("#ff8fd0")][seed_v % 3]})
		var w := 0.085 if k == 0 else 0.065
		Gfx.lathe(c, [Vector2(w * 0.8, -0.04), Vector2(w, h * 0.78), Vector2(0.0, h)], m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 6, 1)


# ------------------------------------------------------------------ sky

func _sky() -> void:
	var r := Scenery.rng(13)
	# A sea of clouds: rows getting bluer and hazier with distance.
	var far_lit := Color("#dcefff")
	var far_shade := Color("#a9d2f7")
	var rows := [[-78.0, 6.4, 5], [-52.0, 4.6, 5], [-36.0, 3.3, 5], [-25.0, 2.5, 5], [-17.0, 1.9, 5], [-11.0, 1.45, 5], [-6.5, 1.15, 5], [-2.8, 0.95, 7], [0.8, 0.9, 7], [4.0, 0.7, 7]]
	for i in rows.size():
		var z: float = rows[i][0]
		var s: float = rows[i][1]
		var n: int = rows[i][2]
		var k := clampf(1.0 - i / 6.0, 0.0, 1.0)
		var lit := Color.WHITE.lerp(far_lit, k)
		var shade := Color("#78b0ee").lerp(far_shade, k)
		for j in n * 2 + 1:
			var x := (j - n) * s * 2.05 + (s if i % 2 else 0.0) + r.randf_range(-0.25, 0.25) * s
			var c := Scenery.cloud(_scenery, Vector3(x, -s * 0.62 + r.randf_range(-0.12, 0.12) * s, z), s, i * 5 + j, lit, shade)
			(c.get_child(0) as MeshInstance3D).material_override = Surf.cloud(lit, shade, CLOUD_SUN)
	# Floating islands with trees, on both sides.
	for q in [[Vector3(-4.6, 5.0, -24), 1.7, 2.1, 30], [Vector3(5.2, 2.9, -27), 1.5, 1.7, 33], [Vector3(8.6, 9.2, -46), 2.0, 2.4, 31], [Vector3(-13.0, 3.2, -34), 2.2, 2.2, 32], [Vector3(14.0, 5.0, -34), 2.0, 2.0, 34]]:
		var isl := Scenery.island(_scenery, q[1], q[0], q[3])
		Scenery.tree(isl, Vector3(-0.15 * q[1], 0, 0), q[2], q[3] % 4)
		Scenery.rock(isl, Vector3(0.62 * q[1], 0, 0.1), 0.16, Color("#aab4c4"), q[3])
		_a(isl, "bob", isl.position.y)
	# Hot-air balloons far away.
	var i_b := 0
	for q in [[Vector3(3.6, 12.6, -44), "#ff6b6b", "#fff1d6"], [Vector3(-7.4, 15.5, -62), "#7c5cff", "#ffd93f"], [Vector3(13.0, 11.0, -50), "#2ec4b6", "#ffffff"]]:
		var b := Gfx.node(_scenery, q[0], Vector3(0, 20 * i_b, 0))
		var skin := Surf._m("balloon|%d" % i_b, Shaders.BALLOON, {"a": Color(q[1]), "b": Color(q[2])})
		Gfx.lathe(b, [Vector2(0.0, 1.35), Vector2(0.75, 1.15), Vector2(1.18, 0.35), Vector2(1.0, -0.45), Vector2(0.5, -1.15), Vector2(0.3, -1.4), Vector2(0.24, -1.4), Vector2(0.0, -1.2)], skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 48, 4)
		Gfx.rbox(b, Vector3(0.44, 0.34, 0.44), Surf.wood("#b07a48", "x"), Vector3(0, -2.05, 0), Vector3.ZERO, 0.4)
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				Gfx.rod(b, Vector3(sx * 0.18, -1.9, sz * 0.18), Vector3(sx * 0.2, -1.38, sz * 0.2), 0.014, Gfx.mat("#7a5a3c", 0.8), 6)
		_a(b, "bob", b.position.y)
		i_b += 1
	# Birds.
	for i in 4:
		var bird := Gfx.node(_scenery, Vector3(r.randf_range(-14, 14), 6.5 + i * 1.7, -20.0 - i * 3))
		var white := Gfx.mat("#ffffff", 0.7, 0.0, 0.1)
		Gfx.sphere(bird, 0.13, white, Vector3.ZERO, Vector3(1.7, 0.8, 0.8), Vector3.ZERO, 16)
		Gfx.sphere(bird, 0.085, white, Vector3(0.2, 0.05, 0), Vector3.ONE, Vector3.ZERO, 14)
		Gfx.cone(bird, 0.03, 0.08, Gfx.mat("#ffa21f", 0.5), Vector3(0.31, 0.04, 0), Vector3(0, 0, -90), 10)
		for s in ["WL", "WR"]:
			var w := Gfx.node(bird, Vector3(0, 0.03, 0))
			w.name = s
			Gfx.sphere(w, 0.2, white, Vector3(-0.02, 0, 0.24 * (1 if s == "WL" else -1)), Vector3(0.55, 0.1, 1.25), Vector3.ZERO, 14)
		_a(bird, "fly", r.randf_range(0.6, 1.0))


# ------------------------------------------------------------------ volcano

func _volcano() -> void:
	_ground(Shaders.material(Shaders.BASALT, {"noise_tex": Surf.NOISE_TEX}))
	var r := Scenery.rng(17)
	# Far mountain ranges, hazy at the back, darker in front: depth without detail.
	_ridge(-150, 7.0, 15.0, Color("#80465a"), Color("#4a2638"), 3)
	_ridge(-70, 1.2, 4.6, Color("#4e2f3a"), Color("#2c1c24"), 4, 3.0)
	# The big volcano, far back, with a calm glow in the crater and a slow plume of smoke.
	var v := Gfx.node(_scenery, Vector3(5, -0.5, -105))
	var vh := 17.0
	var vm := Shaders.material(Shaders.VOLCANO, {"height": vh, "base": Color("#33202b"), "high": Color("#6e4246")})
	Gfx.lathe(v, [Vector2(34, 0), Vector2(22, 3.5), Vector2(13, 9), Vector2(7, 14.5), Vector2(4.8, 16.6), Vector2(4.4, vh), Vector2(3.6, 16.7), Vector2(0.5, 16.2)], vm, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 64, 4)
	Shaders.puff(v, 16, Color(1.0, 0.4, 0.12, 0.3), Vector3(0, vh + 0.5, 2), true, 2.4)
	for i in 9:
		var pf := Shaders.puff(v, 1.0, Color(0.25, 0.14, 0.16, 0.0), Vector3(0, vh + 1.0, 0), false, 1.4)
		_anim.append([pf, "plume", float(i) / 9.0, {"y0": vh + 1.0, "rise": 22.0, "lean": 9.0, "size": r.randf_range(7.0, 10.0), "alpha": 0.42, "speed": 1.0 / 60.0}])
	# Lava river across the scene, its banks melting into the ground.
	var lava := MeshInstance3D.new()
	lava.name = "Lava"
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 3.6)
	lava.mesh = pm
	lava.material_override = Shaders.material(Shaders.LAVA, {"noise_tex": Surf.NOISE_TEX})
	lava.position = Vector3(0, 0.02, -11)
	lava.rotation_degrees.y = 5
	_scenery.add_child(lava)
	for i in 5:
		_taken.append(Vector3(-8 + i * 4, -11 - (-8 + i * 4) * 0.087, 2.2))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ff7a2a")
	lamp.light_energy = 1.6
	lamp.omni_range = 9
	lamp.position = Vector3(0, 1.3, -11)
	_scenery.add_child(lamp)
	# Basalt columns: honeycombs of different heights, on the sides.
	for c in [Vector3(3.5, 0, -15.5), Vector3(-4.6, 0, -17.5), Vector3(7.6, 0, -24), Vector3(-8.5, 0, -27)]:
		_take(c.x, c.z, 1.7)
		basalt(_scenery, c, 0.42, r, 0.5, 2.6)
	var n := 0
	for q in _spots(r, 22, -4.8, -32.0, 0.85, 0.25):
		if n % 3 == 0:
			vent(_scenery, q, r.randf_range(0.7, 1.0))
		else:
			Scenery.rock(_scenery, q, r.randf_range(0.3, 0.7), Color("#7a5a62"), n)
		n += 1
	# A few slow embers.
	_motes(0.1, Color(1.0, 0.6, 0.2, 0.9), 24, Vector3(12, 1, 8), Vector3(0, 0.5, -12), Vector3(0.12, 0.6, 0), 10.0, true, true)


## Six-sided columns packed like a honeycomb around c.
static func basalt(parent: Node3D, c: Vector3, rr: float, r: RandomNumberGenerator, h0: float, h1: float) -> void:
	var m := Surf._m("basaltc", Shaders.STONE, {"noise_tex": Surf.NOISE_TEX, "base": Color("#6f5158")})
	for i in 7:
		var a := TAU * i / 6.0
		var off := Vector3.ZERO if i == 6 else Vector3(cos(a), 0, sin(a)) * rr * 1.76
		var h := h1 if i == 6 else lerpf(h0, h1 * 0.8, r.randf())
		Gfx.lathe(parent, [Vector2(rr, -0.05), Vector2(rr, h - 0.07), Vector2(rr - 0.07, h), Vector2(0.0, h)], m, c + off, Vector3(0, 0, 0), Vector3.ONE, 6, 1)


## Small vent with a glowing mouth and a wisp of steam.
static func vent(parent: Node3D, pos: Vector3, s: float) -> void:
	var n := Gfx.node(parent, pos, Vector3.ZERO, Vector3.ONE * s)
	_cone_vent(n)
	Shaders.puff(n, 1.6, Color(1.0, 0.45, 0.15, 0.22), Vector3(0, 0.75, 0), true, 2.0)


static func _cone_vent(n: Node3D) -> void:
	Surf.contact(n, Vector3(0, 0.022, 0), Vector2(1.9, 1.9), 0.45, Vector2(0.4, 0.4))
	Gfx.lathe(n, [Vector2(0.74, -0.03), Vector2(0.6, 0.1), Vector2(0.42, 0.42), Vector2(0.33, 0.62), Vector2(0.27, 0.64), Vector2(0.22, 0.56), Vector2(0.0, 0.52)], Shaders.material(Shaders.VENT, {"noise_tex": Surf.NOISE_TEX}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 40, 4)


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
	var snow := Surf._m("snow", Shaders.SNOW, {"noise_tex": Surf.NOISE_TEX})
	_ground(snow, -21.0)
	var r := Scenery.rng(23)
	# Open water with ice floes behind the snow.
	var water := MeshInstance3D.new()
	water.name = "GroundWater"
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 110)
	water.mesh = pm
	water.material_override = Shaders.water(Color("#0a3358"), Color("#2f86ad"), 0.6)
	water.position = Vector3(0, -0.12, -75)
	_scenery.add_child(water)
	for i in 9:
		var at := Vector3(-16 + i * 4 + r.randf_range(-0.8, 0.8), -0.1, -25.0 - (i * 4 % 9) * 1.5)
		var s := r.randf_range(0.9, 1.5)
		Gfx.lathe(_scenery, [Vector2(s, -0.1), Vector2(s * 1.02, 0.12), Vector2(s * 0.94, 0.2), Vector2(0, 0.21)], snow, at, Vector3(0, r.randf() * 90, 0), Vector3(1.0, 1.0, 0.75), 9, 2)
	# Snowy mountains on the horizon.
	_ridge(-110, 5.0, 14.0, Color("#c4def6"), Color("#5a84b4"), 51, 6.0)
	# Icebergs.
	for q in [[Vector3(6.6, 0, -47), 1.0, 1], [Vector3(-7.6, 0, -52), 1.25, 2], [Vector3(-17, 0, -46), 1.1, 3], [Vector3(17, 0, -50), 1.3, 4]]:
		_berg(q[0], q[1], q[2])
	# Igloo with its tunnel.
	var ig := Gfx.node(_scenery, Vector3(2.5, 0, -11.5), Vector3(0, -24, 0))
	_take(2.5, -11.5, 2.4)
	var bricks := Shaders.masonry("#f2f8ff", "#a9c6e6", Vector2(0.52, 0.27), 1.1, 0.7, 0.02)
	Surf.contact(ig, Vector3(0, 0.016, 0.2), Vector2(4.0, 4.2), 0.32, Vector2(0.5, 0.5))
	Gfx.sphere(ig, 1.3, bricks, Vector3.ZERO, Vector3(1, 0.92, 1), Vector3.ZERO, 44)
	Gfx.slab(ig, Gfx.arch_pts(1.0, 0.85), 1.0, Gfx.mat("#e3f0fd", 0.7, 0.0, 0.1), Vector3(0, 0, 1.35))
	Gfx.slab(ig, Gfx.arch_pts(1.12, 0.92), 0.16, Gfx.mat("#ffffff", 0.7, 0.0, 0.1), Vector3(0, 0, 1.82))
	Gfx.slab(ig, Gfx.arch_pts(0.72, 0.68), 0.04, Gfx.glow("#ffb45e", 0.55), Vector3(0, 0, 1.892))
	# Penguins in a small group, and firs.
	for q in [[Vector3(0.3, 0, -7.9), 8.0, 0.8], [Vector3(1.0, 0, -9.0), -20.0, 0.66], [Vector3(-3.6, 0, -13.0), 30.0, 1.0]]:
		var pg := _penguin()
		pg.position = q[0]
		pg.rotation_degrees.y = q[1]
		pg.scale = Vector3.ONE * q[2]
		_take(q[0].x, q[0].z, 0.5)
		_a(pg, "sway", 0.05)
	var n := 0
	for q in _spots(r, 18, -5.0, -19.0, 0.95, 0.3):
		if n % 3 < 2:
			Scenery.pine(_scenery, q, r.randf_range(1.2, 2.1), Color("#3a9080"), true)
		else:
			Gfx.sphere(_scenery, r.randf_range(0.5, 0.8), snow, q + Vector3(0, -0.12, 0), Vector3(1.0, 0.5, 0.9), Vector3.ZERO, 24)
		n += 1
	# Snowfall.
	_motes(0.11, Color(1, 1, 1, 0.85), 90, Vector3(11, 6, 8), Vector3(0, 6, -7), Vector3(0.12, -0.6, 0), 12.0)


## Iceberg: a few chiselled blocks standing in the water.
func _berg(at: Vector3, s: float, seed_v: int) -> void:
	var r := Scenery.rng(seed_v)
	var n := Gfx.node(_scenery, at, Vector3(0, r.randf() * 60, 0), Vector3.ONE * s)
	var m := Surf._m("berg", Shaders.BERG, {"noise_tex": Surf.NOISE_TEX})
	for k in 4:
		var h: float = [7.5, 4.6, 5.6, 3.0][k]
		var w: float = [2.7, 2.1, 2.2, 1.7][k]
		var a := k * 2.1
		Gfx.lathe(n, [Vector2(w, -0.6), Vector2(w * 0.86, h * 0.35), Vector2(w * 0.5, h * 0.8), Vector2(w * 0.12, h), Vector2(0, h)], m, Vector3.ZERO if k == 0 else Vector3(cos(a) * 2.4, 0, sin(a) * 1.2), Vector3(0, r.randf() * 60, r.randf_range(-7, 7)), Vector3.ONE, 7, 1)


func _penguin() -> Node3D:
	var p := Gfx.node(_scenery)
	var black := Gfx.mat("#2b3350", 0.55, 0.0, 0.15)
	var orange := Gfx.mat("#ffa21f", 0.5, 0.0, 0.1)
	Surf.contact(p, Vector3(0, 0.017, 0), Vector2(1.0, 0.9), 0.35)
	Gfx.sphere(p, 0.35, Shaders.material(Shaders.PENGUIN), Vector3(0, 0.5, 0), Vector3(1, 1.38, 0.95), Vector3.ZERO, 40)
	Gfx.cone(p, 0.05, 0.13, orange, Vector3(0, 0.76, 0.31), Vector3(90, 0, 0), 16)
	for s in [-1, 1]:
		Gfx.sphere(p, 0.036, Gfx.mat("#16233f", 0.15, 0.0, 0.0), Vector3(0.098 * s, 0.83, 0.235), Vector3(1, 1.15, 0.7), Vector3.ZERO, 14)
		Gfx.sphere(p, 0.011, Gfx.unshaded(Color.WHITE), Vector3(0.09 * s, 0.846, 0.262), Vector3.ONE, Vector3.ZERO, 8)
		Gfx.sphere(p, 0.17, black, Vector3(0.365 * s, 0.48, 0.02), Vector3(0.28, 1.25, 0.62), Vector3(0, 0, 16 * s), 18)
		Gfx.sphere(p, 0.09, orange, Vector3(0.13 * s, 0.03, 0.17), Vector3(1, 0.4, 1.5), Vector3(0, 14 * s, 0), 14)
	return p


# ------------------------------------------------------------------ mascot's perch and spitters

## What the mascot and its pet stand on. The top is at y = perch_top.
func _make_perch(n: Node3D) -> void:
	_taken.append(Vector3(-1.2, PERCH_Z, 1.6))
	var t := perch_top
	match theme:
		"sea", "volcano", "arctic":
			var m: ShaderMaterial = {
				"sea": Surf._m("perch_sea", Shaders.STONE, {"noise_tex": Surf.NOISE_TEX, "base": Color("#9db3c2")}),
				"volcano": Surf._m("perch_v", Shaders.STONE, {"noise_tex": Surf.NOISE_TEX, "base": Color("#7d5c64")}),
				"arctic": Surf._m("snow", Shaders.SNOW, {"noise_tex": Surf.NOISE_TEX}),
			}[theme]
			var mi := MeshInstance3D.new()
			mi.name = "Perch"
			mi.mesh = _ledge(t)
			mi.material_override = m
			n.add_child(mi)
			Surf.contact(n, Vector3(0, 0.018, 0), Vector2(3.4, 2.4), 0.45, Vector2(0.55, 0.5))
			if theme == "sea":
				_starfish(Vector3.ZERO, Color("#ffcf5a"), Scenery.rng(1))
				var sf := _scenery.get_child(-1) as Node3D
				_scenery.get_child(-2).queue_free()
				sf.reparent(n, false)
				sf.position = Vector3(0.72, 0.27, 0.72)
				sf.rotation_degrees = Vector3(-22, 0, 12)
		"space":
			# A little flying saucer.
			Gfx.lathe(n, [Vector2(0, t - 0.36), Vector2(0.5, t - 0.33), Vector2(1.16, t - 0.17), Vector2(1.24, t - 0.1), Vector2(1.16, t - 0.03), Vector2(0.95, t), Vector2(0, t)], Gfx.mat("#e8ebf8", 0.35, 0.1, 0.15), Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1, 0.7), 56, 4)
			for k in 12:
				var a := TAU * k / 12.0
				Gfx.sphere(n, 0.055, Gfx.glow([Color("#6fd3ff"), Color("#ffd93f"), Color("#ff8fd0")][k % 3], 0.6), Vector3(cos(a) * 1.23 * 0.9, t - 0.1, sin(a) * 1.23 * 0.7), Vector3.ONE, Vector3.ZERO, 12)
			Shaders.puff(n, 2.4, Color(0.5, 0.75, 1.0, 0.35), Vector3(0, t - 0.42, 0), true, 1.8)
			Surf.contact(n, Vector3(0, 0.018, 0), Vector2(2.9, 2.1), 0.4)
		"sky":
			var c := Scenery.cloud(n, Vector3(0, t - 0.62, 0), 0.92, 4)
			c.scale = Vector3(0.92, 0.62, 0.9)
			(c.get_child(0) as MeshInstance3D).material_override = Surf.cloud(Color.WHITE, Color("#78b0ee"), CLOUD_SUN)


## Flat-topped rock with a soft uneven edge.
static func _ledge(h: float) -> ArrayMesh:
	var r := Scenery.rng(8)
	var ph := Scenery._phases(r, 4)
	return Scenery._polar(48, 8, func(i: int, a: float) -> Vector3:
		var w := 1.0 + 0.05 * Scenery._wave(a, ph, [3, 5, 7, 4])
		var e := w / sqrt(pow(cos(a) / 1.22, 2.0) + pow(sin(a) / 0.82, 2.0))
		var y := h
		var k := 0.0
		match i:
			0: k = 0.0
			1: k = 0.5
			2: k = 0.88
			3: k = 0.96; y = h - 0.02
			4: k = 1.01; y = h - 0.08
			5: k = 1.05; y = h * 0.6
			6: k = 1.12; y = h * 0.2
			7: k = 1.18; y = -0.05
		return Vector3(e * k, y, 0))


static func _shell_mesh() -> ArrayMesh:
	# Scallop: ribs fanning out from the hinge (at -z), a wavy lip.
	return Scenery._polar(96, 9, func(i: int, a: float) -> Vector3:
		var t := i / 8.0
		var fan := atan2(cos(a) * t, sin(a) * t + 1.15)
		var rib := cos(fan * 21.0)
		var front := smoothstep(-0.6, 0.3, sin(a))
		var rad := t * (1.0 + 0.045 * rib * front * smoothstep(0.6, 1.0, t))
		var y := 0.46 * pow(maxf(0.0, 1.0 - t * t), 0.55) + 0.035 * rib * front * smoothstep(0.1, 0.5, t) * (1.0 - t * 0.6)
		return Vector3(rad, y, 0))


func _make_spitter(s: Node3D, i: int) -> void:
	match theme:
		"sea":
			# A scallop that opens to let the bubble out, a pearl inside.
			var col: Color = [Color("#ff9db8"), Color("#ffc48a"), Color("#c9a2ff")][i]
			var shell := Surf._m("shell|%d" % i, Shaders.SHELL, {"base": col})
			var mesh := Gfx._cached("scallop", _shell_mesh)
			Surf.contact(s, Vector3(0, 0.016, 0), Vector2(2.1, 1.9), 0.4, Vector2(0.4, 0.4))
			var low := Gfx._mi(mesh, shell, Vector3(0, 0.24, 0), Vector3(0.7, 0.55, 0.62), Vector3(180, 180, 0))
			s.add_child(low)
			Gfx.cyl(s, 0.63, 0.6, 0.03, Gfx.mat("#ff7fa6", 0.35, 0.0, 0.2), Vector3(0, 0.235, 0), Vector3.ZERO, 40).scale.z = 0.88
			Gfx.sphere(s, 0.15, Gfx.mat("#fffaf4", 0.12, 0.1, 0.35), Vector3(0, 0.34, 0.16), Vector3.ONE, Vector3.ZERO, 24)
			var lid := Gfx.node(s, Vector3(0, 0.27, -0.56))
			lid.name = "Lid"
			lid.add_child(Gfx._mi(mesh, shell, Vector3(0, 0.0, 0.56), Vector3(0.7, 0.72, 0.62)))
			Gfx.cyl(lid, 0.6, 0.63, 0.03, Gfx.mat("#ffe0ea", 0.3, 0.0, 0.2), Vector3(0, 0.0, 0.56), Vector3.ZERO, 40).scale.z = 0.88
		"space":
			# A little launch pad with a glowing core.
			Surf.contact(s, Vector3(0, 0.016, 0), Vector2(2.1, 2.1), 0.45, Vector2(0.5, 0.5))
			Gfx.lathe(s, [Vector2(0.74, -0.02), Vector2(0.72, 0.12), Vector2(0.62, 0.2), Vector2(0.5, 0.21), Vector2(0.46, 0.12), Vector2(0, 0.1)], Gfx.mat("#dfe3f5", 0.4, 0.1, 0.15), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 48, 3)
			Gfx.cyl(s, 0.4, 0.4, 0.03, Gfx.glow("#b18cff", 1.2), Vector3(0, 0.125, 0), Vector3.ZERO, 40)
			for k in 8:
				var a := TAU * k / 8.0 + 0.39
				Gfx.sphere(s, 0.04, Gfx.glow("#ffd93f", 0.5), Vector3(cos(a) * 0.715, 0.11, sin(a) * 0.715), Vector3.ONE, Vector3.ZERO, 10)
			Shaders.puff(s, 1.5, Color(0.65, 0.5, 1.0, 0.4), Vector3(0, 0.3, 0.1), true)
		"sky":
			var c := Scenery.cloud(s, Vector3(0, -0.12, 0), 0.62, 50 + i)
			(c.get_child(0) as MeshInstance3D).material_override = Surf.cloud(Color("#fff6e6"), Color("#8db4f0"), CLOUD_SUN)
		"volcano":
			_cone_vent(s)
			Shaders.puff(s, 1.3, Color(1.0, 0.45, 0.1, 0.4), Vector3(0, 0.72, 0.1), true)
		"arctic":
			# A hole in the ice, with a rim of snow.
			Gfx.torus(s, 0.44, 0.78, Surf._m("snow", Shaders.SNOW, {"noise_tex": Surf.NOISE_TEX}), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			Gfx.cyl(s, 0.52, 0.52, 0.03, Shaders.water(Color("#0f4a7a"), Color("#4fc3e8"), 3.0), Vector3(0, 0.035, 0), Vector3.ZERO, 40)
			crystals(s, Vector3(0.74, 0.02, -0.18), 0.55, 1)
