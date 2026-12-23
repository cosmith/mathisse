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
const DOOR_X := 0.35
const GRASS := Color("#7ddc55")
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
	# Little stone path from the door to the edge.
	var path: Array[Vector3] = []
	for i in 6:
		path.append(Vector3(lerpf(DOOR_X, -0.5, i / 5.0) + (0.06 if i % 2 else -0.06), 0.0, 1.62 + i * 0.485))
	var avoid: Array = [Vector3(-0.85, -0.3, 1.55), Vector3(0.85, -0.3, 1.55), Vector3(0, 0.3, 1.2), Vector3(0, -0.8, 1.2), Vector3(-0.85, 1.4, 0.75), Vector3(1.3, 1.4, 0.65)]
	for q in path:
		avoid.append(Vector3(q.x, q.z, 0.3))
	Scenery.island(self, ISLAND_R, Vector3.ZERO, 77, GRASS, avoid)
	for i in path.size():
		_stepping_stone(self, path[i], 0.185 + 0.015 * (i % 3), i)
	for q in [Vector3(3.25, 0.17, -1.55), Vector3(3.0, 0.11, -1.85), Vector3(-1.6, 0.14, -3.0), Vector3(-2.55, 0.18, 2.3), Vector3(-2.25, 0.1, 2.55), Vector3(3.35, 0.13, 0.75)]:
		Scenery.rock(self, Vector3(q.x, 0.0, q.z), q.y, Color("#aab4c4"), int(q.y * 100))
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
		if c is MeshInstance3D and c.mesh is QuadMesh:
			# Contact shadows, glows and stars make no sense on a hologram.
			c.visible = not holo
		elif c is MultiMeshInstance3D:
			c.visible = not holo
		elif c is GeometryInstance3D:
			if holo:
				if not c.has_meta("orig"):
					c.set_meta("orig", c.material_override)
				c.material_override = _holo_mat()
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif c.has_meta("orig"):
				c.material_override = c.get_meta("orig")
				c.remove_meta("orig")
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_set_holo(c, holo)


static var _holo_m: ShaderMaterial
static func _holo_mat() -> ShaderMaterial:
	if _holo_m == null:
		_holo_m = Shaders.material(Shaders.HOLO)
	return _holo_m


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
		_flag.rotation.y = sin(_t * 0.9) * 0.2
	for f in _spin_flags:
		(f as Node3D).rotation.y = sin(_t * 0.9 + f.position.x) * 0.25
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
		m.position = s[2] + Vector3(sin(k * 6.0) * 0.12 + k * k * 0.5, k * 1.8, 0)
		m.scale = Vector3.ONE * (0.3 + k * 0.9)
		(m.material_override as ShaderMaterial).set_shader_parameter("color", Color(0.95, 0.95, 1.0, 0.75 * smoothstep(0.0, 0.1, k) * (1.0 - k)))


func _build_part(p: Node3D, i: int) -> void:
	var z := -0.3
	var trim := Gfx.mat("#fff4e2", 0.75, 0.0, 0.1)
	match i:
		0: # Foundations.
			Gfx.rbox(p, Vector3(FW, FH, FD), Shaders.masonry("#aaa59e", "#77726d", Vector2(0.42, 0.13)), Vector3(0, FH / 2, z), Vector3.ZERO, 0.35)
			Surf.contact(p, Vector3(0, 0.014, z), Vector2(FW + 0.9, FD + 0.9), 0.5, Vector2(0.72, 0.68))
		1: # Walls, with an attic floor on top (seen until the roof is built).
			Gfx.box(p, Vector3(WW, WH, WD), Shaders.masonry("#ee9f68", "#fff0da"), Vector3(0, FH + WH / 2, z))
			for x in [-1, 1]:
				for zz in [-1, 1]:
					Gfx.rbox(p, Vector3(0.2, WH + 0.02, 0.2), trim, Vector3(x * (WW / 2 - 0.05), FH + WH / 2 + 0.004, z + zz * (WD / 2 - 0.05)), Vector3.ZERO, 0.3)
			Gfx.box(p, Vector3(WW - 0.3, 0.03, WD - 0.3), Surf.wood("#c99561", "x"), Vector3(0, TOP + 0.012, z))
		2: # Door: round top, a little window, a stone step.
			var d := Gfx.node(p, Vector3(DOOR_X, FH, z + FRONT))
			Gfx.slab(d, Gfx.arch_pts(0.82, 1.27), 0.08, trim, Vector3(0, 0.0, 0.02))
			Gfx.slab(d, Gfx.arch_pts(0.64, 1.16), 0.08, Surf.wood("#a3613a"), Vector3(0, 0.01, 0.045))
			Gfx.cyl(d, 0.15, 0.15, 0.02, trim, Vector3(0, 0.84, 0.09), Vector3(90, 0, 0), 28)
			Gfx.cyl(d, 0.115, 0.115, 0.02, Gfx.glow("#ffdf8e", 0.35), Vector3(0, 0.84, 0.097), Vector3(90, 0, 0), 28)
			Gfx.sphere(d, 0.042, Gfx.mat("#ffc233", 0.3, 0.7), Vector3(0.22, 0.5, 0.115), Vector3.ONE, Vector3.ZERO, 16)
			Gfx.rbox(p, Vector3(1.0, 0.13, 0.32), Shaders.masonry("#c9c4ba", "#8f8a83", Vector2(0.5, 0.4)), Vector3(DOOR_X, 0.066, 1.23), Vector3.ZERO, 0.4)
		3: # Windows.
			_window(p, Vector3(-0.8, FH + 1.0, z + FRONT), 0.0)
			_window(p, Vector3(WW / 2, FH + 1.0, z), 90.0)
			_window(p, Vector3(-WW / 2, FH + 1.0, z), -90.0)
		4: # Roof.
			_gable(p, Vector3(0, TOP, z), WW, WD, RISE, 0.32, 0.3, "#e2503f", Shaders.masonry("#ee9f68", "#fff0da"), trim)
			Gfx.cyl(p, 0.25, 0.25, 0.04, trim, Vector3(0, TOP + 0.44, z + FRONT + 0.005), Vector3(90, 0, 0), 32)
			Gfx.cyl(p, 0.19, 0.19, 0.04, Gfx.glow("#ffdf8e", 0.35), Vector3(0, TOP + 0.44, z + FRONT + 0.016), Vector3(90, 0, 0), 32)
			Gfx.box(p, Vector3(0.03, 0.4, 0.03), trim, Vector3(0, TOP + 0.44, z + FRONT + 0.03))
			Gfx.box(p, Vector3(0.4, 0.03, 0.026), trim, Vector3(0, TOP + 0.44, z + FRONT + 0.03))
		5: # Chimney.
			var c := Vector3(0.85, TOP + RISE * 0.55 + 0.3, z - 0.3)
			Gfx.box(p, Vector3(0.38, 0.9, 0.38), Shaders.masonry("#c2604a", "#ecd9c6", Vector2(0.18, 0.09)), c)
			Gfx.rbox(p, Vector3(0.5, 0.1, 0.5), Gfx.mat("#8a4636", 0.8), c + Vector3(0, 0.47, 0), Vector3.ZERO, 0.4)
			Gfx.cyl(p, 0.11, 0.13, 0.16, Gfx.mat("#d9805f", 0.8), c + Vector3(0, 0.59, 0), Vector3.ZERO, 18)
			_add_smoke(p, c + Vector3(0, 0.75, 0))
		6: # Flower beds on both sides of the door, and a flower box under the window.
			var r := Scenery.rng(31)
			var cols := [Color("#ff6fa8"), Color("#ffd23f"), Color("#ffffff"), Color("#a78bfa"), Color("#ff8a5b")]
			var soil := Surf.earth("#7d4f33", 9.0)
			for b in [[-0.85, 1.1, 4], [1.42, 0.86, 3]]:
				Gfx.rbox(p, Vector3(b[1], 0.12, 0.46), Surf.wood("#c08a5a", "x"), Vector3(b[0], 0.06, 1.4), Vector3.ZERO, 0.4)
				Gfx.rbox(p, Vector3(b[1] - 0.1, 0.06, 0.36), soil, Vector3(b[0], 0.11, 1.4), Vector3.ZERO, 0.9)
				for k in b[2]:
					var u: float = (k + 0.5) / b[2] - 0.5
					Scenery.flower(p, Vector3(b[0] + u * (b[1] - 0.12), 0.12, 1.4 + (0.08 if k % 2 else -0.08)), cols[(k + int(b[2])) % cols.size()], r.randf_range(1.05, 1.3))
			var fb := Vector3(-0.8, FH + 0.58, z + FRONT + 0.17)
			Gfx.rbox(p, Vector3(0.74, 0.14, 0.2), Surf.wood("#c08a5a", "x"), fb, Vector3.ZERO, 0.4)
			for k in 4:
				Scenery.flower(p, fb + Vector3(-0.27 + k * 0.18, 0.05, 0.0), cols[(k * 2 + 1) % cols.size()], 0.72)
		7: # Big tree.
			Scenery.tree(p, Vector3(-3.05, 0, 1.05), 2.15, 5, Color("#4fbf55"))
		8: # Fence around the island: pointed pickets and two rails.
			var wood := Surf.wood("#fbeed6", "y", 0.35)
			var rail := Surf.wood("#f3e2c4", "x", 0.35)
			var picket := PackedVector2Array([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.06, 0.5), Vector2(0, 0.6), Vector2(-0.06, 0.5)])
			var n := 44
			for k in n:
				var a := TAU * k / n
				if _gap(a):
					continue
				var dir := Vector3(cos(a), 0, sin(a))
				Gfx.slab(p, picket, 0.05, wood, dir * 4.0, Vector3(0, 90 - rad_to_deg(a), 0))
				var a2 := TAU * (k + 1) / n
				if not _gap(a2):
					var am := (a + a2) / 2.0
					var mid := Vector3(cos(am), 0, sin(am)) * (4.0 * cos(PI / n) - 0.045)
					for y in [0.16, 0.38]:
						Gfx.box(p, Vector3(8.0 * sin(PI / n) + 0.01, 0.06, 0.03), rail, mid + Vector3(0, y, 0), Vector3(0, 90 - rad_to_deg(am), 0))
		9: # Flag.
			var at := Vector3(2.75, 0, 1.55)
			Scenery.rock(p, at + Vector3(0.12, 0, 0.1), 0.13, Color("#aab4c4"), 3)
			Surf.contact(p, at + Vector3(0, 0.013, 0), Vector2(0.5, 0.5), 0.35)
			Gfx.rod(p, at, at + Vector3(0, 2.3, 0), 0.04, Surf.wood("#f3e2c4", "y", 0.4), 14, 0.03)
			Gfx.sphere(p, 0.065, Gfx.mat("#ffc233", 0.3, 0.7), at + Vector3(0, 2.34, 0), Vector3.ONE, Vector3.ZERO, 18)
			_flag = Shaders.flag(p, Vector2(0.8, 0.5), flag_color, Color.WHITE, at + Vector3(0.03, 1.98, 0))
		10: # Cat.
			cat = ItemArt.cat(Color("#ff9f43"))
			cat.position = Vector3(-1.45, 0, 2.35)
			cat.scale = Vector3.ONE * 1.3
			cat.rotation_degrees.y = 20
			p.add_child(cat)
			Surf.contact(p, Vector3(-1.45, 0.013, 2.35), Vector2(0.85, 0.75), 0.4)
		11: # Rainbow behind the house, both feet on the grass.
			var cols := [Color("#ff4d6d"), Color("#ff9a2e"), Color("#ffd93f"), Color("#5be37d"), Color("#4cc9f0"), Color("#8b5cf6")]
			for k in cols.size():
				var rr := 3.12 - k * 0.15
				var pts := []
				for s in 25:
					var a := PI * s / 24.0
					pts.append(Vector3(cos(a) * rr, sin(a) * (rr + 0.75) - 0.02, -2.2))
				Gfx.tube(p, pts, 0.079, Gfx.glow(cols[k], 0.25), 10, 3)
			for sd in [-1, 1]:
				Shaders.puff(p, 1.6, Color(1.0, 1.0, 0.9, 0.35), Vector3(sd * 2.75, 0.3, -2.1), true, 1.8)


