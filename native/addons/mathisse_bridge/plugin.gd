@tool
extends EditorPlugin
## Adds the Android part of the app (android_plugin/, built into bin/mathisse-bridge.aar) to
## Android exports.

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = MathisseBridgeExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class MathisseBridgeExport extends EditorExportPlugin:
	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["res://addons/mathisse_bridge/bin/mathisse-bridge.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["androidx.core:core:1.13.1"])

	func _get_name() -> String:
		return "MathisseBridge"
