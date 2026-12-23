class_name Main
extends Node
## The app: one screen at a time (a 3D stage + its interface), with cross-fades between them.
## Handles the Android back gesture (never leaves the app, see Screen.on_back) and the first
## launch (getting the data of the previous app back).

const SCREENS := {
	"boot": preload("res://scripts/screens/boot.gd"),
	"profiles": preload("res://scripts/screens/profiles.gd"),
	"edit": preload("res://scripts/screens/edit_profile.gd"),
	"age": preload("res://scripts/screens/ask_age.gd"),
	"home": preload("res://scripts/screens/home.gd"),
	"game": preload("res://scripts/screens/game.gd"),
	"path": preload("res://scripts/screens/path.gd"),
	"shop": preload("res://scripts/screens/shop.gd"),
	"house": preload("res://scripts/screens/house.gd"),
	"parents": preload("res://scripts/screens/parents.gd"),
}

var stage_root: Node3D
var ui_layer: CanvasLayer
var ui_root: Control
var fade: ColorRect
var _snap: TextureRect
var screen: Screen
var screen_name := ""
var _busy := false


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	stage_root = Node3D.new()
	stage_root.name = "Stage"
	add_child(stage_root)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = UI.make_theme()
	ui_layer.add_child(ui_root)
	var fl := CanvasLayer.new()
	fl.layer = 10
	add_child(fl)
	fade = ColorRect.new()
	fade.color = Color("#5ec8f2")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)
	_snap = TextureRect.new()
	_snap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_snap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_snap.stretch_mode = TextureRect.STRETCH_SCALE
	_snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snap.visible = false
	fl.add_child(_snap)
	var start := "boot"
	var args := {}
	var shot := ""
	var wait := 2.0
	var tour := []
	var shotdir := "/tmp/shots"
	# Development options (after "--" on the command line): --screen=home --profile=0
	# --args={"ops":["mul"]} --shot=out.png --wait=3, --house=20, and those of Dev (--seed, --tour...).
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			Dev.seed(a.substr(7))
		elif a.begins_with("--tour="):
			tour = a.substr(7).split(";")
		elif a.begins_with("--shotdir="):
			shotdir = a.substr(10)
		elif a == "--timing":
			Dev.timing = true
		elif a.begins_with("--bake-thumbs="):
			Portrait.bake_all(a.substr(14))
			return
		elif a == "--bake-shaders":
			Warmup.bake(self)
			return
		elif a.begins_with("--screen="):
			start = a.substr(9)
		elif a.begins_with("--profile="):
			Store.current_id = Store.profiles()[int(a.substr(10))].id
		elif a.begins_with("--args="):
			args = JSON.parse_string(a.substr(7))
		elif a.begins_with("--house="):
			Store.current().house = int(a.substr(8))
		elif a.begins_with("--theme="):
			Store.data.theme = a.substr(8)
		elif a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--wait="):
			wait = float(a.substr(7))
	if not tour.is_empty():
		Dev.run_tour(self, tour, shotdir)
		return
	go(start, args, true)
	if shot != "":
		await get_tree().create_timer(wait).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


## Safe area in UI units (the UI is laid out on a 720-wide canvas).
func safe_margins() -> Dictionary:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var vp := get_viewport().get_visible_rect().size
	if win.x <= 0 or safe.size.x <= 0 or not Native.is_android():
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	var k := vp.x / float(win.x)
	return {
		"top": safe.position.y * k,
		"left": safe.position.x * k,
		"bottom": maxf(0.0, (win.y - safe.end.y) * k),
		"right": maxf(0.0, (win.x - safe.end.x) * k),
	}


## How deep each screen is: going deeper zooms in, going back zooms out.
const DEPTH := {"boot": 0, "profiles": 1, "parents": 2, "edit": 2, "age": 2, "home": 2, "path": 3, "shop": 3, "house": 3, "game": 3}


## Shows another screen. The current picture is frozen on top while the new screen is built
## underneath, then it dissolves away with a small zoom: no blank frame, no long fade.
func go(name: String, args := {}, instant := false) -> void:
	if _busy:
		return
	_busy = true
	var forward: bool = DEPTH.get(name, 2) >= DEPTH.get(screen_name, 0)
	var cross := not instant and screen != null
	_snap.mouse_filter = Control.MOUSE_FILTER_STOP
	if cross:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		_snap.texture = ImageTexture.create_from_image(img)
		_snap.modulate.a = 1.0
		_snap.scale = Vector2.ONE
		_snap.visible = true
	_swap(name, args)
	if not cross:
		var tw0 := create_tween()
		tw0.tween_property(fade, "modulate:a", 0.0, 0.35 if not instant else 0.5)
		_snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_busy = false
		return
	# The new screen's first frame (layout, shaders) is drawn under the frozen picture.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	_snap.pivot_offset = _snap.size / 2
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_snap, "modulate:a", 0.0, 0.22)
	tw.tween_property(_snap, "scale", Vector2.ONE * (1.07 if forward else 0.95), 0.22)
	if is_instance_valid(screen):
		screen.position.y = 36.0 if forward else -36.0
		tw.tween_property(screen, "position:y", 0.0, 0.3)
	tw.chain().tween_callback(func():
		_snap.visible = false
		_snap.texture = null)


func _swap(name: String, args: Dictionary) -> void:
	if screen:
		ui_root.remove_child(screen)
		screen.queue_free()
		screen = null
	for c in stage_root.get_children():
		stage_root.remove_child(c)
		c.queue_free()
	var s: Screen = SCREENS[name].new()
	s.main = self
	s.args = args
	s.name = name.capitalize()
	screen = s
	screen_name = name
	var t0 := Time.get_ticks_usec()
	ui_root.add_child(s)
	var st := s.make_stage()
	if st:
		stage_root.add_child(st)
	var t1 := Time.get_ticks_usec()
	s.build()
	if Dev.timing:
		print("TIMING %s stage=%.1fms ui=%.1fms" % [name, (t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])
	Sfx.music(s.music())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen and not _busy:
			screen.on_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Store.save_now()
		get_tree().quit()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_release_touches.call_deferred()


## Leaving the app with a finger on the screen (the home gesture starts at the bottom, on
## the keypad) can lose the "finger up": the interface then sends every new touch to that
## old button and nothing else answers. Lift every finger when leaving and coming back.
func _release_touches() -> void:
	var away := Vector2(-1000, -1000)
	for i in 5:
		var t := InputEventScreenTouch.new()
		t.index = i
		t.pressed = false
		t.position = away
		Input.parse_input_event(t)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = false
	mb.position = away
	mb.global_position = away
	Input.parse_input_event(mb)
