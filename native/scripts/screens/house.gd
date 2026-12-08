extends Screen
## "Ma maison": the house on its floating island, built part by part with bricks, then the farm,
## the castle and the space base on more islands. The camera looks at the island being built;
## a tap on another island turns the camera to it.

var _house: House3D
var _avatar: Avatar3D
var _cam: Camera3D
var _pivot: Node3D
var _yaw := 0.3
var _yaw_v := 0.0
var _card: Control
var _hint: Label
var _cur: Control
var _touch_moved := 0.0
var _focus := 0 # island the camera looks at (-1: all of them)


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("house"))
	var bg := Node3D.new()
	root.add_child(bg)
	var r := Scenery.rng(8)
	for i in 8:
		Scenery.cloud(bg, Vector3(r.randf_range(-24, 24), r.randf_range(-6, 8), r.randf_range(-40, -28)), r.randf_range(2.0, 3.4), i + 40)
	for i in 3:
		Scenery.island(bg, r.randf_range(0.8, 1.4), Vector3(r.randf_range(-22, 22), r.randf_range(-4, 6), r.randf_range(-34, -26)), i + 90)
	_house = House3D.new()
	var p := Store.current()
	_house.setup(int(p.house), Color(str(p.avatar.color)))
	root.add_child(_house)
	_avatar = Avatar3D.new(p.avatar)
	_avatar.position = Vector3(1.0, 0, 2.6)
	_avatar.rotation_degrees.y = -15
	_house.add_child(_avatar)
	_pivot = Node3D.new()
	root.add_child(_pivot)
	_cam = Gfx.camera(_pivot, 44, Vector3(0, 3.6, 10.0), Vector3(0, -0.6, 0))
	_focus = -1 if Items.all_built(p) else int(Items.HOUSE_STAGES[int(p.house)].ch)
	_look(_focus, false)
	return root


## Turns the camera to an island (-1: zoom out to see every built island). An island that is
## still a hologram is seen from further away, with the house, so that it makes sense.
func _look(ch: int, animate := true) -> void:
	_focus = ch
	var at: Vector3 = House3D.ISLANDS[ch] if ch >= 0 else Vector3(0, 0.8, -4.0)
	var cam := Vector3(0, 3.6, 10.0)
	var look := Vector3(0, -0.6, 0)
	if ch == 3:
		cam = Vector3(0, 4.2, 10.5)
	if ch > 0 and int(profile().house) <= Items.chapter_start(ch):
		at = at.lerp(House3D.ISLANDS[0], 0.45)
		cam = Vector3(0, 6.0, 17.0)
		look = Vector3(0, -0.4, 0)
	elif ch < 0:
		cam = Vector3(0, 9.5, 27.0)
		look = Vector3(0, 0.6, 0)
	if not animate:
		_pivot.position = at
		_cam.transform = Transform3D(Basis.looking_at(look - cam), cam)
		return
	var from := _cam.position
	var from_look := from + (-_cam.transform.basis.z) * from.length()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_pivot, "position", at, 0.9)
	tw.tween_method(func(k: float):
		var c := from.lerp(cam, k)
		_cam.transform = Transform3D(Basis.looking_at(from_look.lerp(look, k) - c), c), 0.0, 1.0, 0.9)


