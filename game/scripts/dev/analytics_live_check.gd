extends SceneTree

## Alat (nije smoke — smoke-all ga ne pokreće): jedan pravi `day` događaj na Aptabase s ključem
## iz analytics.gd, da se prije builda provjeri ključ, region i HTTPS iz Godota. Događaj ima
## isDebug = true (editor binarni je debug), pa je u dashboardu samo u Debug prikazu.
##   bash mmrun.sh <slot> headless analytics_live_check.gd
## Ispis: HTTP kod i „analytics_live_check OK" kad server primi događaj (2xx).

const STATE := "user://analytics_live_check.json"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var an := get_root().get_node("Analytics")
	var gs := get_root().get_node("GameState")
	var key := str(an.get("APP_KEY"))
	var host := AnalyticsEvents.host_for_key(key)
	if host.is_empty():
		push_error("analytics_live_check: APP_KEY is empty or not A-EU / A-US")
		quit(1)
		return
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STATE))
	var act: ActivityLog = gs.get("activity")
	act.reset()
	act.start(str(gs.call("today_key")), int(Time.get_unix_time_from_system()), 0)
	var result := {}
	an.call("start_for_test", key, host, STATE)
	(an.get_node("AnalyticsHttp") as HTTPRequest).request_completed.connect(
		func(r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
			result["r"] = r
			result["code"] = code
			result["body"] = body.get_string_from_utf8().left(300))
	var end := Time.get_ticks_msec() + 30000
	while result.is_empty() and Time.get_ticks_msec() < end:
		await process_frame
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STATE))
	if result.is_empty():
		push_error("analytics_live_check: no answer from %s in 30 s" % host)
		quit(1)
		return
	print("analytics_live_check: %s result %d HTTP %d %s" % [host, int(result.r), int(result.code), result.body])
	var ok := AnalyticsEvents.classify(int(result.r), int(result.code)) == "ok"
	if ok:
		print("analytics_live_check OK")
	quit(0 if ok else 1)
