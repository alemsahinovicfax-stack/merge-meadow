class_name BoostStage
extends Control

## U3b · osnova pozornice pregleda traka (Auto Merge, Magnet, Twin Seeds, Loot Boost), 984 × 880.
## Petlja je ČISTA funkcija vremena: `_render(t)` postavi sve na trenutak t (bez gradnje čvorova),
## pa su petlja, seek, mirne slike (Reduce motion) i vinjeta Shop kartice isti kod.
## Pravila (fps-budzet-godot.md § 9; plan-ugradnje § 6.6b; shop-boosters/spec.md § 2, § 4):
##   · gradnja unaprijed, u komadima ≤ 2,5 ms (`prepare_step() -> bool`) — sheet / kartica ih zove
##     dok je otvoren tab Boosters ili Boosts sheet na Homeu; tap samo pokaže pripremljeno;
##   · `_process` radi samo dok svira (`play()` / `stop()`); sakriven sheet = `stop()`;
##   · Reduce motion: `Timer` 2,4 s, `_process` isključen, jedno postavljanje po smjeni
##     (`still_times()`), bez pretapanja i bez zvuka;
##   · pregled je TIH (B1 A): pozornica ne pušta nijedan Sfx (ni posredno — npr.
##     ArenaSeedChip.play_pour_in pušta `seed_land`, pa se ne koristi);
##   · sadržaj ide u `content` (ispod), oznake i okvir crta `overlay` (iznad).
## Podklasa: loop_sec(), still_times(), vignette_time(), prepare_step(), is_prepared(),
## _level_changed(), _render(t), result().

signal prepared

## prepare_all: najduže čekanje prije odustajanja (ms) — vidi prepare_all.
const PREPARE_ALL_MAX_MS := 10000

## Nivo koji se pregleda (1..4); 0 = osnovno stanje (bez boosta).
var level: int = 1
var track: String = ""
var season_id: String = "country_bloom"
## Mirna pozornica (vinjeta kartice): bez petlje, bez Timera, bez oznake i trake napretka.
var vignette_mode: bool = false

var content: Control
var overlay: Control

var _t: float = 0.0
var _playing: bool = false
var _rm_timer: Timer
var _rm_i: int = 0
var _rm_active: bool = false
var _prepared_sent: bool = false


func _init() -> void:
	name = "BoostStage"
	size = UiBoosts.STAGE
	custom_minimum_size = UiBoosts.STAGE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(false)
	content = Control.new()
	content.name = "StageContent"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = UiBoosts.STAGE
	add_child(content)
	overlay = _Overlay.new()
	overlay.name = "StageOverlay"
	(overlay as _Overlay).stage = self
	overlay.size = UiBoosts.STAGE
	add_child(overlay)


# --- za podklase ---


## Dužina petlje (s) za trenutni `level`.
func loop_sec() -> float:
	return 10.0


## Trenuci mirnih slika za Reduce motion (s, unutar petlje).
func still_times() -> Array[float]:
	return [0.0]


## Trenutak petlje za vinjetu Shop kartice (jedan frejm).
func vignette_time() -> float:
	var stills := still_times()
	return stills[stills.size() - 1] if not stills.is_empty() else 0.0


## Gornji lijevi ugao isječka 980 × 300 vinjete u koordinatama pozornice.
func vignette_offset() -> Vector2:
	return Vector2(2.0, UiBoosts.STAGE.y - UiBoosts.VIGNETTE.y - 2.0)


## Jedan komad pripreme (≤ ~2,5 ms na laptopu); true kad je sve spremno. Prvi poziv smije
## početi gradnju; svaki sljedeći nastavlja. Ne iz threada.
func prepare_step() -> bool:
	return true


func is_prepared() -> bool:
	return true


## `level` se promijenio: preračunaj scenarij (bez novih čvorova ako može).
func _level_changed() -> void:
	pass


## Postavi pozornicu na trenutak `t` petlje (čista funkcija vremena).
func _render(_at: float) -> void:
	pass


## Brojevi scenarija za trenutni nivo (testovi: Magnet {coins}, Twin {pairs, seeds},
## Loot {coins_from, coins, seeds_from, seeds}, Auto Merge {pairs, every}).
func result() -> Dictionary:
	return {}


## Oznaka gore lijevo („Country Bloom · Arena" / „· Run"); prazno = bez oznake.
func label_text() -> String:
	return UiBoosts.stage_label(track, season_id)


## Oznaka „Reduce motion" ide dolje desno (staza: gore je HUD trke).
func rm_chip_bottom() -> bool:
	return false


