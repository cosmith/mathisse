class_name House3D
extends Node3D
## The child's house on a floating island. Each of the 12 stages bought with bricks is a part;
## the next one shows as a blue hologram, and a part that was just built drops into place
## with dust and confetti.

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

var stage := 0
var flag_color := Color("#ff8fab")
var parts: Array[Node3D] = []
var cat: Node3D
var _flag: Node3D
var _smoke: Array = []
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
	for i in 12:
		var p := Node3D.new()
		p.name = "Part%d" % i
		_build_part(p, i)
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
			for k in 4:
				var puff := Shaders.puff(p, 0.4, Color(1, 1, 1, 0.5), Vector3.ZERO, false, 1.5)
				_smoke.append([puff, k / 4.0, Vector3(0.85, TOP + RISE * 0.55 + 0.9, z - 0.3)])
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
				if absf(wrapf(a - PI / 2, -PI, PI)) < 0.25:
					continue
				var pos := Vector3(cos(a), 0, sin(a)) * 4.0
				Gfx.rbox(p, Vector3(0.12, 0.6, 0.06), wood, pos + Vector3(0, 0.3, 0), Vector3(0, -rad_to_deg(a) + 90, 0), 0.5)
				var a2 := TAU * (k + 1) / n
				if absf(wrapf(a2 - PI / 2, -PI, PI)) >= 0.25:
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
