extends Screen
## The player's home: their character on the meadow, how far they are, and where to go:
## play (choose a world and what to practise), the path, the house, the shop.

const WORLDS := [
	{"id": "sea", "name": "La mer", "a": Color("#6fe3ff"), "b": Color("#1386c9")},
	{"id": "space", "name": "L'espace", "a": Color("#7b3fe4"), "b": Color("#2a0f5e")},
	{"id": "sky", "name": "Le ciel", "a": Color("#58b4ff"), "b": Color("#ffe7c2")},
	{"id": "volcano", "name": "Le volcan", "a": Color("#ff7a2a"), "b": Color("#5a0f2a")},
	{"id": "arctic", "name": "La banquise", "a": Color("#49e0b5"), "b": Color("#07123a")},
]

var _avatar: Avatar3D
var _cam: Camera3D
var _menu: Control
var _chooser: Control
var _choosing := false
var _world_btns := {}
var _t := 0.0
var _top_ui: Array[Control] = [] # the cards above the free space where the character shows
var _cam_pos := Vector3.ZERO
var _cam_off := 0.0
var _cam_ready := false


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("lobby"))
	Scenery.lobby(root, 4.4)
	_cam = Gfx.camera(root, 40, Vector3(0, 2, 6), Vector3.ZERO)
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.fov = 30
	_avatar = Avatar3D.new(Store.current().avatar)
	_avatar.position = Vector3(0, 0, 0.6)
	root.add_child(_avatar)
	_place_camera(false)
	return root


## The camera follows the free space between the cards (see _frame), so nothing to do here
## but start from a sensible place.
func _place_camera(_choosing: bool) -> void:
	if not _cam.is_inside_tree():
		_cam.position = Vector3(0, 1.7, 5.0)
		_cam.look_at_from_position(_cam.position, Vector3(0, 0.5, 0.6))


