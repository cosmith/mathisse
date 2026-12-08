class_name House3D
extends Node3D
## The child's house on a floating island, then a farm, a castle and a space base on three more
## islands joined by bridges. Each stage bought with bricks (Items.HOUSE_STAGES) is a part; the
## next one shows as a blue hologram, and a part that was just built drops into place with dust
## and confetti.

const FW := 3.3
const FD := 2.7
const FH := 0.22
const WW := 3.0
const WD := 2.4
const WH := 1.7
const TOP := FH + WH
const FRONT := WD / 2
const RISE := 1.15
const ISLAND_R := 4.4
## Centre and radius of each chapter's island (chapter 0 is the house).
const ISLANDS := [Vector3.ZERO, Vector3(-10.5, -0.8, -1.5), Vector3(10.5, 0.3, -2.5), Vector3(0, 2.6, -12.5)]
const ISLAND_RADII := [ISLAND_R, 3.6, 4.0, 3.6]

var stage := 0
var flag_color := Color("#ff8fab")
var parts: Array[Node3D] = []
var cat: Node3D
var _flag: Node3D
var _smoke: Array = []
var _spin: Array = [] # [node, axis, speed (rad/s)]
var _bob: Array = [] # [node, base position, height, speed, phase]
var _spin_flags: Array = []
var _flames: Array = []
var _swing: Node3D
var _rocket: Node3D
var _t := 0.0


func setup(st: int, color: Color) -> void:
	stage = st
	flag_color = color
	Scenery.island(self, ISLAND_R, Vector3.ZERO, 77, Color("#86dc6a"))
	var r := Scenery.rng(4)
	for i in 10:
		var a := r.randf() * TAU
		var d := r.randf_range(2.6, ISLAND_R - 0.3)
		Scenery.rock(self, Vector3(cos(a) * d, 0.02, sin(a) * d), r.randf_range(0.1, 0.22), Color("#b8c0cc"), i)
	# Little stone path to the door.
	for i in 5:
		Gfx.cyl(self, 0.22, 0.24, 0.05, Gfx.mat("#d9d4c7", 0.9), Vector3(0.1 * sin(i), 0.02, FRONT + 0.5 + i * 0.55), Vector3.ZERO, 10)
	for i in Items.HOUSE_STAGES.size():
		var p := Node3D.new()
		p.name = "Part%d" % i
		var ch: int = Items.HOUSE_STAGES[i].ch
		p.position = ISLANDS[ch]
		if i < 12:
			_build_part(p, i)
		else:
			_build_extra(p, i, ch)
		add_child(p)
		parts.append(p)
	_refresh()


func _refresh() -> void:
	for i in parts.size():
		var p := parts[i]
		p.visible = i <= stage
		_set_holo(p, i == stage)


func _set_holo(n: Node, holo: bool) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			if holo:
				if not c.has_meta("orig"):
					c.set_meta("orig", c.material_override)
				c.material_override = Shaders.material(Shaders.HOLO)
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif c.has_meta("orig"):
				c.material_override = c.get_meta("orig")
				c.remove_meta("orig")
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_set_holo(c, holo)


