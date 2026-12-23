extends Screen
## First screen: on the very first launch of the new app, gets the data of the previous app
## (web-based) back from this phone, then goes to the profiles.

var _status: Label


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
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(v)
	add_child(cc)
	_start.call_deferred()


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
	main.go("profiles")
	Scenery.warm(get_tree())
