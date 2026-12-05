class_name Logo
extends Control
## The "Mathisse" title: big round letters with a thick outline, gently bouncing.

var size_px := 110
var _t := 0.0
var _labels: Array[Label] = []


func _ready() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	var word := "Mathisse"
	var cols := [Color("#ff5d8f"), Color("#ffb703"), Color("#3aa8ff"), Color("#39c46a"), Color("#a35cff"), Color("#ff7a45"), Color("#3aa8ff"), Color("#ff5d8f")]
	for i in word.length():
		var l := UI.label(word[i], size_px, Color.WHITE, 700, true)
		l.label_settings.outline_size = size_px / 6
		l.label_settings.outline_color = cols[i]
		l.label_settings.shadow_color = Color(0.05, 0.1, 0.3, 0.35)
		l.label_settings.shadow_offset = Vector2(0, 8)
		l.label_settings.shadow_size = 4
		h.add_child(l)
		_labels.append(l)
	add_child(h)
	custom_minimum_size = h.get_combined_minimum_size()
	h.resized.connect(func(): custom_minimum_size = h.get_combined_minimum_size())


func _process(delta: float) -> void:
	_t += delta
	for i in _labels.size():
		_labels[i].position.y = sin(_t * 2.5 - i * 0.55) * 6.0