## Keeps the whole character (and its pet) in the space left between the top cards and the
## menu or the chooser, whatever the phone's shape: on a tall phone the chooser no longer
## crops the character.
func _frame(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var top := 0.0
	for c in _top_ui:
		if is_instance_valid(c) and c.is_visible_in_tree():
			top = maxf(top, c.get_global_rect().end.y)
	var below: Control = _chooser if _choosing else _menu
	if below == null or not below.is_visible_in_tree():
		return
	var bottom := below.get_global_rect().position.y
	var h := bottom - top
	if h < 80:
		return
	var center := Vector3(0, 0.62, 0.6)
	var radius := 0.82
	if _avatar.avatar.get("pet"):
		center.x -= 0.4
		radius = 1.08
	var t := tan(deg_to_rad(_cam.fov) / 2.0)
	var d := radius * vp.y / (t * 0.82 * minf(h, vp.x))
	var dir := Vector3(0, 0.3, 1).normalized()
	var pos := center + dir * d
	var yc := (top + bottom) / 2.0
	var off := -(vp.y / 2.0 - yc) / (vp.y / 2.0) * d * t
	if not _cam_ready:
		_cam_pos = pos
		_cam_off = off
		_cam_ready = true
	var k := minf(1.0, delta * 6.0)
	_cam_pos = _cam_pos.lerp(pos, k)
	_cam_off = lerpf(_cam_off, off, k)
	_cam.look_at_from_position(_cam_pos, _cam_pos - dir)
	_cam.v_offset = _cam_off


func build() -> void:
	var p := profile()
	var v := page(24, 14)
	var sw := CandyButton.ghost("Changer de joueur", "swap_horiz", 24)
	sw.padding = Vector2(20, 10)
	sw.pressed.connect(on_back)
	var top := UI.hbox(10)
	top.add_child(sw)
	top.add_child(UI.spacer())
	var mute := CandyButton.make("", Color(1, 1, 1, 0.95), "volume_off" if Store.is_muted() else "volume_up", 28)
	mute.text_color = UI.INK
	mute.padding = Vector2(14, 8)
	mute.depth = 6
	mute.pressed.connect(func():
		Store.set_muted(not Store.is_muted())
		mute.set_icon("volume_off" if Store.is_muted() else "volume_up"))
	top.add_child(mute)
	top.add_child(UI.currency(p))
	v.add_child(top)
	# Hello card.
	var hero := UI.card(true, 36)
	_top_ui.append(top)
	_top_ui.append(hero)
	var hv := UI.vbox(6)
	hv.add_child(UI.label("Salut %s !" % p.name, 46, UI.INK, 700))
	var due := Progress.due_facts(p, Store.enabled_ops(p), Clock.now_ms()).size()
	hv.add_child(UI.label("%d calcul%s à revoir aujourd'hui" % [due, "s" if due > 1 else ""] if due > 0 else "On apprend de nouveaux calculs ?", 26, Color(UI.INK, 0.65), 600))
	for o in Store.enabled_ops(p):
		var st := Progress.op_stats(p, o)
		var row := UI.hbox(12)
		var sym := UI.label(Facts.OP_INFO[o].symbol, 34, UI.PURPLE, 700)
		sym.custom_minimum_size.x = 30
		row.add_child(sym)
		var b := UI.bar(float(st.known) / st.total, float(st.mastered) / st.total, 20, Color(UI.INK, 0.08))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		row.add_child(UI.label("%d/%d" % [st.mastered, st.total], 24, Color(UI.INK, 0.6), 700))
		hv.add_child(row)
	hero.add_child(hv)
	v.add_child(hero)
	if int(p.get("starBonus", 0)) > 0:
		var bonus := CandyButton.make("Les étoiles sont devenues des pièces : +%d !" % int(p.starBonus), UI.ORANGE, "redeem", 24)
		bonus.radius = 30
		_top_ui.append(bonus)
		bonus.pressed.connect(func():
			p.erase("starBonus")
			Store.save()
			bonus.queue_free())
		v.add_child(bonus)
	v.add_child(UI.spacer(false))
	# Main menu.
	_menu = UI.vbox(16)
	if Daily.can_play_today(p):
		var resume := Daily.unfinished_ms(p)
		var play := CandyButton.make("Reprendre" if resume > 0 else "Jouer", UI.GREEN, "play_arrow", 58)
		var left := Daily.games_left(p)
		if resume > 0:
			play.subtitle = "il reste %s à ta partie" % Daily.short_time(resume)
		else:
			play.subtitle = "sans limite aujourd'hui" if left < 0 else "encore %s aujourd'hui" % Daily.games_label(left)
		play.padding = Vector2(40, 16)
		play.pressed.connect(func(): _set_choosing(true))
		_menu.add_child(play)
		_pulse(play)
	else:
		var tc := UI.card(true, 36)
		var th := UI.hbox(16)
		th.add_child(UI.icon("bedtime", 64, UI.PURPLE))
		var tv := UI.vbox(2)
		tv.add_child(UI.label("À demain !", 36, UI.INK, 700))
		var para := UI.para("Tu as joué tes %s aujourd'hui. Bravo ! Ton chemin, ta maison et la boutique restent ouverts." % Daily.games_label(Daily.games_today(p)), 22)
		para.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(para)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		th.add_child(tv)
		tc.add_child(th)
		_menu.add_child(tc)
	var tiles := UI.hbox(14)
	for t in [["Mon chemin", "map", UI.BLUE, "path"], ["Ma maison", "house", UI.ORANGE, "house"], ["Boutique", "storefront", UI.PINK, "shop"]]:
		var b := CandyButton.make(t[0], t[2], t[1], 26)
		b.vertical = true
		b.radius = 32
		b.padding = Vector2(10, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dest: String = t[3]
		b.pressed.connect(func(): main.go(dest))
		tiles.add_child(b)
	_menu.add_child(tiles)
	v.add_child(_menu)
	# World and calculation chooser.
	_chooser = _make_chooser(p)
	_chooser.visible = false
	v.add_child(_chooser)


func _pulse(c: Control) -> void:
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(1.03, 1.03), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)


func _make_chooser(p: Dictionary) -> Control:
	var c := UI.card(true, 40)
	var v := UI.vbox(14)
	v.add_child(UI.label("Où jouer ?", 30, Color(UI.INK, 0.6), 700))
	var worlds := UI.hbox(8)
	worlds.alignment = BoxContainer.ALIGNMENT_CENTER
	for w in WORLDS:
		var wb := WorldOrb.new()
		wb.world = w
		wb.selected = w.id == Store.theme()
		wb.pressed.connect(func():
			Store.set_theme(w.id)
			Sfx.tap()
			for k in _world_btns:
				_world_btns[k].selected = k == w.id)
		worlds.add_child(wb)
		_world_btns[w.id] = wb
	v.add_child(worlds)
	v.add_child(UI.label("Quels calculs ?", 30, Color(UI.INK, 0.6), 700))
	var ops := Store.enabled_ops(p)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for o in ops:
		var b := CandyButton.make("%s  %s" % [Facts.OP_INFO[o].symbol, Facts.OP_INFO[o].label], UI.BLUE, "", 34)
		b.pressed.connect(func(): main.go("game", {"ops": [o]}))
		grid.add_child(b)
	if ops.size() > 1:
		var mix := CandyButton.make("Tout mélangé", UI.PURPLE, "casino", 34)
		mix.pressed.connect(func(): main.go("game", {"ops": ops}))
		grid.add_child(mix)
	v.add_child(grid)
	var back := CandyButton.ghost("Retour", "arrow_back", 26)
	back.pressed.connect(func(): _set_choosing(false))
	v.add_child(UI.center(back))
	c.add_child(v)
	return c


func _set_choosing(v: bool) -> void:
	_choosing = v
	_menu.visible = not v
	_chooser.visible = v
	if v:
		UI.pop_in(_chooser)
		_avatar.cheer()
	_place_camera(v)


func on_back() -> void:
	if _choosing:
		_set_choosing(false)
	else:
		main.go("profiles")


func _process(delta: float) -> void:
	_t += delta
	if _avatar:
		_avatar.rotation.y = sin(_t * 0.4) * 0.25
		_frame(delta)


func dev_action(key: String, val: String) -> void:
	if key == "choose":
		_set_choosing(true)
