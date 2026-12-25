extends SceneTree

## Build 23 (F4) — coini u headeru se odbroje naviše (docs/06-production/build-23/male-stavke.md § F4):
##  1. otvaranje huba: broj odmah tačan (bez brojanja od 0);
##  2. rast (+500): odmah poslije refresh_top_bar broj je još stari, usred brojanja je između,
##     poslije ≤ 0,6 s tačno novčanik; ikona coina poskoči; čip ne mijenja veličinu;
##  3. novi rast usred brojanja: broj nikad ne ide nazad i završi na novom iznosu;
##  4. potrošnja: broj skoči odmah (isti frejm);
##  5. Reduce motion: rast skoči odmah;
##  6. let nagrade (preview_top_counts) broji isto;
##  7. brojanje koje je stalo (hub van stabla) dovrši se na sljedeći refresh_top_bar.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s scripts/dev/hub_coin_count_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const CountUp := preload("res://scripts/ui/coin_count_up.gd")

var _failed := false
var _backup := ""
var _gs: Node
var _hub: Node
var _label: Label


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("hub_coin_count_smoke: " + msg)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shown() -> int:
	return int(_label.text.replace(",", ""))


func _set_wallet(n: int) -> void:
	_gs.set("wallet_coins", n)
	_hub.call("refresh_top_bar")


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 480)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	_label = _hub.get("coins_label")
	var chip: Control = _hub.get("coin_chip")
	var icon: Control = _hub.get("coin_icon")
	if _label == null or chip == null or icon == null:
		_fail("hub has no coin chip / label / icon")
		_finish()
		return

	# 1 · prvo punjenje bez brojanja.
	if _label.text != "480":
		_fail("hub should open with the wallet shown at once, got '%s'" % _label.text)

	# 2 · rast se odbroji.
	var chip_size := chip.size
	_set_wallet(980)
	if _shown() != 480:
		_fail("right after the gain the old number stays until the count starts, got %d" % _shown())
	if not bool((_hub.call("coin_count_state") as Dictionary)["counting"]):
		_fail("a gain should start counting")
	var seen_mid := false
	var icon_peak := 1.0
	var prev := 480
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int((CountUp.MAX_SEC + 0.3) * 1000.0):
		await process_frame
		var v := _shown()
		if v < prev:
			_fail("count went down %d → %d" % [prev, v])
		prev = v
		if v > 480 and v < 980:
			seen_mid = true
		icon_peak = maxf(icon_peak, icon.scale.x)
		if not chip.size.is_equal_approx(chip_size):
			_fail("coin chip resized while counting (%s → %s)" % [str(chip_size), str(chip.size)])
			break
	if not seen_mid:
		_fail("the header jumped 480 → 980 without counting")
	if _shown() != 980:
		_fail("count should end on the wallet 980, shows %d" % _shown())
	if icon_peak < 1.04:
		_fail("coin icon should pop (1 → 1.08 → 1), peak %.3f" % icon_peak)
	if not icon.scale.is_equal_approx(Vector2.ONE):
		_fail("coin icon should settle back to scale 1, is %s" % str(icon.scale))

	# 3 · novi rast usred brojanja.
	_set_wallet(2000)
	await _wait(0.1)
	var mid := _shown()
	_set_wallet(2500)
	prev = mid
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int((CountUp.MAX_SEC + 0.3) * 1000.0):
		await process_frame
		if _shown() < prev:
			_fail("retarget mid-count went back %d → %d" % [prev, _shown()])
			break
		prev = _shown()
	if _label.text != "2,500":
		_fail("retargeted count should end on 2,500, shows '%s'" % _label.text)

	# 4 · potrošnja skoči.
	_set_wallet(1700)
	if _label.text != "1,700":
		_fail("spending should jump at once, shows '%s'" % _label.text)

	# 5 · Reduce motion skoči.
	_gs.set("reduce_motion", true)
	_set_wallet(2100)
	if _label.text != "2,100":
		_fail("Reduce motion: the gain should jump at once, shows '%s'" % _label.text)
	_gs.set("reduce_motion", false)

	# 6 · let nagrade Level Patha (nagrada je već u novčaniku, brojač je stiže).
	_gs.set("wallet_coins", 2600)
	_hub.call("preview_top_counts", 2600, int(_gs.call("get_garden_crystal_total")))
	# Po frejmu, ne timerom: dug headless frejm okine timer prije prvog koraka tweena.
	var mid_seen := false
	var t6 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t6 < int((CountUp.MAX_SEC + 0.3) * 1000.0):
		await process_frame
		if _shown() > 2100 and _shown() < 2600:
			mid_seen = true
	if not mid_seen:
		_fail("reward flight preview should count too, shows %d" % _shown())
	if _shown() != 2600:
		_fail("reward flight preview should end on 2,600, shows %d" % _shown())

	# 7 · stalo brojanje se dovrši.
	_set_wallet(3000)
	await _frames(2)
	var tw: Tween = _hub.get("_coin_tween")
	if tw != null:
		tw.kill()
	var stuck := _shown()
	_hub.call("refresh_top_bar")
	if _label.text != "3,000":
		_fail("a stalled count (shows %d) should finish on the next refresh, shows '%s'" % [stuck, _label.text])

	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if not _failed:
		print("hub_coin_count_smoke OK")
	quit(1 if _failed else 0)
