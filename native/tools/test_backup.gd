extends SceneTree
## Headless check that gzip codes made by the web app (CompressionStream) read back here and
## the other way round: godot --headless -s tools/test_backup.gd -- <code file>
func _init() -> void:
	var code := FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).strip_edges()
	var bytes := Marshalls.base64_to_raw(code.substr(10))
	var out := bytes.decompress_dynamic(64 * 1024 * 1024, FileAccess.COMPRESSION_GZIP)
	var b = JSON.parse_string(out.get_string_from_utf8())
	print("PARSE ", JSON.parse_string(b.keys["mathisse:v1"]).profiles[0].name)
	var raw := JSON.stringify({"kind": "x", "hello": "été ✓"}).to_utf8_buffer()
	print("MINE " + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP)))
	quit()
