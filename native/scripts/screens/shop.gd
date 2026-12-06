extends Screen
## The shop: the character stands on a podium and tries things on before buying; buy with
## coins, put on / take off what you own, and pick your colour (free).

const TABS := [
	{"id": "head", "label": "Tête", "pic": "crown"},
	{"id": "face", "label": "Visage", "pic": "sunglasses"},
	{"id": "hand", "label": "Objets", "pic": "wand"},
	{"id": "back", "label": "Dos", "pic": "butterfly"},
	{"id": "pet", "label": "Animaux", "pic": "cat"},
	{"id": "color", "label": "Couleur", "pic": ""},
]

var _avatar: Avatar3D
var _cam: Camera3D
var _tab := "head"
var _selected := ""
var _grid: GridContainer
var _scroll: ScrollContainer
var _tabs := {}
var _action: Control
var _coin_label: Label
var _trying: Control
var _stage_space: Control
var _spin := 0.0
var _turn := 0.0
var _t := 0.0
var _cam_pos := Vector3.ZERO
var _cam_off := Vector2.ZERO
var _cam_ready := false
var _tiles := {}


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("shop"))
	# Podium with a glowing rim, soft floor fading into the dark, beams of light behind.
	Gfx.lathe(root, [Vector2(0.0, -0.35), Vector2(1.32, -0.35), Vector2(1.36, -0.3), Vector2(1.36, -0.05), Vector2(1.3, 0.0), Vector2(0.0, 0.0)], Gfx.mat("#ffffff", 0.35, 0.0, 0.3), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 64, 2)
	Gfx.torus(root, 1.3, 1.37, Gfx.glow("#ffd23f", 2.5), Vector3(0, -0.02, 0))
	Gfx.lathe(root, [Vector2(0.0, -0.5), Vector2(1.7, -0.5), Vector2(1.75, -0.45), Vector2(1.7, -0.35), Vector2(0.0, -0.35)], Gfx.mat("#7b5cff", 0.5), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 64, 2)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_m.mesh = pm
	floor_m.material_override = Shaders.material(FLOOR)
	floor_m.position.y = -0.5
	root.add_child(floor_m)
	for i in 7:
		var a := lerpf(-1.1, 1.1, i / 6.0)
		var beam := Shaders.puff(root, 6.0, Color.from_hsv(0.7 + i * 0.05, 0.5, 1.0, 0.16), Vector3(sin(a) * 6, 2.5, -6 - cos(a) * 2), true, 2.5)
		beam.scale = Vector3(2.5, 9, 1)
	for i in 18:
		var sp := Shaders.puff(root, 0.06, Color(1, 0.85, 0.45, 1.0), Vector3(randf_range(-4, 4), randf_range(0.8, 5), randf_range(-5, -1.5)), true, 1.5)
		sp.name = "Sparkle"
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 5, 2.5)
	spot.light_energy = 6.0
	spot.spot_range = 12
	spot.spot_angle = 28
	spot.shadow_enabled = true
	# Wrap lighting reaches past the terminator: generous biases avoid shadow acne on the round body.
	spot.shadow_bias = 0.06
	spot.shadow_normal_bias = 3.5
	spot.shadow_blur = 2.0
	spot.light_color = Color("#fff4e0")
	root.add_child(spot)
	spot.look_at_from_position(spot.position, Vector3(0, 0.5, 0))
	_avatar = Avatar3D.new(Store.current().avatar)
	root.add_child(_avatar)
	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.fov = 30
	root.add_child(_cam)
	_cam.position = Vector3(0, 2.2, 7)
	return root


