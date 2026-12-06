@tool
class_name Glyph
extends Control
## Small vector icons drawn in code, crisp at any size: coin, brick, star (on / off), lock.

var kind := "coin":
	set(v):
		kind = v
		queue_redraw()
var on := true:
	set(v):
		on = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size / 2
	match kind:
		"coin":
			_coin(c, s * 0.48)
		"brick":
			_brick(c, s)
		"star":
			_star(c, s * 0.5, on)
		"lock":
			_lock(c, s)
		"gem":
			_gem(c, s * 0.5)


func _coin(c: Vector2, r: float) -> void:
	draw_circle(c + Vector2(0, r * 0.1), r, Color("#c7771a"))
	draw_circle(c, r, Color("#ffcf3f"))
	draw_circle(c, r * 0.78, Color("#f6a823"))
	draw_circle(c - Vector2(0, r * 0.04), r * 0.74, Color("#ffd84a"))
	_star_poly(c + Vector2(0, r * 0.02), r * 0.45, Color("#f39c12"))
	draw_arc(c, r * 0.9, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.75), r * 0.12, true)


func _brick(c: Vector2, s: float) -> void:
	var w := s * 0.92
	var h := s * 0.56
	var r := Rect2(c - Vector2(w, h) / 2, Vector2(w, h))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#e8673a")
	sb.border_color = Color("#a63d1c")
	sb.border_width_bottom = maxi(2, int(s * 0.1))
	sb.set_corner_radius_all(int(s * 0.12))
	sb.anti_aliasing_size = 1.0
	draw_style_box(sb, r)
	var m := Color("#ffb38f")
	var y := r.position.y + h * 0.42
	draw_line(Vector2(r.position.x + s * 0.06, y), Vector2(r.end.x - s * 0.06, y), m, s * 0.05, true)
	draw_line(Vector2(c.x, r.position.y + s * 0.05), Vector2(c.x, y), m, s * 0.05, true)
	draw_line(Vector2(c.x - w * 0.25, y), Vector2(c.x - w * 0.25, r.end.y - s * 0.12), m, s * 0.05, true)
	draw_line(Vector2(c.x + w * 0.25, y), Vector2(c.x + w * 0.25, r.end.y - s * 0.12), m, s * 0.05, true)


func _star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.48
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


func _star_poly(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(_star_points(c, r), col)


func _star(c: Vector2, r: float, lit: bool) -> void:
	if lit:
		_star_poly(c + Vector2(0, r * 0.12), r, Color("#d48806"))
		_star_poly(c, r, Color("#ffcf3f"))
		_star_poly(c - Vector2(r * 0.08, r * 0.1), r * 0.5, Color("#ffe58a"))
	else:
		_star_poly(c, r, Color(0.1, 0.15, 0.3, 0.25))


func _lock(c: Vector2, s: float) -> void:
	var body := Rect2(c + Vector2(-s * 0.3, -s * 0.05), Vector2(s * 0.6, s * 0.45))
	draw_arc(c + Vector2(0, -s * 0.07), s * 0.19, PI, TAU, 16, Color("#8a94a6"), s * 0.09, true)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#ffc233")
	sb.border_color = Color("#d48806")
	sb.border_width_bottom = maxi(2, int(s * 0.06))
	sb.set_corner_radius_all(int(s * 0.08))
	draw_style_box(sb, body)
	draw_circle(body.get_center() - Vector2(0, s * 0.03), s * 0.06, Color("#7a4a00"))


func _gem(c: Vector2, r: float) -> void:
	var col := Color.WHITE
	var top := PackedVector2Array([c + Vector2(-r, -r * 0.25), c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, -r * 0.8), c + Vector2(r, -r * 0.25)])
	var full := PackedVector2Array([c + Vector2(-r, -r * 0.25), c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, -r * 0.8), c + Vector2(r, -r * 0.25), c + Vector2(0, r)])
	draw_colored_polygon(full, col.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.25), c + Vector2(r * 0.55, -r * 0.25), c + Vector2(0, r * 0.85)]), col)
	draw_colored_polygon(top, col.lightened(0.5))
