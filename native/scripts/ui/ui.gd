class_name UI
## Look and feel of the interface: fonts, colours, icons and small builders used by every screen.

const INK := Color("#22324a")
const WHITE := Color.WHITE
const BLUE := Color("#3aa8ff")
const GREEN := Color("#39c46a")
const ORANGE := Color("#ff9a2e")
const PINK := Color("#ff5d8f")
const PURPLE := Color("#8b5cf6")
const RED := Color("#ff5a5a")
const GOLD := Color("#ffc233")
const CREAM := Color("#fff8ec")

const ICONS := {
	"home": 0xe88a,
	"arrow_back": 0xe5c4,
	"settings": 0xe8b8,
	"add": 0xe145,
	"pause": 0xe034,
	"play_arrow": 0xe037,
	"volume_up": 0xe050,
	"volume_off": 0xe04f,
	"map": 0xe55b,
	"house": 0xea44,
	"storefront": 0xea12,
	"family_restroom": 0xf1a2,
	"lock": 0xe88d,
	"star": 0xe838,
	"check": 0xe5ca,
	"close": 0xe14c,
	"delete": 0xe872,
	"backspace": 0xe14a,
	"content_copy": 0xe14d,
	"content_paste": 0xe14f,
	"share": 0xe80d,
	"download": 0xe171,
	"swap_horiz": 0xe8d4,
	"casino": 0xeb40,
	"refresh": 0xe5d5,
	"construction": 0xea3c,
	"pets": 0xe91d,
	"face": 0xe87c,
	"swords": 0xf889,
	"featured_seasonal_and_gifts": 0xef91,
	"flutter_dash": 0xe00b,
	"palette": 0xe3b7,
	"school": 0xe80c,
	"timer": 0xe425,
	"bedtime": 0xe1f9,
	"celebration": 0xea65,
	"person": 0xe7fd,
	"hourglass_top": 0xea5b,
	"bolt": 0xea0b,
	"redeem": 0xe8b1,
	"check_circle": 0xe86c,
	"undo": 0xe166,
	"upload": 0xe2c6,
	"trophy": 0xe71a,
	"rotate_right": 0xe41a,
	"touch_app": 0xe913,
	"info": 0xe88e,
	"sync": 0xe627,
	"history_edu": 0xea3e,
	"replay": 0xe042,
	"waving_hand": 0xe766,
	"lock_open": 0xe898,
	"favorite": 0xe87d,
}

static var _fonts := {}
static var _icon_font: FontFile


static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		_fonts[weight] = load("res://assets/fonts/fredoka-latin-%d-normal.woff2" % weight)
	return _fonts[weight]


static func icon_font() -> Font:
	if _icon_font == null:
		_icon_font = load("res://assets/fonts/icons.ttf")
	return _icon_font


static func icon_char(name: String) -> String:
	return String.chr(ICONS.get(name, 0x3f))


## The app-wide theme: fonts, panels, scroll bars, text fields.
static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(600)
	t.default_font_size = 30
	t.set_color("font_color", "Label", INK)
	var le := StyleBoxFlat.new()
	le.bg_color = Color(1, 1, 1, 0.95)
	le.set_corner_radius_all(26)
	le.border_color = Color("#cfe3f5")
	le.set_border_width_all(4)
	le.content_margin_left = 24
	le.content_margin_right = 24
	le.content_margin_top = 14
	le.content_margin_bottom = 14
	t.set_stylebox("normal", "LineEdit", le)
	var lf := le.duplicate()
	lf.border_color = BLUE
	t.set_stylebox("focus", "LineEdit", lf)
	t.set_stylebox("normal", "TextEdit", le)
	t.set_stylebox("focus", "TextEdit", lf)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_color", "TextEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.4))
	t.set_color("caret_color", "LineEdit", BLUE)
	t.set_font_size("font_size", "LineEdit", 36)
	t.set_font_size("font_size", "TextEdit", 22)
	var empty := StyleBoxEmpty.new()
	t.set_stylebox("panel", "ScrollContainer", empty)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(1, 1, 1, 0.5)
	grab.set_corner_radius_all(6)
	grab.content_margin_left = 6
	grab.content_margin_right = 6
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", empty)
	t.set_stylebox("scroll", "HScrollBar", empty)
	t.set_stylebox("grabber", "HScrollBar", empty)
	return t


