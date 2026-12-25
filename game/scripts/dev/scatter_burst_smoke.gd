extends SceneTree

## FIX-TEL-8 · ScatterBurst (zajedničko rasipanje nagrade):
##  1. 4 komada → 4 piece_arrived, zadnji ima last = true, bazen se vrati (active_pieces 0).
##  2. Komadi se prvo raspu oko izvora (ne idu odmah gore), pa stignu do čipa.
##  3. Budžet: preko MAX_LIVE se broj smanjuje, nagrada se i dalje javi (bez izgubljenog brojanja).
##  4. Prazna tekstura → odmah javljeno, 0 komada.
##  5. Izvor i čip u različitim CanvasLayerima (čip na layeru 5, burst na 6).

const BURST := preload("res://scripts/visual/scatter_burst.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _failed := false
var _arrived: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("scatter_burst_smoke: %s" % msg)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _on_arrived(tag: Variant, index: int, last: bool) -> void:
	_arrived.append([tag, index, last])


func _lasts() -> int:
	var lasts := 0
	for a in _arrived:
		if bool(a[2]):
			lasts += 1
	return lasts


func _run() -> void:
	await process_frame
	var hud := CanvasLayer.new()
	hud.layer = 5
	root.add_child(hud)
	var chip := Control.new()
	chip.position = Vector2(700, 60)
	chip.size = Vector2(200, 80)
	hud.add_child(chip)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 6
	root.add_child(fx_layer)
	var burst: Node2D = BURST.new()
	fx_layer.add_child(burst)
	burst.call("prewarm", 8)
	burst.connect("piece_arrived", _on_arrived)
	var tex := UiAssets.get_chrome_icon("icon_coin")
	if tex == null:
		_fail("icon_coin tekstura nedostaje")
	var at := Vector2(500, 1500)
	# 1 + 2
	var n := int(burst.call("play", at, tex, 4, chip, 64.0, "coin"))
	if n != 4 and UiMotion.fx():
		_fail("očekivano 4 komada, pušteno %d" % n)
	# Stanje, ne vrijeme (#115): lepeza traje 0,16 s + 0,05 s zastoj, pa jedan dug frejm (pod
	# opterećenjem 60–380 ms) pošalje komade u let prije prvog uzorka. Umjesto „0,12 s pa gledaj":
	# odmah poslije play (bez frejma) svaki tween ovog rasipanja se ručno pomjeri za tačno 0,12 s.
	for t in burst.get("_tweens"):
		var tw := t as Tween
		if tw != null and tw.is_valid() and tw.is_running():
			tw.custom_step(0.12)
	if UiMotion.fx():
		var max_dy := 0.0
		for c in burst.get_children():
			var s := c as Sprite2D
			if s != null and s.visible:
				max_dy = maxf(max_dy, absf(s.position.y - at.y))
				if s.position.y < 600.0:
					_fail("komad je odmah otišao gore (y %.0f) — nema rasipanja" % s.position.y)
		if max_dy < 10.0:
			_fail("komadi se nisu raspršili (max dy %.1f)" % max_dy)
	# Stanje, ne vrijeme (#115): čekaj da svi komadi slete (rok 8 s), ne trajanje + 0,2 s.
	await SmokeWait.until(func() -> bool:
		return _arrived.size() >= n and int(burst.call("active_pieces")) == 0, 8.0)
	if _arrived.size() != n:
		_fail("stiglo %d od %d" % [_arrived.size(), n])
	elif not bool(_arrived[-1][2]):
		_fail("zadnji komad nema last = true")
	if int(burst.call("active_pieces")) != 0:
		_fail("bazen nije vraćen: %d živih" % int(burst.call("active_pieces")))
	# 3 budžet
	_arrived.clear()
	var played := 0
	for i in 10:
		played += int(burst.call("play", at, tex, 6, chip, 64.0, i))
	if int(burst.call("active_pieces")) > BURST.MAX_LIVE:
		_fail("budžet probijen: %d" % int(burst.call("active_pieces")))
	# Stanje, ne vrijeme (#115): čekaj zadnji komad svih 10 poziva (rok 8 s), ne trajanje + 0,3 s.
	await SmokeWait.until(func() -> bool: return _lasts() >= 10, 8.0)
	var lasts := _lasts()
	if lasts != 10:
		_fail("svaki od 10 poziva treba javiti zadnji komad, javljeno %d" % lasts)
	# 4 prazna tekstura
	_arrived.clear()
	if int(burst.call("play", at, null, 3, chip)) != 0 or _arrived.size() != 1:
		_fail("null tekstura treba odmah javiti nagradu")
	print("scatter_burst_smoke: played %d u budžet testu" % played)
	if _failed:
		print("scatter_burst_smoke FAIL")
		quit(1)
	else:
		print("scatter_burst_smoke OK")
		quit(0)
