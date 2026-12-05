class_name CandyButton
extends Button
## Big, round, glossy button with a thick bottom edge that goes down when pressed, a bouncy
## press animation and a click sound. Text and an optional icon (see UI.ICONS).

var color := UI.BLUE
var text_color := Color.WHITE
var label_text := ""
var icon_name := ""
var font_size := 34
var radius := 999
var depth := 9
var padding := Vector2(36, 18)
var subtitle := ""
var vertical := false
var silent := false

var _box: BoxContainer
var _label: Label
var _sub: Label
var _icon: Label
var _base_scale := Vector2.ONE


static func make(text: String, col := UI.BLUE, icon := "", size := 34) -> CandyButton:
	var b := CandyButton.new()
	b.label_text = text
	b.color = col
	b.icon_name = icon
	b.font_size = size
	return b


## Ghost style: white button with coloured text.
static func ghost(text: String, icon := "", size := 30) -> CandyButton:
	var b := make(text, Color(1, 1, 1, 0.95), icon, size)
	b.text_color = UI.INK
	b.depth = 6
	return b


func _ready() -> void:
	_user_min = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_box = VBoxContainer.new() if vertical else HBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 4 if vertical else 12)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		_icon = UI.icon(icon_name, int(font_size * (1.6 if vertical else 1.15)), text_color)
		_box.add_child(_icon)
	var tb := VBoxContainer.new()
	tb.add_theme_constant_override("separation", -4)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	if label_text != "":
		_label = UI.label(label_text, font_size, text_color, 700)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if text_color == Color.WHITE:
			_label.label_settings.outline_size = 6
			_label.label_settings.outline_color = color.darkened(0.35)
		tb.add_child(_label)
	if subtitle != "":
		_sub = UI.label(subtitle, int(font_size * 0.55), Color(text_color, 0.9), 600)
		_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.add_child(_sub)
	if tb.get_child_count():
		_box.add_child(tb)
	else:
		tb.free()
	add_child(_box)
	_apply_styles()
	resized.connect(_layout)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(func(): if not silent: Sfx.tap())
	_refresh_min()
	_box.minimum_size_changed.connect(_refresh_min)
	_layout.call_deferred()


func set_label(t: String) -> void:
	label_text = t
	if _label:
		_label.text = t
		_refresh_min()


func set_subtitle(t: String) -> void:
	subtitle = t
	if _sub:
		_sub.text = t
		_refresh_min()


func set_color(c: Color) -> void:
	color = c
	if is_inside_tree():
		_apply_styles()


## Button computes its own minimum size natively, so the size of the content is applied
## through custom_minimum_size (keeping any larger size set by the screen).
var _user_min := Vector2.ZERO


func _refresh_min() -> void:
	if _box == null:
		return
	var need := _box.get_combined_minimum_size() + padding * 2 + Vector2(0, depth)
	custom_minimum_size = Vector2(maxf(need.x, _user_min.x), maxf(need.y, _user_min.y))


func _layout() -> void:
	if _box == null:
		return
	var pushed := depth * 0.7 if button_pressed or (is_pressed() and action_mode == ACTION_MODE_BUTTON_RELEASE and _down) else 0.0
	var inner := Vector2(size.x, size.y - depth)
	var ms := _box.get_combined_minimum_size()
	_box.size = ms
	_box.position = Vector2((inner.x - ms.x) / 2, (inner.y - ms.y) / 2 + pushed)
	pivot_offset = size / 2


var _down := false


func _on_down() -> void:
	_down = true
	_box.position.y += depth * 0.7
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", _base_scale * 0.96, 0.06)


func _on_up() -> void:
	_down = false
	_layout()
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", _base_scale, 0.25)


func _style(face: Color, edge: Color, d: int, offset: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = face
	s.set_corner_radius_all(radius)
	s.border_color = edge
	s.border_width_bottom = d
	s.expand_margin_top = 0
	s.content_margin_top = offset
	s.shadow_color = Color(0.02, 0.08, 0.25, 0.25)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 6)
	s.anti_aliasing_size = 1.0
	return s


func _apply_styles() -> void:
	var edge := color.darkened(0.28) if color.a > 0.99 else Color("#c9d9ea")
	if color.v > 0.97 and color.s < 0.05:
		edge = Color("#c9d9ea")
	var face := color
	var normal := _style(face, edge, depth, 0)
	var hover := _style(face.lightened(0.06), edge, depth, 0)
	var pressed_s := _style(face.darkened(0.04), edge, int(depth * 0.3), 0)
	pressed_s.expand_margin_top = -depth * 0.7
	pressed_s.shadow_size = 3
	pressed_s.shadow_offset = Vector2(0, 2)
	var dis := _style(Color(face.lerp(Color(0.75, 0.78, 0.82), 0.65), 0.9), edge.lerp(Color(0.6, 0.62, 0.66), 0.6), depth, 0)
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed_s)
	add_theme_stylebox_override("hover_pressed", pressed_s)
	add_theme_stylebox_override("disabled", dis)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Glossy highlight on the top half.
	queue_redraw()


func _draw() -> void:
	if disabled:
		return
	var h := (size.y - depth) * 0.42
	var r := minf(radius, h)
	var top := 6.0 + (depth * 0.7 if _down else 0.0)
	var rect := Rect2(Vector2(size.y * 0.25, top), Vector2(size.x - size.y * 0.5, h * 0.55))
	if rect.size.x > 10:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.22 if text_color == Color.WHITE else 0.0)
		sb.set_corner_radius_all(int(r))
		draw_style_box(sb, rect)