## Builds the next part with an animation. Returns its position (for effects).
func build_next() -> Vector3:
	var i := stage
	stage += 1
	_refresh()
	if i >= parts.size():
		return Vector3.ZERO
	var p := parts[i]
	var aabb := _bounds(p)
	var final := p.position
	p.position = final + Vector3(0, 4.0, 0)
	p.scale = Vector3(0.9, 1.15, 0.9)
	var tw := p.create_tween()
	tw.tween_property(p, "position", final, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Sfx.play("thud")
		Fx.flash(self, aabb.get_center() - Vector3(0, aabb.size.y / 2, 0), 3.0, Color(0.85, 0.75, 0.6, 0.6), 0.8)
		Fx.confetti(self, aabb.get_center() + Vector3(0, 1.5, 0), 3.0))
	tw.tween_property(p, "scale", Vector3(1.1, 0.88, 1.1), 0.08)
	tw.tween_property(p, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return aabb.get_center()


func _bounds(n: Node3D) -> AABB:
	var out := AABB(n.global_position, Vector3.ZERO)
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		out = out.merge(mi.global_transform * mi.get_aabb())
	return out


func _process(delta: float) -> void:
	_t += delta
	if _flag:
		_flag.rotation.y = sin(_t * 3.0) * 0.25
		_flag.scale.x = 1.0 + sin(_t * 5.0) * 0.06
	for f in _spin_flags:
		(f as Node3D).rotation.y = sin(_t * 3.0 + f.position.x) * 0.3
	for f in _flames:
		(f as Node3D).scale = Vector3(1, 1.0 + sin(_t * 23.0) * 0.15 + sin(_t * 37.0) * 0.1, 1)
	if _swing:
		_swing.rotation.x = sin(_t * 1.8) * 0.35
	for s in _spin:
		(s[0] as Node3D).rotate_object_local(s[1], s[2] * delta)
	for b in _bob:
		(b[0] as Node3D).position = b[1] + Vector3(0, sin(_t * b[3] + b[4]) * b[2], 0)
	for s in _smoke:
		var m: MeshInstance3D = s[0]
		var k := fmod(_t * 0.35 + s[1], 1.0)
		m.position = s[2] + Vector3(sin(k * 6.0) * 0.15, k * 1.8, 0)
		m.scale = Vector3.ONE * (0.25 + k * 0.7)
		(m.material_override as ShaderMaterial).set_shader_parameter("color", Color(0.95, 0.95, 1.0, 0.55 * (1.0 - k)))


func _build_part(p: Node3D, i: int) -> void:
	var z := -0.3
	match i:
		0: # Foundations.
			Gfx.rbox(p, Vector3(FW, FH, FD), Shaders.material(Shaders.MASONRY, {"brick": Color("#a7a29b"), "mortar": Color("#6f6a66"), "cell": Vector2(0.45, 0.22)}), Vector3(0, FH / 2, z), Vector3.ZERO, 0.85)
		1: # Walls.
			Gfx.box(p, Vector3(WW, WH, WD), Shaders.material(Shaders.MASONRY, {"brick": Color("#e9a06b"), "mortar": Color("#fff1dc")}), Vector3(0, FH + WH / 2, z))
			for x in [-1, 1]:
				for zz in [-1, 1]:
					Gfx.box(p, Vector3(0.16, WH, 0.16), Gfx.mat("#fff1dc", 0.8), Vector3(x * WW / 2, FH + WH / 2, z + zz * WD / 2))
		2: # Door.
			var d := Gfx.node(p, Vector3(0.35, FH, z + FRONT + 0.02))
			Gfx.rbox(d, Vector3(0.62, 1.05, 0.08), Gfx.mat("#8a5a3b", 0.7), Vector3(0, 0.53, 0), Vector3.ZERO, 0.6)
			Gfx.cyl(d, 0.31, 0.31, 0.08, Gfx.mat("#8a5a3b", 0.7), Vector3(0, 1.05, 0), Vector3(90, 0, 0))
			Gfx.sphere(d, 0.05, Gfx.mat("#ffc233", 0.3, 1.0), Vector3(0.2, 0.52, 0.06))
			Gfx.box(d, Vector3(0.9, 0.06, 0.3), Gfx.mat("#d9d4c7", 0.9), Vector3(0, 0.0, 0.12))
		3: # Windows.
			for x in [-0.8]:
				_window(p, Vector3(x, FH + 1.0, z + FRONT + 0.03), 0.0)
			_window(p, Vector3(WW / 2 + 0.03, FH + 1.0, z), 90.0)
			_window(p, Vector3(-WW / 2 - 0.03, FH + 1.0, z), -90.0)
		4: # Roof.
			var roof := Shaders.material(Shaders.MASONRY, {"brick": Color("#d9483b"), "mortar": Color("#8c2a22"), "cell": Vector2(0.3, 0.2), "rough": 0.6})
			var half := WW / 2 + 0.28
			var slope := sqrt(half * half + RISE * RISE)
			var ang := rad_to_deg(atan2(RISE, half))
			for s in [-1, 1]:
				Gfx.box(p, Vector3(slope + 0.1, 0.12, WD + 0.6), roof, Vector3(s * half / 2, TOP + RISE / 2, z), Vector3(0, 0, -ang * s))
			Gfx.prism(p, Vector3(WW, RISE, WD - 0.02), Shaders.material(Shaders.MASONRY, {"brick": Color("#e9a06b"), "mortar": Color("#fff1dc")}), Vector3(0, TOP + RISE / 2, z))
			Gfx.cyl(p, 0.09, 0.09, WD + 0.6, Gfx.mat("#8c2a22", 0.6), Vector3(0, TOP + RISE + 0.03, z), Vector3(90, 0, 0), 12)
		5: # Chimney.
			Gfx.box(p, Vector3(0.38, 0.9, 0.38), Shaders.material(Shaders.MASONRY, {"brick": Color("#b5543f"), "mortar": Color("#e9d8c8"), "cell": Vector2(0.18, 0.09)}), Vector3(0.85, TOP + RISE * 0.55 + 0.3, z - 0.3))
			Gfx.box(p, Vector3(0.48, 0.1, 0.48), Gfx.mat("#7a3a2c", 0.8), Vector3(0.85, TOP + RISE * 0.55 + 0.78, z - 0.3))
			_add_smoke(p, Vector3(0.85, TOP + RISE * 0.55 + 0.9, z - 0.3))
		6: # Flower garden.
			var r := Scenery.rng(31)
			var cols := [Color("#ff6fa8"), Color("#ffd23f"), Color("#ffffff"), Color("#a78bfa"), Color("#ff8a5b")]
			for s in [-1, 1]:
				Gfx.rbox(p, Vector3(1.1, 0.14, 0.5), Gfx.mat("#7a4b2c", 0.95), Vector3(s * 1.0, 0.07, z + FRONT + 0.7), Vector3.ZERO, 0.6)
				for k in 7:
					Scenery.flower(p, Vector3(s * 1.0 + r.randf_range(-0.45, 0.45), 0.12, z + FRONT + 0.7 + r.randf_range(-0.15, 0.15)), cols[k % cols.size()], r.randf_range(1.0, 1.4))
		7: # Big tree.
			Scenery.tree(p, Vector3(-3.0, 0, -0.8), 2.6, 5)
		8: # Fence around the island.
			var wood := Gfx.mat("#f4e3c3", 0.8)
			var n := 34
			for k in n:
				var a := TAU * k / n
				if _gap(a):
					continue
				var pos := Vector3(cos(a), 0, sin(a)) * 4.0
				Gfx.rbox(p, Vector3(0.12, 0.6, 0.06), wood, pos + Vector3(0, 0.3, 0), Vector3(0, -rad_to_deg(a) + 90, 0), 0.5)
				var a2 := TAU * (k + 1) / n
				if not _gap(a2):
					var mid := (Vector3(cos(a), 0, sin(a)) + Vector3(cos(a2), 0, sin(a2))) * 2.0
					Gfx.box(p, Vector3(0.75, 0.07, 0.04), wood, mid + Vector3(0, 0.42, 0), Vector3(0, -rad_to_deg((a + a2) / 2) + 90, 0))
		9: # Flag.
			Gfx.cyl(p, 0.035, 0.045, 2.2, Gfx.mat("#e8eef8", 0.3, 0.8), Vector3(2.4, 1.1, 1.4), Vector3.ZERO, 10)
			Gfx.sphere(p, 0.07, Gfx.mat("#ffc233", 0.3, 1.0), Vector3(2.4, 2.22, 1.4))
			var fp := Gfx.node(p, Vector3(2.43, 1.9, 1.4))
			Gfx.box(fp, Vector3(0.8, 0.5, 0.03), Gfx.mat(flag_color, 0.6), Vector3(0.4, 0, 0))
			_flag = fp
			Gfx.slab(fp, Gfx.star_pts(0.14), 0.05, Gfx.mat("#ffffff", 0.5), Vector3(0.4, 0, 0.0))
		10: # Cat.
			cat = ItemArt.cat(Color("#ff9f43"))
			cat.position = Vector3(-0.35, FH, z + FRONT + 0.35)
			cat.scale = Vector3.ONE * 1.3
			cat.rotation_degrees.y = 20
			p.add_child(cat)
		11: # Rainbow.
			var cols := [Color("#ff4d6d"), Color("#ff9a2e"), Color("#ffd23f"), Color("#5be37d"), Color("#4cc9f0"), Color("#8b5cf6")]
			for k in cols.size():
				var rr := 4.6 - k * 0.16
				var pts := []
				for s in 17:
					var a := PI * s / 16.0
					pts.append(Vector3(cos(a) * rr, sin(a) * rr * 0.85, -2.4))
				Gfx.tube(p, pts, 0.085, Gfx.glow(cols[k], 0.6), 8, 3)


func _window(p: Node3D, pos: Vector3, rot_y: float) -> void:
	var w := Gfx.node(p, pos, Vector3(0, rot_y, 0))
	Gfx.box(w, Vector3(0.62, 0.62, 0.06), Gfx.mat("#ffffff", 0.6), Vector3.ZERO)
	Gfx.box(w, Vector3(0.5, 0.5, 0.07), Gfx.glow("#ffe9a8", 1.2), Vector3(0, 0, 0.005))
	Gfx.box(w, Vector3(0.04, 0.5, 0.08), Gfx.mat("#ffffff", 0.6), Vector3.ZERO)
	Gfx.box(w, Vector3(0.5, 0.04, 0.08), Gfx.mat("#ffffff", 0.6), Vector3.ZERO)
	for s in [-1, 1]:
		Gfx.box(w, Vector3(0.26, 0.6, 0.04), Gfx.mat("#3aa8ff", 0.6), Vector3(s * 0.46, 0, 0.02))
	Gfx.box(w, Vector3(0.75, 0.06, 0.16), Gfx.mat("#ffffff", 0.6), Vector3(0, -0.33, 0.05))


func _add_smoke(p: Node3D, at: Vector3) -> void:
	for k in 4:
		var puff := Shaders.puff(p, 0.4, Color(1, 1, 1, 0.5), Vector3.ZERO, false, 1.5)
		_smoke.append([puff, k / 4.0, at])


## Openings in the house's fence: the door path and the three bridges.
func _gap(a: float) -> bool:
	for g in [PI / 2, PI - 0.14, -0.24, -PI / 2]:
		if absf(wrapf(a - g, -PI, PI)) < 0.25:
			return true
	return false


# ------------------------------------------------------------------ the other islands

## Point on the edge of an island (world, relative to House3D), towards another island.
func _edge(from_ch: int, to_ch: int) -> Vector3:
	var a: Vector3 = ISLANDS[from_ch]
	var b: Vector3 = ISLANDS[to_ch]
	var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	return a + d * (ISLAND_RADII[from_ch] - 0.35)


## Wooden plank bridge with rope rails between two points (in p's space).
func _bridge(p: Node3D, a: Vector3, b: Vector3) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var yaw := atan2(flat.x, flat.z)
	var n := int(flat.length() / 0.32)
	var wood := Gfx.mat("#b07a4f", 0.85)
	var wood2 := Gfx.mat("#9a663f", 0.85)
	var rope := Gfx.mat("#e8d3a6", 0.9)
	var sides := [[], []]
	for k in n + 1:
		var t := float(k) / n
		var pos := a.lerp(b, t) + Vector3(0, -sin(t * PI) * 0.25 * (1.0 - absf(b.y - a.y) / 4.0) + 0.02, 0)
		var pitch := atan2(b.y - a.y, flat.length())
		Gfx.box(p, Vector3(1.0, 0.07, 0.24), wood if k % 2 else wood2, pos, Vector3(-rad_to_deg(pitch), rad_to_deg(yaw), 0))
		var side := Vector3(cos(yaw), 0, -sin(yaw)) * 0.52
		for s in 2:
			sides[s].append(pos + side * (1 if s == 0 else -1) + Vector3(0, 0.42, 0))
		if k % 4 == 0:
			for s in [-1, 1]:
				Gfx.cyl(p, 0.035, 0.04, 0.5, wood2, pos + side * s + Vector3(0, 0.22, 0), Vector3.ZERO, 8)
	for s in 2:
		Gfx.tube(p, sides[s], 0.025, rope, 6, 2)


func _island(p: Node3D, ch: int, grass: Color, seed_v: int) -> void:
	Scenery.island(p, ISLAND_RADII[ch], Vector3.ZERO, seed_v, grass)
	var c: Vector3 = ISLANDS[ch]
	_bridge(p, _edge(0, ch) - c, _edge(ch, 0) - c)


func _build_extra(p: Node3D, i: int, ch: int) -> void:
	var r := Scenery.rng(100 + i)
	match i:
		# ---------------------------------------------------------------- the farm
		12:
			_island(p, ch, Color("#9be36a"), 81)
			for k in 6:
				var a := r.randf() * TAU
				Scenery.rock(p, Vector3(cos(a), 0, sin(a)) * r.randf_range(2.6, 3.2) + Vector3(0, 0.02, 0), r.randf_range(0.1, 0.2), Color("#b8c0cc"), k)
			Scenery.tree(p, Vector3(-2.6, 0, 1.9), 1.5, 3)
		13: # Vegetable patch: carrots and cabbages.
			var soil := Gfx.mat("#7a4b2c", 0.95)
			for row in 3:
				var z := 0.75 + row * 0.42
				Gfx.rbox(p, Vector3(1.5, 0.12, 0.3), soil, Vector3(1.35, 0.06, z), Vector3.ZERO, 0.6)
				for k in 5:
					var x := 0.75 + k * 0.3
					if row == 1:
						Gfx.sphere(p, 0.11, Gfx.mat("#7ccf5a", 0.7), Vector3(x, 0.17, z), Vector3(1, 0.8, 1), Vector3.ZERO, 12)
						Gfx.sphere(p, 0.07, Gfx.mat("#b4ec8e", 0.7), Vector3(x, 0.22, z), Vector3.ONE, Vector3.ZERO, 10)
					else:
						Gfx.cone(p, 0.045, 0.14, Gfx.mat("#ff8a1f", 0.6), Vector3(x, 0.16, z), Vector3(180, 0, 0), 10)
						for l in 3:
							Gfx.cyl(p, 0.008, 0.015, 0.16, Gfx.mat("#3f9b4a", 0.8), Vector3(x + (l - 1) * 0.025, 0.28, z), Vector3(0, 0, (l - 1) * 20), 5)
		14: # Duck pond.
			var c := Vector3(-1.9, 0, 1.0)
			Gfx.cyl(p, 0.85, 0.85, 0.04, Gfx.glass(Color("#4cc9f0"), 0.85), c + Vector3(0, 0.02, 0), Vector3.ZERO, 32)
			for k in 12:
				var a := TAU * k / 12.0
				Scenery.rock(p, c + Vector3(cos(a) * 0.9, 0.02, sin(a) * 0.9), 0.1, Color("#c9ced8"), k)
			for k in 3:
				var a := r.randf() * TAU
				Gfx.cyl(p, 0.12, 0.12, 0.02, Gfx.mat("#5bbf5b", 0.7), c + Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.5), Vector3.ZERO, 12)
			for k in 2:
				var duck := Gfx.node(p, c + Vector3(-0.25 + k * 0.45, 0.06, -0.1 + k * 0.25), Vector3(0, 40 + k * 140, 0))
				Gfx.sphere(duck, 0.13, Gfx.mat("#ffd84a", 0.6), Vector3(0, 0.08, 0), Vector3(1, 0.75, 1.3), Vector3.ZERO, 16)
				Gfx.sphere(duck, 0.08, Gfx.mat("#ffd84a", 0.6), Vector3(0, 0.21, 0.12), Vector3.ONE, Vector3.ZERO, 14)
				Gfx.sphere(duck, 0.04, Gfx.mat("#ff8a1f", 0.5), Vector3(0, 0.2, 0.2), Vector3(1, 0.5, 1.2), Vector3.ZERO, 10)
				for e in [-1, 1]:
					Gfx.sphere(duck, 0.014, Gfx.mat("#1d2b4f", 0.3), Vector3(e * 0.045, 0.24, 0.18), Vector3.ONE, Vector3.ZERO, 8)
				_bob.append([duck, duck.position, 0.02, 2.0, k * 1.7])
		15: # Red barn.
			var b := Gfx.node(p, Vector3(-0.3, 0, -1.75))
			var red := Shaders.material(Shaders.MASONRY, {"brick": Color("#d9483b"), "mortar": Color("#b8362b"), "cell": Vector2(0.9, 0.12)})
			Gfx.box(b, Vector3(1.9, 1.2, 1.4), red, Vector3(0, 0.6, 0))
			Gfx.prism(b, Vector3(1.9, 0.75, 1.38), red, Vector3(0, 1.575, 0))
			var half := 0.95 + 0.12
			var slope := sqrt(half * half + 0.75 * 0.75)
			var ang := rad_to_deg(atan2(0.75, half))
			for sd in [-1, 1]:
				Gfx.box(b, Vector3(slope + 0.05, 0.08, 1.6), Gfx.mat("#5b3a29", 0.8), Vector3(sd * half / 2, 1.2 + 0.375, 0), Vector3(0, 0, -ang * sd))
			var white := Gfx.mat("#fff7ea", 0.7)
			Gfx.box(b, Vector3(0.75, 0.85, 0.05), Gfx.mat("#a4302a", 0.8), Vector3(0, 0.43, 0.71))
			for sd in [-1, 1]:
				Gfx.box(b, Vector3(1.1, 0.06, 0.06), white, Vector3(0, 0.43, 0.74), Vector3(0, 0, sd * 48))
			for v in [[0, 0.43, 0.74, 0.75, 0.06], [0, 0.86, 0.74, 0.8, 0.06]]:
				Gfx.box(b, Vector3(v[3], v[4], 0.06), white, Vector3(v[0], v[1], v[2]))
			for sd in [-1, 1]:
				Gfx.box(b, Vector3(0.06, 0.87, 0.06), white, Vector3(sd * 0.375, 0.43, 0.74))
			Gfx.box(b, Vector3(0.4, 0.3, 0.05), Gfx.glow("#ffe9a8", 1.0), Vector3(0, 1.4, 0.71))
			Gfx.box(b, Vector3(0.48, 0.38, 0.04), white, Vector3(0, 1.4, 0.7))
			for k in 2:
				Gfx.cyl(b, 0.28, 0.28, 0.35, Gfx.mat("#f2c94c", 0.9), Vector3(1.25, 0.28, 0.35 - k * 0.6), Vector3(0, 0, 90), 16)
		16: # Hens and chicks.
			for k in 4:
				var hen := Gfx.node(p, Vector3(0.4 + (k % 2) * 0.55, 0, -0.35 + (k / 2) * 0.45 - (k % 2) * 0.1), Vector3(0, r.randf_range(-60, 60), 0))
				if k < 3:
					var w := Gfx.mat("#ffffff", 0.7)
					Gfx.sphere(hen, 0.16, w, Vector3(0, 0.2, 0), Vector3(1, 0.9, 1.2), Vector3.ZERO, 16)
					Gfx.sphere(hen, 0.09, w, Vector3(0, 0.36, 0.13), Vector3.ONE, Vector3.ZERO, 14)
					Gfx.sphere(hen, 0.05, Gfx.mat("#e63946", 0.5), Vector3(0, 0.46, 0.12), Vector3(0.5, 1, 1.2), Vector3.ZERO, 10)
					Gfx.cone(hen, 0.03, 0.07, Gfx.mat("#ff9a2e", 0.5), Vector3(0, 0.35, 0.24), Vector3(90, 0, 0), 8)
					Gfx.sphere(hen, 0.1, w, Vector3(0, 0.28, -0.17), Vector3(0.6, 1, 0.6), Vector3(30, 0, 0), 10)
					for e in [-1, 1]:
						Gfx.sphere(hen, 0.016, Gfx.mat("#1d2b4f", 0.3), Vector3(e * 0.06, 0.39, 0.2), Vector3.ONE, Vector3.ZERO, 8)
						Gfx.cyl(hen, 0.012, 0.012, 0.08, Gfx.mat("#ff9a2e", 0.5), Vector3(e * 0.05, 0.04, 0), Vector3.ZERO, 6)
				else:
					var chick := ItemArt.build("pet", "chick")
					chick.scale = Vector3.ONE * 0.8
					hen.add_child(chick)
				_bob.append([hen, hen.position, 0.03, 5.0 + k, k])
		17: # Swing.
			var sw := Gfx.node(p, Vector3(0.0, 0, 2.45))
			var wood := Gfx.mat("#8a5a3b", 0.85)
			for sd in [-1, 1]:
				for f in [-1, 1]:
					Gfx.cyl(sw, 0.04, 0.05, 1.5, wood, Vector3(sd * 0.7, 0.7, f * 0.25), Vector3(f * 12, 0, 0), 8)
			Gfx.cyl(sw, 0.045, 0.045, 1.55, wood, Vector3(0, 1.43, 0), Vector3(0, 0, 90), 10)
			var seat := Gfx.node(sw, Vector3(0, 1.43, 0))
			for sd in [-1, 1]:
				Gfx.cyl(seat, 0.012, 0.012, 1.0, Gfx.mat("#e8d3a6", 0.9), Vector3(sd * 0.22, -0.5, 0), Vector3.ZERO, 6)
			Gfx.rbox(seat, Vector3(0.55, 0.05, 0.22), Gfx.mat("#ff6fa8", 0.6), Vector3(0, -1.0, 0), Vector3.ZERO, 0.5)
			_swing = seat
		18: # Windmill.
			var m := Gfx.node(p, Vector3(-2.35, 0, -0.75))
			Gfx.cyl(m, 0.38, 0.55, 2.0, Gfx.mat("#fff1dc", 0.8), Vector3(0, 1.0, 0), Vector3.ZERO, 20)
			Gfx.cone(m, 0.48, 0.6, Gfx.mat("#5b8def", 0.6), Vector3(0, 2.3, 0), Vector3.ZERO, 20)
			Gfx.rbox(m, Vector3(0.3, 0.5, 0.06), Gfx.mat("#8a5a3b", 0.7), Vector3(0, 0.25, 0.53), Vector3(-6, 0, 0), 0.5)
			Gfx.box(m, Vector3(0.24, 0.24, 0.05), Gfx.glow("#ffe9a8", 1.0), Vector3(0, 1.3, 0.46), Vector3(-6, 0, 0))
			var hub := Gfx.node(m, Vector3(0, 1.9, 0.5))
			Gfx.sphere(hub, 0.1, Gfx.mat("#8a5a3b", 0.6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 12)
			for k in 4:
				var arm := Gfx.node(hub, Vector3.ZERO, Vector3(0, 0, k * 90))
				Gfx.box(arm, Vector3(0.05, 1.05, 0.04), Gfx.mat("#8a5a3b", 0.7), Vector3(0, 0.55, 0))
				Gfx.box(arm, Vector3(0.26, 0.8, 0.02), Gfx.mat("#ffffff", 0.7), Vector3(0.14, 0.65, 0.02))
			_spin.append([hub, Vector3(0, 0, 1), -1.2])
		19: # Tractor.
			var t := Gfx.node(p, Vector3(1.9, 0, -1.4), Vector3(0, -35, 0))
			var green := Gfx.mat("#3fbf5f", 0.45)
			Gfx.rbox(t, Vector3(0.55, 0.35, 0.95), green, Vector3(0, 0.45, 0.05), Vector3.ZERO, 0.5)
			Gfx.rbox(t, Vector3(0.6, 0.55, 0.5), green, Vector3(0, 0.75, -0.2), Vector3.ZERO, 0.5)
			Gfx.box(t, Vector3(0.62, 0.32, 0.42), Gfx.glass(Color("#bfe9ff"), 0.6), Vector3(0, 0.82, -0.2))
			Gfx.rbox(t, Vector3(0.66, 0.06, 0.56), Gfx.mat("#ffd23f", 0.5), Vector3(0, 1.05, -0.2), Vector3.ZERO, 0.6)
			Gfx.cyl(t, 0.04, 0.04, 0.35, Gfx.mat("#555c66", 0.4, 0.6), Vector3(0.15, 0.8, 0.4), Vector3.ZERO, 8)
			var tire := Gfx.mat("#2b2f36", 0.8)
			var rim := Gfx.mat("#ffd23f", 0.5)
			for sd in [-1, 1]:
				Gfx.cyl(t, 0.33, 0.33, 0.16, tire, Vector3(sd * 0.36, 0.33, -0.25), Vector3(0, 0, 90), 20)
				Gfx.cyl(t, 0.17, 0.17, 0.17, rim, Vector3(sd * 0.36, 0.33, -0.25), Vector3(0, 0, 90), 14)
				Gfx.cyl(t, 0.2, 0.2, 0.12, tire, Vector3(sd * 0.32, 0.2, 0.4), Vector3(0, 0, 90), 16)
				Gfx.cyl(t, 0.1, 0.1, 0.13, rim, Vector3(sd * 0.32, 0.2, 0.4), Vector3(0, 0, 90), 12)
				Gfx.sphere(t, 0.05, Gfx.glow("#fff4b0", 1.5), Vector3(sd * 0.18, 0.5, 0.53), Vector3.ONE, Vector3.ZERO, 10)
		# ---------------------------------------------------------------- the castle
		20:
			_island(p, ch, Color("#86d36a"), 82)
			for k in 5:
				var a := PI + 0.5 + k * 0.42
				Scenery.pine(p, Vector3(cos(a), 0, sin(a)) * r.randf_range(3.1, 3.5), r.randf_range(1.0, 1.4))
		21: # Ramparts with crenels, open at the front for the gate.
			var stone := Shaders.material(Shaders.MASONRY, {"brick": Color("#b9bfca"), "mortar": Color("#8a909c"), "cell": Vector2(0.4, 0.2)})
			var h := 0.9
			var hw := 2.0
			for w in 4:
				var rot := w * 90.0
				var basis := Basis(Vector3.UP, deg_to_rad(rot))
				var segs := [[-hw, hw]] if w != 0 else [[-hw, -0.55], [0.55, hw]]
				for sg in segs:
					var ln: float = sg[1] - sg[0]
					var mid: float = (sg[0] + sg[1]) / 2.0
					Gfx.box(p, Vector3(ln, h, 0.32), stone, basis * Vector3(mid, h / 2, hw), Vector3(0, rot, 0))
					var nc := int(ln / 0.3)
					for k in nc:
						if k % 2 == 0:
							var x: float = sg[0] + (k + 0.5) * ln / nc
							Gfx.box(p, Vector3(ln / nc, 0.18, 0.34), stone, basis * Vector3(x, h + 0.09, hw), Vector3(0, rot, 0))
		22: # Corner towers.
			var stone := Shaders.material(Shaders.MASONRY, {"brick": Color("#c7ccd6"), "mortar": Color("#8a909c"), "cell": Vector2(0.35, 0.2)})
			for x in [-1, 1]:
				for z in [-1, 1]:
					var c := Vector3(x * 2.0, 0, z * 2.0)
					Gfx.cyl(p, 0.42, 0.46, 1.6, stone, c + Vector3(0, 0.8, 0), Vector3.ZERO, 20)
					Gfx.cyl(p, 0.5, 0.5, 0.12, Gfx.mat("#9aa1ad", 0.8), c + Vector3(0, 1.66, 0), Vector3.ZERO, 20)
					Gfx.cone(p, 0.55, 0.85, Gfx.mat("#5b6cff", 0.5), c + Vector3(0, 2.15, 0), Vector3.ZERO, 20)
					Gfx.box(p, Vector3(0.14, 0.24, 0.05), Gfx.glow("#ffe9a8", 1.0), c + Vector3(0, 1.1, 0.45), Vector3.ZERO)
		23: # Keep.
			var stone := Shaders.material(Shaders.MASONRY, {"brick": Color("#d6dae2"), "mortar": Color("#9aa1ad"), "cell": Vector2(0.4, 0.22)})
			var k := Gfx.node(p, Vector3(0, 0, -0.5))
			Gfx.box(k, Vector3(1.6, 2.4, 1.4), stone, Vector3(0, 1.2, 0))
			for sd in [-1, 1]:
				for f in [-1, 1]:
					Gfx.box(k, Vector3(0.3, 0.25, 0.3), stone, Vector3(sd * 0.65, 2.52, f * 0.55))
			Gfx.cyl(k, 0.5, 0.55, 1.0, stone, Vector3(0.35, 2.9, -0.2), Vector3.ZERO, 18)
			Gfx.cone(k, 0.6, 1.0, Gfx.mat("#e63946", 0.5), Vector3(0.35, 3.9, -0.2), Vector3.ZERO, 18)
			for y in [0.9, 1.7]:
				for x in [-0.4, 0.4]:
					Gfx.rbox(k, Vector3(0.22, 0.34, 0.05), Gfx.glow("#ffe9a8", 1.1), Vector3(x, y, 0.71), Vector3.ZERO, 0.4)
		24: # Gate with a portcullis.
			var stone := Shaders.material(Shaders.MASONRY, {"brick": Color("#a9afba"), "mortar": Color("#7c828e"), "cell": Vector2(0.3, 0.18)})
			var g := Gfx.node(p, Vector3(0, 0, 2.0))
			for sd in [-1, 1]:
				Gfx.box(g, Vector3(0.36, 1.5, 0.5), stone, Vector3(sd * 0.6, 0.75, 0))
				Gfx.box(g, Vector3(0.42, 0.2, 0.54), stone, Vector3(sd * 0.6, 1.6, 0))
			Gfx.box(g, Vector3(1.56, 0.36, 0.5), stone, Vector3(0, 1.3, 0))
			Gfx.rbox(g, Vector3(0.84, 1.1, 0.08), Gfx.mat("#8a5a3b", 0.75), Vector3(0, 0.55, -0.1), Vector3.ZERO, 0.4)
			var gold := Gfx.mat("#ffc233", 0.3, 1.0)
			for k in 5:
				Gfx.cyl(g, 0.025, 0.025, 1.05, gold, Vector3(-0.32 + k * 0.16, 0.6, 0.05), Vector3.ZERO, 6)
			for y in [0.35, 0.8]:
				Gfx.cyl(g, 0.025, 0.025, 0.8, gold, Vector3(0, y, 0.05), Vector3(0, 0, 90), 6)
		25: # Banners.
			for x in [-1, 1]:
				for z in [-1, 1]:
					var top := Vector3(x * 2.0, 2.55, z * 2.0)
					Gfx.cyl(p, 0.02, 0.02, 0.6, Gfx.mat("#e8eef8", 0.3, 0.8), top + Vector3(0, 0.3, 0), Vector3.ZERO, 6)
					var fl := Gfx.node(p, top + Vector3(0.02, 0.48, 0))
					Gfx.box(fl, Vector3(0.45, 0.26, 0.02), Gfx.mat(flag_color, 0.6), Vector3(0.22, 0, 0))
					_spin_flags.append(fl)
			for x in [-0.45, 0.45]:
				var b := Gfx.node(p, Vector3(x, 2.2, 0.21))
				Gfx.box(b, Vector3(0.36, 0.9, 0.02), Gfx.mat(flag_color, 0.6), Vector3(0, -0.45, 0))
				Gfx.slab(b, Gfx.star_pts(0.1), 0.03, Gfx.mat("#ffc233", 0.3, 1.0), Vector3(0, -0.4, 0.01))
		26: # Treasure chest.
			var c := Gfx.node(p, Vector3(1.0, 0, 1.0), Vector3(0, -25, 0))
			var wood := Gfx.mat("#9a5b32", 0.7)
			var gold := Gfx.mat("#ffc233", 0.25, 1.0)
			Gfx.rbox(c, Vector3(0.7, 0.4, 0.45), wood, Vector3(0, 0.2, 0), Vector3.ZERO, 0.3)
			var lid := Gfx.node(c, Vector3(0, 0.4, -0.22), Vector3(-55, 0, 0))
			Gfx.cyl(lid, 0.225, 0.225, 0.7, wood, Vector3(0, 0, 0.22), Vector3(0, 0, 90), 16)
			for x in [-0.25, 0.25]:
				Gfx.box(c, Vector3(0.06, 0.42, 0.47), gold, Vector3(x, 0.2, 0))
			Gfx.box(c, Vector3(0.12, 0.14, 0.04), gold, Vector3(0, 0.3, 0.24))
			for k in 14:
				Gfx.cyl(c, 0.06, 0.06, 0.02, gold, Vector3(r.randf_range(-0.28, 0.28), 0.41 + r.randf() * 0.06, r.randf_range(-0.15, 0.15)), Vector3(r.randf_range(-30, 30), 0, r.randf_range(-30, 30)), 12)
			for k in 3:
				Gfx.sphere(c, 0.06, Gfx.glow([Color("#ff4d6d"), Color("#4cc9f0"), Color("#5be37d")][k], 1.2), Vector3(-0.15 + k * 0.15, 0.48, 0.0), Vector3.ONE, Vector3.ZERO, 10)
			for k in 6:
				Gfx.cyl(p, 0.06, 0.06, 0.02, gold, Vector3(1.0, 0.01, 1.0) + Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(0.3, 0.7)), Vector3.ZERO, 12)
		27: # A friendly dragon flying around the keep.
			var orbit := Gfx.node(p, Vector3(0, 0, -0.5))
			var d := ItemArt.build("pet", "dragon")
			d.scale = Vector3.ONE * 3.2
			d.position = Vector3(1.9, 3.3, 0)
			d.rotation_degrees.y = 180
			orbit.add_child(d)
			_spin.append([orbit, Vector3.UP, 0.45])
			_bob.append([d, d.position, 0.18, 2.2, 0.0])
		# ---------------------------------------------------------------- space
		28:
			_island(p, ch, Color("#c3c9e8"), 83)
			for k in 7:
				var a := r.randf() * TAU
				var d := r.randf_range(0.6, 3.0)
				Gfx.cyl(p, r.randf_range(0.15, 0.3), r.randf_range(0.15, 0.3), 0.03, Gfx.mat("#a3a9c9", 0.9), Vector3(cos(a) * d, 0.01, sin(a) * d), Vector3.ZERO, 16)
			for k in 4:
				var a := r.randf() * TAU
				Gfx.sphere(p, 0.12, Gfx.glow(Color("#9b8cff"), 1.5), Vector3(cos(a) * 2.9, 0.1, sin(a) * 2.9), Vector3(0.7, 1.4, 0.7), Vector3.ZERO, 8)
		29: # Observatory.
			var o := Gfx.node(p, Vector3(-1.7, 0, -0.8))
			Gfx.cyl(o, 0.75, 0.8, 0.9, Gfx.mat("#eef2f7", 0.5), Vector3(0, 0.45, 0), Vector3.ZERO, 24)
			Gfx.sphere(o, 0.75, Gfx.mat("#dfe6f2", 0.3, 0.6), Vector3(0, 0.9, 0), Vector3(1, 0.85, 1), Vector3.ZERO, 24)
			Gfx.box(o, Vector3(0.3, 0.75, 0.6), Gfx.mat("#2a3157", 0.6), Vector3(0, 1.3, 0.35), Vector3(-30, 0, 0))
			Gfx.cyl(o, 0.13, 0.16, 1.2, Gfx.mat("#5b6cff", 0.4, 0.5), Vector3(0, 1.55, 0.55), Vector3(-55, 0, 0), 14)
			Gfx.cyl(o, 0.15, 0.15, 0.06, Gfx.glow("#bfe9ff", 1.5), Vector3(0, 1.9, 1.05), Vector3(-55, 0, 0), 14)
			Gfx.rbox(o, Vector3(0.36, 0.55, 0.05), Gfx.mat("#5b6cff", 0.6), Vector3(0, 0.28, 0.79), Vector3.ZERO, 0.4)
		30: # Robot friend.
			var rb := ItemArt.build("pet", "robot")
			rb.scale = Vector3.ONE * 2.6
			rb.position = Vector3(0.2, 0, 1.4)
			rb.rotation_degrees.y = 15
			p.add_child(rb)
			_bob.append([rb, rb.position, 0.08, 3.0, 0.0])
		31: # Planets floating above the island.
			var sky := Gfx.node(p, Vector3(0, 3.2, 0))
			_spin.append([sky, Vector3.UP, 0.25])
			var ringed := Gfx.node(sky, Vector3(2.2, 0.4, 0))
			Gfx.sphere(ringed, 0.45, Gfx.mat("#ffb86b", 0.5), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 24)
			Gfx.torus(ringed, 0.6, 0.78, Gfx.mat("#ffe0a3", 0.5), Vector3.ZERO, Vector3(20, 0, 15), Vector3(1, 0.15, 1))
			Gfx.sphere(sky, 0.3, Gfx.mat("#6ec6ff", 0.5), Vector3(-2.0, -0.2, 1.0), Vector3.ONE, Vector3.ZERO, 20)
			Gfx.sphere(sky, 0.12, Gfx.mat("#e8eef8", 0.7), Vector3(-1.5, 0.1, 1.3), Vector3.ONE, Vector3.ZERO, 14)
			Gfx.sphere(sky, 0.22, Gfx.mat("#ff6fa8", 0.5), Vector3(0.4, 0.7, -2.1), Vector3.ONE, Vector3.ZERO, 18)
			for k in 8:
				var a := r.randf() * TAU
				Gfx.slab(sky, Gfx.star_pts(0.09), 0.03, Gfx.glow("#fff4b0", 2.0), Vector3(cos(a) * r.randf_range(1.0, 2.8), r.randf_range(-0.6, 1.2), sin(a) * r.randf_range(1.0, 2.8)))
		32: # Launch tower and pad.
			var t := Gfx.node(p, Vector3(1.4, 0, -1.0))
			Gfx.cyl(t, 1.0, 1.05, 0.12, Gfx.mat("#555c66", 0.7), Vector3(0.0, 0.06, 0), Vector3.ZERO, 28)
			Gfx.cyl(t, 0.6, 0.6, 0.02, Gfx.mat("#ffd23f", 0.6), Vector3(0.0, 0.13, 0), Vector3.ZERO, 28)
			var red := Gfx.mat("#e63946", 0.5)
			var white := Gfx.mat("#eef2f7", 0.5)
			var tc := Vector3(0.95, 0, -0.45)
			for x in [-1, 1]:
				for z in [-1, 1]:
					Gfx.cyl(t, 0.035, 0.035, 3.6, red, tc + Vector3(x * 0.22, 1.8, z * 0.22), Vector3.ZERO, 6)
			for k in 9:
				var y := 0.3 + k * 0.4
				for sd in 4:
					var rot := sd * 90.0
					var off := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3(0, 0, 0.22)
					Gfx.box(t, Vector3(0.46, 0.04, 0.03), white if k % 2 else red, tc + off + Vector3(0, y, 0), Vector3(0, rot, 0))
			for y in [1.4, 2.6]:
				Gfx.box(t, Vector3(0.6, 0.05, 0.08), Gfx.mat("#9aa1ad", 0.5, 0.5), tc + Vector3(-0.45, y, 0.25), Vector3(0, -30, 0))
			Gfx.sphere(t, 0.07, Gfx.glow("#ff4d6d", 2.5), tc + Vector3(0, 3.7, 0), Vector3.ONE, Vector3.ZERO, 10)
		33: # The rocket, a flame flickering under it.
			var rk := Gfx.node(p, Vector3(1.4, 0.14, -1.0))
			var white := Gfx.mat("#f4f6fb", 0.35)
			var red := Gfx.mat("#e63946", 0.45)
			Gfx.lathe(rk, [Vector2(0.0, 0.35), Vector2(0.32, 0.4), Vector2(0.4, 1.0), Vector2(0.38, 1.9), Vector2(0.3, 2.3)], white, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 28, 3)
			Gfx.lathe(rk, [Vector2(0.3, 2.3), Vector2(0.18, 2.65), Vector2(0.0, 2.95)], red, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 28, 3)
			Gfx.cyl(rk, 0.22, 0.3, 0.3, Gfx.mat("#555c66", 0.4, 0.7), Vector3(0, 0.25, 0), Vector3.ZERO, 20)
			for k in 3:
				var fin := Gfx.node(rk, Vector3.ZERO, Vector3(0, k * 120 + 30, 0))
				Gfx.slab(fin, PackedVector2Array([Vector2(0.3, 0.3), Vector2(0.75, 0.15), Vector2(0.7, 0.55), Vector2(0.36, 1.0)]), 0.06, red, Vector3.ZERO)
			Gfx.cyl(rk, 0.17, 0.17, 0.05, Gfx.mat("#9aa1ad", 0.3, 0.8), Vector3(0, 1.55, 0.36), Vector3(90, 0, 0), 20)
			Gfx.cyl(rk, 0.13, 0.13, 0.06, Gfx.glow("#6ec6ff", 1.5), Vector3(0, 1.55, 0.37), Vector3(90, 0, 0), 20)
			Gfx.torus(rk, 0.37, 0.41, red, Vector3(0, 1.0, 0), Vector3.ZERO)
			var flame := Gfx.node(rk, Vector3(0, 0.1, 0))
			Gfx.cone(flame, 0.2, 0.4, Gfx.glow("#ffb703", 2.5), Vector3(0, -0.15, 0), Vector3(180, 0, 0), 14)
			Gfx.cone(flame, 0.12, 0.3, Gfx.glow("#fff4b0", 3.0), Vector3(0, -0.12, 0), Vector3(180, 0, 0), 12)
			_flames.append(flame)
			_rocket = rk