## Flat stone lying in the grass.
func _stepping_stone(p: Node3D, pos: Vector3, r: float, i: int) -> void:
	Surf.contact(p, pos + Vector3(0, 0.012, 0), Vector2.ONE * r * 3.0, 0.35, Vector2(0.45, 0.45))
	var st := Scenery.rock(p, pos + Vector3(0, -0.02, 0), r, Color("#cfc9bd"), i)
	st.scale = Vector3(r * 1.25, r * 0.36, r * 1.1)


## Roof with two slopes resting on a triangular gable. base: middle of the top of the walls.
func _gable(p: Node3D, base: Vector3, w: float, d: float, rise: float, over_x: float, over_z: float, tile, wall: Material, trim: Material, th := 0.1) -> void:
	Gfx.prism(p, Vector3(w, rise, d - 0.02), wall, base + Vector3(0, rise / 2, 0))
	var ang := atan2(rise, w / 2)
	var ln := (w / 2 + over_x) / cos(ang)
	var apex := base + Vector3(0, rise, 0)
	for s in [-1, 1]:
		var down := Vector3(s * cos(ang), -sin(ang), 0)
		var up := Vector3(s * sin(ang), cos(ang), 0)
		var c := apex + down * ln / 2 + up * (th / 2 + 0.002)
		var rot := Vector3(0, 0, -rad_to_deg(ang) * s)
		Gfx.box(p, Vector3(ln, th, d + over_z * 2), Surf.roof(tile, -s), c, rot)
		# White boards along the front and back edges.
		for f in [-1, 1]:
			Gfx.box(p, Vector3(ln - 0.015, th + 0.03, 0.05), trim, c - down * 0.0075 + Vector3(0, 0, f * (d / 2 + over_z + 0.026)), rot)
	Gfx.cyl(p, 0.075, 0.075, d + over_z * 2 + 0.12, Gfx.mat(Color(tile).darkened(0.25), 0.6, 0.0, 0.1), apex + Vector3(0, th / cos(ang) - 0.01, 0), Vector3(90, 0, 0), 16)


func _window(p: Node3D, pos: Vector3, rot_y: float) -> void:
	var w := Gfx.node(p, pos, Vector3(0, rot_y, 0))
	var white := Gfx.mat("#ffffff", 0.6, 0.0, 0.1)
	Gfx.rbox(w, Vector3(0.68, 0.68, 0.08), white, Vector3(0, 0, 0.02), Vector3.ZERO, 0.3)
	Gfx.box(w, Vector3(0.52, 0.52, 0.02), Surf._m("pane", Shaders.PANE, {}), Vector3(0, 0, 0.056))
	Gfx.box(w, Vector3(0.035, 0.53, 0.03), white, Vector3(0, 0, 0.066))
	Gfx.box(w, Vector3(0.53, 0.035, 0.026), white, Vector3(0, 0, 0.066))
	# Slatted shutters, open.
	for s in [-1, 1]:
		Gfx.rbox(w, Vector3(0.25, 0.68, 0.05), Shaders.masonry("#3fa4f2", "#1f6fb8", Vector2(2.0, 0.085), 0.0, 0.6, 0.014), Vector3(s * 0.48, 0, 0.03), Vector3.ZERO, 0.4)
	Gfx.rbox(w, Vector3(0.8, 0.06, 0.16), white, Vector3(0, -0.37, 0.07), Vector3.ZERO, 0.4)


func _add_smoke(p: Node3D, at: Vector3) -> void:
	for k in 5:
		var puff := Shaders.puff(p, 0.4, Color(1, 1, 1, 0.5), Vector3.ZERO, false, 0.9)
		_smoke.append([puff, k / 5.0, at])


## Openings in the house's fence: the door path and the three bridges.
func _gap(a: float) -> bool:
	for ch in [0, 1, 2, 3]:
		var g := PI / 2
		if ch > 0:
			var d: Vector3 = ISLANDS[ch]
			g = atan2(d.z, d.x)
		if absf(wrapf(a - g, -PI, PI)) < 0.2:
			return true
	return false


# ------------------------------------------------------------------ the other islands

## Point just outside the rim of an island (relative to House3D), towards another island.
func _edge(from_ch: int, to_ch: int, out := 0.12) -> Vector3:
	var a: Vector3 = ISLANDS[from_ch]
	var b: Vector3 = ISLANDS[to_ch]
	var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	return a + d * (ISLAND_RADII[from_ch] * 1.02 + out)


