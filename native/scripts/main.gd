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
	var start := "boot"
	var args := {}
	var shot := ""
	var wait := 2.0
	# Development options (after "--" on the command line): --screen=home --profile=0
	# --args={"ops":["mul"]} --shot=out.png --wait=3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="):
			start = a.substr(9)
		elif a.begins_with("--profile="):
			Store.current_id = Store.profiles()[int(a.substr(10))].id
		elif a.begins_with("--args="):
			args = JSON.parse_string(a.substr(7))
		elif a.begins_with("--theme="):
			Store.data.theme = a.substr(8)
		elif a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--wait="):
			wait = float(a.substr(7))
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


func go(name: String, args := {}, instant := false) -> void:
	if _busy:
		return
	_busy = true
	if not instant:
		fade.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween()
		tw.tween_property(fade, "modulate:a", 1.0, 0.16)
		await tw.finished
	if screen:
		screen.queue_free()
		screen = null
	for c in stage_root.get_children():
		c.queue_free()
	await get_tree().process_frame
	var s: Screen = SCREENS[name].new()
	s.main = self
	s.args = args
	s.name = name.capitalize()
	screen = s
	screen_name = name
	ui_root.add_child(s)
	var st := s.make_stage()
	if st:
		stage_root.add_child(st)
	s.build()
	Sfx.music(s.music())
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw2 := create_tween()
	tw2.tween_property(fade, "modulate:a", 0.0, 0.28 if not instant else 0.5)
	_busy = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen and not _busy:
			screen.on_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Store.save_now()
		get_tree().quit()
