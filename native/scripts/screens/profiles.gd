extends Screen
## "Qui joue aujourd'hui ?": every player stands on the meadow; touch yours to play.

var _cam: Camera3D
var _avatars: Array = [] # {node, profile, ui}
var _t := 0.0
## Up to 4 players stand on the island; with more, they are shown as a grid of cards
## (always readable, scrolls if needed).
const MAX_ON_ISLAND := 4
var _grid_mode := false


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("lobby"))
	Scenery.lobby(root, 4.4)
	_cam = Gfx.camera(root, 44, Vector3(0, 2, 6), Vector3.ZERO)
	var ps: Array = Store.profiles()
	var n := ps.size()
	_grid_mode = n > MAX_ON_ISLAND
	if _grid_mode:
		_cam.look_at_from_position(Vector3(0, 3.2, 9.5), Vector3(0, 0.6, 0))
		return root
	var per_row := maxi(n, 1)
	var rows := 1
	for i in n:
		var row := i / per_row
		var in_row := mini(per_row, n - row * per_row)
		var col := i % per_row
		var x := (col - (in_row - 1) / 2.0) * 1.35
		var z := 0.6 - row * 1.5
		var a := Avatar3D.new(ps[i].avatar)
		a.position = Vector3(x, 0, z + absf(x) * -0.18)
		a.rotation_degrees.y = -x * 8.0
		root.add_child(a)
		_avatars.append({"node": a, "profile": ps[i]})
	var span := maxf(2.6, per_row * 1.35 + 0.6)
	var dist := span / (2.0 * tan(deg_to_rad(22.0))) + 0.6
	_cam.look_at_from_position(Vector3(0, 1.9 + rows * 0.4, 0.8 + dist), Vector3(0, 1.25 + rows * 0.2, -0.4 * (rows - 1)))
	return root


func build() -> void:
	var v := page(24, 8)
	v.add_child(UI.center(Logo.new()))
	var sub := UI.label("Qui joue aujourd'hui ?", 36, Color.WHITE, 700, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(UI.spacer(false))
	if _grid_mode:
		v.get_child(v.get_child_count() - 1).queue_free()
		v.add_child(_cards())
	var row := UI.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var add := CandyButton.make("Quelqu'un d'autre", UI.GREEN, "add", 30)
	add.pressed.connect(func(): main.go("edit", {"id": ""}))
	row.add_child(add)
	v.add_child(row)
	var parents := CandyButton.ghost("Espace parents", "family_restroom", 26)
	parents.pressed.connect(_parents_gate)
	var r2 := UI.hbox()
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	r2.add_child(parents)
	v.add_child(r2)
	# A touch area and a name tag over each avatar.
	for a in _avatars:
		var tag := _tag(a.profile)
		add_child(tag)
		a.ui = tag


## Grid of player cards (many players): picture, name, settings.
func _cards() -> Control:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	for p in Store.profiles():
		var card := CandyButton.make("", Color(1, 1, 1, 0.94), "", 26)
		card.text_color = UI.INK
		card.radius = 32
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 230)
		card.pressed.connect(_pick.bind(p.id))
		var cv := UI.vbox(2)
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_bottom = -card.depth
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(140, 140)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Portrait.request("avatar", p.avatar, 256, pic.set_texture)
		cv.add_child(pic)
		var nm := UI.label(p.name, 28, UI.INK, 700)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.custom_minimum_size.x = 150
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(nm)
		card.add_child(cv)
		var gear := CandyButton.ghost("", "settings", 22)
		gear.text_color = Color(UI.INK, 0.7)
		gear.padding = Vector2(8, 6)
		gear.depth = 5
		gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		gear.position = Vector2(-60, 6)
		gear.pressed.connect(func(): main.go("edit", {"id": p.id}))
		card.add_child(gear)
		g.add_child(card)
	pad.add_child(g)
	sc.add_child(pad)
	return sc


