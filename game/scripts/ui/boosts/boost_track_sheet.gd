class_name BoostTrackSheet
extends ShopSheet

## U3b · sheet pregleda jednog traka (Auto Merge, Magnet, Twin Seeds, Loot Boost) — JEDAN za sva 4
## traka i isti kod iz Shop › Boosters i iz Home › Boosts (shop-boosters/spec.md § 2, § 2b, § 2c;
## plan-ugradnje § 6.6b). Na ShopSheet (U0a): veo, ulaz / izlaz, povlačenje, X, Esc / Back.
## Raspored odozgo (px igre, kao kit): ručka · zaglavlje 140 (ikona 124, naslov 64, opis 38) ·
## pozornica 984 × 880 (niži ekran: do 600, dno ostaje) · nivoi 1–4 (156) · „Preview: …" ·
## dugme 140 (BoostBuyButton, DVA tapa — odluka 15) · sitni red (autowrap, 2 reda).
## Kupovina: iste GameState.try_upgrade_* kao Home (nivo je isti svuda), `upgrade` + haptika 25,
## „−N" ispod coin chipa, „✓ Lv N" 0,6 s, pa pregled prelazi na sljedeći nivo.
## Fali: tres + `ui_denied` (dugme), pa BoostMissingRoute → Camp (nikad Shop).
## Pregled je TIH (B1 A). Pozornice se pripremaju unaprijed (`prewarm_step`, ≤ 2,5 ms po pozivu);
## petlja svira samo dok je sheet otvoren do kraja.

signal bought(track: String, level: int)

const GRAB_TOP := 54.0
const HEAD_H_KIT := 140.0
const STAGE_GAP := 26.0
const LVL_GAP_TOP := 30.0
const SAY_GAP := 22.0
const SAY_H := 44.0
const BUY_GAP := 30.0
const FINE_GAP := 22.0
const FINE_H := 82.0
const BOTTOM := 56.0
## Najmanje veoa iznad sheeta (tap na veo zatvara).
const TOP_VEIL := 120.0
const STAGE_SCRIPTS := {
	"automerge": "res://scripts/ui/boosts/boost_stage_automerge.gd",
	"magnet": "res://scripts/ui/boosts/boost_stage_magnet.gd",
	"twin": "res://scripts/ui/boosts/boost_stage_twin.gd",
	"loot": "res://scripts/ui/boosts/boost_stage_loot.gd",
}
const META_KEY := "boost_track_sheet"

## Odakle je pregled otvoren (UiBoosts.FROM_SHOP / FROM_HOME) — red ispod dugmeta.
var from: String = UiBoosts.FROM_SHOP
var track: String = ""
## Nivo koji pozornica pokazuje (čip nivoa).
var selected: int = 1
## Domaćin zatvara i svoj dio kad put u Camp zatvori pregled (Home: Boosts sheet ispod).
var on_route_close: Callable

var _season: String = ""
var _stages: Dictionary = {}
var _prep_order: Array[String] = []
var _stage_host: Control
var _stage_shadow: Control
var _head_box: Control
var _title: Label
var _desc: Label
var _chips: Array[_LevelChip] = []
var _say: RichTextLabel
var _buy: BoostBuyButton
var _fine: Label
var _confirm_token: int = 0
var _stage_h: float = UiBoosts.STAGE.y


## Jedan sheet po domaćinu (Shop školjka ili Home): prvi poziv ga napravi i doda, ostali ga nađu.
static func for_host(host: Node, p_from: String) -> BoostTrackSheet:
	if host == null:
		return null
	if host.has_meta(META_KEY):
		var found := host.get_meta(META_KEY) as BoostTrackSheet
		if found != null and is_instance_valid(found):
			return found
	var s := BoostTrackSheet.new()
	s.from = p_from
	if host.has_method("add_sheet"):
		host.call("add_sheet", s)
	else:
		host.add_child(s)
	host.set_meta(META_KEY, s)
	return s


## ShopSheet._init gradi veo, panel i body — GDScript ga NE zove sam kad dijete ima _init (super()).
func _init() -> void:
	super()
	name = "BoostTrackSheet"
	panel_fill = UiShopV2.PAGE
	_build()


func _ready() -> void:
	if _title == null:
		_build()
	super()
	opened.connect(_on_opened)
	closing.connect(_on_closing)
	closed.connect(_on_closing)
	_fit_height()
	_layout()
	panel.position.y = size.y


# --- gradnja (unaprijed; pozornice kroz prewarm_step) ---


