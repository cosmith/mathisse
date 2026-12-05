extends Screen
## New player, or a player's settings: name, age, colour, what they learn. Delete.

var _p: Dictionary = {}
var _name: LineEdit
var _age = null
var _color := ""
var _ops := {"add": true, "mul": false, "div": false}
var _avatar: Avatar3D
var _save: CandyButton
var _age_btns := {}
var _color_btns := {}
var _op_btns := {}
var _adult_hint: Label
var _confirm: Control


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("lobby"))
	Scenery.lobby(root, 4.0)
	Gfx.camera(root, 40, Vector3(0, 1.5, 4.4), Vector3(0, -0.9, 0))
	_avatar = Avatar3D.new()
	_avatar.position = Vector3(0, 0, 0)
	root.add_child(_avatar)
	return root


func build() -> void:
	var id: String = args.get("id", "")
	_p = Store.profile_by_id(id) if id != "" else {}
	if _p.is_empty():
		_color = Store.COLORS.pick_random()
	else:
		_color = str(_p.avatar.color)
		_ops = _p.ops.duplicate()
		_age = _p.get("age")
	_refresh_avatar()
	var v := page(24, 14)
	v.add_child(top_bar("Annuler"))
	var title := UI.label("Réglages de %s" % _p.name if not _p.is_empty() else "Nouveau joueur", 44, Color.WHITE, 700, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(UI.spacer(false))
	var card := UI.card()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 640
	var f := UI.vbox(14)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(f)
	card.add_child(scroll)
	v.add_child(card)

	f.add_child(UI.label("Prénom", 26, Color(UI.INK, 0.6), 700))
	_name = LineEdit.new()
	_name.text = _p.get("name", "")
	_name.placeholder_text = "Prénom"
	_name.max_length = 16
	_name.text_changed.connect(func(_t): _validate())
	f.add_child(_name)

	f.add_child(UI.label("Âge", 26, Color(UI.INK, 0.6), 700))
	var ages := HFlowContainer.new()
	ages.add_theme_constant_override("h_separation", 10)
	ages.add_theme_constant_override("v_separation", 10)
	for a in Store.AGES:
		var b := CandyButton.ghost(Store.age_label(a), "", 30)
		b.padding = Vector2(22, 10)
		b.pressed.connect(_set_age.bind(a))
		ages.add_child(b)
		_age_btns[a] = b
	f.add_child(ages)
	_adult_hint = UI.para("Mode adulte : plus rapide, plus de calculs à la fois, toutes les tables ouvertes dès le début, sans limite de parties.", 22)
	f.add_child(_adult_hint)

	f.add_child(UI.label("Couleur", 26, Color(UI.INK, 0.6), 700))
	var cols := HFlowContainer.new()
	cols.add_theme_constant_override("h_separation", 12)
	cols.add_theme_constant_override("v_separation", 12)
	for c in Store.COLORS:
		var b := CandyButton.make("", Color(c), "", 30)
		b.padding = Vector2(30, 22)
		b.pressed.connect(_set_color.bind(c))
		cols.add_child(b)
		_color_btns[c] = b
	f.add_child(cols)

	f.add_child(UI.label("Ce qu'on apprend", 26, Color(UI.INK, 0.6), 700))
	var ops := HFlowContainer.new()
	ops.add_theme_constant_override("h_separation", 10)
	ops.add_theme_constant_override("v_separation", 10)
	for op in Facts.OPS:
		var info: Dictionary = Facts.OP_INFO[op]
		var b := CandyButton.ghost("%s  %s%s" % [info.symbol, info.label, " (plus dur)" if info.hard else ""], "", 28)
		b.padding = Vector2(22, 12)
		b.pressed.connect(_toggle_op.bind(op))
		ops.add_child(b)
		_op_btns[op] = b
	f.add_child(ops)

	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_save = CandyButton.make("Enregistrer", UI.GREEN, "check", 34)
	_save.pressed.connect(_on_save)
	row.add_child(_save)
	v.add_child(row)
	if not _p.is_empty():
		var del := CandyButton.ghost("Supprimer ce joueur", "delete", 24)
		del.text_color = UI.RED
		del.pressed.connect(_ask_delete)
		var r2 := UI.hbox()
		r2.alignment = BoxContainer.ALIGNMENT_CENTER
		r2.add_child(del)
		v.add_child(r2)
	_sync()


func _refresh_avatar() -> void:
	var av: Dictionary = _p.get("avatar", {"head": null, "face": null}).duplicate()
	av.color = _color
	_avatar.set_avatar(av)


func _set_age(a: int) -> void:
	if a == Store.ADULT_AGE and _age != Store.ADULT_AGE:
		_ops = {"add": true, "mul": true, "div": true}
	_age = a
	_sync()


func _set_color(c: String) -> void:
	_color = c
	_refresh_avatar()
	_avatar.cheer()
	_sync()


func _toggle_op(op: String) -> void:
	_ops[op] = not _ops.get(op, false)
	_sync()


func _sync() -> void:
	for a in _age_btns:
		_age_btns[a].set_color(UI.BLUE if _age != null and int(_age) == a else Color(1, 1, 1, 0.95))
		_age_btns[a]._label.label_settings.font_color = Color.WHITE if _age != null and int(_age) == a else UI.INK
	for c in _color_btns:
		_color_btns[c].scale = Vector2.ONE * (1.15 if c == _color else 1.0)
	for op in _op_btns:
		var on: bool = _ops.get(op, false)
		_op_btns[op].set_color(UI.PURPLE if on else Color(1, 1, 1, 0.95))
		_op_btns[op]._label.label_settings.font_color = Color.WHITE if on else UI.INK
	_adult_hint.visible = _age != null and int(_age) == Store.ADULT_AGE
	_validate()


func _validate() -> void:
	var ok := _name.text.strip_edges() != "" and _age != null and _ops.values().has(true)
	_save.disabled = not ok


func _on_save() -> void:
	var name := _name.text.strip_edges()
	if _p.is_empty():
		var np := Store.new_profile(name, _color, _age)
		np.ops = _ops
		Store.add_profile(np)
	else:
		_p.name = name
		_p.ops = _ops
		_p.age = _age
		_p.avatar.color = _color
		Store.save()
	Sfx.play("success")
	main.go("profiles")


func _ask_delete() -> void:
	var c := UI.card()
	var v := UI.vbox(18)
	var t := UI.para("Supprimer %s et toute sa progression ? On ne pourra pas revenir en arrière." % _p.name, 30, UI.INK)
	t.custom_minimum_size.x = 520
	v.add_child(t)
	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var no := CandyButton.ghost("Non", "", 30)
	var yes := CandyButton.make("Oui, supprimer", UI.RED, "delete", 30)
	row.add_child(no)
	row.add_child(yes)
	v.add_child(row)
	c.add_child(v)
	_confirm = UI.overlay(c)
	add_child(_confirm)
	UI.pop_in(c)
	no.pressed.connect(func(): _confirm.queue_free())
	yes.pressed.connect(func():
		Store.delete_profile(_p.id)
		main.go("profiles"))


func on_back() -> void:
	if is_instance_valid(_confirm):
		_confirm.queue_free()
		return
	main.go("profiles")