func build() -> void:
	var p := profile()
	var v := page(20, 10)
	_cur = UI.currency(p)
	v.add_child(top_bar("Retour", _cur))
	var title := UI.label("La maison de %s" % p.name, 42, Color.WHITE, 700, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_hint = UI.label("Fais tourner la maison avec ton doigt" if int(p.house) <= 12 else "Fais tourner avec ton doigt, touche une île pour la voir", 24, Color.WHITE, 600, true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_hint)
	create_tween().tween_property(_hint, "modulate:a", 0.0, 0.8).set_delay(4.0)
	var touch := Control.new()
	touch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	touch.mouse_filter = Control.MOUSE_FILTER_STOP
	touch.gui_input.connect(_on_input)
	v.add_child(touch)
	_card = UI.vbox(0)
	v.add_child(_card)
	_fill_card()


func _fill_card() -> void:
	for c in _card.get_children():
		c.queue_free()
	var p := profile()
	var card := UI.card(true, 40)
	var v := UI.vbox(12)
	var n := int(p.house)
	if n >= Items.HOUSE_STAGES.size():
		var t := UI.label("Tout est construit, bravo !", 40, UI.INK, 700)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var h := UI.para("Tes îles sont finies : maintenant tes parties te donnent des pièces pour la boutique. Touche une île pour la regarder.", 24)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(h)
	else:
		var next: Dictionary = Items.HOUSE_STAGES[n]
		var ch: int = next.ch
		var first := Items.chapter_start(ch)
		var count := Items.chapter_size(ch)
		var dots := UI.hbox(6)
		dots.alignment = BoxContainer.ALIGNMENT_CENTER
		for k in count:
			var i := first + k
			var d := Panel.new()
			d.custom_minimum_size = Vector2(28 if i == n else 18, 18)
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(9)
			sb.bg_color = UI.GREEN if i < n else (UI.BLUE if i == n else Color(UI.INK, 0.15))
			d.add_theme_stylebox_override("panel", sb)
			dots.add_child(d)
		v.add_child(dots)
		var row := UI.hbox(10)
		var info := UI.vbox(0)
		info.add_child(UI.label("%s · étape %d/%d" % [Items.CHAPTERS[ch].name, n - first + 1, count], 22, Color(UI.INK, 0.55), 600))
		info.add_child(UI.label(next.name, 38, UI.INK, 700))
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var cost := UI.hbox(6)
		cost.add_child(UI.label("%d/%d" % [mini(int(p.bricks), int(next.cost)), int(next.cost)], 30, UI.INK, 700))
		var g := Glyph.new()
		g.kind = "brick"
		g.custom_minimum_size = Vector2(40, 40)
		cost.add_child(g)
		row.add_child(cost)
		v.add_child(row)
		v.add_child(UI.bar(minf(1.0, float(p.bricks) / next.cost), minf(1.0, float(p.bricks) / next.cost), 18, Color(UI.INK, 0.08)))
		var can: bool = int(p.bricks) >= int(next.cost)
		var b := CandyButton.make("Construire !" if can else ("Encore 1 brique" if int(next.cost) - int(p.bricks) == 1 else "Encore %d briques" % (int(next.cost) - int(p.bricks))), UI.ORANGE, "construction", 40)
		b.disabled = not can
		b.pressed.connect(_build_next)
		v.add_child(b)
		if not can:
			var h2 := UI.para("1 brique toutes les 5 réponses justes, 3 briques par calcul maîtrisé.", 22)
			h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(h2)
	card.add_child(v)
	_card.add_child(card)


func _build_next() -> void:
	var p := profile()
	var n := int(p.house)
	if n >= Items.HOUSE_STAGES.size():
		return
	var next: Dictionary = Items.HOUSE_STAGES[n]
	if int(p.bricks) < int(next.cost):
		return
	p.bricks = int(p.bricks) - int(next.cost)
	p.house = n + 1
	Store.save()
	Sfx.play("fanfare")
	_house.build_next()
	_avatar.cheer()
	# Turn the camera to see the new part.
	_yaw_v = 0.0
	_fill_card()
	# Swap the coins/bricks counters (replace_by would also move the old pills into the new
	# counter, which showed them twice and pushed the screen wider than the phone).
	var new_cur := UI.currency(p)
	var parent := _cur.get_parent()
	var idx := _cur.get_index()
	parent.remove_child(_cur)
	_cur.queue_free()
	parent.add_child(new_cur)
	parent.move_child(new_cur, idx)
	_cur = new_cur
	var ch: int = Items.HOUSE_STAGES[n].ch
	var chapter_done: bool = p.house >= Items.HOUSE_STAGES.size() or int(Items.HOUSE_STAGES[p.house].ch) != ch
	if chapter_done:
		await get_tree().create_timer(0.8).timeout
		Fx.confetti(_house, House3D.ISLANDS[ch] + Vector3(0, 4, 0), 6.0)
		Sfx.play("star")
		toast(Items.CHAPTERS[ch].done, UI.GREEN)
		# Then show the next island (as a hologram), or everything at the very end.
		await get_tree().create_timer(2.2).timeout
		if is_inside_tree():
			_look(-1 if Items.all_built(p) else ch + 1)


func _on_input(e: InputEvent) -> void:
	# Touch arrives as emulated mouse events.
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_yaw_v = -e.relative.x * 0.006
		_touch_moved += e.relative.length()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_touch_moved = 0.0
		elif _touch_moved < 12.0:
			_tap(get_viewport().get_mouse_position())


func _tap(pos: Vector2) -> void:
	var from := _cam.project_ray_origin(pos)
	var dir := _cam.project_ray_normal(pos)
	# Cheap picking: closest point of the ray to the cat and to the avatar.
	if _house.cat and _house.cat.is_visible_in_tree() and _ray_hits(from, dir, _house.cat.global_position + Vector3(0, 0.4, 0), 0.6):
		Sfx.play("meow")
		var tw := _house.cat.create_tween()
		tw.tween_property(_house.cat, "position:y", _house.cat.position.y + 0.4, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_house.cat, "position:y", _house.cat.position.y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		return
	if _ray_hits(from, dir, _avatar.global_position + Vector3(0, 0.6, 0), 0.8):
		Sfx.play("jump")
		_avatar.jump()
		return
	# A tap on another island that is built (or being built) turns the camera to it.
	var p := profile()
	var best := -2
	var best_t := INF
	for ch in House3D.ISLANDS.size():
		var start := Items.chapter_start(ch)
		if ch == _focus or int(p.house) < start:
			continue
		var c: Vector3 = _house.global_position + House3D.ISLANDS[ch]
		var t := (c - from).dot(dir)
		if t > 0 and (from + dir * t).distance_to(c) < float(House3D.ISLAND_RADII[ch]) and t < best_t:
			best = ch
			best_t = t
	if best >= 0:
		Sfx.play("whoosh")
		_look(best)


func _ray_hits(from: Vector3, dir: Vector3, center: Vector3, r: float) -> bool:
	var t := (center - from).dot(dir)
	return t > 0 and (from + dir * t).distance_to(center) < r


func _process(delta: float) -> void:
	if _pivot == null:
		return
	_yaw += _yaw_v
	_yaw_v = lerpf(_yaw_v, 0.0, 0.06)
	if absf(_yaw_v) < 0.0005:
		_yaw += delta * 0.04
	_pivot.rotation.y = _yaw


func on_back() -> void:
	main.go("home")


func dev_action(key: String, _val: String) -> void:
	if key == "build":
		var p := profile()
		var n := int(p.house)
		if n < Items.HOUSE_STAGES.size():
			p.bricks = int(p.bricks) + int(Items.HOUSE_STAGES[n].cost) + 5
		_build_next()
	elif key == "look":
		_look(int(_val))