func _build() -> void:
	_head_box = _HeadIcon.new()
	_head_box.name = "BoostIcon"
	body.add_child(_head_box)
	_title = _label("Title", 900, UiBoosts.TITLE_PX, UiShopV2.INK)
	body.add_child(_title)
	_desc = _label("Desc", 800, UiBoosts.DESC_PX, UiShopV2.INK_SUB)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_desc)
	_stage_shadow = _Shadow.new()
	_stage_shadow.name = "StageShadow"
	body.add_child(_stage_shadow)
	_stage_host = Control.new()
	_stage_host.name = "StageHost"
	_stage_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_stage_host)
	for i in UiCamp.UP_LEVELS:
		var chip := _LevelChip.new()
		chip.name = "Level%d" % (i + 1)
		chip.level = i + 1
		chip.sheet = self
		chip.action_on_release = true
		chip.clicked.connect(select_level.bind(i + 1))
		body.add_child(chip)
		_chips.append(chip)
	_say = RichTextLabel.new()
	_say.name = "PreviewSay"
	_say.bbcode_enabled = true
	_say.fit_content = true
	_say.scroll_active = false
	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.add_theme_font_override("normal_font", UiStage.font(800, UiBoosts.SAY_PX, 1.2))
	_say.add_theme_font_override("bold_font", UiStage.font(900, UiBoosts.SAY_PX, 1.2))
	_say.add_theme_font_size_override("normal_font_size", UiBoosts.SAY_PX)
	_say.add_theme_font_size_override("bold_font_size", UiBoosts.SAY_PX)
	_say.add_theme_color_override("default_color", UiShopV2.INK_SUB)
	body.add_child(_say)
	_buy = BoostBuyButton.new()
	_buy.name = "BuyButton"
	_buy.face_h = UiBoosts.BUY_H
	_buy.font_px = 56.0
	_buy.action_on_release = true
	_buy.owned_label = "Max"
	_buy.clicked.connect(_on_buy)
	_buy.short_tapped.connect(_on_short)
	body.add_child(_buy)
	_fine = _label("Fine", 800, UiBoosts.FINE_PX, UiShopV2.INK_SUB)
	_fine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fine.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fine.max_lines_visible = UiBoosts.FINE_LINES
	body.add_child(_fine)


func _label(n: String, weight: int, px: int, color: Color) -> Label:
	var l := Label.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UiStage.font(weight, px, 1.2))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


## Puna visina (pozornica 880) — kit.
static func full_height(stage_h: float = UiBoosts.STAGE.y) -> float:
	return GRAB_TOP + HEAD_H_KIT + STAGE_GAP + stage_h + LVL_GAP_TOP + UiBoosts.LVL_H + SAY_GAP + SAY_H \
		+ BUY_GAP + UiBoosts.BUY_H + FINE_GAP + FINE_H + BOTTOM


## Visina sheeta po roditelju: puna kad stane, inače se pozornica smanji (do 600), dno ostaje.
func _fit_height() -> void:
	var avail := size.y - TOP_VEIL if size.y > 1.0 else full_height()
	var cut := maxf(0.0, full_height() - avail)
	_stage_h = clampf(UiBoosts.STAGE.y - cut, UiBoosts.STAGE_MIN_H, UiBoosts.STAGE.y)
	sheet_h = full_height(_stage_h)
	_layout_body()