func _tag(p: Dictionary) -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	hit.name = "Hit"
	hit.pressed.connect(_pick.bind(p.id))
	root.add_child(hit)
	var pill := PanelContainer.new()
	pill.name = "Pill"
	pill.add_theme_stylebox_override("panel", UI.pill_style(Color(1, 1, 1, 0.92)))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(6)
	var nm := UI.label(p.name, 32, UI.INK, 700)
	var room := 560.0 / maxf(1.0, _avatars.size()) if _avatars.size() > 2 else 260.0
	var w := nm.label_settings.font.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	if w > room:
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.custom_minimum_size.x = room
	h.add_child(nm)
	pill.add_child(h)
	root.add_child(pill)
	var gear := CandyButton.ghost("", "settings", 24)
	gear.text_color = Color(UI.INK, 0.7)
	gear.padding = Vector2(10, 8)
	gear.depth = 6
	gear.name = "Gear"
	gear.pressed.connect(func(): main.go("edit", {"id": p.id}))
	root.add_child(gear)
	return root


## A small question for grown-ups before the parents' area (once per launch).
static var _gate_passed := false
var _gate: Control


func _parents_gate() -> void:
	if _gate_passed:
		main.go("parents")
		return
	var a := randi_range(12, 19)
	var b := randi_range(4, 9)
	var answer := a * b
	var choices := [answer, answer + b, answer - b, answer + 10]
	choices.shuffle()
	var c := UI.card()
	var v := UI.vbox(18)
	var t := UI.label("Pour les grands", 40, UI.INK, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var q := UI.para("Combien font %d × %d ?" % [a, b], 30, UI.INK)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.custom_minimum_size.x = 520
	v.add_child(q)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	for ch in choices:
		var btn := CandyButton.make(str(ch), UI.BLUE, "", 36)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func():
			if ch == answer:
				_gate_passed = true
				_gate.queue_free()
				main.go("parents")
			else:
				Sfx.play("wrong")
				_gate.queue_free())
		g.add_child(btn)
	v.add_child(g)
	var close := CandyButton.ghost("Annuler", "close", 26)
	close.pressed.connect(func(): _gate.queue_free())
	v.add_child(UI.center(close))
	c.add_child(v)
	_gate = UI.overlay(c)
	add_child(_gate)
	UI.pop_in(c)


func _pick(id: String) -> void:
	for a in _avatars:
		if a.profile.id == id:
			a.node.jump()
	Sfx.play("select")
	Store.current_id = id
	await get_tree().create_timer(0.35).timeout
	var p := Store.current()
	main.go("home" if Store.has_age(p) else "age")


func _process(delta: float) -> void:
	_t += delta
	if _cam == null or not _cam.is_inside_tree():
		return
	var k := get_viewport().get_visible_rect().size.x / maxf(1.0, get_viewport().get_visible_rect().size.x)
	for a in _avatars:
		var ui: Control = a.get("ui")
		if ui == null:
			continue
		var node: Node3D = a.node
		var foot := _cam.unproject_position(node.global_position) * k
		var top := _cam.unproject_position(node.global_position + Vector3(0, 1.35, 0)) * k
		var h := foot.y - top.y
		var pill: Control = ui.get_node("Pill")
		var hit: Button = ui.get_node("Hit")
		hit.position = Vector2(foot.x - maxf(h * 0.45, pill.size.x / 2), top.y)
		hit.size = Vector2(maxf(h * 0.9, pill.size.x), h + 8 + pill.size.y)
		pill.position = Vector2(foot.x - pill.size.x / 2, foot.y + 8)
		var gear: Control = ui.get_node("Gear")
		gear.position = Vector2(foot.x + h * 0.28, top.y - 6)
	# The camera drifts a little.
	_cam.h_offset = sin(_t * 0.25) * 0.08


func dev_action(key: String, _val: String) -> void:
	if key == "gate":
		_parents_gate()
