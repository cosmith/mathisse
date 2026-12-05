class_name Backup
## Save of everything the app keeps (profiles, progress and optionally the play log) to move it
## to another device: between the web version and this app, both ways.
## Format (same as the web version): "MATHISSE1:" + base64 of the gzipped JSON
##   {kind: "mathisse-sauvegarde", v: 1, at, full, keys: {localStorage key: text}}

const PREFIX := "mathisse:"
const LOG := "mathisse:log:"
const BACKUPS := "mathisse:backup:"
const KIND := "mathisse-sauvegarde"
const TAG := "MATHISSE1:"


static func _collect(with_log: bool) -> Dictionary:
	var keys := {}
	for k in KV.keys():
		if not k.begins_with(PREFIX) or k.begins_with(BACKUPS):
			continue
		if not with_log and k.begins_with(LOG):
			continue
		keys[k] = KV.get_text(k)
	return {"kind": KIND, "v": 1, "at": Time.get_datetime_string_from_system(true) + "Z", "full": with_log, "keys": keys}


static func make_code(with_log: bool) -> String:
	Store.save_now()
	var raw := JSON.stringify(_collect(with_log)).to_utf8_buffer()
	return TAG + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP))


## Reads a save (compressed code, or the older plain JSON). Returns {} if the text is not one,
## else {names, full, keys}.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "").replace("\t", "")
	var json := ""
	if t.begins_with(TAG):
		var bytes := Marshalls.base64_to_raw(t.substr(TAG.length()))
		if bytes.is_empty():
			return {}
		var out := bytes.decompress_dynamic(64 * 1024 * 1024, FileAccess.COMPRESSION_GZIP)
		if out.is_empty():
			return {}
		json = out.get_string_from_utf8()
	else:
		json = text.strip_edges()
	var b = JSON.parse_string(json)
	if not (b is Dictionary) or b.get("kind") != KIND or not (b.get("keys") is Dictionary) or not b.keys.has("mathisse:v1"):
		return {}
	var main = JSON.parse_string(str(b.keys["mathisse:v1"]))
	if not (main is Dictionary):
		return {}
	var names: Array = []
	for p in main.get("profiles", []):
		names.append(str(p.get("name", "?")))
	var keys := {}
	var has_log := false
	for k in b.keys:
		if k.begins_with(PREFIX) and not k.begins_with(BACKUPS) and b.keys[k] is String:
			keys[k] = b.keys[k]
			if k.begins_with(LOG):
				has_log = true
	return {"names": names, "full": bool(b.get("full", has_log)), "keys": keys}


## Replaces the data on this device with the save. The current data is kept aside first.
## A save without the play log leaves this device's log alone.
static func restore(b: Dictionary) -> void:
	Store.save_now()
	var old := JSON.stringify(_collect(false))
	for k in KV.keys():
		if not k.begins_with(PREFIX) or k.begins_with(BACKUPS):
			continue
		if not b.full and k.begins_with(LOG):
			continue
		KV.remove(k)
	for k in b.keys:
		KV.set_text(k, b.keys[k])
	KV.set_text(BACKUPS + "before-import", old)
	Store.reload()