func _layout_body() -> void:
	if _title == null:
		return
	var w := size.x if size.x > 1.0 else 1080.0
	var pad := UiBoosts.SHEET_PAD_X
	# body počinje na HEAD_H (120) panela; kit mjeri od vrha panela.
	var y0 := -HEAD_H
	var head_y := y0 + GRAB_TOP
	_head_box.position = Vector2(pad, head_y + (HEAD_H_KIT - UiBoosts.HEAD_ICON) * 0.5)
	_head_box.size = Vector2(UiBoosts.HEAD_ICON, UiBoosts.HEAD_ICON)
	var tx := pad + UiBoosts.HEAD_ICON + 28.0
	var tw := w - tx - 120.0 - pad * 0.5
	var title_h := float(UiBoosts.TITLE_PX) * 1.2
	var desc_h := float(UiBoosts.DESC_PX) * 1.2 * (2.0 if UiHomeV3.text_w(800, UiBoosts.DESC_PX, _desc.text) > tw else 1.0)
	var block := title_h + 8.0 + desc_h
	var ty := head_y + (HEAD_H_KIT - block) * 0.5
	_title.position = Vector2(tx, ty)
	_title.size = Vector2(tw, title_h)
	_desc.position = Vector2(tx, ty + title_h + 8.0)
	_desc.size = Vector2(tw, desc_h)
	var sy := head_y + HEAD_H_KIT + STAGE_GAP
	var sx := (w - UiBoosts.STAGE.x) * 0.5
	_stage_host.position = Vector2(sx, sy)
	_stage_host.size = Vector2(UiBoosts.STAGE.x, _stage_h)
	_stage_shadow.position = Vector2(sx, sy + float(UiBoosts.STAGE_SHADOW_Y))
	_stage_shadow.size = Vector2(UiBoosts.STAGE.x, _stage_h)
	for t in _stages:
		(_stages[t] as BoostStage).set_view_height(_stage_h)
	var ly := sy + _stage_h + LVL_GAP_TOP
	var cw := (UiBoosts.STAGE.x - UiBoosts.LVL_GAP * float(UiCamp.UP_LEVELS - 1)) / float(UiCamp.UP_LEVELS)
	for i in _chips.size():
		_chips[i].position = Vector2(sx + float(i) * (cw + UiBoosts.LVL_GAP), ly)
		_chips[i].size = Vector2(cw, UiBoosts.LVL_H)
	var say_y := ly + UiBoosts.LVL_H + SAY_GAP
	_say.position = Vector2(sx, say_y)
	_say.size = Vector2(UiBoosts.STAGE.x, SAY_H)
	var by := say_y + SAY_H + BUY_GAP
	_buy.face_w = UiBoosts.STAGE.x
	_buy.position = Vector2(sx, by)
	_buy.size = _buy.custom_minimum_size
	_fine.position = Vector2(sx, by + UiBoosts.BUY_H + FINE_GAP)
	_fine.size = Vector2(UiBoosts.STAGE.x, FINE_H)


## _notification je višenivojski (ShopSheet svoj dio radi sam).
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _title != null:
		var before := sheet_h
		_fit_height()
		if not is_equal_approx(before, sheet_h):
			_layout()
			if is_open() and not is_closing():
				panel.position.y = open_y()


# --- pozornice ---


