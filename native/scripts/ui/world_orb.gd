class_name WorldOrb
extends Button
## Round world button: a glossy orb in the world's colours, with its name below.

var world: Dictionary
var selected := false:
	set(v):
		selected = v
		queue_redraw()
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE * (1.08 if v else 1.0), 0.25)
var _tex: Texture2D


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(118, 150)
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var g := Gradient.new()
	g.set_color(0, world.a.lightened(0.15))
	g.set_color(1, world.b)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.35, 0.3)
	gt.fill_to = Vector2(1.0, 1.0)
	gt.width = 128
	gt.height = 128
	_tex = gt
	Portrait.request("bubble", {"theme": world.id}, 160, func(t):
		_bubble = t
		queue_redraw())
	resized.connect(func(): pivot_offset = size / 2)


var _bubble: Texture2D


func _draw() -> void:
	var d := minf(size.x, 108.0)
	var c := Vector2(size.x / 2, d / 2 + 4)
	if selected:
		draw_circle(c, d / 2 + 7, Color.WHITE)
		draw_circle(c, d / 2 + 4, UI.GREEN)
	draw_circle(c + Vector2(0, 4), d / 2, Color(0, 0, 0.2, 0.2))
	# Orb: textured circle via a polygon with UVs.
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var dir := Vector2(cos(a), sin(a))
		pts.append(c + dir * d / 2)
		uvs.append(Vector2(0.5, 0.5) + dir * 0.5)
	draw_colored_polygon(pts, Color.WHITE, uvs, _tex)
	if _bubble:
		draw_texture_rect(_bubble, Rect2(c - Vector2(d, d) * 0.4, Vector2(d, d) * 0.8), false)
	draw_arc(c, d / 2 - 6, PI * 1.15, PI * 1.55, 12, Color(1, 1, 1, 0.55), 5, true)
	var f := UI.font(700)
	var fs := 22
	var w := f.get_string_size(world.name, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string_outline(f, Vector2((size.x - w) / 2, d + 36), world.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(1, 1, 1, 0.9))
	draw_string(f, Vector2((size.x - w) / 2, d + 36), world.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