## Wooden plank bridge with rope rails between two rims (in p's space): posts stand on the
## grass at both ends, the planks hang between the rims and never go through the ground.
func _bridge(p: Node3D, a: Vector3, b: Vector3) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var fwd := flat.normalized()
	var yaw := rad_to_deg(atan2(flat.x, flat.z))
	var side := Vector3(fwd.z, 0, -fwd.x) * 0.5
	var n := int(flat.length() / 0.27)
	var wood := Surf.wood("#b9804f", "x")
	var post := Surf.wood("#94603a")
	var rope := Gfx.mat("#ead6a8", 0.9, 0.0, 0.05)
	var pts: Array[Vector3] = []
	for k in n + 1:
		var t := float(k) / n
		pts.append(a.lerp(b, t) + Vector3(0, -sin(t * PI) * 0.22, 0))
	var rails := [[], []]
	# Landing boards and end posts, on the islands.
	for e in [[a, -1.0], [b, 1.0]]:
		var land: Vector3 = e[0] + fwd * e[1] * 0.33
		Gfx.rbox(p, Vector3(1.12, 0.06, 0.34), wood, land + Vector3(0, 0.035, 0), Vector3(0, yaw, 0), 0.4)
	for s in 2:
		rails[s].append(a - fwd * 0.42 + side * (1.12 if s == 0 else -1.12) + Vector3(0, 0.5, 0))
	for k in n + 1:
		var q := pts[k]
		var dir := pts[mini(k + 1, n)] - pts[maxi(k - 1, 0)]
		var pitch := rad_to_deg(atan2(dir.y, Vector2(dir.x, dir.z).length()))
		Gfx.rbox(p, Vector3(0.96 + 0.04 * (k % 3), 0.055, 0.21), wood, q, Vector3(-pitch, yaw + (1.5 if k % 2 else -1.5), 0), 0.4)
		if k % 4 == 2 and k < n - 1:
			for s in 2:
				var foot: Vector3 = q + side * (1.12 if s == 0 else -1.12)
				Gfx.rod(p, foot - Vector3(0, 0.06, 0), foot + Vector3(0, 0.46, 0), 0.03, post, 8)
				rails[s].append(foot + Vector3(0, 0.42, 0))
	for s in 2:
		var sd := 1.12 if s == 0 else -1.12
		rails[s].append(b + fwd * 0.42 + side * sd + Vector3(0, 0.5, 0))
		Gfx.tube(p, rails[s], 0.022, rope, 6, 4)
		for q in [a - fwd * 0.42, b + fwd * 0.42]:
			var foot: Vector3 = q + side * sd
			Gfx.rod(p, foot, foot + Vector3(0, 0.6, 0), 0.05, post, 10, 0.042)
			Gfx.sphere(p, 0.055, post, foot + Vector3(0, 0.61, 0), Vector3(1, 0.8, 1), Vector3.ZERO, 12)


func _island(p: Node3D, ch: int, grass: Color, seed_v: int, avoid: Array = [], moon := false) -> void:
	Scenery.island(p, ISLAND_RADII[ch], Vector3.ZERO, seed_v, grass, avoid, moon)
	var c: Vector3 = ISLANDS[ch]
	_bridge(p, _edge(0, ch) - c, _edge(ch, 0) - c)


