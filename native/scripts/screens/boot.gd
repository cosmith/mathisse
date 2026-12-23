extends Screen
## First screen: on the very first launch of the new app, gets the data of the previous app
## (web-based) back from this phone, then goes to the profiles.

var _status: Label
var _bar: ProgressBar


func music() -> String:
	return ""


func build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#5ec8f2")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := UI.vbox(24)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var logo := Logo.new()
	v.add_child(logo)
	_status = UI.label("", 28, Color.WHITE, 600, true)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(360, 22)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.add_theme_stylebox_override("background", _pill(Color(1, 1, 1, 0.35)))
	_bar.add_theme_stylebox_override("fill", _pill(Color.WHITE))
	_bar.visible = false
	v.add_child(_bar)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(v)
	add_child(cc)
	_start.call_deferred()


func _pill(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(11)
	return s


func _start() -> void:
	if Native.first_run() and Native.is_android() and not KV.has(Native.MIGRATED):
		_status.text = "Je récupère tes progrès…"
		var state := {"done": false, "found": false}
		Native.legacy_done.connect(func(f: bool):
			state.done = true
			state.found = f, CONNECT_ONE_SHOT)
		Native.import_legacy(false)
		var waited := 0.0
		while not state.done and waited < 8.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		if state.found:
			_status.text = "Tout est là !"
			await get_tree().create_timer(0.8).timeout
	else:
		await get_tree().create_timer(0.3).timeout
	# Everything is prepared now, so that no screen freezes when it opens later.
	_status.text = "Je prépare le jeu…"
	_bar.visible = true
	await Warmup.run(main, func(k: float): _bar.value = k)
	main.go("profiles")
