extends Screen
## The shop: try things on the character (it shows on them before buying), buy with coins,
## put on / take off what you own, and pick your colour (free).

var _avatar: Avatar3D
var _cam: Camera3D
var _tab := "head"
var _selected := ""
var _grid: GridContainer
var _tabs := {}
var _action: Control
var _coin_label: Label
var _trying: Label
var _drag := 0.0
var _spin := 0.0


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("shop"))
	# Podium with a glowing rim, curtains of light behind.
	Gfx.cyl(root, 1.25, 1.35, 0.35, Gfx.mat("#ffffff", 0.35, 0.0, 0.3), Vector3(0, -0.175, 0), Vector3.ZERO, 48)
	Gfx.torus(root, 1.28, 1.36, Gfx.glow("#ffd23f", 3.0), Vector3(0, -0.02, 0))
	Gfx.cyl(root, 1.6, 1.7, 0.15, Gfx.mat("#7b5cff", 0.5), Vector3(0, -0.42, 0), Vector3.ZERO, 48)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_m.mesh = pm
	floor_m.material_override = Gfx.mat("#3b2a8a", 0.25, 0.0, 0.0)
	floor_m.position.y = -0.5
	root.add_child(floor_m)
	for i in 7:
		var a := lerpf(-1.1, 1.1, i / 6.0)
		var beam := Shaders.puff(root, 6.0, Color.from_hsv(0.7 + i * 0.05, 0.5, 1.0, 0.18), Vector3(sin(a) * 6, 2.5, -6 - cos(a) * 2), true, 2.5)
		beam.scale = Vector3(2.5, 9, 1)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 5, 2.5)
	spot.light_energy = 6.0
	spot.spot_range = 12
	spot.spot_angle = 28
	spot.shadow_enabled = true
	spot.light_color = Color("#fff4e0")
	root.add_child(spot)
	spot.look_at_from_position(spot.position, Vector3(0, 0.5, 0))
	_avatar = Avatar3D.new(Store.current().avatar)
	root.add_child(_avatar)
	_cam = Gfx.camera(root, 40, Vector3(0, 1.7, 5.2), Vector3(0, -1.9, 0))
	return root


func build() -> void:
	var p := profile()
	var v := page(20, 12)
	var coin_pill := UI.currency(p, false)
	_coin_label = coin_pill.find_child("Value", true, false)
	v.add_child(top_bar("Retour", coin_pill))
	_trying = UI.label("Essayage", 28, Color.WHITE, 700, true)
	_trying.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trying.modulate.a = 0.0
	v.add_child(_trying)
	var stage_space := Control.new()
	stage_space.custom_minimum_size.y = 300
	stage_space.mouse_filter = Control.MOUSE_FILTER_STOP
	stage_space.gui_input.connect(_on_stage_input)
	v.add_child(stage_space)
	# Tabs.
	var tabs := UI.hbox(8)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for s in Items.SLOTS + [{"id": "color", "label": "Couleur", "icon": "palette"}]:
		var b := CandyButton.make("", Color(1, 1, 1, 0.95), s.icon, 30)
		b.text_color = UI.INK
		b.padding = Vector2(18, 10)
		b.radius = 24
		var id: String = s.id
		b.pressed.connect(func(): _set_tab(id))
		tabs.add_child(b)
		_tabs[id] = b
	v.add_child(tabs)
	var panel := UI.card(false, 36)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pv := UI.vbox(10)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)
	pv.add_child(scroll)
	_action = UI.vbox(8)
	pv.add_child(_action)
	panel.add_child(pv)
	v.add_child(panel)
	_set_tab("head")


func _set_tab(id: String) -> void:
	_tab = id
	_selected = ""
	for k in _tabs:
		_tabs[k].set_color(UI.PINK if k == id else Color(1, 1, 1, 0.95))
		_tabs[k]._icon.label_settings.font_color = Color.WHITE if k == id else UI.INK
	_fill()
	_update_preview()


func _fill() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var p := profile()
	if _tab == "color":
		_grid.columns = 4
		for c in Store.COLORS:
			var b := CandyButton.make("", Color(c), "check" if c == p.avatar.color else "", 34)
			b.custom_minimum_size = Vector2(120, 110)
			b.radius = 999
			b.pressed.connect(func():
				p.avatar.color = c
				Store.save()
				_avatar.set_avatar(p.avatar)
				_avatar.cheer()
				_fill())
			_grid.add_child(b)
		_set_action_hint("Ta couleur (gratuit)")
		return
	_grid.columns = 3
	for it in Items.of_slot(_tab):
		_grid.add_child(_item_tile(it))
	_set_action_hint("Touche un objet pour l'essayer")