func _build_extra(p: Node3D, i: int, ch: int) -> void:
	var r := Scenery.rng(100 + i)
	var gold := Gfx.mat("#ffc233", 0.28, 0.7)
	var pane := Gfx.glow("#ffdf8e", 0.35)
	match i:
		# ---------------------------------------------------------------- the farm
		12:
			_island(p, ch, Color("#93df52"), 81, [Vector3(POND.x, POND.z, 1.05), Vector3(-0.75, -1.9, 0.85), Vector3(0.15, -1.9, 0.85), Vector3(1.0, 1.15, 0.7), Vector3(1.7, 1.15, 0.7), Vector3(-2.35, -0.8, 0.6)])
			for q in [Vector3(-2.95, 0.16, -1.75), Vector3(-2.7, 0.1, -2.0), Vector3(1.35, 0.14, -3.05), Vector3(2.95, 0.15, -0.85), Vector3(-0.95, 0.12, 3.1)]:
				Scenery.rock(p, Vector3(q.x, 0, q.z), q.y, Color("#aab4c4"), int(q.y * 100))
			Scenery.tree(p, Vector3(2.4, 0, 2.2), 1.35, 3, Color("#62c04a"))
		13: # Vegetable patch: carrots and cabbages.
			var soil := Surf.earth("#7d4f33", 9.0)
			var leafy := Gfx.mat("#4fae4a", 0.75, 0.0, 0.1)
			Surf.contact(p, Vector3(1.35, 0.012, 1.17), Vector2(2.0, 1.6), 0.35, Vector2(0.72, 0.65))
			for row in 3:
				var z := 0.75 + row * 0.42
				Gfx.rbox(p, Vector3(1.55, 0.14, 0.32), soil, Vector3(1.35, 0.06, z), Vector3.ZERO, 0.95)
				for k in 5:
					var x := 0.75 + k * 0.3
					if row == 1:
						var cab := Gfx.node(p, Vector3(x, 0.13, z), Vector3(0, k * 50, 0))
						Gfx.sphere(cab, 0.085, Gfx.mat("#b9ea8a", 0.75, 0.0, 0.1), Vector3(0, 0.075, 0), Vector3(1, 0.95, 1), Vector3.ZERO, 16)
						for l in 5:
							var a := TAU * l / 5.0
							Gfx.sphere(cab, 0.075, Gfx.mat("#7ccf5a", 0.75, 0.0, 0.1), Vector3(cos(a) * 0.07, 0.05, sin(a) * 0.07), Vector3(0.35, 1.0, 1.0), Vector3(0, -rad_to_deg(a), -28), 12)
					else:
						var car := Gfx.node(p, Vector3(x, 0.115, z), Vector3(0, k * 70, 0))
						Gfx.lathe(car, [Vector2(0.03, -0.05), Vector2(0.045, 0.02), Vector2(0.035, 0.06), Vector2(0.0, 0.07)], Gfx.mat("#ff8a1f", 0.6, 0.0, 0.1), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 14, 3)
						for l in 4:
							var a := TAU * l / 4.0
							Gfx.tube(car, [Vector3(0, 0.06, 0), Vector3(cos(a) * 0.025, 0.13, sin(a) * 0.025), Vector3(cos(a) * 0.075, 0.19, sin(a) * 0.075)], [0.01, 0.018, 0.004], leafy, 6, 3)
		14: # Duck pond.
			var c := POND
			Gfx.cyl(p, 0.93, 0.96, 0.03, Surf.earth("#8a6a4a", 9.0), c + Vector3(0, 0.012, 0), Vector3.ZERO, 40)
			Gfx.cyl(p, 0.86, 0.86, 0.02, Shaders.water(Color("#1f8fc9"), Color("#6fdcf2"), 3.0), c + Vector3(0, 0.03, 0), Vector3.ZERO, 40)
			for k in 15:
				var a := TAU * k / 15.0
				Scenery.rock(p, c + Vector3(cos(a) * 0.92, 0.0, sin(a) * 0.92), 0.125 + 0.03 * (k % 3), Color("#c3c9d4"), k)
			for q in [Vector3(-0.42, 0, 0.32), Vector3(0.5, 0, 0.3), Vector3(-0.15, 0, -0.5)]:
				var pad := PackedVector2Array([Vector2.ZERO])
				for k in 21:
					var a := lerpf(0.25, TAU - 0.25, k / 20.0)
					pad.append(Vector2(cos(a), sin(a)) * 0.12)
				Gfx.slab(p, pad, 0.012, Gfx.mat("#55b858", 0.7, 0.0, 0.1), c + q + Vector3(0, 0.047, 0), Vector3(-90, 0, q.x * 300))
			var lily := Gfx.node(p, c + Vector3(0.5, 0.055, 0.3))
			for k in 6:
				var a := TAU * k / 6.0
				Gfx.sphere(lily, 0.04, Gfx.mat("#ff9ecb", 0.6, 0.0, 0.1), Vector3(cos(a) * 0.032, 0.025, sin(a) * 0.032), Vector3(1.0, 0.45, 0.6), Vector3(0, -rad_to_deg(a), 35), 12)
			Gfx.sphere(lily, 0.022, Gfx.mat("#ffd23f", 0.6), Vector3(0, 0.035, 0), Vector3.ONE, Vector3.ZERO, 10)
			for k in 2:
				var duck := Gfx.node(p, c + Vector3(-0.25 + k * 0.42, 0.035, -0.08 + k * 0.12), Vector3(0, 40 + k * 150, 0))
				_duck(duck, 1.0 - k * 0.2)
				_bob.append([duck, duck.position, 0.008, 2.0, k * 1.7])
		15: # Red barn.
			var b := Gfx.node(p, Vector3(-0.3, 0, -1.9))
			var red := Shaders.masonry("#d9483b", "#8e2b24", Vector2(0.16, 9.0), 0.0, 0.8, 0.012)
			var white := Gfx.mat("#fff7ea", 0.7, 0.0, 0.1)
			Surf.contact(b, Vector3(0, 0.013, 0), Vector2(2.7, 2.2), 0.5, Vector2(0.66, 0.6))
			Gfx.box(b, Vector3(1.9, 1.2, 1.4), red, Vector3(0, 0.6, 0))
			_gable(b, Vector3(0, 1.2, 0), 1.9, 1.4, 0.8, 0.16, 0.12, "#6b4a3c", red, white, 0.08)
			for x in [-1, 1]:
				for f in [-1, 1]:
					Gfx.box(b, Vector3(0.09, 1.19, 0.09), white, Vector3(x * 0.925, 0.597, f * 0.675))
			# Big door with its cross.
			Gfx.box(b, Vector3(0.84, 0.94, 0.04), white, Vector3(0, 0.473, 0.705))
			Gfx.box(b, Vector3(0.72, 0.84, 0.04), Shaders.masonry("#b43a30", "#7c241e", Vector2(0.12, 9.0), 0.0, 0.8, 0.01), Vector3(0, 0.45, 0.717))
			var cross := atan2(0.84, 0.72)
			for sd in [-1, 1]:
				Gfx.box(b, Vector3(1.03, 0.055, 0.02), white, Vector3(0, 0.45, 0.742 + sd * 0.002), Vector3(0, 0, sd * rad_to_deg(cross)))
			Gfx.box(b, Vector3(0.44, 0.4, 0.04), white, Vector3(0, 1.42, 0.703))
			Gfx.box(b, Vector3(0.34, 0.3, 0.04), pane, Vector3(0, 1.42, 0.714))
			Gfx.box(b, Vector3(0.03, 0.3, 0.02), white, Vector3(0, 1.42, 0.737))
			# Round hay bales.
			for q in [Vector3(1.32, 0.27, 0.42), Vector3(1.32, 0.27, -0.2)]:
				Gfx.cyl(b, 0.27, 0.27, 0.36, Surf.wood("#eec04f", "z", 0.7, 0.95), q, Vector3(0, 0, 90), 24)
				for k in 3:
					Gfx.torus(b, 0.05 + k * 0.075, 0.075 + k * 0.075, Gfx.mat("#d29f37", 0.95, 0.0, 0.0), q + Vector3(0.182, 0, 0), Vector3(0, 0, 90), Vector3(1, 0.4, 1))
				Surf.contact(b, Vector3(q.x, 0.013, q.z), Vector2(0.65, 0.7), 0.4)
		16: # Hens and a chick.
			for k in 4:
				var at: Vector3 = [Vector3(-0.75, 0, -0.55), Vector3(-0.1, 0, -0.35), Vector3(0.75, 0, -0.45), Vector3(0.3, 0, 0.12)][k]
				var hen := Gfx.node(p, at, Vector3(0, [35, -30, -70, 15][k], 0))
				if k < 3:
					_hen(hen)
				else:
					var chick := ItemArt.build("pet", "chick")
					chick.scale = Vector3.ONE * 0.7
					hen.add_child(chick)
				Surf.contact(p, at + Vector3(0, 0.012, 0), Vector2(0.42, 0.42), 0.35)
				_bob.append([hen, hen.position + Vector3(0, 0.012, 0), 0.012, 4.0 + k, k])
		17: # Swing: two A-shaped legs, a beam, a seat on two ropes.
			var sw := Gfx.node(p, Vector3(0.15, 0, 2.5))
			var wood := Surf.wood("#a06a43")
			var top := 1.45
			for sd in [-1, 1]:
				for f in [-1, 1]:
					Gfx.rod(sw, Vector3(sd * 0.78, 0, f * 0.38), Vector3(sd * 0.68, top, f * 0.02), 0.048, wood, 12, 0.04)
					Surf.contact(sw, Vector3(sd * 0.78, 0.013, f * 0.38), Vector2(0.3, 0.3), 0.35)
				Gfx.rod(sw, Vector3(sd * 0.737, 0.62, -0.225), Vector3(sd * 0.737, 0.62, 0.225), 0.028, wood, 10)
			Gfx.rod(sw, Vector3(-0.82, top, 0), Vector3(0.82, top, 0), 0.05, wood, 14)
			var seat := Gfx.node(sw, Vector3(0, top, 0))
			for sd in [-1, 1]:
				Gfx.torus(seat, 0.045, 0.07, Gfx.mat("#8d97a6", 0.4, 0.6), Vector3(sd * 0.22, 0, 0), Vector3(0, 0, 90))
				Gfx.rod(seat, Vector3(sd * 0.22, -0.06, 0), Vector3(sd * 0.22, -1.02, 0), 0.013, Gfx.mat("#ead6a8", 0.9), 8)
			Gfx.rbox(seat, Vector3(0.56, 0.05, 0.24), Gfx.mat("#ff5f9e", 0.55, 0.0, 0.1), Vector3(0, -1.03, 0), Vector3.ZERO, 0.7)
			_swing = seat
		18: # Windmill: whitewashed tower on a stone foot, tiled cap, four sails.
			var m := Gfx.node(p, Vector3(-2.35, 0, -0.85), Vector3(0, 18, 0))
			Surf.contact(m, Vector3(0, 0.013, 0), Vector2(1.7, 1.7), 0.45, Vector2(0.5, 0.5))
			Gfx.cyl(m, 0.55, 0.6, 0.3, Shaders.masonry("#b4b1ab", "#807b76", Vector2(0.22, 0.13), 0.58), Vector3(0, 0.15, 0), Vector3.ZERO, 32)
			Gfx.lathe(m, [Vector2(0.535, 0.29), Vector2(0.47, 1.0), Vector2(0.4, 1.7), Vector2(0.385, 2.0)], Shaders.masonry("#fff4e2", "#e8d6bb", Vector2(0.5, 0.25), 0.45, 0.85, 0.008), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 36, 3)
			Gfx.cone(m, 0.52, 0.66, Shaders.masonry("#4f84ea", "#2c55ad", Vector2(0.17, 0.11), 0.45, 0.6, 0.014), Vector3(0, 2.31, 0), Vector3.ZERO, 36)
			Gfx.cyl(m, 0.5, 0.47, 0.05, Gfx.mat("#fff7ea", 0.7), Vector3(0, 1.975, 0), Vector3.ZERO, 36)
			Gfx.sphere(m, 0.06, gold, Vector3(0, 2.65, 0), Vector3.ONE, Vector3.ZERO, 14)
			Gfx.slab(m, Gfx.arch_pts(0.38, 0.64), 0.1, Gfx.mat("#fff7ea", 0.7), Vector3(0, 0.02, 0.565), Vector3(-5, 0, 0))
			Gfx.slab(m, Gfx.arch_pts(0.28, 0.56), 0.1, Surf.wood("#a3613a"), Vector3(0, 0.03, 0.585), Vector3(-5, 0, 0))
			Gfx.slab(m, Gfx.arch_pts(0.22, 0.32), 0.06, Gfx.mat("#fff7ea", 0.7), Vector3(0, 1.05, 0.455), Vector3(-5, 0, 0))
			Gfx.slab(m, Gfx.arch_pts(0.15, 0.25), 0.06, pane, Vector3(0, 1.08, 0.465), Vector3(-5, 0, 0))
			Gfx.rod(m, Vector3(0, 1.75, 0.3), Vector3(0, 1.75, 0.66), 0.05, Surf.wood("#8a5a3b"), 12)
			var hub := Gfx.node(m, Vector3(0, 1.75, 0.68))
			Gfx.sphere(hub, 0.085, Surf.wood("#8a5a3b"), Vector3.ZERO, Vector3(1, 1, 0.8), Vector3.ZERO, 16)
			for k in 4:
				var arm := Gfx.node(hub, Vector3.ZERO, Vector3(0, 0, k * 90 + 20))
				Gfx.box(arm, Vector3(0.045, 1.1, 0.035), Surf.wood("#8a5a3b"), Vector3(0, 0.55, 0))
				Gfx.box(arm, Vector3(0.22, 0.78, 0.012), Gfx.mat("#fffaf0", 0.8, 0.0, 0.1), Vector3(0.135, 0.68, 0.0))
				for l in 5:
					Gfx.box(arm, Vector3(0.25, 0.02, 0.024), Surf.wood("#a9764c", "x"), Vector3(0.13, 0.3 + l * 0.19, 0.0))
			_spin.append([hub, Vector3(0, 0, 1), -0.8])
		19: # Tractor.
			var t := Gfx.node(p, Vector3(2.0, 0, -1.55), Vector3(0, -35, 0))
			_tractor(t)
		# ---------------------------------------------------------------- the castle
		20:
			var stones: Array[Vector3] = [Vector3(0.0, 0, 2.62), Vector3(-0.5, 0, 2.98), Vector3(-1.08, 0, 3.14), Vector3(-1.68, 0, 3.08), Vector3(-2.24, 0, 2.82), Vector3(-2.72, 0, 2.42), Vector3(-3.06, 0, 1.9), Vector3(-3.22, 0, 1.34)]
			var avoid: Array = [Vector3(1.35, 3.0, 0.55)]
			for q in stones:
				avoid.append(Vector3(q.x, q.z, 0.3))
			for k in 9:
				var u := -2.0 + k * 0.5
				for v in [-2.0, 2.0]:
					avoid.append(Vector3(u, v, 0.4))
					avoid.append(Vector3(v, u, 0.4))
			_island(p, ch, Color("#74d455"), 82, avoid)
			for k in stones.size():
				_stepping_stone(p, stones[k], 0.2 + 0.02 * (k % 3), k)
			for q in [Vector3(-0.95, 1.15, -3.1), Vector3(0.05, 1.45, -3.15), Vector3(1.0, 1.1, -3.05), Vector3(3.15, 1.35, -0.75), Vector3(3.2, 1.05, 0.25), Vector3(-3.1, 1.2, -1.0)]:
				Scenery.pine(p, Vector3(q.x, 0, q.z), q.y)
			for q in [Vector3(2.95, 0.16, 1.55), Vector3(-3.25, 0.13, -0.15), Vector3(2.7, 0.1, 1.85)]:
				Scenery.rock(p, Vector3(q.x, 0, q.z), q.y, Color("#aab4c4"), int(q.y * 100))
		21: # Ramparts with crenels, open at the front for the gate; they end inside the towers.
			var stone := Shaders.masonry("#bcc3cf", "#868d9a", Vector2(0.36, 0.18))
			var h := 0.9
			for w in 4:
				var rot := w * 90.0
				var basis := Basis(Vector3.UP, deg_to_rad(rot))
				var segs := [[-1.68, 1.68]] if w != 0 else [[-1.68, -0.6], [0.6, 1.68]]
				Surf.contact(p, basis * Vector3(0, 0, 2.0) + Vector3(0, 0.012 + w * 0.0006, 0), Vector2(3.9, 0.95), 0.45, Vector2(0.8, 0.3), rot)
				for sg in segs:
					var ln: float = sg[1] - sg[0]
					Gfx.box(p, Vector3(ln, h, 0.3), stone, basis * Vector3((sg[0] + sg[1]) / 2.0, h / 2, 2.0), Vector3(0, rot, 0))
				var spots := [-1.2, -0.72, -0.24, 0.24, 0.72, 1.2] if w != 0 else [-1.24, 1.24]
				for x in spots:
					Gfx.rbox(p, Vector3(0.24, 0.24, 0.33), stone, basis * Vector3(x, h + 0.09, 2.0), Vector3(0, rot, 0), 0.25)
		22: # Corner towers.
			var stone := Shaders.masonry("#cdd3de", "#868d9a", Vector2(0.3, 0.18), 0.44)
			var cap := Shaders.masonry("#5b6cff", "#3442b8", Vector2(0.18, 0.12), 0.45, 0.55, 0.014)
			var ring := Shaders.masonry("#a5adba", "#7b8390", Vector2(0.2, 0.5), 0.5)
			for x in [-1, 1]:
				for z in [-1, 1]:
					var c := Vector3(x * 2.0, 0, z * 2.0)
					Surf.contact(p, c + Vector3(0, 0.0165, 0), Vector2(1.5, 1.5), 0.45, Vector2(0.45, 0.45))
					Gfx.cyl(p, 0.42, 0.47, 1.6, stone, c + Vector3(0, 0.8, 0), Vector3.ZERO, 32)
					Gfx.cyl(p, 0.52, 0.44, 0.16, ring, c + Vector3(0, 1.66, 0), Vector3.ZERO, 32)
					Gfx.cone(p, 0.6, 0.9, cap, c + Vector3(0, 2.19, 0), Vector3.ZERO, 36)
					var out := Gfx.node(p, c + Vector3(0, 1.02, 0), Vector3(0, 0 if z > 0 else 180, 0))
					Gfx.slab(out, Gfx.arch_pts(0.2, 0.34), 0.06, Gfx.mat("#8d95a3", 0.85), Vector3(0, 0, 0.42))
					Gfx.slab(out, Gfx.arch_pts(0.12, 0.26), 0.06, pane, Vector3(0, 0.03, 0.43))
		23: # Keep.
			var stone := Shaders.masonry("#dde1ea", "#98a0ad", Vector2(0.36, 0.2))
			var k := Gfx.node(p, Vector3(0, 0, -0.5))
			Surf.contact(k, Vector3(0, 0.0155, 0), Vector2(2.4, 2.2), 0.5, Vector2(0.6, 0.58))
			Gfx.box(k, Vector3(1.6, 2.4, 1.4), stone, Vector3(0, 1.2, 0))
			Gfx.rbox(k, Vector3(1.72, 0.12, 1.52), Gfx.mat("#b3bac6", 0.85, 0.0, 0.1), Vector3(0, 2.42, 0), Vector3.ZERO, 0.4)
			for x in [-0.7, 0.0, 0.7]:
				for z in [-0.6, 0.0, 0.6]:
					if x != 0.0 or z != 0.0:
						Gfx.rbox(k, Vector3(0.26, 0.26, 0.24), stone, Vector3(x, 2.59, z), Vector3.ZERO, 0.25)
			Gfx.cyl(k, 0.38, 0.42, 1.0, Shaders.masonry("#dde1ea", "#98a0ad", Vector2(0.28, 0.17), 0.4), Vector3(0, 2.96, 0), Vector3.ZERO, 32)
			Gfx.cone(k, 0.56, 0.95, Shaders.masonry("#ef4455", "#a8222f", Vector2(0.18, 0.12), 0.42, 0.55, 0.014), Vector3(0, 3.92, 0), Vector3.ZERO, 36)
			Gfx.sphere(k, 0.06, gold, Vector3(0, 4.41, 0), Vector3.ONE, Vector3.ZERO, 14)
			for q in [Vector3(0, 1.55, 0.7), Vector3(0, 0.6, 0.7), Vector3(0, 2.92, 0.385)]:
				Gfx.slab(k, Gfx.arch_pts(0.32, 0.5), 0.06, Gfx.mat("#98a0ad", 0.85), q)
				Gfx.slab(k, Gfx.arch_pts(0.22, 0.4), 0.06, pane, q + Vector3(0, 0.04, 0.012))
		24: # Gate with a portcullis.
			var stone := Shaders.masonry("#aeb5c1", "#787f8c", Vector2(0.28, 0.17))
			var g := Gfx.node(p, Vector3(0, 0, 2.0))
			for sd in [-1, 1]:
				Gfx.box(g, Vector3(0.36, 1.5, 0.5), stone, Vector3(sd * 0.62, 0.75, 0))
				Gfx.rbox(g, Vector3(0.46, 0.2, 0.6), stone, Vector3(sd * 0.62, 1.59, 0), Vector3.ZERO, 0.3)
			# Stone arch above the door.
			var arch := PackedVector2Array([Vector2(-0.45, 1.46), Vector2(-0.45, 0.62)])
			for k in 15:
				var a := PI - PI * k / 14.0
				arch.append(Vector2(cos(a) * 0.4, 0.66 + sin(a) * 0.4))
			arch.append_array(PackedVector2Array([Vector2(0.45, 0.62), Vector2(0.45, 1.46)]))
			Gfx.slab(g, arch, 0.44, stone)
			Gfx.slab(g, Gfx.arch_pts(0.88, 1.12), 0.08, Surf.wood("#8f5c3a"), Vector3(0, 0.0, -0.12))
			var iron := Gfx.mat("#5a6274", 0.4, 0.5)
			for k in 5:
				var x := -0.32 + k * 0.16
				Gfx.rod(g, Vector3(x, 0.02, 0.02), Vector3(x, 0.66 + sqrt(0.18 - x * x) - 0.02, 0.02), 0.022, iron, 8)
			for y in [0.3, 0.62]:
				Gfx.rod(g, Vector3(-0.44, y, 0.045), Vector3(0.44, y, 0.045), 0.02, iron, 8)
			var shield := PackedVector2Array([Vector2(0, -0.15), Vector2(0.09, -0.07), Vector2(0.12, 0.03), Vector2(0.12, 0.12), Vector2(-0.12, 0.12), Vector2(-0.12, 0.03), Vector2(-0.09, -0.07)])
			Gfx.slab(g, shield, 0.05, gold, Vector3(0, 1.29, 0.235))
			Gfx.slab(g, Gfx.star_pts(0.07), 0.03, Gfx.mat("#e63946", 0.5), Vector3(0, 1.3, 0.255))
		25: # Banners: a flag on each tower, two hangings on the keep.
			for x in [-1, 1]:
				for z in [-1, 1]:
					var top := Vector3(x * 2.0, 2.58, z * 2.0)
					Gfx.rod(p, top, top + Vector3(0, 0.62, 0), 0.02, Gfx.mat("#eef2f8", 0.4, 0.5), 8)
					Gfx.sphere(p, 0.035, gold, top + Vector3(0, 0.63, 0), Vector3.ONE, Vector3.ZERO, 12)
					_spin_flags.append(Shaders.flag(p, Vector2(0.44, 0.26), flag_color, Color.WHITE, top + Vector3(0.018, 0.47, 0), false, 0.085))
			for x in [-0.5, 0.5]:
				Gfx.rod(p, Vector3(x - 0.2, 2.24, 0.26), Vector3(x + 0.2, 2.24, 0.26), 0.02, gold, 8)
				Shaders.flag(p, Vector2(0.34, 0.95), flag_color, Color("#ffd95e"), Vector3(x, 2.23, 0.26), true, 0.1)
		26: # Treasure chest in front of the castle.
			var c := Gfx.node(p, Vector3(1.35, 0, 3.0), Vector3(0, -12, 0))
			var wood := Surf.wood("#a5633a", "x")
			Surf.contact(c, Vector3(0, 0.013, 0), Vector2(1.15, 0.95), 0.45, Vector2(0.5, 0.35))
			Gfx.rbox(c, Vector3(0.72, 0.38, 0.46), wood, Vector3(0, 0.19, 0), Vector3.ZERO, 0.2)
			for x in [-0.26, 0.26]:
				Gfx.rbox(c, Vector3(0.07, 0.4, 0.49), gold, Vector3(x, 0.195, 0), Vector3.ZERO, 0.3)
			# Open lid: half a barrel hinged at the back.
			var lid := Gfx.node(c, Vector3(0, 0.39, -0.23), Vector3(-105, 0, 0))
			var half := PackedVector2Array()
			for k in 17:
				var a := PI * k / 16.0
				half.append(Vector2(0.23 + cos(a) * 0.23, sin(a) * 0.2))
			Gfx.slab(lid, half, 0.72, wood, Vector3.ZERO, Vector3(0, -90, 0))
			var band := PackedVector2Array()
			for k in 17:
				var a := PI * k / 16.0
				band.append(Vector2(0.23 + cos(a) * 0.245, sin(a) * 0.215))
			for x in [-0.26, 0.26]:
				Gfx.slab(lid, band, 0.07, gold, Vector3(x, -0.004, 0), Vector3(0, -90, 0))
			Gfx.rbox(c, Vector3(0.13, 0.15, 0.04), gold, Vector3(0, 0.3, 0.245), Vector3.ZERO, 0.5)
			Gfx.sphere(c, 0.3, Gfx.mat("#e8a820", 0.45, 0.5), Vector3(0, 0.36, 0), Vector3(1.05, 0.28, 0.66), Vector3.ZERO, 24)
			for k in 16:
				var a := k * 2.4
				var d := sqrt(k / 16.0)
				Gfx.cyl(c, 0.055, 0.055, 0.018, gold, Vector3(cos(a) * d * 0.26, 0.45 - d * d * 0.055, sin(a) * d * 0.15), Vector3(sin(a) * d * 26, 0, -cos(a) * d * 22), 18)
			for k in 3:
				Gfx.sphere(c, 0.05, Gfx.mat([Color("#ff3d62"), Color("#3bb8ff"), Color("#41d977")][k], 0.12, 0.1, 0.5), Vector3(-0.14 + k * 0.14, 0.475, 0.06 - (k % 2) * 0.08), Vector3(1, 0.8, 1), Vector3.ZERO, 14)
			for q in [Vector3(-0.42, 0, 0.42), Vector3(0.05, 0, 0.46), Vector3(0.46, 0, 0.36), Vector3(-0.2, 0, 0.6)]:
				Gfx.cyl(c, 0.055, 0.055, 0.018, gold, q + Vector3(0, 0.022, 0), Vector3(6, 0, 5), 18)
		27: # A friendly dragon flying around the keep, outside the towers' flags.
			var orbit := Gfx.node(p, Vector3(0, 0, 0))
			var d := ItemArt.build("pet", "dragon")
			d.scale = Vector3.ONE * 1.75
			d.position = Vector3(1.75, 3.75, 0)
			d.rotation_degrees = Vector3(0, 180, -8)
			orbit.add_child(d)
			_spin.append([orbit, Vector3.UP, 0.4])
			_bob.append([d, d.position, 0.14, 2.2, 0.0])
		# ---------------------------------------------------------------- space
		28:
			_island(p, ch, Color("#c3c9ec"), 83, [], true)
			for q in [Vector3(-2.35, 0.36, 1.2), Vector3(-0.95, 0.26, 2.35), Vector3(-0.35, 0.34, -2.45), Vector3(2.45, 0.3, 1.1), Vector3(0.1, 0.2, 0.35)]:
				Gfx.torus(p, q.y * 0.72, q.y * 1.2, moon_mat(), Vector3(q.x, 0.0, q.z), Vector3.ZERO, Vector3(1, 0.3, 1))
				Surf.contact(p, Vector3(q.x, 0.012, q.z), Vector2.ONE * q.y * 1.9, 0.4, Vector2(0.4, 0.4))
			for q in [Vector3(-2.9, 0, -0.3), Vector3(-1.4, 0, -2.75), Vector3(2.9, 0, 0.35), Vector3(1.5, 0, 2.75)]:
				_crystals(p, q, r)
		29: # Observatory: round house, dome with a slot, telescope looking out of it.
			var o := Gfx.node(p, Vector3(-1.6, 0, -0.7), Vector3(0, 20, 0))
			Surf.contact(o, Vector3(0, 0.014, 0), Vector2(2.4, 2.4), 0.45, Vector2(0.58, 0.58))
			Gfx.cyl(o, 0.75, 0.8, 0.9, Shaders.masonry("#f2f4fa", "#c3cbdc", Vector2(0.4, 0.3), 0.78, 0.6, 0.012), Vector3(0, 0.45, 0), Vector3.ZERO, 40)
			Gfx.cyl(o, 0.81, 0.81, 0.09, Gfx.mat("#5b6cff", 0.45, 0.0, 0.1), Vector3(0, 0.91, 0), Vector3.ZERO, 40)
			Gfx.sphere(o, 0.74, Shaders.material(DOME), Vector3(0, 0.94, 0), Vector3(1, 0.95, 1), Vector3.ZERO, 48)
			var aim := Vector3(0, sin(deg_to_rad(42)), cos(deg_to_rad(42)))
			var eye := Vector3(0, 0.94, 0)
			Gfx.rod(o, eye + aim * 0.5, eye + aim * 1.05, 0.13, Gfx.mat("#5b6cff", 0.35, 0.1, 0.2), 24)
			Gfx.rod(o, eye + aim * 1.0, eye + aim * 1.3, 0.165, Gfx.mat("#7f8cff", 0.35, 0.1, 0.2), 24)
			Gfx.rod(o, eye + aim * 1.27, eye + aim * 1.32, 0.18, gold, 24)
			Gfx.rod(o, eye + aim * 1.3, eye + aim * 1.326, 0.14, Gfx.glow("#a6e4ff", 0.5), 24)
			Gfx.slab(o, Gfx.arch_pts(0.46, 0.68), 0.08, Gfx.mat("#c3cbdc", 0.6), Vector3(0, 0.0, 0.775))
			Gfx.slab(o, Gfx.arch_pts(0.36, 0.6), 0.08, Gfx.mat("#5b6cff", 0.5, 0.0, 0.1), Vector3(0, 0.01, 0.79))
			Gfx.sphere(o, 0.025, gold, Vector3(0.11, 0.28, 0.84), Vector3.ONE, Vector3.ZERO, 10)
		30: # Robot friend.
			var rb := ItemArt.build("pet", "robot")
			rb.scale = Vector3.ONE * 1.9
			rb.position = Vector3(0.95, 0.05, 1.5)
			rb.rotation_degrees.y = 12
			p.add_child(rb)
			Surf.contact(p, Vector3(0.95, 0.013, 1.5), Vector2(1.0, 0.9), 0.4)
			_bob.append([rb, rb.position + Vector3(0, 0.05, 0), 0.05, 2.4, 0.0])
		31: # Planets turning above the island, higher than the launch tower.
			var sky := Gfx.node(p, Vector3(0, 4.7, 0))
			_spin.append([sky, Vector3.UP, 0.2])
			var ringed := Gfx.node(sky, Vector3(1.9, 0.5, 0))
			Gfx.sphere(ringed, 0.45, _planet("#ffb45e", "#ff8f5a"), Vector3.ZERO, Vector3.ONE, Vector3(15, 0, 10), 40)
			Gfx.torus(ringed, 0.58, 0.84, Gfx.mat("#ffe3ad", 0.6, 0.0, 0.1), Vector3.ZERO, Vector3(20, 0, 15), Vector3(1, 0.1, 1))
			Gfx.sphere(sky, 0.32, _planet("#5cc0ff", "#5fdc9a"), Vector3(-1.75, 0.0, 0.9), Vector3.ONE, Vector3(0, 0, 15), 32)
			Gfx.sphere(sky, 0.1, _planet("#eef1fa", "#c3c9da"), Vector3(-1.2, 0.25, 1.25), Vector3.ONE, Vector3.ZERO, 20)
			Gfx.sphere(sky, 0.24, _planet("#ff78b0", "#c77dff"), Vector3(0.3, 0.7, -1.9), Vector3.ONE, Vector3(0, 0, -20), 28)
			for k in 10:
				var a := k * 2.4
				var d := 0.7 + 2.0 * k / 10.0
				Shaders.star(sky, r.randf_range(0.2, 0.32), Color("#ffdf6b"), Vector3(cos(a) * d, r.randf_range(-0.5, 1.4), sin(a) * d))
		32: # Launch tower and pad.
			var t := Gfx.node(p, Vector3(1.3, 0, -1.1))
			Surf.contact(t, Vector3(0, 0.0135, 0), Vector2(2.7, 2.7), 0.45, Vector2(0.7, 0.7))
			Gfx.cyl(t, 0.92, 0.98, 0.12, Shaders.masonry("#6d7688", "#4c5362", Vector2(0.4, 0.4), 0.95, 0.8, 0.012), Vector3(0.0, 0.06, 0), Vector3.ZERO, 48)
			Gfx.torus(t, 0.6, 0.72, Gfx.mat("#ffd23f", 0.6, 0.0, 0.1), Vector3(0.0, 0.12, 0), Vector3.ZERO, Vector3(1, 0.12, 1))
			var red := Gfx.mat("#f04452", 0.5, 0.0, 0.1)
			var white := Gfx.mat("#f6f8fc", 0.5, 0.0, 0.1)
			var tc := Vector3(1.3, 0, -0.42)
			Gfx.rbox(t, Vector3(0.66, 0.1, 0.66), Gfx.mat("#6d7688", 0.8), tc + Vector3(0, 0.05, 0), Vector3.ZERO, 0.4)
			for x in [-1, 1]:
				for z in [-1, 1]:
					Gfx.rod(t, tc + Vector3(x * 0.2, 0.08, z * 0.2), tc + Vector3(x * 0.2, 3.5, z * 0.2), 0.032, red, 10)
			for k in 8:
				var y := 0.4 + k * 0.42
				for sd in 4:
					var b := Basis(Vector3.UP, sd * PI / 2)
					Gfx.rod(t, tc + b * Vector3(-0.2, y, 0.2), tc + b * Vector3(0.2, y, 0.2), 0.02, white, 8)
					if k < 7:
						var up := 0.42 if (k + sd) % 2 else 0.0
						Gfx.rod(t, tc + b * Vector3(-0.2, y + up, 0.2), tc + b * Vector3(0.2, y + 0.42 - up, 0.2), 0.014, red, 6)
			Gfx.rbox(t, Vector3(0.54, 0.07, 0.54), white, tc + Vector3(0, 3.52, 0), Vector3.ZERO, 0.4)
			# Two arms reaching for the rocket.
			var to := Vector3(-tc.x, 0, -tc.z).normalized()
			for y in [1.45, 2.3]:
				Gfx.rod(t, tc + to * 0.2 + Vector3(0, y, 0), tc + to * 0.93 + Vector3(0, y, 0), 0.035, Gfx.mat("#a7b0bf", 0.4, 0.4), 10)
			Gfx.sphere(t, 0.07, Gfx.glow("#ff4d6d", 1.4), tc + Vector3(0, 3.62, 0), Vector3.ONE, Vector3.ZERO, 14)
		33: # The rocket standing on its fins, a flame flickering under it.
			var rk := Gfx.node(p, Vector3(1.3, 0.125, -1.1))
			var white := Gfx.mat("#f8f9fd", 0.3, 0.0, 0.15)
			var red := Gfx.mat("#f04452", 0.4, 0.0, 0.15)
			Gfx.lathe(rk, [Vector2(0.0, 0.35), Vector2(0.3, 0.37), Vector2(0.37, 0.7), Vector2(0.4, 1.2), Vector2(0.37, 1.9), Vector2(0.29, 2.3)], white, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 40, 4)
			Gfx.lathe(rk, [Vector2(0.292, 2.3), Vector2(0.18, 2.65), Vector2(0.0, 2.95)], red, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 40, 4)
			Gfx.sphere(rk, 0.05, gold, Vector3(0, 2.95, 0), Vector3.ONE, Vector3.ZERO, 14)
			Gfx.lathe(rk, [Vector2(0.27, 0.16), Vector2(0.2, 0.28), Vector2(0.17, 0.38)], Gfx.mat("#5f6778", 0.4, 0.5), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 28, 3)
			for k in 3:
				var fin := Gfx.node(rk, Vector3.ZERO, Vector3(0, k * 120 + 90, 0))
				Gfx.slab(fin, Gfx.smooth_pts([Vector2(0.31, 0.45), Vector2(0.56, 0.0), Vector2(0.68, 0.02), Vector2(0.66, 0.45), Vector2(0.38, 1.0)], 5), 0.07, red, Vector3.ZERO)
			# Portholes facing the bridge.
			for q in [[1.6, 0.17], [1.12, 0.11]]:
				Gfx.cyl(rk, q[1], q[1], 0.06, gold, Vector3(0, q[0], 0.375), Vector3(90, 0, 0), 28)
				Gfx.cyl(rk, q[1] * 0.76, q[1] * 0.76, 0.06, Gfx.glow("#6fd0ff", 0.4), Vector3(0, q[0], 0.382), Vector3(90, 0, 0), 28)
			Gfx.torus(rk, 0.375, 0.415, red, Vector3(0, 0.85, 0), Vector3.ZERO)
			Gfx.torus(rk, 0.345, 0.385, red, Vector3(0, 1.98, 0), Vector3.ZERO)
			var flame := Gfx.node(rk, Vector3(0, 0.2, 0))
			Gfx.cone(flame, 0.17, 0.17, Gfx.glow("#ffb703", 0.8), Vector3(0, -0.085, 0), Vector3(180, 0, 0), 18)
			Shaders.puff(flame, 1.1, Color(1.0, 0.6, 0.2, 0.55), Vector3(0, -0.05, 0), true, 1.8)
			_flames.append(flame)
			_rocket = rk


