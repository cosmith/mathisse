class_name ProgressPair
extends Control
## Rounded progress bar: "known" in blue, "mastered" in green on top.

var known := 0.0:
	set(v):
		known = v
		queue_redraw()
var mastered := 0.0:
	set(v):
		mastered = v
		queue_redraw()
var track := Color(1, 1, 1, 0.6)
var known_color := Color("#6ec6ff")
var mastered_color := Color("#41d17a")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := size.y / 2
	_bar(Rect2(Vector2.ZERO, size), track)
	if known > 0.001:
		_bar(Rect2(Vector2.ZERO, Vector2(maxf(size.y, size.x * clampf(known, 0, 1)), size.y)), known_color)
	if mastered > 0.001:
		_bar(Rect2(Vector2.ZERO, Vector2(maxf(size.y, size.x * clampf(mastered, 0, 1)), size.y)), mastered_color)


func _bar(r: Rect2, c: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(r.size.y / 2))
	sb.anti_aliasing_size = 1.0
	draw_style_box(sb, r)
	if c.a > 0.9:
		var hi := StyleBoxFlat.new()
		hi.bg_color = Color(1, 1, 1, 0.3)
		hi.set_corner_radius_all(int(r.size.y / 4))
		draw_style_box(hi, Rect2(r.position + Vector2(r.size.y * 0.4, r.size.y * 0.15), Vector2(maxf(0, r.size.x - r.size.y * 0.8), r.size.y * 0.25)))
