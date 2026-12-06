class_name Screen
extends Control
## Base of every screen: a Control for the interface, plus an optional 3D stage behind it.

var main: Main
var args: Dictionary = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


## Touch scrolling everywhere: inside a list, cards, panels and pictures let a drag through to
## the ScrollContainer (Godot's panels stop the touch by default, so dragging on them did
## nothing). Buttons already pass drags on; text fields keep theirs.
func _on_node_added(n: Node) -> void:
	if not (n is Control) or not is_ancestor_of(n):
		return
	var c := n as Control
	if c.mouse_filter != Control.MOUSE_FILTER_STOP or c is BaseButton or c is LineEdit or c is TextEdit or c is ScrollContainer or c is Range:
		return
	var p := c.get_parent()
	while p != null and p != self:
		if p is ScrollContainer:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		p = p.get_parent()


## Builds the interface (called once, after main and args are set).
func build() -> void:
	pass


## The 3D scene behind the interface, or null.
func make_stage() -> Node3D:
	return null


## Android back gesture. Default: nothing.
func on_back() -> void:
	pass


func music() -> String:
	return "menu"


func profile() -> Dictionary:
	return Store.current()


## Safe area (notches, rounded corners, navigation bar) in UI units.
func safe_margins() -> Dictionary:
	return main.safe_margins() if main else {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}


## A column filling the screen inside the safe area, with some padding.
func page(pad := 28, sep := 20) -> VBoxContainer:
	var sm := safe_margins()
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", pad + int(sm.left))
	m.add_theme_constant_override("margin_right", pad + int(sm.right))
	m.add_theme_constant_override("margin_top", pad + int(sm.top))
	m.add_theme_constant_override("margin_bottom", pad + int(sm.bottom))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var v := UI.vbox(sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	return v


## Standard top bar: back button on the left, things on the right.
func top_bar(back_text := "Retour", right: Control = null) -> HBoxContainer:
	var bar := UI.hbox(12)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if back_text != "":
		var b := CandyButton.ghost(back_text, "arrow_back", 26)
		b.padding = Vector2(22, 12)
		b.pressed.connect(on_back)
		bar.add_child(b)
	bar.add_child(UI.spacer())
	if right:
		bar.add_child(right)
	return bar


## Short message floating near the top.
func toast(text: String, color := UI.INK) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.pill_style(Color(1, 1, 1, 0.95)))
	var l := UI.label(text, 30, color, 700)
	pc.add_child(l)
	add_child(pc)
	pc.top_level = false
	await get_tree().process_frame
	if not is_instance_valid(pc):
		return
	pc.position = Vector2((size.x - pc.size.x) / 2, safe_margins().top + 150)
	pc.pivot_offset = pc.size / 2
	pc.scale = Vector2(0.6, 0.6)
	var tw := pc.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "scale", Vector2.ONE, 0.35)
	tw.tween_interval(1.6)
	tw.tween_property(pc, "modulate:a", 0.0, 0.35)
	tw.tween_callback(pc.queue_free)