const POND := Vector3(-1.95, 0, 1.15)

const DOME := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// White panels, and a dark slot from the front to the top, where the telescope looks out.
	float a = atan(lp.x, lp.z) / 6.28318 * 12.0;
	float rib = smoothstep(0.03, 0.05, abs(fract(a) - 0.5) * length(lp.xz));
	vec3 c = mix(vec3(0.55, 0.62, 0.78), vec3(0.86, 0.89, 0.96), rib);
	float slot = smoothstep(0.235, 0.225, abs(lp.x)) * step(0.0, lp.z) * smoothstep(0.24, 0.25, lp.y);
	float frame = smoothstep(0.29, 0.28, abs(lp.x)) * step(0.0, lp.z) * smoothstep(0.18, 0.19, lp.y);
	c = mix(c, vec3(0.11, 0.15, 0.95), frame);
	c = mix(c, vec3(0.02, 0.025, 0.09), slot);
	ALBEDO = c;
	ROUGHNESS = mix(0.35, 0.9, slot);
}
"""

## Little planet: soft bands of two colours.
const PLANET := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
void fragment() {
	float n = texture(noise_tex, UV * vec2(2.0, 1.0)).r;
	float k = smoothstep(0.35, 0.65, 0.5 + 0.35 * sin(UV.y * 22.0 + n * 5.0) + (n - 0.5) * 0.6);
	ALBEDO = mix(a, b, k);
	EMISSION = mix(a, b, k) * 0.08;
	ROUGHNESS = 0.9;
}
"""