# --- API (sheet, kartica, testovi) ---


## Niži ekran: pozornica se smanji do UiBoosts.STAGE_MIN_H, a DNO ostaje (Pip i sjemenke se vide) —
## sadržaj se pomjeri gore, oznake i traka prate novu visinu (spec § 2: „smanji do min 600").
func set_view_height(h: float) -> void:
	var view := clampf(h, UiBoosts.STAGE_MIN_H, UiBoosts.STAGE.y)
	size = Vector2(UiBoosts.STAGE.x, view)
	custom_minimum_size = size
	content.position.y = view - UiBoosts.STAGE.y
	overlay.size = size


## Pripremi sve odjednom (testovi, alati; tap prije kraja pripreme) — u igri ide kroz prepare_step po
## frejmu. Osigurač: posao koji pukne (greška skripte) ne smije zamrznuti igru u beskonačnoj petlji.
func prepare_all() -> void:
	var t_end := Time.get_ticks_msec() + PREPARE_ALL_MAX_MS
	while not prepare_step():
		if Time.get_ticks_msec() > t_end:
			push_error("BoostStage %s: prepare_all stopped after %d ms" % [track, PREPARE_ALL_MAX_MS])
			return
	_note_prepared()


## Jedan komad pripreme + signal kad je gotovo.
func prepare_tick() -> bool:
	var done := prepare_step()
	if done:
		_note_prepared()
	return done


func _note_prepared() -> void:
	if _prepared_sent:
		return
	_prepared_sent = true
	_level_changed()
	_render(_t)
	prepared.emit()


func set_level(lv: int) -> void:
	level = clampi(lv, 0, UiCamp.UP_LEVELS)
	_t = 0.0
	_rm_i = 0
	if is_prepared():
		_level_changed()
		_render(_still_or_t())
	overlay.queue_redraw()
	if _playing:
		_restart_rm()


func set_season(id: String) -> void:
	if id.is_empty() or id == season_id:
		return
	season_id = id
	_season_changed()
	overlay.queue_redraw()


## Sezona se promijenila: podklasa označi dijelove za ponovnu pripremu.
func _season_changed() -> void:
	pass


## Pokreni petlju (ili smjenu mirnih slika u Reduce motion). Pozornica mora biti pripremljena.
func play() -> void:
	if vignette_mode:
		return
	_playing = true
	_rm_active = UiMotion.on()
	if _rm_active:
		set_process(false)
		_restart_rm()
		_render(_still_or_t())
	else:
		_stop_rm()
		set_process(true)
	overlay.queue_redraw()


## Zaustavi sve (sheet zatvoren / sakriven): ni _process ni Timer.
func stop() -> void:
	_playing = false
	set_process(false)
	_stop_rm()


func is_playing() -> bool:
	return _playing


## true dok petlja stvarno teče svaki frejm (ne RM).
func is_looping() -> bool:
	return _playing and is_processing()


func is_rm_active() -> bool:
	return _playing and _rm_active


## Postavi na trenutak t (testovi, vinjeta). Ne mijenja da li svira.
func seek(at: float) -> void:
	_t = clampf(at, 0.0, loop_sec())
	_render(_t)
	overlay.queue_redraw()


func time() -> float:
	return _t


func rm_index() -> int:
	return _rm_i


