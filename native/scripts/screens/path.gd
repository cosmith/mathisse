extends Screen
## "Mon chemin": the tables as stops on a trail that climbs through the five worlds, from
## the beach (first tables) to outer space (last tables). Drag to look up and down, touch a
## stop to see its calculations.

const STEP := 2.4
## A long lens from far away: the trail stays flat and readable (no fish-eye at the edges).
const CAM_FOV := 24.0
const CAM_Z := 20.5
const BG_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float top_y = 30.0;
varying float wy;
void vertex() { wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
vec3 band(float y) {
	// Beach, meadow, volcano, snow, space (bottom to top), every 2 stops.
	vec3 c0 = vec3(0.37, 0.80, 0.95);
	vec3 c1 = vec3(0.70, 0.92, 0.62);
	vec3 c2 = vec3(1.0, 0.62, 0.38);
	vec3 c3 = vec3(0.82, 0.90, 1.0);
	vec3 c4 = vec3(0.14, 0.07, 0.38);
	vec3 c5 = vec3(0.02, 0.01, 0.08);
	float s = 4.8;
	vec3 c = mix(c0, c1, smoothstep(s * 0.7, s * 1.1, y));
	c = mix(c, c2, smoothstep(s * 1.8, s * 2.2, y));
	c = mix(c, c3, smoothstep(s * 2.8, s * 3.2, y));
	c = mix(c, c4, smoothstep(s * 3.8, s * 4.3, y));
	c = mix(c, c5, smoothstep(s * 4.6, s * 5.6, y));
	return c;
}
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 c = band(wy);
	// Round stars that twinkle, only in the space band.
	vec2 cell = UV * vec2(60.0, 66.0);
	vec2 g = floor(cell);
	float r = h(g);
	vec2 f = fract(cell) - 0.5 - (vec2(h(g + 1.3), h(g + 7.1)) - 0.5) * 0.6;
	float tw = 0.55 + 0.45 * sin(TIME * (1.5 + r * 3.0) + r * 40.0);
	float dotv = smoothstep(0.075, 0.02, length(f)) * step(0.88, r) * tw;
	c += vec3(1.0, 0.95, 0.85) * dotv * 1.4 * smoothstep(4.8 * 3.9, 4.8 * 4.6, wy);
	ALBEDO = c;
}
"""

var _op := "mul"
var _cam: Camera3D
var _world: Node3D
var _stops: Array = [] # {i, n, unlocked, known, mastered, counts, pos}
var _scroll := 0.0
var _scroll_v := 0.0
var _max_y := 0.0
var _min_y := 0.0
var _top_y := 0.0 # height of the trail's end (treasure)
var _moved := 0.0
var _sheet: Control
var _avatar: Avatar3D
var _seg_btns := {}
var _total: Label
var _decor_root: Node3D
var _here: Control


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("path"))
	(root.get_node("Env").get_child(0) as WorldEnvironment).environment.fog_enabled = false
	_cam = Gfx.camera(root, CAM_FOV, Vector3(0, 2.0, CAM_Z), Vector3(0, 2.0, 0))
	_decor_root = Node3D.new()
	root.add_child(_decor_root)
	_world = Node3D.new()
	root.add_child(_world)
	var ops := Store.enabled_ops(Store.current())
	_op = ops[0] if ops.size() else "mul"
	_top_y = _node_pos(Facts.TABLE_ORDER.size() - 1).y + 2.0
	_max_y = _top_y
	_limits()
	_build_decor()
	_build_world()
	return root


func _node_pos(i: int) -> Vector3:
	return Vector3(1.55 * sin(i * 1.25 + 0.4), 1.0 + i * STEP, 0)


## The scenery (sky bands, beach, trees, volcanoes...) does not depend on the operation:
## built once, so switching between +, x and / is instant.
func _build_decor() -> void:
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(80, _top_y + 60)
	bg.mesh = q
	bg.material_override = Shaders.material(BG_SHADER)
	bg.position = Vector3(0, _top_y / 2, -14)
	_decor_root.add_child(bg)
	_decor()


func _build_world() -> void:
	for c in _world.get_children():
		c.queue_free()
	_stops.clear()
	var p := Store.current()
	var unlocked := Progress.unlocked_tables(p, _op)
	var n := Facts.TABLE_ORDER.size()
	# The trail.
	var pts: Array = [Vector3(0.9, -9.0, 0.0), Vector3(-0.6, -4.5, 0.0), Vector3(-0.2, -1.6, 0.0)]
	for i in n:
		pts.append(_node_pos(i) + Vector3(0, 0, -0.05))
	pts.append(Vector3(0, _node_pos(n - 1).y + 2.0, 0))
	var all_done := true
	for i in n:
		var st := Progress.table_stats(p, _op, Facts.TABLE_ORDER[i])
		if st.mastered < 10:
			all_done = false
	var lit_to := pts.size() - 1 if all_done else unlocked.size() + 2
	# A flat ribbon with a darker edge; the part already walked shines. All of it stays behind
	# the medallions.
	Gfx.tube(_world, pts, 0.24, Gfx.mat("#d9b67c", 0.85, 0.0, 0.1), 12, 8).scale = Vector3(1, 1, 0.2)
	Gfx.tube(_world, pts, 0.19, Gfx.mat("#fff0cf", 0.8, 0.0, 0.1), 12, 8).scale = Vector3(1, 1, 0.33)
	if lit_to >= 1:
		var lit := Gfx.tube(_world, pts.slice(0, lit_to + 1), 0.12, Gfx.glow("#ffc62e", 0.3), 10, 8)
		lit.scale = Vector3(1, 1, 0.3)
		lit.position.z = 0.045
	# Stops.
	var current := -1 if all_done else unlocked.size() - 1
	for i in n:
		var tn: int = Facts.TABLE_ORDER[i]
		var st := Progress.table_stats(p, _op, tn)
		var s := {"i": i, "n": tn, "unlocked": unlocked.has(tn), "known": st.known, "mastered": st.mastered, "counts": st.counts, "pos": _node_pos(i)}
		_stops.append(s)
		_make_stop(s, i == current)
	# Treasure at the top.
	var top := _node_pos(n - 1) + Vector3(-_node_pos(n - 1).x, 2.0, 0)
	_trophy(top, all_done)
	# The player at the current stop.
	_avatar = Avatar3D.new(p.avatar)
	var cpos: Vector3 = _stops[maxi(current, 0)].pos if current >= 0 else top
	# Stand beside the stop, on the side with the most room, with the pet on the outside
	# (mirrored when standing on the right).
	var side := 1.0 if cpos.x < 0.3 else -1.0
	_avatar.position = cpos + Vector3(1.45 * side, -0.62, 0.5)
	_avatar.scale = Vector3(-side, 1.0, 1.0)
	_avatar.rotation_degrees.y = -12.0 * side
	_world.add_child(_avatar)
	_limits()
	_scroll = clampf(cpos.y - 1.5, _min_y, _max_y)


func _make_stop(s: Dictionary, is_current: bool) -> void:
	var n := Gfx.node(_world, s.pos + Vector3(0, 0, 0.16))
	var done: bool = s.mastered == 10
	var col := Color("#b8c0cc")
	if s.unlocked:
		col = UI.GREEN if done else (UI.ORANGE if is_current else UI.BLUE)
	# Base and medallion.
	Gfx.lathe(n, [Vector2(0.0, -0.15), Vector2(0.7, -0.15), Vector2(0.72, -0.1), Vector2(0.7, -0.02), Vector2(0.66, 0.01), Vector2(0.0, 0.01)], Gfx.mat(col.darkened(0.28), 0.5, 0.0, 0.1), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, 56, 3)
	Gfx.lathe(n, [Vector2(0.0, 0.0), Vector2(0.6, 0.0), Vector2(0.6, 0.06), Vector2(0.57, 0.1), Vector2(0.52, 0.112), Vector2(0.0, 0.112)], Gfx.mat(col, 0.35, 0.0, 0.2), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, 56, 3)
	Gfx.torus(n, 0.505, 0.535, Gfx.mat(col.lightened(0.45), 0.4, 0.0, 0.1), Vector3(0, 0, 0.112), Vector3(90, 0, 0), Vector3(1, 0.6, 1))
	# Progress ring: known (blue) and mastered (green) around the medallion.
	if s.unlocked:
		_arc(n, 0.78, float(s.known) / 10.0, Color("#6ec6ff"), 0.07)
		_arc(n, 0.78, float(s.mastered) / 10.0, Color("#41d17a"), 0.078)
		var label := Gfx.text3d(n, Facts.table_label(_op, s.n), 150, Color.WHITE, col.darkened(0.45), Vector3(0, 0, 0.13))
		label.pixel_size = 0.0035
		var stars := [s.known >= 4, s.known >= 8, s.mastered == 10]
		for k in 3:
			var a := deg_to_rad(90.0 + (1 - k) * 34.0)
			var on: bool = stars[k]
			var at := Vector3(cos(a) * 1.07, sin(a) * 1.07 - 0.02, 0.1)
			var tilt := Vector3(0, 0, (1 - k) * 18.0)
			var sz := 0.2 if k == 1 else 0.17
			Gfx.puffy(n, Gfx.star_pts(sz * 1.28, 0.52), 0.06, Gfx.mat("#d98e00" if on else "#a4afc0", 0.5, 0.0, 0.1), at - Vector3(0, 0, 0.03), tilt)
			var star := Gfx.puffy(n, Gfx.star_pts(sz, 0.52), 0.12, Gfx.glow("#ffd23f", 0.35) if on else Gfx.mat(Color("#eaeff6"), 0.6, 0.0, 0.1), at, tilt)
			star.name = "Star%d" % k
	else:
		_lock(n)
	if is_current:
		var glow := Shaders.puff(n, 2.6, Color(1.0, 0.75, 0.3, 0.45), Vector3(0, 0, -0.2), true, 2.0)
		var tw := glow.create_tween().set_loops()
		tw.tween_property(glow, "scale", Vector3.ONE * 3.0, 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(glow, "scale", Vector3.ONE * 2.4, 0.8).set_trans(Tween.TRANS_SINE)


func _arc(parent: Node3D, r: float, k: float, col: Color, w: float) -> void:
	if k <= 0.001:
		return
	var pts := []
	var steps := maxi(3, int(40 * k))
	for i in steps + 1:
		var a := PI / 2 - TAU * k * i / steps
		pts.append(Vector3(cos(a) * r, sin(a) * r, 0.06))
	Gfx.tube(parent, pts, w, Gfx.glow(col, 0.25), 10, 2)


func _lock(n: Node3D) -> void:
	var gold := Gfx.mat("#ffc233", 0.35, 0.35)
	Gfx.rbox(n, Vector3(0.48, 0.38, 0.16), gold, Vector3(0, -0.08, 0.16), Vector3.ZERO, 0.4)
	var pts := []
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector3(cos(a) * 0.16, 0.1 + sin(a) * 0.2, 0.16))
	Gfx.tube(n, pts, 0.045, Gfx.mat("#dde4ee", 0.3, 0.4), 8, 2)
	Gfx.sphere(n, 0.05, Gfx.mat("#7a4a00", 0.5), Vector3(0, -0.06, 0.25))


func _trophy(pos: Vector3, won: bool) -> void:
	var n := Gfx.node(_world, pos)
	var gold := Gfx.mat("#ffc233", 0.22, 0.6) if won else Gfx.mat("#ffd45e", 0.35, 0.35)
	Gfx.lathe(n, [Vector2(0.0, -0.62), Vector2(0.36, -0.62), Vector2(0.36, -0.48), Vector2(0.3, -0.44), Vector2(0.0, -0.44)], Surf.wood("#9a6440"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 40, 2)
	Gfx.lathe(n, [Vector2(0.24, -0.44), Vector2(0.09, -0.34), Vector2(0.07, -0.2), Vector2(0.12, -0.1), Vector2(0.32, 0.06), Vector2(0.41, 0.3), Vector2(0.43, 0.5), Vector2(0.39, 0.5), Vector2(0.34, 0.2), Vector2(0.0, 0.05)], gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 48, 4)
	for s in [-1, 1]:
		Gfx.tube(n, [Vector3(0.40 * s, 0.4, 0), Vector3(0.6 * s, 0.4, 0), Vector3(0.6 * s, 0.17, 0), Vector3(0.35 * s, 0.08, 0)], 0.04, gold, 10, 5)
	Gfx.puffy(n, Gfx.star_pts(0.15, 0.5), 0.06, Gfx.glow("#fff3b8", 0.25), Vector3(0, 0.27, 0.41), Vector3(-12, 0, 0))
	Shaders.puff(n, 3.0, Color(1.0, 0.85, 0.3, 0.5 if won else 0.25), Vector3(0, 0, -0.3), true, 2.0)
	var t := Gfx.text3d(n, "Toutes les tables !" if won else "Le trésor", 72, Color.WHITE, Color("#d48806"), Vector3(0, 0.85, 0.1))
	t.pixel_size = 0.004


func _decor() -> void:
	# Beach at the bottom: the sea behind a bank of sand.
	var r := Scenery.rng(3)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(60, 11)
	water.mesh = wm
	water.material_override = Shaders.water(Color("#1386c9"), Color("#5fd0f2"))
	water.position = Vector3(0, -1.25, -8)
	_decor_root.add_child(water)
	var sand := Surf._m("path_sand", Shaders.SAND_WALL, {"noise_tex": Surf.NOISE_TEX})
	Gfx.rbox(_decor_root, Vector3(40, 14, 2.4), sand, Vector3(0, -8.0, -1.42), Vector3.ZERO, 0.5)
	var spots := [Vector2(-2.6, -1.9), Vector2(2.3, -2.5), Vector2(-1.5, -3.5), Vector2(3.2, -4.1), Vector2(-3.1, -5.0), Vector2(1.3, -5.3), Vector2(-0.6, -6.6), Vector2(2.7, -6.9)]
	for k in spots.size():
		var col: Color = [Color("#ff7a6b"), Color("#ffb04d"), Color("#ff8fb8"), Color("#f9e27a")][k % 4]
		Gfx.puffy(_decor_root, Gfx.star_pts(0.24 - 0.02 * (k % 3), 0.5), 0.1, Surf._m("coral|" + col.to_html(), Shaders.CORAL, {"noise_tex": Surf.NOISE_TEX, "base": col}), Vector3(spots[k].x, spots[k].y, -0.18), Vector3(0, 0, r.randf() * 72))
	# One small island across from each stop, in the style of its world: two stops per world.
	for i in Facts.TABLE_ORDER.size():
		var sp := _node_pos(i)
		var side := -1.0 if sp.x > 0.0 else 1.0
		_isle(Vector3(side * 3.8, sp.y - 0.35, -4.2), mini(i / 2, 4), i)
	# Clouds far behind, between the islands; planets at the top.
	for i in 8:
		var y := 1.4 + i * STEP
		var x := (-3.6 if _node_pos(i).x < 0.0 else 3.6) + r.randf_range(-0.6, 0.6)
		Scenery.cloud(_decor_root, Vector3(x, y, -8), r.randf_range(0.8, 1.15), i)
	var band := STEP * 2.0
	var planet := Gfx.node(_decor_root, Vector3(-3.4, band * 4.0 + 1.9, -8), Vector3(0, 0, -14))
	Gfx.sphere(planet, 0.75, House3D._planet("#ffb27a", "#f0784f"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 40)
	var ring := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2.ONE * 3.2
	ring.mesh = rm
	ring.material_override = Shaders.material(Shaders.RING)
	ring.rotation_degrees = Vector3(16, 0, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet.add_child(ring)
	Gfx.sphere(_decor_root, 0.5, House3D._planet("#4fa8f0", "#7fe0c0"), Vector3(3.9, band * 5.0 + 1.5, -8), Vector3.ONE, Vector3(0, 0, 18), 32)


func _isle(pos: Vector3, kind: int, i: int) -> void:
	var rad := 1.12
	var grassy := kind == 1
	var isl := Scenery.island(_decor_root, rad, pos, 60 + i, Color("#7ddc55") if grassy else Color("#c3c9ec"), [Vector3(0, 0, 0.3)], not grassy)
	isl.rotation_degrees.x = 7
	isl.scale = Vector3.ONE * 0.78 # an island and what stands on it fit between two stops
	var top := isl.get_node("Top") as MeshInstance3D
	var under := isl.get_node("Under") as MeshInstance3D
	var r := Scenery.rng(i + 5)
	match kind:
		0:
			top.material_override = Surf._m("path_sand", Shaders.SAND_WALL, {"noise_tex": Surf.NOISE_TEX})
			under.material_override = Surf.earth("#d9a76a", rad)
			_palm(isl, Vector3(-0.15, 0, -0.2), 0.88 + 0.07 * (i % 2))
			Scenery.rock(isl, Vector3(0.62, 0, 0.3), 0.17, Color("#c3b9a8"), i + 1)
			Gfx.puffy(isl, Gfx.star_pts(0.15, 0.5), 0.07, Surf._m("coral|ff7a6bff", Shaders.CORAL, {"noise_tex": Surf.NOISE_TEX, "base": Color("#ff7a6b")}), Vector3(-0.35, 0.03, 0.62), Vector3(-90, 20, 0))
		1:
			Scenery.tree(isl, Vector3(-0.1, 0, -0.2), 1.3 + 0.1 * (i % 2), i)
			for k in 3:
				Scenery.flower(isl, Vector3([-0.62, 0.35, 0.72][k], 0, [0.42, 0.62, 0.15][k]), [Color("#ff6fa8"), Color("#ffd23f"), Color("#ffffff")][k], 1.25)
		2:
			top.material_override = Surf._m("path_ash", Shaders.STONE, {"noise_tex": Surf.NOISE_TEX, "base": Color("#8a646c")})
			under.material_override = Surf.earth("#7a4a4a", rad)
			GameWorld.vent(isl, Vector3(-0.2, 0, -0.05), 0.95)
			GameWorld.basalt(isl, Vector3(0.68, 0, -0.1), 0.12, r, 0.25, 0.75)
		3:
			top.material_override = Surf._m("snow", Shaders.SNOW, {"noise_tex": Surf.NOISE_TEX})
			under.material_override = Surf.earth("#8fb0d6", rad)
			Scenery.pine(isl, Vector3(-0.3, 0, -0.2), 1.35, Color("#3a9080"), true)
			Scenery.pine(isl, Vector3(0.52, 0, 0.1), 0.95, Color("#3a9080"), true)
		_:
			GameWorld.crystals(isl, Vector3(-0.25, 0, 0.0), 1.15, i)
			GameWorld.crystals(isl, Vector3(0.6, 0, 0.25), 0.6, i + 1)
			Scenery.rock(isl, Vector3(0.45, 0, -0.45), 0.2, Color("#a8a1d2"), i)


func _palm(parent: Node3D, pos: Vector3, s: float) -> void:
	var n := Gfx.node(parent, pos, Vector3.ZERO, Vector3.ONE * s)
	Surf.contact(n, Vector3(0, 0.012, 0), Vector2(0.8, 0.8), 0.35)
	var top := Vector3(0.3, 1.45, 0)
	Gfx.tube(n, [Vector3(0, -0.02, 0), Vector3(0.06, 0.5, 0), Vector3(0.17, 1.0, 0), top], [0.11, 0.08, 0.065, 0.06], Surf.wood("#b98552", "x"), 12, 4)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		Gfx.sphere(n, 0.075, Gfx.mat("#7a4a2c", 0.8, 0.0, 0.1), top + Vector3(cos(a) * 0.08, -0.07, sin(a) * 0.08), Vector3.ONE, Vector3.ZERO, 14)
	# Long drooping leaves.
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var leaf := Gfx.node(n, top, Vector3(0, -rad_to_deg(a), 0))
		var pts := []
		for j in 7:
			var t := j / 6.0
			pts.append(Vector3(t * 0.85, 0.02 + sin(t * 2.6) * 0.2 - t * t * 0.42, 0))
		Gfx.tube(leaf, pts, [0.02, 0.1, 0.13, 0.13, 0.1, 0.06, 0.005], Surf._m("palm%d" % (k % 2), Shaders.LEAFLET, {"color": [Color("#4fbf55"), Color("#3fae4c")][k % 2]}), 10, 2).scale = Vector3(1, 1, 1)


func build() -> void:
	var p := profile()
	var v := page(20, 10)
	var tot := Progress.op_stats(p, _op)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.pill_style())
	var ph := UI.hbox(6)
	var g := Glyph.new()
	g.kind = "star"
	g.custom_minimum_size = Vector2(36, 36)
	ph.add_child(g)
	_total = UI.label("%d/%d" % [tot.mastered, tot.total], 28, UI.INK, 700)
	ph.add_child(_total)
	pill.add_child(ph)
	v.add_child(top_bar("Retour", pill))
	var title := UI.label("Mon chemin", 48, Color.WHITE, 700, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var ops := Store.enabled_ops(p)
	if ops.size() > 1:
		var seg := UI.hbox(8)
		seg.alignment = BoxContainer.ALIGNMENT_CENTER
		for o in ops:
			var b := CandyButton.make("%s %s" % [Facts.OP_INFO[o].symbol, Facts.OP_INFO[o].label], UI.PURPLE if o == _op else Color(1, 1, 1, 0.95), "", 26)
			if o != _op:
				b.text_color = UI.INK
			b.padding = Vector2(18, 8)
			b.pressed.connect(func(): _set_op(o))
			seg.add_child(b)
			_seg_btns[o] = b
		v.add_child(seg)
	# Drag anywhere (also over the title) to look up and down the trail.
	var touch := Control.new()
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_STOP
	touch.gui_input.connect(_on_input)
	add_child(touch)
	move_child(touch, 0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# "Tu es ici" follows the player on screen (crisp 2D text instead of 3D text).
	_here = PanelContainer.new()
	_here.add_theme_stylebox_override("panel", UI.pill_style(UI.PINK))
	var hl := UI.label("Tu es ici", 26, Color.WHITE, 700)
	_here.add_child(hl)
	_here.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_here)
	move_child(_here, 1)


func _set_op(o: String) -> void:
	_op = o
	for k in _seg_btns:
		_seg_btns[k].set_style(UI.PURPLE if k == o else Color(1, 1, 1, 0.96), Color.WHITE if k == o else UI.INK)
	var tot := Progress.op_stats(profile(), o)
	_total.text = "%d/%d" % [tot.mastered, tot.total]
	_build_world()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var k := 0.018
		_scroll_v = e.relative.y * k
		_scroll = clampf(_scroll + e.relative.y * k, _min_y, _max_y)
		_moved += e.relative.length()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_moved = 0.0
			_scroll_v = 0.0
		elif _moved < 12.0:
			_tap(get_viewport().get_mouse_position())
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll = clampf(_scroll + (0.6 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.6), _min_y, _max_y)


func _tap(pos: Vector2) -> void:
	var from := _cam.project_ray_origin(pos)
	var dir := _cam.project_ray_normal(pos)
	var t := -from.z / dir.z if absf(dir.z) > 0.001 else 0.0
	var hit := from + dir * t
	for s in _stops:
		if hit.distance_to(s.pos) < 0.85:
			Sfx.tap()
			_open(s)
			return


## How far the camera may go: the first stop low on the screen at the bottom, the treasure
## a third from the top at the top (depends on the screen's shape).
func _limits() -> void:
	var aspect := 2.2
	if is_inside_tree():
		var vs := get_viewport().get_visible_rect().size
		if vs.x > 0:
			aspect = vs.y / vs.x
	var hh := CAM_Z * tan(deg_to_rad(CAM_FOV / 2.0)) * aspect
	var c0 := 2.0 - CAM_Z * tan(deg_to_rad(3.0))
	_min_y = _node_pos(0).y + 0.5 * hh - c0
	_max_y = maxf(_min_y, _top_y - 0.3 * hh - c0)


func _process(delta: float) -> void:
	if _cam == null:
		return
	_limits()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_scroll = clampf(_scroll + _scroll_v, _min_y, _max_y)
		_scroll_v = lerpf(_scroll_v, 0.0, 0.08)
	var y := _scroll
	_cam.position = _cam.position.lerp(Vector3(0, y + 2.0, CAM_Z), minf(1.0, delta * 10.0))
	_cam.rotation = Vector3(deg_to_rad(-3), 0, 0)
	if is_instance_valid(_here) and is_instance_valid(_avatar):
		var wp := _avatar.global_position + Vector3(0, 1.25, 0)
		var behind := _cam.is_position_behind(wp)
		var sp := _cam.unproject_position(wp)
		_here.visible = not behind and sp.y > 240 and sp.y < size.y - 40
		_here.position = sp - Vector2(_here.size.x / 2, _here.size.y)


# ------------------------------------------------------------------ details sheet

func _open(s: Dictionary) -> void:
	if is_instance_valid(_sheet):
		_sheet.queue_free()
	var p := profile()
	var c := UI.card(false, 40)
	c.custom_minimum_size.x = 640
	var v := UI.vbox(14)
	var label := Facts.table_label(_op, s.n)
	if not s.unlocked:
		v.add_child(UI.center(_glyph("lock", 90)))
		var t := UI.label("Table %s" % label, 44, UI.INK, 700)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var prev: Dictionary = _stops[s.i - 1] if s.i > 0 else {}
		if not prev.is_empty() and prev.unlocked:
			var need := maxi(0, 8 - int(prev.known))
			v.add_child(UI.para("Elle s'ouvre quand tu connais bien 8 calculs de la table %s." % Facts.table_label(_op, prev.n), 26, UI.INK))
			v.add_child(UI.bar(minf(prev.known, 8) / 8.0, 0, 20, Color(UI.INK, 0.08)))
			var h := UI.label("%d / 8 — encore %d !" % [mini(prev.known, 8), need], 26, Color(UI.INK, 0.6), 700)
			h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(h)
		else:
			v.add_child(UI.para("Avance sur le chemin pour l'atteindre.", 26, UI.INK))
	else:
		var head := UI.hbox(16)
		var badge := CandyButton.make(label, UI.GREEN if s.mastered == 10 else UI.BLUE, "", 40)
		badge.disabled = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(badge)
		var hv := UI.vbox(4)
		hv.add_child(UI.label("Table %s" % label, 40, UI.INK, 700))
		var sr := UI.hbox(4)
		for on in [s.known >= 4, s.known >= 8, s.mastered == 10]:
			var gs := Glyph.new()
			gs.kind = "star"
			gs.on = on
			gs.custom_minimum_size = Vector2(44, 44)
			sr.add_child(gs)
		hv.add_child(sr)
		head.add_child(hv)
		v.add_child(head)
		v.add_child(UI.para("%d calcul%s connu%s sur 10, dont %d maîtrisé%s." % [s.known, "s" if s.known > 1 else "", "s" if s.known > 1 else "", s.mastered, "s" if s.mastered > 1 else ""], 24, UI.INK))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		for f in Facts.of_table(_op, s.n):
			var l := Fsrs.level(p.cards.get(f.id))
			var pc := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			var lc: Color = Fsrs.LEVEL_INFO[l].color
			sb.bg_color = lc.lerp(Color.WHITE, 0.65)
			sb.border_color = lc
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(20)
			sb.content_margin_left = 16
			sb.content_margin_right = 16
			sb.content_margin_top = 6
			sb.content_margin_bottom = 6
			pc.add_theme_stylebox_override("panel", sb)
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var row := UI.hbox(8)
			row.add_child(UI.label("%s =" % f.text, 28, UI.INK, 600))
			row.add_child(UI.label(str(f.answer) if l > 0 else "?", 30, UI.INK, 700))
			row.add_child(UI.spacer())
			for k in [1, 2, 3]:
				var dot := Panel.new()
				dot.custom_minimum_size = Vector2(12, 12)
				dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				var ds := StyleBoxFlat.new()
				ds.set_corner_radius_all(6)
				ds.bg_color = lc.darkened(0.2) if k <= l else Color(UI.INK, 0.12)
				dot.add_theme_stylebox_override("panel", ds)
				row.add_child(dot)
			pc.add_child(row)
			grid.add_child(pc)
		v.add_child(grid)
		var legend := HFlowContainer.new()
		legend.add_theme_constant_override("h_separation", 16)
		for l in [0, 1, 2, 3]:
			var lh := UI.hbox(6)
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(18, 18)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var ds := StyleBoxFlat.new()
			ds.set_corner_radius_all(9)
			ds.bg_color = Fsrs.LEVEL_INFO[l].color
			dot.add_theme_stylebox_override("panel", ds)
			lh.add_child(dot)
			lh.add_child(UI.label(Fsrs.LEVEL_INFO[l].label, 20, Color(UI.INK, 0.7), 600))
			legend.add_child(lh)
		v.add_child(legend)
		v.add_child(UI.para("1 étoile : 4 calculs connus · 2 étoiles : 8 connus (la table suivante s'ouvre) · 3 étoiles : tout maîtrisé", 20))
	var close := CandyButton.ghost("Fermer", "close", 28)
	close.pressed.connect(func(): _sheet.queue_free())
	v.add_child(UI.center(close))
	c.add_child(v)
	_sheet = UI.overlay(c, 0.35)
	(_sheet.get_child(0) as ColorRect).gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _sheet.queue_free())
	add_child(_sheet)
	UI.pop_in(c)


func _glyph(kind: String, s: int) -> Glyph:
	var g := Glyph.new()
	g.kind = kind
	g.custom_minimum_size = Vector2(s, s)
	return g


func on_back() -> void:
	if is_instance_valid(_sheet):
		_sheet.queue_free()
		return
	main.go("home")


func dev_action(key: String, val: String) -> void:
	if key == "stop":
		_open(_stops[int(val)])
	elif key == "op":
		_set_op(val)
	elif key == "top":
		_scroll = _max_y
		_cam.position.y = _max_y + 2.0
	elif key == "bottom":
		_scroll = _min_y
		_cam.position.y = _min_y + 2.0
	elif key == "y":
		_scroll = float(val)
		_cam.position.y = _scroll + 2.0

