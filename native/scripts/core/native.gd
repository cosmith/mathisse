extends Node
## Device services (autoload "Native"): the Android plugin (addons/mathisse_bridge), clipboard,
## sharing, vibration, and getting the data back from the old web-based app.

signal legacy_done(found: bool)

const MIGRATED := "mathisse-native:migrated"

var _bridge: Object = null


func _ready() -> void:
	if Engine.has_singleton("MathisseBridge"):
		_bridge = Engine.get_singleton("MathisseBridge")
		_bridge.connect("legacy_storage", _on_legacy)


func is_android() -> bool:
	return OS.get_name() == "Android"


## True when this device has never saved anything in the new app.
func first_run() -> bool:
	return not KV.has(Store.KEY)


## Reads the data of the previous (web-based) app, if any, into KV. Emits legacy_done.
## overwrite: replace the current data (asked from the parents' page); otherwise only on a
## first run.
var _overwrite := false
func import_legacy(overwrite := false) -> void:
	_overwrite = overwrite
	if _bridge == null:
		legacy_done.emit.call_deferred(false)
		return
	_bridge.call("readLegacyStorage")


func _on_legacy(value: String) -> void:
	var found := false
	var inner = JSON.parse_string(value) if value != "" else null
	if inner is String and not inner.begins_with("error:"):
		var keys = JSON.parse_string(inner)
		if keys is Dictionary and keys.has(Store.KEY):
			if _overwrite or first_run():
				var b := {"names": [], "full": true, "keys": keys}
				Backup.restore(b)
				found = true
	KV.set_text(MIGRATED, Clock.day_key())
	legacy_done.emit(found)


func share_text(title: String, file_name: String, text: String) -> bool:
	if _bridge:
		return bool(_bridge.call("shareText", title, file_name, text))
	return false


func can_share() -> bool:
	return _bridge != null


func copy(text: String) -> void:
	DisplayServer.clipboard_set(text)


func paste() -> String:
	return DisplayServer.clipboard_get()


func buzz(ms := 40) -> void:
	if is_android():
		Input.vibrate_handheld(ms, 0.5)