func build() -> void:
	var p := profile()
	var v := page(20, 10)
	var coin_pill := UI.currency(p, false)
	_coin_label = coin_pill.find_child("Value", true, false)
	var bar := top_bar("Retour", coin_pill)
	v.add_child(bar)
	_stage_space = Control.new()
	_stage_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_space.custom_minimum_size.y = 330
	_stage_space.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage_space.gui_input.connect(_on_stage_input)
	v.add_child(_stage_space)
	# "Essayage" badge, top-left of the stage.
	_trying = PanelContainer.new()
	_trying.add_theme_stylebox_override("panel", UI.pill_style(UI.PINK))
	var tl := UI.label("Essayage", 24, Color.WHITE, 700)
	_trying.add_child(tl)
	_trying.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trying.modulate.a = 0.0
	_stage_space.add_child(_trying)
	_trying.position = Vector2(4, 8)
	# Tabs: a picture of a typical item, and a word.
	var tabs := UI.hbox(8)
	for t in TABS:
		var b := CandyButton.make(t.label, Color(1, 1, 1, 0.96), "palette" if t.pic == "" else "", 19)
		b.text_color = UI.INK
		b.vertical = true
		b.padding = Vector2(4, 8)
		b.radius = 26
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 104
		b.gloss = false
		if t.pic == "":
			b.ready.connect(func():
				b._icon.custom_minimum_size.y = 52
				b._icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER)
		else:
			var pic := TextureRect.new()
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			pic.custom_minimum_size = Vector2(52, 52)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.ready.connect(func(): b._box.add_child(pic); b._box.move_child(pic, 0))
			Portrait.request("item", {"slot": t.id, "id": t.pic}, 96, pic.set_texture)
		var id: String = t.id
		b.pressed.connect(func(): _set_tab(id))
		tabs.add_child(b)
		_tabs[id] = b
	v.add_child(tabs)
	var panel := UI.card(false, 36)
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.5
	var pv := UI.vbox(12)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(_grid)
	pv.add_child(_scroll)
	var sep := ColorRect.new()
	sep.color = Color(UI.INK, 0.08)
	sep.custom_minimum_size.y = 3
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(sep)
	_action = UI.vbox(8)
	_action.custom_minimum_size.y = 96
	pv.add_child(_action)
	panel.add_child(pv)
	v.add_child(panel)
	_set_tab("head")


func _panel_style() -> StyleBoxFlat:
	var s := UI.card_style(false, 40)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 18
	s.content_margin_bottom = 14
	return s


func _set_tab(id: String) -> void:
	_tab = id
	_selected = ""
	for k in _tabs:
		_tabs[k].set_style(UI.PINK if k == id else Color(1, 1, 1, 0.96), Color.WHITE if k == id else UI.INK)
	_fill()
	_scroll.scroll_vertical = 0
	_update_preview()


func _fill() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_tiles.clear()
	var p := profile()
	if _tab == "color":
		_grid.columns = 4
		for c in Store.COLORS:
			var b := CandyButton.make("", Color(c), "check" if c == p.avatar.color else "", 40)
			if Color(c).get_luminance() > 0.72:
				b.text_color = UI.INK
			b.custom_minimum_size = Vector2(130, 124)
			b.radius = 60
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func():
				p.avatar.color = c
				Store.save()
				_avatar.set_avatar(p.avatar)
				_avatar.cheer()
				_fill())
			_grid.add_child(b)
		_set_action_hint("Choisis ta couleur : c'est gratuit !")
		return
	_grid.columns = 3
	for it in Items.of_slot(_tab):
		var tile := _item_tile(it)
		_grid.add_child(tile)
		_tiles[it.id] = tile
	_set_action_hint("Touche un objet pour l'essayer")


func _item_tile(it: Dictionary) -> Control:
	var p := profile()
	var owned: bool = p.owned.has(it.id)
	var worn: bool = p.avatar.get(it.slot) == it.id
	var sel: bool = _selected == it.id
	var rar := Items.rarity(it.price)
	var rc: Color = Items.RARITY_COLOR[rar]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(190, 238)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = rc.lerp(Color.WHITE, 0.8)
	sb.set_corner_radius_all(28)
	sb.border_color = UI.PINK if sel else rc.lerp(Color.WHITE, 0.25)
	sb.set_border_width_all(7 if sel else 3)
	sb.border_width_bottom = 9 if sel else 7
	sb.anti_aliasing_size = 1.2
	sb.shadow_color = Color(UI.PINK, 0.35) if sel else Color(0, 0, 0, 0)
	sb.shadow_size = 12 if sel else 0
	var sp := sb.duplicate()
	sp.bg_color = rc.lerp(Color.WHITE, 0.68)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("hover_pressed", sp)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Soft light behind the picture.
	var glow := TextureRect.new()
	glow.texture = _glow_tex()
	glow.modulate = Color(1, 1, 1, 0.9)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_preset(Control.PRESET_TOP_WIDE)
	glow.offset_top = 8
	glow.offset_bottom = 152
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.add_child(glow)
	var v := UI.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -14
	var pic := TextureRect.new()
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.custom_minimum_size = Vector2(130, 130)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Portrait.request("item", {"slot": it.slot, "id": it.id}, 200, pic.set_texture)
	v.add_child(pic)
	var nm := UI.label(it.name, 21, UI.INK, 700)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(150, 50)
	nm.max_lines_visible = 2
	v.add_child(nm)
	var price := UI.hbox(4)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	if owned:
		price.add_child(UI.icon("check_circle", 24, UI.GREEN.darkened(0.15)))
		price.add_child(UI.label("Porté" if worn else "À toi", 22, UI.GREEN.darkened(0.25), 700))
	else:
		var g := Glyph.new()
		g.kind = "coin"
		g.custom_minimum_size = Vector2(26, 26)
		price.add_child(g)
		price.add_child(UI.label(str(it.price), 24, UI.INK if p.coins >= it.price else Color(UI.INK, 0.4), 700))
	v.add_child(price)
	b.add_child(v)
	if it.get("new", false) and not owned:
		var nw := PanelContainer.new()
		var ns := UI.pill_style(UI.ORANGE)
		ns.content_margin_left = 10
		ns.content_margin_right = 10
		ns.content_margin_top = 2
		ns.content_margin_bottom = 2
		ns.shadow_size = 0
		nw.add_theme_stylebox_override("panel", ns)
		nw.add_child(UI.label("Nouveau", 17, Color.WHITE, 700))
		nw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nw.position = Vector2(10, 10)
		b.add_child(nw)
	# A small gem shows how rare it is.
	var gem := Glyph.new()
	gem.kind = "gem"
	gem.modulate = rc
	gem.custom_minimum_size = Vector2(22, 22)
	gem.size = Vector2(22, 22)
	gem.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gem.position = Vector2(-34, 12)
	b.add_child(gem)
	b.pressed.connect(func():
		Sfx.tap()
		_selected = "" if _selected == it.id else it.id
		_refresh_tiles()
		_update_preview())
	b.pivot_offset = Vector2(95, 119)
	return b