func progress() -> float:
	return clampf(_t / maxf(0.001, loop_sec()), 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var loop := loop_sec()
	if _t >= loop:
		_t = fposmod(_t, loop)
		_loop_wrapped()
	_render(_t)
	(overlay as _Overlay).set_progress(progress())


## Petlja je krenula ispočetka (podklasa može resetovati bazen i sl.).
func _loop_wrapped() -> void:
	pass


# --- Reduce motion ---


func _still_or_t() -> float:
	if not _rm_active:
		return _t
	var stills := still_times()
	if stills.is_empty():
		return _t
	_t = stills[_rm_i % stills.size()]
	return _t


func _restart_rm() -> void:
	if not _rm_active:
		return
	if _rm_timer == null:
		_rm_timer = Timer.new()
		_rm_timer.name = "StillTimer"
		_rm_timer.wait_time = UiBoosts.RM_STEP_SEC
		_rm_timer.one_shot = false
		_rm_timer.timeout.connect(_on_rm_step)
		add_child(_rm_timer)
	_rm_timer.start(UiBoosts.RM_STEP_SEC)


func _stop_rm() -> void:
	if _rm_timer != null:
		_rm_timer.stop()


func _on_rm_step() -> void:
	if not _playing or not _rm_active:
		return
	_rm_i = (_rm_i + 1) % maxi(1, still_times().size())
	_render(_still_or_t())
	(overlay as _Overlay).set_progress(progress())


## Sakrivena pozornica ne svira. Grupa UiMotion.RM_GROUP: Settings javi promjenu Reduce motion
## (on_reduce_motion_changed). _notification je višenivojski — podklasa ga ne mora zvati.
## READY: Godot sam upali _process kad skripta ima _process (set_process(false) iz _init ne važi) —
## pozornica svira samo kroz play(), a vinjeta i pripremljena pozornica u sheetu stoje.
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		add_to_group(UiMotion.RM_GROUP)
	elif what == NOTIFICATION_READY:
		set_process(_playing and not _rm_active and not vignette_mode)
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _playing:
		stop()


## Reduce motion se promijenio dok svira (Settings): nastavi u novom načinu (petlja ↔ mirne slike).
func on_reduce_motion_changed() -> void:
	if _playing:
		play()
	overlay.queue_redraw()


## Oznake (sezona · Arena / Run, Reduce motion), traka napretka i okvir s maskiranim uglovima.
## Crta se jednom; traka napretka je ColorRect (pomjera se scale.x, bez crtanja).
class _Overlay:
	extends Control

	var stage: BoostStage
	var mask_bg: Color = UiShopV2.CREAM
	var _bar: ColorRect
	var _bar_bg: ColorRect

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_bar_bg = ColorRect.new()
		_bar_bg.name = "TickerBg"
		_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar_bg.color = UiBoosts.TICKER_BG
		add_child(_bar_bg)
		_bar = ColorRect.new()
		_bar.name = "Ticker"
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.color = UiBoosts.TICKER_FG
		add_child(_bar)
		_layout_bar()

	func _layout_bar() -> void:
		if _bar == null:
			return
		var y := size.y - UiBoosts.TICKER_H
		_bar_bg.position = Vector2(0.0, y)
		_bar_bg.size = Vector2(size.x, UiBoosts.TICKER_H)
		_bar.position = Vector2(0.0, y)
		_bar.size = Vector2(size.x, UiBoosts.TICKER_H)
		_bar.pivot_offset = Vector2.ZERO
		var on := stage != null and not stage.vignette_mode
		_bar_bg.visible = on
		_bar.visible = on
		set_progress(stage.progress() if stage != null else 0.0)

	func set_progress(p: float) -> void:
		if _bar != null:
			_bar.scale.x = clampf(p, 0.0, 1.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_layout_bar()
			queue_redraw()

	func _draw() -> void:
		# Vinjeta kartice: kartica crta svoj okvir i oznake.
		if stage == null or stage.vignette_mode:
			return
		var label := stage.label_text()
		if not label.is_empty():
			_chip(label, Vector2(UiBoosts.STAGE_CHIP_PAD, UiBoosts.STAGE_CHIP_PAD), false)
		if UiMotion.on():
			var w := _chip_w(UiBoosts.S_RM)
			var y := size.y - UiBoosts.STAGE_CHIP_H - 28.0 if stage.rm_chip_bottom() else UiBoosts.STAGE_CHIP_PAD
			_chip(UiBoosts.S_RM, Vector2(size.x - UiBoosts.STAGE_CHIP_PAD - w, y), true)
		ShopCard.draw_frame_masked(self, Rect2(Vector2.ZERO, size), UiBoosts.STAGE_RADIUS, UiBoosts.STAGE_BORDER, mask_bg)

	func _chip_w(text: String) -> float:
		return UiHomeV3.text_w(900, UiBoosts.STAGE_CHIP_PX, text) + 44.0

	func _chip(text: String, at: Vector2, dark: bool) -> void:
		var w := _chip_w(text)
		var r := Rect2(at, Vector2(w, UiBoosts.STAGE_CHIP_H))
		var fill := UiShopV2.INK if dark else UiBoosts.CHIP_BG
		draw_style_box(UiShopV2.box(fill, int(UiBoosts.STAGE_CHIP_H * 0.5), 4), r)
		var ink := UiShopV2.DISC if dark else UiShopV2.INK
		UiHomeV3.draw_text(self, 900, UiBoosts.STAGE_CHIP_PX, text,
			Vector2(at.x + 22.0, at.y + (UiBoosts.STAGE_CHIP_H - UiBoosts.STAGE_CHIP_PX) * 0.5 - 2.0), ink)
