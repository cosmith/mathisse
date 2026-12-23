extends Node
## The app's data (autoload "Store"): profiles, progress, coins, house, settings.
## Same shape and same storage key as the web version (see KV), so nothing is lost moving
## between the two. Unknown fields are kept as they are.

signal changed

const KEY := "mathisse:v1"
const REV := 2
const THEMES: Array[String] = ["sea", "space", "sky", "volcano", "arctic"]
const COLORS: Array[String] = ["#ff8fab", "#ffb703", "#6ec6ff", "#90be6d", "#c77dff", "#ff6b6b", "#4cc9f0", "#f4a261", "#f15bb5", "#ffd23f", "#2ec4b6", "#a3a3ff", "#b8f2e6", "#5e60ce", "#a1887f", "#f1f3f5"]
const ADULT_AGE := 18
const AGES: Array[int] = [5, 6, 7, 8, 9, 10, 11, 12, 18]
const COINS_PER_STAR := 10

var data: Dictionary = {}
var current_id := ""
## A made-up player used instead of the current one while the scenes are warmed up.
var stand_in := {}
var _save_queued := false


func _ready() -> void:
	load_data()


static func age_label(a: int) -> String:
	if a >= ADULT_AGE:
		return "Adulte"
	if a == 12:
		return "12+"
	return str(a)


static func is_adult(p: Dictionary) -> bool:
	return p.has("age") and p.age != null and int(p.age) >= ADULT_AGE


static func has_age(p: Dictionary) -> bool:
	return p.has("age") and p.age != null


static func new_profile(name: String, color: String, age = null) -> Dictionary:
	var p := {
		"id": _rand_id(),
		"name": name,
		"avatar": {"color": color, "head": null, "face": null},
		"ops": {"add": true, "mul": true, "div": false},
		"cards": {},
		"coins": 0,
		"bricks": 0,
		"owned": [],
		"house": 0,
		"totalCorrect": 0,
		"createdAt": Clock.now_ms(),
	}
	if age != null:
		p.age = age
	return p


static func _rand_id() -> String:
	const A := "abcdefghijklmnopqrstuvwxyz0123456789"
	var s := ""
	for i in 8:
		s += A[randi() % A.length()]
	return s


func _defaults() -> Dictionary:
	return {
		"version": 1,
		"rev": REV,
		"profiles": [new_profile("Sarah", "#ff8fab"), new_profile("Augustin", "#6ec6ff")],
		"muted": false,
		"theme": "sea",
	}


## Copy the saved data aside before changing its shape, so nothing can be lost.
func _backup(name: String, raw: String) -> void:
	var key := "mathisse:backup:" + name
	if not KV.has(key):
		KV.set_text(key, raw)


static func _num(v, fallback := 0.0) -> float:
	if v is float or v is int:
		return float(v)
	return fallback


## Fill in anything missing without touching what is there.
static func normalize(p: Dictionary) -> Dictionary:
	var out := p.duplicate(true)
	var av: Dictionary = {"color": "#ff8fab", "head": null, "face": null}
	if p.get("avatar") is Dictionary:
		av.merge(p.avatar, true)
	out.avatar = av
	if not (p.get("ops") is Dictionary):
		out.ops = {"add": true, "mul": true, "div": false}
	for op in Facts.OPS:
		if not out.ops.has(op):
			out.ops[op] = false
	if not (p.get("cards") is Dictionary):
		out.cards = {}
	out.coins = int(_num(p.get("coins")))
	out.bricks = int(_num(p.get("bricks")))
	out.owned = p.owned if p.get("owned") is Array else []
	out.house = int(_num(p.get("house")))
	out.totalCorrect = int(_num(p.get("totalCorrect")))
	if not out.has("id"):
		out.id = _rand_id()
	if not out.has("name"):
		out.name = "?"
	if out.has("age") and out.age != null:
		out.age = int(out.age)
	return out


func _migrate(d: Dictionary, raw: String) -> Dictionary:
	var rev := int(_num(d.get("rev"), 1))
	var out := d.duplicate(true)
	out.profiles = (d.profiles as Array).map(func(p): return normalize(p))
	if rev < 2:
		# Stars are gone: each one becomes 10 coins.
		_backup("rev1", raw)
		for p in out.profiles:
			var stars := int(_num(p.get("stars")))
			p.erase("stars")
			if stars > 0:
				p.coins += stars * COINS_PER_STAR
				p.starBonus = stars * COINS_PER_STAR
	out.rev = REV
	return out


func load_data() -> void:
	var raw := KV.get_text(KEY)
	if raw != "":
		var d = JSON.parse_string(raw)
		if d is Dictionary and int(_num(d.get("version"))) == 1 and d.get("profiles") is Array:
			var merged := _defaults()
			merged.merge(d, true)
			merged.rev = d.get("rev", 1)
			data = _migrate(merged, raw)
			if not THEMES.has(str(data.get("theme"))):
				data.theme = "sea"
			return
		# Unreadable data is kept aside rather than overwritten.
		_backup("unreadable-%d" % Clock.now_ms(), raw)
	data = _defaults()


## Save now (also called when the app goes to the background).
func save_now() -> void:
	_save_queued = false
	KV.set_text(KEY, JSON.stringify(data))


## Save at the end of this frame; several changes in a row make one write.
func save() -> void:
	changed.emit()
	if _save_queued:
		return
	_save_queued = true
	save_now.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _save_queued or not data.is_empty():
			save_now()


func profiles() -> Array:
	return data.profiles


func profile_by_id(id: String) -> Dictionary:
	for p in data.profiles:
		if p.id == id:
			return p
	return {}


func current() -> Dictionary:
	if not stand_in.is_empty():
		return stand_in
	return profile_by_id(current_id)


func enabled_ops(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for op in Facts.OPS:
		if p.ops.get(op, false):
			out.append(op)
	return out


func is_muted() -> bool:
	return bool(data.get("muted", false))


func set_muted(m: bool) -> void:
	data.muted = m
	save()


func theme() -> String:
	return str(data.get("theme", "sea"))


func set_theme(t: String) -> void:
	data.theme = t
	save()


func add_profile(p: Dictionary) -> void:
	data.profiles.append(p)
	save()


func delete_profile(id: String) -> void:
	data.profiles = data.profiles.filter(func(p): return p.id != id)
	save()


## Replace everything with what was just restored into KV (see Backup).
func reload() -> void:
	load_data()
	current_id = ""
	changed.emit()
