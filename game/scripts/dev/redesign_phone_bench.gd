extends Control

## Dev (krug 5, 2026-12-28): mjerenje redizajna NA TELEFONU. Ista jezgra kao laptop bench
## (redesign_bench_runner.gd): prazan ekran, osnovica Home / Shop / Journal (pravi hub), 5 efekata
## redizajna i prvo otvaranje Merge Hinta (MM_HINT_COLD=1, svaka varijanta u svom procesu).
## Glavna je samo u APK-u preseta „Android Phone Perf" (command_line/extra_args, paket
## com.mergemeadow.game.perf — pravu igru na telefonu ne dira). U AAB-u je nema: scripts/dev/* je
## izuzet u presetu „Android Release AAB".
##
## Pokreće je scripts/phone-perf-run.ps1: upiše user://phone_perf/config.json, pokrene paket, čeka
## user://phone_perf/out/<tag>.done i povuče CSV / JSON. Isto ide i u logcat (redovi „RB …",
## „SUM …", „RB_JSON …", „PHONE PERF START/DONE …").
## config.json: {"tag": "01_empty+list+popup+base", "env": {"MM_ONLY": "empty,list", "MM_REPS": "3",
##   "MM_ART_DIR": "user://phone_perf/art", …}} — vrijednost koja počinje s user:// postaje apsolutna.
## Bez configa (provjera na desktopu) važi env procesa, izlaz u user://phone_perf/out/desk.*:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     res://scripts/dev/redesign_phone_bench.tscn
##
## Za vrijeme mjerenja ekran je samo boja (bez teksta): korijenski viewport mora biti prazan kao na
## laptopu (bench broji draw pozive svih viewporta). Ljubičasto = mjeri, zeleno = gotovo, crveno =
## greške skripti / motora. Ekran ostaje upaljen; telefon ne dirati dok ne pozeleni.

const RUNNER := preload("res://scripts/dev/redesign_bench_runner.gd")
const DIR := "user://phone_perf/"
const CONFIG := DIR + "config.json"
const COLOR_WAIT := Color(0.16, 0.12, 0.22)
const COLOR_RUN := Color(0.30, 0.20, 0.42)
const COLOR_OK := Color(0.16, 0.42, 0.22)
const COLOR_FAIL := Color(0.52, 0.14, 0.14)

var _tag := "desk"
var _done_path := ""
var _analytics_note := ""

@onready var _status: Label = $Status


func _ready() -> void:
	DisplayServer.screen_set_keep_on(true)
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, true)
	_quiet_analytics()
	_apply_config()
	RenderingServer.set_default_clear_color(COLOR_WAIT)
	_status.text = "Merge Meadow — mjerenje redizajna\n%s\n%s / %s\n\nTelefon ne dirati dok ekran ne pozeleni." % [
		_tag, OS.get_model_name(), RenderingServer.get_video_adapter_name()]
	call_deferred("_go")


## Mjerni APK ima feature `phone_perf`, pa autoload Analytics ni ne počne (review N-08,
## AnalyticsEvents.should_enable). Ako je ipak uključen (paket bez preseta „Android Phone Perf"),
## dev scena ga gasi i to piše u START red: sesija je možda već otišla na ključ igre.
func _quiet_analytics() -> void:
	_analytics_note = "isključena (phone_perf)" if OS.has_feature("phone_perf") else "isključena"
	var an := get_node_or_null("/root/Analytics")
	if an == null or not an.has_method("is_enabled") or not bool(an.call("is_enabled")):
		return
	push_warning("phone bench: analitika je bila uključena (nema feature phone_perf) — gasim je")
	_analytics_note = "BILA UKLJUČENA, ugašena"
	if "_enabled" in an:
		an.set("_enabled", false)


func _apply_config() -> void:
	var env := {}
	if FileAccess.file_exists(CONFIG):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		if parsed is Dictionary:
			_tag = str((parsed as Dictionary).get("tag", _tag))
			var e: Variant = (parsed as Dictionary).get("env", {})
			if e is Dictionary:
				env = e
		else:
			push_warning("phone bench: config.json nije ispravan JSON — radim bez njega")
	for k in env:
		var v := str(env[k])
		if v.begins_with("user://"):
			v = ProjectSettings.globalize_path(v)
		OS.set_environment(str(k), v)
	var out_dir := ProjectSettings.globalize_path(DIR + "out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if OS.get_environment("MM_OUT").is_empty():
		OS.set_environment("MM_OUT", out_dir.path_join(_tag + ".csv"))
	if OS.get_environment("MM_JSON").is_empty():
		OS.set_environment("MM_JSON", out_dir.path_join(_tag + ".json"))
	_done_path = out_dir.path_join(_tag + ".done")
	if FileAccess.file_exists(_done_path):
		DirAccess.remove_absolute(_done_path)


func _go() -> void:
	# Prvi frejm s tekstom, pa prazan ekran za mjerenje.
	await get_tree().process_frame
	await get_tree().process_frame
	_status.visible = false
	RenderingServer.set_default_clear_color(COLOR_RUN)
	print("PHONE PERF START %s | %s | %s | %s | analitika %s" % [_tag, OS.get_model_name(),
		RenderingServer.get_video_adapter_name(), OS.get_environment("MM_ONLY"), _analytics_note])
	var runner: RefCounted = RUNNER.new(get_tree())
	var code: int = await runner.call("run")
	var f := FileAccess.open(_done_path, FileAccess.WRITE)
	if f != null:
		f.store_string("%d\n" % code)
		f.close()
	print("PHONE PERF DONE %s exit %d" % [_tag, code])
	RenderingServer.set_default_clear_color(COLOR_OK if code == 0 else COLOR_FAIL)
	_status.text = "%s\n%s" % [_tag, "gotovo" if code == 0 else "gotovo, s greškama (logcat: RB ERR)"]
	_status.visible = true
	await get_tree().create_timer(1.0).timeout
	DisplayServer.screen_set_keep_on(false)
	get_tree().quit(code)
