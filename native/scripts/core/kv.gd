class_name KV
## Key/value storage on the device, shaped like the web version's localStorage: the same keys
## ("mathisse:v1", "mathisse:log:index", ...) holding the same JSON text. That way a save code
## from the web version restores here as is, and a save made here opens in the web version.
##
## Each key is a file in user://kv/. Writes go to a temporary file first and are then renamed,
## so that a crash or a dead battery in the middle of a write never leaves a half-written save.

const DIR := "user://kv/"

static var _cache: Dictionary = {}
static var _loaded := false


static func _file(key: String) -> String:
	return DIR + key.uri_encode() + ".txt"


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	DirAccess.make_dir_recursive_absolute(DIR)
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f in d.get_files():
		if not f.ends_with(".txt"):
			continue
		var key := f.trim_suffix(".txt").uri_decode()
		var fa := FileAccess.open(DIR + f, FileAccess.READ)
		if fa:
			_cache[key] = fa.get_as_text()
			fa.close()


static func keys() -> Array:
	_ensure()
	return _cache.keys()


static func has(key: String) -> bool:
	_ensure()
	return _cache.has(key)


static func get_text(key: String, fallback := "") -> String:
	_ensure()
	return _cache.get(key, fallback)


static func set_text(key: String, value: String) -> bool:
	_ensure()
	_cache[key] = value
	var path := _file(key)
	var tmp := path + ".tmp"
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	if fa == null:
		return false
	fa.store_string(value)
	fa.flush()
	fa.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


static func remove(key: String) -> void:
	_ensure()
	_cache.erase(key)
	var path := _file(key)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func get_json(key: String, fallback = null):
	var raw := get_text(key)
	if raw == "":
		return fallback
	var v = JSON.parse_string(raw)
	return fallback if v == null else v


static func set_json(key: String, value) -> bool:
	return set_text(key, JSON.stringify(value))
