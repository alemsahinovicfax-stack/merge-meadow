@tool
extends EditorPlugin
## Puts the MeadowNotify Android plugin (AAR) and AndroidX WorkManager into the Android export.
## Source of the AAR: android-plugins/meadow_notify (build.ps1 rebuilds it).
## Game side: scripts/autoload/reminders.gd (build 24 · G5).

var _export_plugin: MeadowNotifyExportPlugin


func _enter_tree() -> void:
	_export_plugin = MeadowNotifyExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null


class MeadowNotifyExportPlugin extends EditorExportPlugin:
	const PLUGIN_NAME := "MeadowNotify"
	## Keep in step with android-plugins/meadow_notify/build.gradle (workVersion). 2.7.0 is the
	## WorkManager the AdMob SDK already brings, so the app's dependency graph stays the same.
	const WORK_LIBRARY := "androidx.work:work-runtime:2.7.0"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var variant := "debug" if debug else "release"
		return PackedStringArray(["res://addons/meadow_notify/bin/%s-%s.aar" % [PLUGIN_NAME, variant]])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([WORK_LIBRARY])

	func _get_name() -> String:
		return PLUGIN_NAME