static func _planet(a, b) -> ShaderMaterial:
	return Surf._m("planet|%s|%s" % [a, b], PLANET, {"noise_tex": Surf.NOISE_TEX, "a": Color(a), "b": Color(b)})


static func moon_mat() -> ShaderMaterial:
	return Scenery.moon_ground(Color("#c3c9ec"))


func _crystals(p: Node3D, at: Vector3, r: RandomNumberGenerator) -> void:
	var n := Gfx.node(p, at)
	Surf.contact(n, Vector3(0, 0.0125, 0), Vector2(0.6, 0.6), 0.35)
	for k in 3:
		var h: float = [0.42, 0.28, 0.2][k]
		var a := TAU * k / 3.0 + r.randf()
		var off := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else 0.11)
		var c := Gfx.node(n, off, Vector3(sin(a) * 18.0 * minf(k, 1), 0, -cos(a) * 18.0 * minf(k, 1)))
		var col: Color = [Color("#a99bff"), Color("#7fd4ff"), Color("#ff9ed8")][k]
		Gfx.cyl(c, 0.055, 0.045, h, Gfx.glow(col, 0.35), Vector3(0, h / 2 - 0.02, 0), Vector3.ZERO, 6)
		Gfx.cone(c, 0.055, 0.1, Gfx.glow(col.lightened(0.25), 0.4), Vector3(0, h + 0.03, 0), Vector3.ZERO, 6)
	Shaders.puff(n, 0.9, Color(0.65, 0.55, 1.0, 0.3), Vector3(0, 0.2, 0), true, 1.8)


