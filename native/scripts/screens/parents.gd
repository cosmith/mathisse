extends Screen
## For grown-ups: today's play time per child, the progress export, and moving everything to
## another device (or from the web version) with a save code.

var _msg: Label
var _code_box: TextEdit
var _paste_box: TextEdit
var _restore_msg: Label
var _pending: Dictionary = {}
var _confirm_btn: CandyButton
var _extra_msg: Label


func make_stage() -> Node3D:
	var root := Node3D.new()
	root.add_child(Env.make("lobby"))
	Scenery.lobby(root, 4.0)
	Gfx.camera(root, 50, Vector3(0, 3.5, 7.5), Vector3(0, 1.5, 0))
	return root


func build() -> void:
	var v := page(20, 14)
	v.add_child(top_bar())
	var title := UI.label("Espace parents", 48, Color.WHITE, 700, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := UI.vbox(18)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	v.add_child(scroll)

	# Play time today.
	var c1 := _section(col, "Temps de jeu aujourd'hui")
	c1.add_child(UI.para("Chaque enfant a %d parties de %s par jour (les pauses ne comptent pas). Ensuite, le jeu propose de revenir demain ; le chemin, la maison et la boutique restent ouverts. « +1 partie » en ajoute une pour aujourd'hui. Une partie quittée en cours reprend avec le temps qui restait." % [Daily.GAMES_PER_DAY, Daily.duration_label(Daily.GAME_MS)], 22))
	for p in Store.profiles():
		c1.add_child(_today_row(p))
	_extra_msg = UI.para("", 22, UI.GREEN.darkened(0.2))
	c1.add_child(_extra_msg)

	# Export.
	var c2 := _section(col, "Exporter la progression")
	c2.add_child(UI.para("Un fichier avec l'état de chaque calcul pour chaque enfant, et le détail des parties : chaque bulle, le temps de réponse, les erreurs.", 22))
	var st := PlayLog.stats()
	var since_txt := "Le détail des parties s'enregistre à partir de maintenant ; l'état des calculs est déjà dans le fichier."
	if st.sessions > 0:
		since_txt = "%d partie%s et %d réponses enregistrées depuis le %s." % [st.sessions, "s" if st.sessions > 1 else "", st.answers, Clock.date_fr(float(st.since))]
	c2.add_child(UI.para(since_txt, 22, UI.INK))
	var er := UI.hbox(12)
	if Native.can_share():
		var sh := CandyButton.make("Partager", UI.BLUE, "share", 28)
		sh.pressed.connect(func(): _say(_msg, "Partage ouvert." if Native.share_text("Progression Mathisse", "mathisse-progression-%s.json" % Clock.day_key(), JSON.stringify(PlayLog.build_export(Store.data), " ")) else "Le partage n'a pas marché."))
		er.add_child(sh)
	var cp := CandyButton.ghost("Copier", "content_copy", 28)
	cp.pressed.connect(func():
		Native.copy(JSON.stringify(PlayLog.build_export(Store.data), " "))
		_say(_msg, "Copié ! Tu peux le coller dans un message."))
	er.add_child(cp)
	c2.add_child(er)
	_msg = UI.para("", 22, UI.GREEN.darkened(0.2))
	c2.add_child(_msg)

	# Transfer.
	var c3 := _section(col, "Changer d'appareil")
	c3.add_child(UI.para("Pour retrouver tous les joueurs, leurs progrès, leurs pièces et leur maison sur un autre appareil (ou depuis la version web) : copie le code ici, puis colle-le là-bas dans Espace parents > Changer d'appareil.", 22))
	var tr := UI.hbox(12)
	var mk := CandyButton.make("Copier mon code", UI.BLUE, "content_copy", 26)
	mk.pressed.connect(func():
		var code := Backup.make_code(false)
		_code_box.text = code
		_code_box.visible = true
		Native.copy(code)
		_say(_restore_msg, "Code copié (%d caractères)." % code.length()))
	tr.add_child(mk)
	if Native.can_share():
		var shc := CandyButton.ghost("Envoyer", "share", 26)
		shc.pressed.connect(func(): Native.share_text("Sauvegarde Mathisse", "mathisse-sauvegarde-%s.txt" % Clock.day_key(), Backup.make_code(true)))
		tr.add_child(shc)
	c3.add_child(tr)
	_code_box = TextEdit.new()
	_code_box.custom_minimum_size.y = 120
	_code_box.editable = false
	_code_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_code_box.visible = false
	c3.add_child(_code_box)
	c3.add_child(UI.label("Coller un code d'un autre appareil :", 24, UI.INK, 700))
	_paste_box = TextEdit.new()
	_paste_box.custom_minimum_size.y = 140
	_paste_box.placeholder_text = "MATHISSE1:…"
	_paste_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_paste_box.text_changed.connect(_check_paste)
	c3.add_child(_paste_box)
	var pr := UI.hbox(12)
	var pst := CandyButton.ghost("Coller", "content_paste", 26)
	pst.pressed.connect(func():
		_paste_box.text = Native.paste()
		_check_paste())
	pr.add_child(pst)
	_confirm_btn = CandyButton.make("Remplacer par ce code", UI.ORANGE, "download", 26)
	_confirm_btn.disabled = true
	_confirm_btn.pressed.connect(_restore)
	pr.add_child(_confirm_btn)
	c3.add_child(pr)
	_restore_msg = UI.para("", 22, UI.INK)
	c3.add_child(_restore_msg)
	if Native.is_android():
		var c4 := _section(col, "Ancienne version de l'application")
		c4.add_child(UI.para("Si des progrès de l'ancienne application (avant la version 2) manquent, elle peut les relire sur ce téléphone. Les données actuelles sont remplacées (une copie est gardée).", 22))
		var lg := CandyButton.ghost("Relire l'ancienne version", "history_edu", 26)
		var lmsg := UI.para("", 22, UI.INK)
		lg.pressed.connect(func():
			_say(lmsg, "Lecture…")
			Native.legacy_done.connect(func(found: bool): _say(lmsg, "Données retrouvées et chargées !" if found else "Rien trouvé de l'ancienne version."), CONNECT_ONE_SHOT)
			Native.import_legacy(true))
		c4.add_child(lg)
		c4.add_child(lmsg)
	var ver := UI.label("Mathisse %s · version native" % ProjectSettings.get_setting("application/config/version", ""), 20, Color(1, 1, 1, 0.8), 600, true)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ver)