func _item_tile(it: Dictionary) -> Control:
	var p := profile()
	var owned: bool = p.owned.has(it.id)
	var worn: bool = p.avatar.get(it.slot) == it.id
	var rar := Items.rarity(it.price)
	var rc: Color = Items.RARITY_COLOR[rar]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(190, 230)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = rc.lerp(Color.WHITE, 0.82)
	sb.set_corner_radius_all(28)
	sb.border_color = rc if _selected != it.id else UI.PINK
	sb.set_border_width_all(4 if _selected != it.id else 7)
	sb.border_width_bottom = 9
	var sp := sb.duplicate()
	sp.bg_color = rc.lerp(Color.WHITE, 0.7)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UI.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -12
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(130, 130)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Portrait.request("item", {"slot": it.slot, "id": it.id, "color": p.avatar.color}, 192, func(t): if is_instance_valid(pic): pic.texture = t)
	v.add_child(pic)
	var nm := UI.label(it.name, 22, UI.INK, 700)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.x = 150
	v.add_child(nm)
	var price := UI.hbox(4)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	if owned:
		price.add_child(UI.label("Porté" if worn else "À toi", 22, UI.GREEN.darkened(0.2), 700))
	else:
		price.add_child(UI.label(str(it.price), 24, UI.INK if p.coins >= it.price else Color(UI.INK, 0.45), 700))
		var g := Glyph.new()
		g.kind = "coin"
		g.custom_minimum_size = Vector2(26, 26)
		price.add_child(g)
	v.add_child(price)
	b.add_child(v)
	b.pressed.connect(func():
		Sfx.tap()
		_selected = "" if _selected == it.id else it.id
		_fill()
		_update_preview())
	return b


func _set_action_hint(text: String) -> void:
	for c in _action.get_children():
		c.queue_free()
	var l := UI.label(text, 26, Color(UI.INK, 0.6), 600)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action.add_child(l)


func _update_preview() -> void:
	var p := profile()
	var av: Dictionary = p.avatar.duplicate()
	var it := Items.by_id(_selected)
	if not it.is_empty():
		av[it.slot] = it.id
	_avatar.set_avatar(av)
	var trying: bool = not it.is_empty() and not p.owned.has(it.id)
	_trying.modulate.a = 1.0 if trying else 0.0
	_coin_label.text = str(p.coins)
	if it.is_empty():
		return
	for c in _action.get_children():
		c.queue_free()
	var row := UI.hbox(12)
	var info := UI.vbox(0)
	info.add_child(UI.label(it.name, 30, UI.INK, 700))
	var rar := Items.rarity(it.price)
	info.add_child(UI.label(Items.RARITY_LABEL[rar], 22, Items.RARITY_COLOR[rar].darkened(0.25), 700))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	if p.owned.has(it.id):
		if p.avatar.get(it.slot) == it.id:
			var off := CandyButton.ghost("Enlever", "close", 28)
			off.pressed.connect(func(): _wear(it, false))
			row.add_child(off)
		else:
			var on := CandyButton.make("Mettre", UI.BLUE, "check", 28)
			on.pressed.connect(func(): _wear(it, true))
			row.add_child(on)
	elif p.coins >= it.price:
		var buy := CandyButton.make("Acheter · %d" % it.price, UI.GREEN, "storefront", 28)
		buy.pressed.connect(func(): _buy(it))
		row.add_child(buy)
	else:
		var miss := UI.vbox(4)
		miss.add_child(UI.label("Il te manque %d pièces" % (it.price - p.coins), 24, Color(UI.INK, 0.7), 700))
		var b := UI.bar(float(p.coins) / it.price, 0, 16, Color(UI.INK, 0.08))
		b.custom_minimum_size.x = 220
		miss.add_child(b)
		row.add_child(miss)
	_action.add_child(row)


func _wear(it: Dictionary, on: bool) -> void:
	var p := profile()
	p.avatar[it.slot] = it.id if on else null
	Store.save()
	_avatar.cheer()
	_fill()
	_update_preview()


func _buy(it: Dictionary) -> void:
	var p := profile()
	if p.owned.has(it.id) or p.coins < it.price:
		return
	p.coins -= it.price
	p.owned.append(it.id)
	p.avatar[it.slot] = it.id
	Store.save()
	Sfx.play("fanfare")
	Sfx.play("coin")
	Fx.confetti(_avatar.get_parent(), Vector3(0, 2.2, 0), 2.0)
	_avatar.jump()
	_selected = it.id
	_fill()
	_update_preview()


func _on_stage_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_spin = e.relative.x * 0.01
		_avatar.rotation.y += _spin
	elif e is InputEventMouseButton and e.pressed:
		_avatar.cheer()


func _process(delta: float) -> void:
	if _avatar:
		_spin = lerpf(_spin, 0.0, 0.05)
		_avatar.rotation.y += _spin * 0.2
		_avatar.rotation.y = lerp_angle(_avatar.rotation.y, 0.0, 0.01)


func on_back() -> void:
	main.go("home")
