extends SceneTree

## Build 21 (10d): „No ad now" više nije mrtvo dugme.
##   reklama nije stigla → „No ad · Retry" (aktivno, staje u dugme) → tap traži ponovo (loading) →
##   neuspjeh nazad na „No ad · Retry"; reklama stigne unaprijed (AdManager.rewarded_ready) →
##   „Double" / „Revive"; Revive isto; dupliranje koje igra odbije → mrtvo „No ad now" (off).
## Pokretanje: godot --headless --path game -s res://scripts/dev/loot_ad_retry_smoke.gd

var _backup := ""
var _failed := false
var _gs: Node
var _ads: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("loot_ad_retry_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("loot_ad_retry_smoke FAILED")
		quit(1)
		return
	print("loot_ad_retry_smoke OK")
	quit(0)


func _check_button(btn: Variant, kind: String, label: String, what: String) -> void:
	if str(btn.kind) != kind or str(btn.label) != label:
		_fail("%s: want %s '%s', got %s '%s'" % [what, kind, label, str(btn.kind), str(btn.label)])
	if kind != "disabled" and bool(btn.disabled):
		_fail("%s: button should take taps" % what)
	var need := float(btn.call("content_width")) + 2.0 * 24.0
	if need > float(btn.size.x):
		_fail("%s: '%s' does not fit (%.0f px needed, %.0f px wide)" % [what, label, need, float(btn.size.x)])


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_ads = root.get_node("AdManager")
	_gs.set("tutorial_complete", true)
	_gs.set("run_is_endless", false)
	# Pad s plijenom: i Double i Revive su na ekranu.
	_gs.call("finish_run", {"clover": 3}, 40, true, 50.0, 0)
	change_scene_to_file("res://scenes/ui/loot_screen.tscn")
	await _frames(12)
	var loot := current_scene
	var dbl = loot.get("double_button")
	var rev = loot.get("revive_button")
	if not bool(loot.call("shows_revive")):
		_fail("a failed level run should offer Revive (test setup)")

	# 1 · reklama nije stigla → živo dugme.
	_ads.emit_signal("rewarded_failed", "double_loot", "no_fill")
	await _frames(2)
	_check_button(dbl, "secondary", UiPopups.S_AD_RETRY, "double after no fill")
	# 3 · Revive (prije dupliranja — poslije Double se Revive ne nudi): neuspjeh → živo; reklama stigne → „Revive".
	_ads.emit_signal("rewarded_failed", "revive", "timeout")
	await _frames(2)
	_check_button(rev, "secondary", UiPopups.S_AD_RETRY, "revive after timeout")
	_ads.emit_signal("rewarded_ready")
	await _frames(2)
	if str(loot.get("revive_state")) != "ready":
		_fail("an ad that arrives should bring Revive back (state %s)" % str(loot.get("revive_state")))
	_check_button(rev, "ad", UiPopups.S_AD_REVIVE, "revive after ad arrived")

	# 2 · tap traži ponovo (na PC-u stub: 1,2 s „reklame" pa nagrada).
	dbl.emit_signal("clicked")
	await _frames(2)
	if str(loot.get("double_state")) != "loading":
		_fail("tap on No ad · Retry should ask again (state %s)" % str(loot.get("double_state")))
	await create_timer(1.6).timeout
	if str(loot.get("double_state")) != "done":
		_fail("retry that gets an ad should double the loot (state %s)" % str(loot.get("double_state")))

	# 4 · igra odbije dupliranje (nema plijena) → mrtvo „No ad now", ready ga ne vraća.
	loot.set("double_state", "off")
	loot.call("_apply_buttons")
	_ads.emit_signal("rewarded_ready")
	await _frames(2)
	_check_button(dbl, "disabled", UiPopups.S_AD_NONE, "double the game refused")
	_finish()
