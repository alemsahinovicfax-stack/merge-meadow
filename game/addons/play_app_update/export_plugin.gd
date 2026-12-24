@tool
extends EditorPlugin
## Puts the PlayAppUpdate Android plugin (AAR) and Google's app-update library into the
## Android export. Source of the AAR: android-plugins/play_app_update (build.ps1 rebuilds it).
## Game side: scripts/autoload/app_update.gd.

var _export_plugin: PlayAppUpdateExportPlugin


func _enter_tree() -> void:
	_export_plugin = PlayAppUpdateExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null


class PlayAppUpdateExportPlugin extends EditorExportPlugin:
	const PLUGIN_NAME := "PlayAppUpdate"
	## Keep in step with android-plugins/play_app_update/build.gradle (appUpdateVersion).
	const APP_UPDATE_LIBRARY := "com.google.android.play:app-update:2.1.0"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var variant := "debug" if debug else "release"
		return PackedStringArray(["res://addons/play_app_update/bin/%s-%s.aar" % [PLUGIN_NAME, variant]])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([APP_UPDATE_LIBRARY])

	func _get_name() -> String:
		return PLUGIN_NAME