## Skripta pozornice traka. Hladni load() skripte pozornice je kompajliranje (debug: 35–750 ms) —
## priprema je zato traži u pozadini (load_threaded_request) i vraća null dok nije gotova;
## `wait` = sad (tap otvara pregled prije kraja pripreme: tada se čeka, kao i prije).
static func stage_script(p_track: String, wait: bool = false) -> Script:
	var path := str(STAGE_SCRIPTS.get(p_track, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if ResourceLoader.has_cached(path):
		return load(path) as Script
	var st := ResourceLoader.load_threaded_get_status(path)
	if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		if wait:
			return load(path) as Script
		if ResourceLoader.load_threaded_request(path) != OK:
			return load(path) as Script
		return null
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS and not wait:
		return null
	# LOADED (ili čekanje na tap): preuzmi rezultat; FAILED → običan load kao rezerva.
	var res := ResourceLoader.load_threaded_get(path) as Script
	return res if res != null else load(path) as Script


## Pozornica traka (napravi je ako je nema; priprema ide kroz prewarm_step / open_track).
## `wait` = false: dok se skripta učitava u pozadini vraća null (prewarm_step pokuša idući frejm).
func get_stage(p_track: String, wait: bool = true) -> BoostStage:
	if _stages.has(p_track):
		return _stages[p_track] as BoostStage
	var script := stage_script(p_track, wait)
	if script == null:
		return null
	var stage := script.new() as BoostStage
	if stage == null:
		return null
	stage.name = "Stage_%s" % p_track
	stage.track = p_track
	stage.visible = false
	(stage.overlay as BoostStage._Overlay).mask_bg = UiShopV2.PAGE
	_stage_host.add_child(stage)
	stage.set_view_height(_stage_h)
	_stages[p_track] = stage
	return stage


func current_stage() -> BoostStage:
	return _stages.get(track) as BoostStage


## Jedan komad pripreme pozornica (≤ ~2,5 ms): prvo `first` (trak koji će se vjerovatno otvoriti),
## pa ostali redom UPGRADE_TRACKS. true = sve 4 spremne. Zove ga domaćin dok je otvoren tab
## Boosters u Shopu ili Boosts sheet na Homeu (kuka huba / kartica).
func prewarm_step(first: String = "") -> bool:
	if _prep_order.is_empty():
		if not first.is_empty():
			_prep_order.append(first)
		for t in GameState.UPGRADE_TRACKS:
			if not _prep_order.has(t):
				_prep_order.append(t)
	var season := GameState.upgrade_sheet_season_id()
	for t in _prep_order:
		if not _stages.has(t) and stage_script(t) == null and _stage_loading(t):
			return false
		var stage := get_stage(t, false)
		if stage == null:
			continue
		if not season.is_empty():
			stage.set_season(season)
		if not stage.is_prepared():
			stage.prepare_tick()
			return false
	return true


## true dok se skripta pozornice još učitava u pozadini (prewarm čeka idući frejm).
static func _stage_loading(p_track: String) -> bool:
	var path := str(STAGE_SCRIPTS.get(p_track, ""))
	return not path.is_empty() and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


func is_prewarmed() -> bool:
	for t in GameState.UPGRADE_TRACKS:
		var stage := get_stage(t)
		if stage != null and not stage.is_prepared():
			return false
	return true


# --- otvaranje ---


## Otvori pregled traka (tap na karticu). Sezona = upgrade_sheet_season_id(); odabran je sljedeći
## nivo (na max nivou Lv 4).
func open_track(p_track: String, animated: bool = true) -> void:
	track = p_track
	_season = GameState.upgrade_sheet_season_id()
	var level := GameState.get_upgrade_level(track, _season)
	selected = clampi(level + 1, 1, UiCamp.UP_LEVELS)
	_title.text = UiBoosts.track_name(track)
	_desc.text = str(UiBoosts.DESC.get(track, ""))
	_head_box.set_meta("track", track)
	_head_box.queue_redraw()
	for t in _stages:
		var other := _stages[t] as BoostStage
		other.stop()
		other.visible = false
	var stage := get_stage(track)
	if stage != null:
		stage.set_season(_season)
		if not stage.is_prepared():
			stage.prepare_all()
		stage.visible = true
		stage.set_level(selected)
	_cancel_confirm()
	refresh()
	_layout_body()
	var host := get_parent()
	if host != null and host.has_method("open_sheet"):
		host.call("open_sheet", self, animated)
	else:
		open(animated)


func _on_opened() -> void:
	var stage := current_stage()
	if stage != null and visible:
		stage.play()


func _on_closing() -> void:
	_cancel_confirm()
	for t in _stages:
		(_stages[t] as BoostStage).stop()


## Tap na čip nivoa: `ui_tap` (HubPressable), pregled kreće ispočetka na tom nivou.
func select_level(lv: int) -> void:
	selected = clampi(lv, 1, UiCamp.UP_LEVELS)
	var stage := current_stage()
	if stage != null:
		stage.set_level(selected)
		if is_open() and not is_closing() and not stage.is_playing():
			stage.play()
	refresh()


# --- stanje ---


func season_id() -> String:
	return _season


func owned_level() -> int:
	return GameState.get_upgrade_level(track, _season)


func refresh() -> void:
	if track.is_empty():
		return
	var level := owned_level()
	for chip in _chips:
		chip.queue_redraw()
	_say.text = _say_bbcode(level)
	_fine.text = UiBoosts.fine_text(track, _season, from)
	var keep_confirm := _buy.state == UiShopV2.COINS_CONFIRM
	if level >= UiCamp.UP_LEVELS:
		_buy.configure(UiShopV2.MAX_STATE, "", "Max", false)
		return
	_buy.set_price(GameState.upgrade_flower_type(_season, level), UiCamp.upgrade_flower_cost(level),
		GameState.spendable_upgrade_flowers(_season, level), UiCamp.upgrade_coin_cost(level))
	var can := GameState.upgrade_button_state(track, _season) == UiCamp.UP_CAN
	var st := UiShopV2.COINS_SHORT_STATE
	if can:
		st = UiShopV2.COINS_CONFIRM if keep_confirm else UiShopV2.COINS_BUY_FLOWERS
	_buy.configure(st, "", "Max", not keep_confirm)


func _say_bbcode(level: int) -> String:
	var plain := UiBoosts.preview_say(track, selected, level)
	var now := UiBoosts.now_text(track, level)
	var head := plain.substr(0, plain.length() - now.length())
	return "[center]%s[color=#%s][b]%s[/b][/color][/center]" % [head, UiShopV2.INK.to_html(false), now]


## Tekst reda „Preview: …" bez oznaka (testovi).
func say_text() -> String:
	return UiBoosts.preview_say(track, selected, owned_level())


func fine_text() -> String:
	return _fine.text


func title_text() -> String:
	return _title.text


func buy_button() -> BoostBuyButton:
	return _buy


func level_chip(lv: int) -> Control:
	return _chips[lv - 1] if lv >= 1 and lv <= _chips.size() else null


# --- kupovina (dva tapa) ---


func _on_buy() -> void:
	match _buy.state:
		UiShopV2.COINS_BUY_FLOWERS:
			_buy.configure(UiShopV2.COINS_CONFIRM, "", "Max")
			_confirm_token += 1
			var token := _confirm_token
			await get_tree().create_timer(UiShopV2.T_CONFIRM_TIMEOUT).timeout
			if token == _confirm_token and is_instance_valid(_buy) and _buy.state == UiShopV2.COINS_CONFIRM:
				_buy.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max")
		UiShopV2.COINS_CONFIRM:
			_confirm_token += 1
			buy_now()


## Kupi sljedeći nivo (drugi tap). true = kupljeno.
func buy_now() -> bool:
	var level := owned_level()
	var coins := UiCamp.upgrade_coin_cost(level) if level < UiCamp.UP_LEVELS else 0
	if not UiBoosts.try_buy(track):
		_buy.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max", false)
		refresh()
		return false
	var new_level := owned_level()
	BoostTrackSheet.play_bought_feedback(self, coins)
	# Potvrda je potrošena: sljedeći nivo kreće od cijene (ne od potvrde), „✓ Lv N" 0,6 s preko nje.
	_buy.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max", false)
	selected = clampi(new_level + 1, 1, UiCamp.UP_LEVELS)
	var stage := current_stage()
	if stage != null:
		stage.set_level(selected)
	refresh()
	_buy.play_bought(new_level)
	bought.emit(track, new_level)
	return true


## Kupljen nivo (P13, za sva 4 traka i sva mjesta osim Home cijene): `upgrade` + haptika 25 i „−N"
## ispod coin chipa (kao kupovina u Shopu).
static func play_bought_feedback(node: Node, coins: int) -> void:
	Sfx.play("upgrade")
	Sfx.haptic(25)
	if node == null or not node.is_inside_tree():
		return
	node.get_tree().call_group("meta_hub", "refresh_top_bar")
	if coins > 0:
		node.get_tree().call_group("meta_hub", "show_coin_spend_pop", coins)


func _cancel_confirm() -> void:
	_confirm_token += 1
	if _buy != null and _buy.state == UiShopV2.COINS_CONFIRM:
		_buy.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max", false)


## Fali (dugme se već treslo i pustilo `ui_denied`): Camp poslije tresa, sheet nestane bez zvuka.
func _on_short() -> void:
	var shake := UiShopV2.T_SHAKE if UiMotion.fx() else 0.0
	BoostMissingRoute.start(self, track, shake, func() -> bool: return is_open() and not is_closing(), _route_close)


func _route_close() -> void:
	close(false)
	if on_route_close.is_valid():
		on_route_close.call()


## Zaglavlje: ikona boosta (isti crtež kao Home kartica, UpgradeCard.draw_boost_icon) u pločici 124.
class _HeadIcon:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var t := str(get_meta("track", ""))
		if t.is_empty():
			return
		draw_style_box(UiShopV2.box(UiShopV2.SHADOW_CARD, UiBoosts.HEAD_ICON_RADIUS), Rect2(Vector2(0.0, 6.0), size))
		UpgradeCard.draw_boost_icon(self, t, Rect2(Vector2.ZERO, size), 6)


## Sjena pozornice (10 px, kao kartica).
class _Shadow:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(UiShopV2.box(UiShopV2.SHADOW_CARD, UiBoosts.STAGE_RADIUS), Rect2(Vector2.ZERO, size))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


## Čip nivoa (kit `.lvl`): kupljen = mint s ✓, sljedeći = isprekidana ivica + „Next", odabran = prsten.
class _LevelChip:
	extends HubPressable

	var level: int = 1
	var sheet: BoostTrackSheet

	func _apply_state() -> void:
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func is_owned() -> bool:
		return sheet != null and level <= sheet.owned_level()

	func is_next() -> bool:
		return sheet != null and level == sheet.owned_level() + 1

	func is_selected() -> bool:
		return sheet != null and level == sheet.selected

	func _draw() -> void:
		if sheet == null or sheet.track.is_empty():
			return
		var down := 3.0 if is_pressing() else 0.0
		var r := Rect2(Vector2(0.0, down), size)
		var own := is_owned()
		if is_selected():
			draw_style_box(UiShopV2.box(UiShopV2.INK, UiBoosts.LVL_RADIUS + 12), r.grow(12.0))
			draw_style_box(UiShopV2.box(UiShopV2.DISC, UiBoosts.LVL_RADIUS + 6), r.grow(6.0))
		var fill := UiBoosts.OWNED if own else UiShopV2.DISC
		if own:
			draw_style_box(UiShopV2.box(fill, UiBoosts.LVL_RADIUS, 6), r)
		elif is_next():
			draw_style_box(UiShopV2.box(fill, UiBoosts.LVL_RADIUS), r)
			_dashed(r.grow(-2.0), UiBoosts.LVL_RADIUS - 2.0)
		else:
			var sb := UiShopV2.box(fill, UiBoosts.LVL_RADIUS, 3)
			sb.border_color = Color(UiShopV2.INK, 0.4)
			draw_style_box(sb, r)
		var num := "Lv %d" % level
		var small := UiBoosts.chip_small(sheet.track, level)
		var nh := float(UiBoosts.LVL_NUM_PX)
		var sh := float(UiBoosts.LVL_SMALL_PX)
		var top := r.position.y + (r.size.y - (nh + 4.0 + sh)) * 0.5
		var nw := UiHomeV3.text_w(900, nh, num)
		UiHomeV3.draw_text(self, 900, nh, num, Vector2(r.get_center().x - nw * 0.5, top), UiShopV2.INK)
		var sw := UiHomeV3.text_w(800, sh, small)
		UiHomeV3.draw_text(self, 800, sh, small, Vector2(r.get_center().x - sw * 0.5, top + nh + 4.0),
			UiShopV2.INK if own else UiShopV2.INK_SUB)
		if own:
			var c := Vector2(r.end.x - UiBoosts.LVL_CHECK_D * 0.5 + 10.0, r.position.y + UiBoosts.LVL_CHECK_D * 0.5 - 14.0)
			draw_circle(c, UiBoosts.LVL_CHECK_D * 0.5, UiShopV2.INK)
			var pts := PackedVector2Array([c + Vector2(-10, 1), c + Vector2(-3, 8), c + Vector2(11, -7)])
			draw_polyline(pts, UiShopV2.DISC, 5.0, true)
		elif is_next():
			var pw := UiHomeV3.text_w(900, UiBoosts.LVL_NEXT_PX, UiBoosts.S_NEXT) + 32.0
			var pr := Rect2(Vector2(r.get_center().x - pw * 0.5, r.position.y - 22.0), Vector2(pw, UiBoosts.LVL_NEXT_H))
			draw_style_box(UiShopV2.box(UiBoosts.NEXT_PILL, int(UiBoosts.LVL_NEXT_H * 0.5), 4), pr)
			UiHomeV3.draw_text(self, 900, UiBoosts.LVL_NEXT_PX, UiBoosts.S_NEXT,
				Vector2(pr.position.x + 16.0, pr.position.y + (UiBoosts.LVL_NEXT_H - UiBoosts.LVL_NEXT_PX) * 0.5 - 1.0), UiShopV2.INK)

	## Isprekidana ivica 4 px (kit `border: 4px dashed`): crtice po zaobljenom pravougaoniku.
	func _dashed(r: Rect2, radius: float) -> void:
		var pts := PackedVector2Array()
		var steps := 6
		var corners := [
			[Vector2(r.end.x - radius, r.position.y + radius), -PI * 0.5],
			[Vector2(r.end.x - radius, r.end.y - radius), 0.0],
			[Vector2(r.position.x + radius, r.end.y - radius), PI * 0.5],
			[Vector2(r.position.x + radius, r.position.y + radius), PI],
		]
		for c in corners:
			for i in steps + 1:
				var a := float(c[1]) + PI * 0.5 * float(i) / float(steps)
				pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * radius)
		pts.append(pts[0])
		var dash := 16.0
		var gap := 10.0
		var on := true
		var left := dash
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg := a.distance_to(b)
			var pos := 0.0
			while pos < seg:
				var step := minf(left, seg - pos)
				var p0 := a.lerp(b, pos / seg)
				var p1 := a.lerp(b, (pos + step) / seg)
				if on:
					draw_line(p0, p1, UiShopV2.INK, 4.0, true)
				pos += step
				left -= step
				if left <= 0.001:
					on = not on
					left = dash if on else gap