func _duck(n: Node3D, k: float) -> void:
	var y := Gfx.mat("#ffd84a", 0.65, 0.0, 0.1)
	var ink := Gfx.mat("#1d2b4f", 0.25, 0.0, 0.0)
	var b := Gfx.node(n, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * k)
	Gfx.sphere(b, 0.13, y, Vector3(0, 0.055, 0), Vector3(1, 0.75, 1.3), Vector3.ZERO, 20)
	Gfx.sphere(b, 0.06, y, Vector3(0, 0.12, -0.15), Vector3(0.7, 0.7, 1.1), Vector3(-35, 0, 0), 14)
	Gfx.sphere(b, 0.085, y, Vector3(0, 0.2, 0.11), Vector3.ONE, Vector3.ZERO, 20)
	Gfx.sphere(b, 0.042, Gfx.mat("#ff8a1f", 0.5, 0.0, 0.1), Vector3(0, 0.185, 0.195), Vector3(1.05, 0.45, 1.15), Vector3.ZERO, 14)
	for e in [-1, 1]:
		Gfx.sphere(b, 0.015, ink, Vector3(e * 0.042, 0.228, 0.179), Vector3.ONE, Vector3.ZERO, 10)
		Gfx.sphere(b, 0.07, Gfx.mat("#f5c431", 0.65, 0.0, 0.1), Vector3(e * 0.115, 0.08, -0.02), Vector3(0.35, 0.7, 1.15), Vector3(0, 0, 0), 14)


