extends Screen
## Asked once to players created before ages existed: the game's speed depends on it.

var _avatar: Avatar3D


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("lobby"))
	Scenery.lobby(root, 4.0)
	Gfx.camera(root, 40, Vector3(0, 1.5, 4.4), Vector3(0, -0.6, 0))
	_avatar = Avatar3D.new(profile().avatar)
	root.add_child(_avatar)
	return root


func build() -> void:
	var p := profile()
	var v := page(28, 16)
	v.add_child(top_bar())
	v.add_child(UI.spacer(false))
	var c := UI.card(true)
	var f := UI.vbox(16)
	var t := UI.label("Quel âge as-tu, %s ?" % p.name, 40, UI.INK, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.add_child(t)
	f.add_child(UI.para("Le jeu va plus ou moins vite selon l'âge, puis s'adapte à ta façon de jouer.", 24))
	var ages := HFlowContainer.new()
	ages.alignment = FlowContainer.ALIGNMENT_CENTER
	ages.add_theme_constant_override("h_separation", 12)
	ages.add_theme_constant_override("v_separation", 12)
	for a in Store.AGES:
		var b := CandyButton.make(Store.age_label(a), UI.BLUE, "", 34)
		b.padding = Vector2(26, 12)
		b.pressed.connect(func():
			p.age = a
			Store.save()
			_avatar.cheer()
			main.go("home"))
		ages.add_child(b)
	f.add_child(ages)
	c.add_child(f)
	v.add_child(c)


func on_back() -> void:
	main.go("profiles")
