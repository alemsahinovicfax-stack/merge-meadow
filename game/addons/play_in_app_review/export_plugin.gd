@tool
extends EditorPlugin
## Puts the PlayInAppReview Android plugin (AAR) and Google's review library into the Android
## export. Source of the AAR: android-plugins/play_in_app_review (build.ps1 rebuilds it).
## Game side: scripts/autoload/in_app_review.gd.

var _export_plugin: PlayInAppReviewExportPlugin


func _enter_tree() -> void:
	_export_plugin = PlayInAppReviewExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null


class PlayInAppReviewExportPlugin extends EditorExportPlugin:
	const PLUGIN_NAME := "PlayInAppReview"
	## Keep in step with android-plugins/play_in_app_review/build.gradle (reviewVersion).
	const REVIEW_LIBRARY := "com.google.android.play:review:2.0.2"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var variant := "debug" if debug else "release"
		return PackedStringArray(["res://addons/play_in_app_review/bin/%s-%s.aar" % [PLUGIN_NAME, variant]])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([REVIEW_LIBRARY])

	func _get_name() -> String:
		return PLUGIN_NAME
