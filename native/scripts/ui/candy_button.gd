class_name CandyButton
extends Button
## Big, round, glossy button with a thick bottom edge that goes down when pressed, a bouncy
## press animation and a click sound. Text and an optional icon (see UI.ICONS).
##
## The pressed look follows the button's real state (get_draw_mode), so it never stays stuck:
## a drag that turns into a scroll cancels the press without a "button_up" (see BaseButton).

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
var gloss := true
## Smallest touch area: a small button still reacts to a finger landing just around it.
var min_touch := Vector2(88, 88)

var _box: BoxContainer
var _label: Label
var _sub: Label
var _icon: Label
var _base_scale := Vector2.ONE
var _down := false
var _scale_tw: Tween
var _was_disabled := false
var _styled_r := -1


static func make(text: String, col := UI.BLUE, icon := "", size := 34) -> CandyButton:
	var b := CandyButton.new()
	b.label_text = text
	b.color = col
	b.icon_name = icon
	b.font_size = size
	return b


## Ghost style: white button with coloured text.
static func ghost(text: String, icon := "", size := 30) -> CandyButton:
	var b := make(text, Color(1, 1, 1, 0.96), icon, size)
	b.text_color = UI.INK
	b.depth = 7
	return b


func _ready() -> void:
	_user_min = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	# PASS: a drag that starts on a button still reaches the ScrollContainer around it.
	mouse_filter = Control.MOUSE_FILTER_PASS
	_box = VBoxContainer.new() if vertical else HBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 2 if vertical else 12)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		_icon = UI.icon(icon_name, int(font_size * (1.5 if vertical else 1.15)), text_color)
		_box.add_child(_icon)
	var tb := VBoxContainer.new()
	tb.add_theme_constant_override("separation", -4)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	if label_text != "":
		_label = UI.label(label_text, font_size, text_color, 700)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.add_child(_label)
	if subtitle != "":
		_sub = UI.label(subtitle, int(font_size * 0.5), Color(text_color, 0.92), 600)
		_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# A long subtitle never makes the button (and the whole screen) wider.
		_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_fit_sub()
		tb.add_child(_sub)
	if tb.get_child_count():
		_box.add_child(tb)
	else:
		tb.free()
	add_child(_box)
	_apply_styles()
	resized.connect(_layout)
	button_down.connect(_on_down)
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
		_fit_sub()
		_refresh_min()


const SUB_MAX_W := 440.0


func _fit_sub() -> void:
	var ls := _sub.label_settings
	var w := ls.font.get_string_size(_sub.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x + 4.0
	_sub.custom_minimum_size.x = minf(w, SUB_MAX_W)


func set_icon(name: String) -> void:
	icon_name = name
	if _icon:
		_icon.text = UI.icon_char(name)


func set_color(c: Color) -> void:
	color = c
	if is_inside_tree():
		_apply_styles()


## Face colour and text colour together (toggles: selected / not selected).
func set_style(face: Color, text: Color) -> void:
	color = face
	text_color = text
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


func _has_point(p: Vector2) -> bool:
	var grow := ((min_touch - size) / 2.0).max(Vector2.ZERO)
	return Rect2(-grow, size + grow * 2.0).has_point(p)


func _is_down() -> bool:
	return get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] and not disabled


func _layout() -> void:
	if _box == null:
		return
	var pushed := depth * 0.7 if _down else 0.0
	var inner := Vector2(size.x, size.y - depth)
	var ms := _box.get_combined_minimum_size()
	_box.size = ms
	_box.position = Vector2((inner.x - ms.x) / 2, (inner.y - ms.y) / 2 + pushed).round()
	pivot_offset = size / 2
	if _r() != _styled_r:
		_apply_styles()


func _on_down() -> void:
	_set_down(true)


func _set_down(d: bool) -> void:
	if d == _down:
		return
	_down = d
	_layout()
	queue_redraw()
	if _scale_tw:
		_scale_tw.kill()
	_scale_tw = create_tween()
	if d:
		_scale_tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_scale_tw.tween_property(self, "scale", _base_scale * 0.95, 0.05)
	else:
		_scale_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_scale_tw.tween_property(self, "scale", _base_scale, 0.16)


func _process(_delta: float) -> void:
	# The pressed look follows the real state: released, cancelled by a scroll, finger slid off.
	if _down != _is_down():
		_set_down(_is_down())
	if _was_disabled != disabled:
		_was_disabled = disabled
		_apply_text()
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN or what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_VISIBILITY_CHANGED:
		if _down:
			_set_down(false)


func _r() -> int:
	# A real radius: half the height at most. (A huge radius with a thin border and
	# anti-aliasing makes StyleBoxFlat draw stray triangles on some screen sizes.)
	var h := size.y - depth
	if h <= 0:
		return mini(radius, 40)
	return mini(radius, int(h / 2.0))


func _style(face: Color, edge: Color, d: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = face
	s.set_corner_radius_all(_r())
	s.border_color = edge
	# Never thinner than 2: a 1-unit bottom border with anti-aliasing at 1080 px wide
	# collapses StyleBoxFlat's corner maths and draws a band down the whole screen.
	s.border_width_bottom = maxi(2, d)
	s.shadow_color = Color(0.02, 0.08, 0.25, 0.22)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 5)
	s.anti_aliasing_size = 1.2
	s.corner_detail = 12
	return s


func _apply_styles() -> void:
	_styled_r = _r()
	_was_disabled = disabled
	var white := color.v > 0.97 and color.s < 0.05
	var edge := Color("#c5d6e8") if white or color.a < 0.99 else color.darkened(0.3)
	var face := color
	var normal := _style(face, edge, depth)
	var pressed_s := _style(face.darkened(0.05), edge, int(depth * 0.3))
	pressed_s.expand_margin_top = -depth * 0.7
	pressed_s.shadow_size = 3
	pressed_s.shadow_offset = Vector2(0, 2)
	var grey := Color("#dfe5ec")
	var dis := _style(grey, Color("#c3ccd6"), depth)
	dis.shadow_color = Color(0.02, 0.08, 0.25, 0.08)
	add_theme_stylebox_override("normal", normal)
	# Touch screens keep a "hover" after a tap: it looks exactly like normal.
	add_theme_stylebox_override("hover", normal)
	add_theme_stylebox_override("pressed", pressed_s)
	add_theme_stylebox_override("hover_pressed", pressed_s)
	add_theme_stylebox_override("disabled", dis)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_apply_text()
	queue_redraw()


func _apply_text() -> void:
	var tc := Color(UI.INK, 0.42) if disabled else text_color
	var outlined := tc == Color.WHITE
	if _label:
		var ls := _label.label_settings
		ls.font_color = tc
		ls.outline_size = 6 if outlined else 0
		ls.outline_color = color.darkened(0.35)
	if _sub:
		_sub.label_settings.font_color = Color(tc, 0.92)
		_sub.label_settings.outline_size = 4 if outlined else 0
		_sub.label_settings.outline_color = color.darkened(0.35)
	if _icon:
		_icon.label_settings.font_color = tc


func _draw() -> void:
	if disabled:
		return
	# Glossy highlight on the top half.
	var h := (size.y - depth) * 0.42
	var r := minf(_r(), h * 0.3)
	var top := 6.0 + (depth * 0.7 if _down else 0.0)
	var rect := Rect2(Vector2(size.y * 0.25, top), Vector2(size.x - size.y * 0.5, h * 0.5))
	if gloss and rect.size.x > 10 and text_color == Color.WHITE:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.2)
		sb.set_corner_radius_all(int(r))
		sb.anti_aliasing = false
		draw_style_box(sb, rect)