func _hen(n: Node3D) -> void:
	var w := Gfx.mat("#fffdf7", 0.75, 0.0, 0.1)
	var red := Gfx.mat("#ee4150", 0.55, 0.0, 0.1)
	var orange := Gfx.mat("#ff9a2e", 0.55, 0.0, 0.1)
	Gfx.sphere(n, 0.16, w, Vector3(0, 0.21, 0), Vector3(1, 0.92, 1.2), Vector3.ZERO, 24)
	Gfx.sphere(n, 0.095, w, Vector3(0, 0.37, 0.13), Vector3.ONE, Vector3.ZERO, 20)
	for k in 3:
		Gfx.sphere(n, 0.1, w, Vector3((k - 1) * 0.045, 0.31, -0.19), Vector3(0.38, 1.05, 0.6), Vector3(-30, 0, (1 - k) * 16), 14)
		Gfx.sphere(n, 0.032, red, Vector3(0, 0.465 - absf(k - 1) * 0.012, 0.165 - k * 0.045), Vector3(0.6, 1, 0.9), Vector3.ZERO, 10)
	Gfx.cone(n, 0.03, 0.07, orange, Vector3(0, 0.36, 0.245), Vector3(90, 0, 0), 12)
	Gfx.sphere(n, 0.022, red, Vector3(0, 0.315, 0.222), Vector3(0.8, 1.3, 0.7), Vector3.ZERO, 10)
	for e in [-1, 1]:
		Gfx.sphere(n, 0.016, Gfx.mat("#1d2b4f", 0.25, 0.0, 0.0), Vector3(e * 0.055, 0.395, 0.202), Vector3.ONE, Vector3.ZERO, 10)
		Gfx.sphere(n, 0.09, Gfx.mat("#f1ece0", 0.75, 0.0, 0.1), Vector3(e * 0.135, 0.22, -0.01), Vector3(0.35, 0.75, 1.1), Vector3.ZERO, 14)
		Gfx.rod(n, Vector3(e * 0.055, 0.0, 0.0), Vector3(e * 0.055, 0.1, 0.0), 0.012, orange, 8)
		Gfx.sphere(n, 0.03, orange, Vector3(e * 0.055, 0.008, 0.02), Vector3(0.9, 0.35, 1.3), Vector3.ZERO, 10)


func _tractor(t: Node3D) -> void:
	var green := Gfx.mat("#35b85a", 0.4, 0.0, 0.15)
	var yellow := Gfx.mat("#ffd23f", 0.45, 0.0, 0.1)
	var dark := Gfx.mat("#4a5160", 0.5, 0.2)
	var tire := Gfx.mat("#2e333d", 0.85, 0.0, 0.05)
	Surf.contact(t, Vector3(0, 0.0135, 0.05), Vector2(1.35, 1.6), 0.5, Vector2(0.42, 0.5))
	# Bonnet, grille, exhaust pipe.
	Gfx.rbox(t, Vector3(0.4, 0.34, 0.66), green, Vector3(0, 0.5, 0.28), Vector3.ZERO, 0.45)
	Gfx.rbox(t, Vector3(0.3, 0.24, 0.05), dark, Vector3(0, 0.49, 0.605), Vector3.ZERO, 0.5)
	Gfx.rbox(t, Vector3(0.5, 0.2, 0.9), dark, Vector3(0, 0.3, 0.1), Vector3.ZERO, 0.3)
	Gfx.rod(t, Vector3(0.12, 0.64, 0.42), Vector3(0.12, 0.98, 0.42), 0.026, dark, 12)
	Gfx.rod(t, Vector3(0.12, 0.84, 0.42), Vector3(0.12, 0.96, 0.42), 0.04, dark, 12)
	# Cab: posts, windows, roof, seat inside.
	Gfx.rbox(t, Vector3(0.5, 0.24, 0.46), green, Vector3(0, 0.5, -0.27), Vector3.ZERO, 0.3)
	Gfx.rbox(t, Vector3(0.24, 0.2, 0.08), Gfx.mat("#8a5a3b", 0.7), Vector3(0, 0.72, -0.4), Vector3.ZERO, 0.6)
	Gfx.box(t, Vector3(0.44, 0.36, 0.4), Gfx.glass(Color("#c9efff"), 0.28), Vector3(0, 0.8, -0.27))
	for x in [-1, 1]:
		for z in [-1, 1]:
			Gfx.rod(t, Vector3(x * 0.225, 0.6, -0.27 + z * 0.205), Vector3(x * 0.225, 1.0, -0.27 + z * 0.205), 0.02, green, 8)
	Gfx.rbox(t, Vector3(0.58, 0.07, 0.56), yellow, Vector3(0, 1.02, -0.27), Vector3.ZERO, 0.8)
	for sd in [-1, 1]:
		for w in [[0.33, 0.17, 0.4, -0.27], [0.2, 0.12, 0.33, 0.42]]:
			var rad: float = w[0]
			var c := Vector3(sd * w[2], rad, w[3])
			var wide: float = w[1]
			Gfx.lathe(t, [Vector2(rad * 0.55, -wide / 2), Vector2(rad * 0.92, -wide / 2), Vector2(rad, -wide * 0.3), Vector2(rad, wide * 0.3), Vector2(rad * 0.92, wide / 2), Vector2(rad * 0.55, wide / 2)], tire, c, Vector3(0, 0, 90), Vector3.ONE, 32, 2)
			Gfx.cyl(t, rad * 0.58, rad * 0.58, wide * 0.8, yellow, c, Vector3(0, 0, 90), 24)
			Gfx.sphere(t, rad * 0.2, green, c + Vector3(sd * wide * 0.4, 0, 0), Vector3(0.6, 1, 1), Vector3.ZERO, 14)
			for k in 14:
				var a := TAU * k / 14.0
				Gfx.box(t, Vector3(wide * 0.9, rad * 0.09, rad * 0.12), tire, c + Vector3(0, cos(a), sin(a)) * rad * 0.985, Vector3(rad_to_deg(a), 0, 0))
		Gfx.rbox(t, Vector3(0.2, 0.05, 0.5), green, Vector3(sd * 0.36, 0.7, -0.27), Vector3.ZERO, 0.8)
		Gfx.sphere(t, 0.045, Gfx.glow("#fff4b0", 0.5), Vector3(sd * 0.14, 0.6, 0.6), Vector3(1, 1, 0.5), Vector3.ZERO, 14)
