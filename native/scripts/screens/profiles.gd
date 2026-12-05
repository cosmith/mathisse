extends Screen
## "Qui joue aujourd'hui ?": every player stands on the meadow; touch yours to play.

var _cam: Camera3D
var _avatars: Array = [] # {node, profile, ui}
var _t := 0.0


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("lobby"))
	Scenery.lobby(root, 4.4)
	_cam = Gfx.camera(root, 44, Vector3(0, 2, 6), Vector3.ZERO)
	var ps: Array = Store.profiles()
	var n := ps.size()
	var per_row := mini(n, 3) if n <= 6 else 4
	var rows := ceili(float(maxi(n, 1)) / per_row)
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
	var row := UI.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var add := CandyButton.make("Quelqu'un d'autre", UI.GREEN, "add", 30)
	add.pressed.connect(func(): main.go("edit", {"id": ""}))
	row.add_child(add)
	v.add_child(row)
	var parents := CandyButton.ghost("Espace parents", "family_restroom", 26)
	parents.pressed.connect(func(): main.go("parents"))
	var r2 := UI.hbox()
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	r2.add_child(parents)
	v.add_child(r2)
	# A touch area and a name tag over each avatar.
	for a in _avatars:
		var tag := _tag(a.profile)
		add_child(tag)
		a.ui = tag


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
	h.add_child(nm)
	pill.add_child(h)
	root.add_child(pill)
	var gear := CandyButton.make("", Color("#8a94a6"), "settings", 22)
	gear.padding = Vector2(10, 8)
	gear.depth = 5
	gear.name = "Gear"
	gear.pressed.connect(func(): main.go("edit", {"id": p.id}))
	root.add_child(gear)
	return root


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
		var hit: Button = ui.get_node("Hit")
		hit.position = Vector2(foot.x - h * 0.45, top.y)
		hit.size = Vector2(h * 0.9, h)
		var pill: Control = ui.get_node("Pill")
		pill.position = Vector2(foot.x - pill.size.x / 2, foot.y + 8)
		var gear: Control = ui.get_node("Gear")
		gear.position = Vector2(foot.x + h * 0.28, top.y - 6)
	# The camera drifts a little.
	_cam.h_offset = sin(_t * 0.25) * 0.08