## One child: today's games and play time, and for children a button for one more game today.
func _today_row(p: Dictionary) -> Control:
	var row := UI.hbox(14)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(64, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Portrait.request("avatar", p.avatar, 128, pic.set_texture)
	row.add_child(pic)
	var info := UI.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top := UI.hbox(8)
	var nm := UI.label(p.name, 28, UI.INK, 700)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.clip_text = true
	top.add_child(nm)
	var stat := UI.label("", 22, Color(UI.INK, 0.6), 600)
	top.add_child(stat)
	info.add_child(top)
	row.add_child(info)
	var ms := Daily.played_today(p)
	var clock := "%d:%02d" % [int(ms / 60000), int(fmod(ms, 60000) / 1000)]
	if Store.is_adult(p):
		# Grown-ups have no daily limit: just the time played.
		stat.text = "sans limite · " + clock
		return row
	var b := UI.bar(0, 0, 18, Color(UI.INK, 0.08))
	info.add_child(b)
	var refresh := func():
		var allowed := Daily.games_allowed(p)
		var games := mini(allowed, Daily.games_today(p))
		b.known = float(games) / allowed
		b.queue_redraw()
		stat.text = "%d/%d · %s" % [games, allowed, clock]
	refresh.call()
	var more := CandyButton.make("+1 partie", UI.GREEN, "", 24)
	more.padding = Vector2(20, 12)
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.pressed.connect(func():
		Daily.add_extra(p)
		Store.save()
		refresh.call()
		Sfx.play("success")
		_say(_extra_msg, "Une partie de plus pour %s aujourd'hui." % p.name))
	row.add_child(more)
	return row


func _section(parent: Control, title: String) -> VBoxContainer:
	var c := UI.card(false, 36)
	var v := UI.vbox(12)
	v.add_child(UI.label(title, 34, UI.INK, 700))
	c.add_child(v)
	parent.add_child(c)
	return v


func _say(l: Label, text: String) -> void:
	l.text = text


func _check_paste() -> void:
	_pending = Backup.parse(_paste_box.text) if _paste_box.text.strip_edges() != "" else {}
	_confirm_btn.disabled = _pending.is_empty()
	if _paste_box.text.strip_edges() == "":
		_say(_restore_msg, "")
	elif _pending.is_empty():
		_say(_restore_msg, "Ce n'est pas un code Mathisse valide.")
	else:
		_say(_restore_msg, "Code valide : %s. Toucher « Remplacer » pour charger ces joueurs à la place de ceux de cet appareil." % ", ".join(_pending.names))


func _restore() -> void:
	if _pending.is_empty():
		return
	var here: Array = Store.profiles().map(func(p): return p.name)
	var c := UI.card()
	var v := UI.vbox(18)
	var t := UI.para("Remplacer les joueurs de cet appareil (%s) par ceux du code (%s) ? Les progrès actuels de cet appareil seront effacés." % [", ".join(here), ", ".join(_pending.names)], 28, UI.INK)
	t.custom_minimum_size.x = 540
	v.add_child(t)
	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var no := CandyButton.ghost("Non", "", 30)
	var yes := CandyButton.make("Oui, remplacer", UI.ORANGE, "download", 30)
	row.add_child(no)
	row.add_child(yes)
	v.add_child(row)
	c.add_child(v)
	var ov := UI.overlay(c)
	add_child(ov)
	UI.pop_in(c)
	no.pressed.connect(func(): ov.queue_free())
	yes.pressed.connect(func():
		ov.queue_free()
		_do_restore())


func _do_restore() -> void:
	Backup.restore(_pending)
	Sfx.play("success")
	_say(_restore_msg, "C'est fait ! Joueurs chargés : %s." % ", ".join(_pending.names))
	_pending = {}
	_confirm_btn.disabled = true
	await get_tree().create_timer(1.2).timeout
	main.go("profiles")


func on_back() -> void:
	main.go("profiles")


func dev_action(key: String, _val: String) -> void:
	if key == "extra":
		for b in find_children("*", "CandyButton", true, false):
			if b.label_text == "+1 partie":
				b.pressed.emit()
				break
	elif key == "restore":
		_pending = {"names": ["Sarah", "Augustin"]}
		_restore()
