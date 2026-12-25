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
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Stanje, ne vrijeme (#115): rok za kraj brojanja (gornja granica za spor laptop, ne trajanje).
const COUNT_DONE_SEC := 5.0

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


func _counting() -> bool:
	return bool((_hub.call("coin_count_state") as Dictionary)["counting"])


## Stanje, ne vrijeme (#115): jedan ručni korak tweena brojanja odmah poslije okidača (bez frejma
## između) — broj „između" se vidi i kad jedan dug frejm (pod opterećenjem 60–380 ms) preskoči
## cijelo brojanje (0,25–0,6 s).
func _step_count(sec: float) -> void:
	var tw: Tween = _hub.get("_coin_tween")
	if tw != null and tw.is_valid():
		tw.custom_step(sec)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 480)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_fail("hub never loaded")
		_finish()
		return
	await _frames(2)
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
	# Stanje, ne vrijeme (#115): poskok ikone traje 0,08 + 0,12 s — jedan dug frejm ga cijelog
	# preskoči, pa se tween ikone odvrti ručno (custom_step po 10 ms) odmah poslije okidača i mjeri
	# vrh. Brojanje dobije jedan ručni korak od 50 ms (broj „između" se vidi i na sporom frejmu).
	var icon_peak := 1.0
	var icon_tw: Tween = _hub.get("_coin_icon_tween")
	if icon_tw != null and icon_tw.is_valid():
		for _s in 100:
			var more := icon_tw.custom_step(0.01)
			icon_peak = maxf(icon_peak, icon.scale.x)
			if not more:
				break
	_step_count(0.05)
	var seen_mid := _shown() > 480 and _shown() < 980
	var prev := 480
	if _shown() < prev:
		_fail("count went down %d → %d" % [prev, _shown()])
	prev = maxi(prev, _shown())
	# Stanje, ne vrijeme (#115): svaki frejm dok brojanje ne stane (rok 5 s), ne fiksnih 0,9 s; još
	# 4 frejma poslije kraja (raspored čipa za zadnji broj stiže frejm kasnije).
	var t0 := Time.get_ticks_msec()
	var after_done := 0
	while SmokeWait.since(t0) < int(COUNT_DONE_SEC * 1000.0):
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
		if not _counting():
			after_done += 1
			if after_done > 4:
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
	# Stanje, ne vrijeme (#115): tajmer od 0,1 s na dugom frejmu okine prije prvog koraka tweena
	# (novi cilj tada nije „usred brojanja"); ručni korak od 0,1 s je uvijek usred.
	_step_count(0.1)
	var mid := _shown()
	_set_wallet(2500)
	prev = mid
	# Stanje, ne vrijeme (#115): svaki frejm dok brojanje ne stane (rok 5 s), ne fiksnih 0,9 s.
	t0 = Time.get_ticks_msec()
	while SmokeWait.since(t0) < int(COUNT_DONE_SEC * 1000.0):
		await process_frame
		if _shown() < prev:
			_fail("retarget mid-count went back %d → %d" % [prev, _shown()])
			break
		prev = _shown()
		if not _counting():
			break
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
	# Stanje, ne vrijeme (#115): plus jedan ručni korak od 50 ms odmah (broj „između" i na sporom
	# frejmu), pa svaki frejm dok brojanje ne stane (rok 5 s).
	_step_count(0.05)
	var mid_seen := _shown() > 2100 and _shown() < 2600
	var t6 := Time.get_ticks_msec()
	while SmokeWait.since(t6) < int(COUNT_DONE_SEC * 1000.0):
		await process_frame
		if _shown() > 2100 and _shown() < 2600:
			mid_seen = true
		if not _counting():
			break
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