## Rounded card. glass: translucent white over the 3D scene.
static func card_style(glass := false, radius := 40, color := Color(1, 1, 1, 0.96)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.78) if glass else color
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.05, 0.12, 0.3, 0.22)
	s.shadow_size = 24
	s.shadow_offset = Vector2(0, 10)
	s.border_color = Color(1, 1, 1, 0.9)
	s.set_border_width_all(3 if glass else 0)
	s.set_content_margin_all(32)
	s.anti_aliasing_size = 1.2
	return s


static func card(glass := false, radius := 40) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", card_style(glass, radius))
	return p


static func pill_style(color := Color(1, 1, 1, 0.85)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(999)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0.1, 0.3, 0.18)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s


## Text label. outline: white text with a dark outline and shadow, for text over the 3D scene.
static func label(text: String, size := 30, color := INK, weight := 600, outline := false) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = font(weight)
	ls.font_size = size
	ls.font_color = color
	if outline:
		ls.outline_size = maxi(6, size / 5)
		ls.outline_color = Color("#1d2b4f")
		ls.shadow_size = 1
		ls.shadow_color = Color(0, 0, 0.15, 0.35)
		ls.shadow_offset = Vector2(0, size / 10.0)
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func para(text: String, size := 26, color := Color(INK, 0.75)) -> Label:
	var l := label(text, size, color, 500)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100
	return l


static func icon(name: String, size := 40, color := INK) -> Label:
	var l := Label.new()
	l.text = icon_char(name)
	var ls := LabelSettings.new()
	ls.font = icon_font()
	ls.font_size = size
	ls.font_color = color
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func hbox(sep := 16, children: Array = []) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	for c in children:
		b.add_child(c)
	return b


static func vbox(sep := 16, children: Array = []) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	for c in children:
		b.add_child(c)
	return b


static func margin(child: Control, l := 0, t := 0, r := 0, b := 0) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(child)
	return m


static func spacer(h := true) -> Control:
	var c := Control.new()
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func center(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.add_child(child)
	return c


## Coins / bricks counter pill.
static func currency(p: Dictionary, bricks := true) -> HBoxContainer:
	var row := hbox(10)
	row.add_child(_counter("coin", p.coins))
	if bricks:
		row.add_child(_counter("brick", p.bricks))
	return row


static func _counter(kind: String, value: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", pill_style())
	var h := hbox(8)
	var g := Glyph.new()
	g.kind = kind
	g.custom_minimum_size = Vector2(40, 40)
	h.add_child(g)
	var l := label(str(value), 30, INK, 700)
	l.name = "Value"
	h.add_child(l)
	pc.add_child(h)
	pc.name = kind
	return pc


## Progress bar with two layers (known / mastered).
static func bar(known: float, mastered: float, height := 18, track := Color(1, 1, 1, 0.6)) -> Control:
	var b := ProgressPair.new()
	b.known = known
	b.mastered = mastered
	b.track = track
	b.custom_minimum_size = Vector2(60, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## Full-screen dimmed layer with a card in the middle (pause, confirmations...).
static func overlay(content: Control, dim := 0.45) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.06, 0.16, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(content)
	root.add_child(cc)
	return root


## Pops a control in (scale + fade).
static func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size / 2
	c.modulate.a = 0.0
	c.scale = Vector2(0.85, 0.85)
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.25).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.45).set_delay(delay)
	c.resized.connect(func(): c.pivot_offset = c.size / 2, CONNECT_ONE_SHOT)