func _refresh_tiles() -> void:
	var y := _scroll.scroll_vertical
	_fill()
	_scroll.set_deferred("scroll_vertical", y)


static var _glow: Texture2D
static func _glow_tex() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.95))
		g.set_color(1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_glow = gt
	return _glow


func _set_action_hint(text: String) -> void:
	for c in _action.get_children():
		_action.remove_child(c)
		c.queue_free()
	var l := UI.label(text, 26, Color(UI.INK, 0.55), 600)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action.add_child(l)


func _update_preview() -> void:
	var p := profile()
	var av: Dictionary = p.avatar.duplicate()
	var it := Items.by_id(_selected)
	if not it.is_empty():
		av[it.slot] = it.id
	_avatar.set_avatar(av)
	var trying: bool = not it.is_empty() and not p.owned.has(it.id)
	var tw := create_tween()
	tw.tween_property(_trying, "modulate:a", 1.0 if trying else 0.0, 0.15)
	_coin_label.text = str(p.coins)
	if it.is_empty():
		if _tab != "color":
			_set_action_hint("Touche un objet pour l'essayer")
		return
	_avatar.cheer()
	for c in _action.get_children():
		_action.remove_child(c)
		c.queue_free()
	var row := UI.hbox(12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var info := UI.vbox(0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var nm := UI.label(it.name, 30, UI.INK, 700)
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.clip_text = true
	info.add_child(nm)
	var rar := Items.rarity(it.price)
	info.add_child(UI.label(Items.RARITY_LABEL[rar], 22, Items.RARITY_COLOR[rar].darkened(0.3), 700))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	if p.owned.has(it.id):
		if p.avatar.get(it.slot) == it.id:
			var off := CandyButton.ghost("Enlever", "close", 28)
			off.pressed.connect(func(): _wear(it, false))
			row.add_child(off)
		else:
			var on := CandyButton.make("Mettre", UI.BLUE, "check", 30)
			on.pressed.connect(func(): _wear(it, true))
			row.add_child(on)
	elif p.coins >= it.price:
		var buy := CandyButton.make("Acheter", UI.GREEN, "storefront", 30)
		buy.subtitle = "%d pièces" % it.price
		buy.pressed.connect(func(): _buy(it))
		row.add_child(buy)
	else:
		var miss := UI.vbox(6)
		miss.alignment = BoxContainer.ALIGNMENT_CENTER
		var left: int = it.price - p.coins
		miss.add_child(UI.label("Encore %d pièce%s" % [left, "s" if left > 1 else ""], 24, Color(UI.INK, 0.7), 700))
		var b := UI.bar(float(p.coins) / it.price, 0, 18, Color(UI.INK, 0.1))
		b.custom_minimum_size.x = 220
		miss.add_child(b)
		row.add_child(miss)
	_action.add_child(row)


func _wear(it: Dictionary, on: bool) -> void:
	var p := profile()
	p.avatar[it.slot] = it.id if on else null
	Store.save()
	_avatar.cheer()
	_refresh_tiles()
	_update_preview()


func _buy(it: Dictionary) -> void:
	var p := profile()
	if p.owned.has(it.id) or p.coins < it.price:
		return
	var before: int = p.coins
	p.coins -= it.price
	p.owned.append(it.id)
	p.avatar[it.slot] = it.id
	Store.save()
	Sfx.play("fanfare")
	Sfx.play("coin")
	Fx.confetti(_avatar.get_parent(), Vector3(0, 2.2, 0), 2.0)
	_avatar.jump()
	_selected = it.id
	_refresh_tiles()
	_update_preview()
	toast("%s : à toi !" % it.name, UI.GREEN.darkened(0.2))
	# The coins count down.
	_coin_label.text = str(before)
	var tw := create_tween()
	tw.tween_method(func(x: float): _coin_label.text = str(int(round(x))), float(before), float(p.coins), 0.6).set_ease(Tween.EASE_OUT)


func _on_stage_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_spin = e.relative.x * 0.012
		_avatar.rotation.y += _spin
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_avatar.cheer()


## Where the camera looks: the whole character, plus the pet or the held item when that is
## what is being looked at; the character turns round to show what is on its back.
func _focus() -> Dictionary:
	var it := Items.by_id(_selected)
	var slot: String = it.slot if not it.is_empty() else _tab
	match slot:
		"pet":
			return {"center": Vector3(-0.35, 0.72, 0), "radius": 1.25, "turn": 0.25}
		"back":
			return {"center": Vector3(0, 0.75, 0), "radius": 1.05, "turn": PI * 0.85}
		"hand":
			return {"center": Vector3(0.2, 0.85, 0), "radius": 1.1, "turn": -0.35}
		"head":
			return {"center": Vector3(0, 0.95, 0), "radius": 0.95, "turn": 0.0}
		"face":
			return {"center": Vector3(0, 0.8, 0), "radius": 0.85, "turn": 0.0}
	return {"center": Vector3(0, 0.7, 0), "radius": 1.0, "turn": 0.0}


func _process(delta: float) -> void:
	_t += delta
	if _avatar == null or _cam == null or _stage_space == null:
		return
	var f := _focus()
	_spin = lerpf(_spin, 0.0, 0.06)
	_avatar.rotation.y += _spin * 0.2
	if absf(_spin) < 0.002:
		_avatar.rotation.y = lerp_angle(_avatar.rotation.y, f.turn, minf(1.0, delta * 3.0))
	# Frame the focus inside the free space between the tabs and the top bar.
	var vp := get_viewport().get_visible_rect().size
	var rect := _stage_space.get_global_rect()
	if rect.size.y < 50:
		return
	var t := tan(deg_to_rad(_cam.fov) / 2.0)
	var fill := 0.78
	var d: float = f.radius * vp.y / (t * fill * minf(rect.size.y, rect.size.x))
	var dir := Vector3(0, 0.22, 1).normalized()
	var pos: Vector3 = f.center + dir * d
	var yc := rect.get_center().y
	var off := Vector2(0.0, -(vp.y / 2.0 - yc) / (vp.y / 2.0) * d * t)
	if not _cam_ready:
		_cam_pos = pos
		_cam_off = off
		_cam_ready = true
	var k := minf(1.0, delta * 5.0)
	_cam_pos = _cam_pos.lerp(pos, k)
	_cam_off = _cam_off.lerp(off, k)
	_cam.look_at_from_position(_cam_pos, _cam_pos - dir)
	_cam.v_offset = _cam_off.y
	_trying.position = Vector2(rect.size.x / 2 - _trying.size.x / 2, 6)


func on_back() -> void:
	main.go("home")


func dev_action(key: String, val: String) -> void:
	if key == "tab":
		_set_tab(val)
	elif key == "item" or key == "buy":
		var it: Dictionary = Items.by_id(val)
		_set_tab(it["slot"])
		_selected = val
		_fill()
		_update_preview()
		if key == "buy":
			profile().coins = maxi(profile().coins, int(it["price"]))
			_buy(it)


const FLOOR := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(wp.xz);
	// Linear colours: "far" is the environment background (#2a1b5e) so the floor melts into it.
	vec3 near = vec3(0.27, 0.19, 0.6);
	vec3 far = vec3(0.0232, 0.011, 0.112);
	ALBEDO = mix(near, far, pow(smoothstep(1.5, 16.0, d), 0.6));
}
"""
