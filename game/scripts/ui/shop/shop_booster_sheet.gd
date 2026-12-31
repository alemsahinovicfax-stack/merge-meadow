class_name ShopBoosterSheet
extends ShopSheet

## Shop › Boosters · sheet s pregledom Merge Hinta (U3a; spec shop-boosters § 2). Na ShopSheet
## (U0a): od dna, radius 64, ivica 6, veo kit `--veil`, X / veo / povlačenje > 160 px zatvara.
##   zaglavlje: ikona 124 (mint, meta), „Merge Hint" 64, „Hold a seed: its closest match gets marked" 38
##   pozornica MergeHintStage 984 x 880 (na kratkom ekranu do 600, dno ostaje), okvir radius 32 /
##     ivica 6, pilula „Country Bloom · Arena" gore lijevo, „Reduce motion" gore desno (RM), traka
##     petlje 10 na dnu
##   tri koraka „Hold a seed" → „Closest match is marked" → „Drop to merge" (aktivni breskva, prati
##     petlju), „Only you see the mark. You still choose where to drop."
##   dugme: ista kupovina, isto stanje i ista potvrda kao dugme kartice (`buy_card` je ShopCard s
##     istim SKU-om, spojen na isti ShopPurchaseFlow: confirm_id je zajednički; oblačić „Need N more
##     coins" stoji iznad ovog dugmeta dok je sheet otvoren). Kupljen: „✓ Yours".
##   sitni tekst: „Yours for good, in every season." / kupljen „On automatically whenever you hold a seed."
## Gradnja (`build_steps()`) i prvo crtanje (`predraw_steps(hub)`) idu iz pripreme stranice, nikad na
## tap (pravila 12, 14, 15, 16). Petlja radi samo dok je sheet otvoren (`start_stage` / `stop_stage`).
## Dugme sheeta je za sada veličine L (360 x 132), centrirano: puna širina 140 traži novu veličinu u
## UiCoinPrice (U0a) — u izvještaju U3a, „Za UZ".

const SIDE := 48.0
const ICON_AT := Vector2(48, 44)
const TITLE_X := 196.0
const TITLE_Y := 52.0
const SUB_Y := 128.0
const STAGE_Y := 196.0
const GAP_STEPS := 24.0
const GAP_SAY := 22.0
const SAY_H := 41.0
const GAP_BUY := 22.0
const BUY_H := 140.0
const GAP_FINE := 14.0
const FINE_H := 41.0
const BOTTOM := 36.0
## Visina bez pozornice (zaglavlje, koraci, tekst, dugme, sitni tekst).
const REST_H := STAGE_Y + GAP_STEPS + UiShopBoosters.STEP_H + GAP_SAY + SAY_H + GAP_BUY + BUY_H + GAP_FINE + FINE_H + BOTTOM
## Veo koji se vidi iznad sheeta (tap zatvara) — uvijek, i na najnižem ekranu.
const TOP_MIN := 100.0
## Najniža pozornica (dno: sjemenke, Pip, Muncher) kad ni STAGE_MIN_H ne stane.
const STAGE_FLOOR := 260.0

var stage: MergeHintStage
var buy_card: SheetBuyCard
var _header: _Header
var _frame: _StageFrame
var _steps_view: _Steps
var _texts: _Texts
var _built: bool = false
var _stage_h: float = UiShopBoosters.STAGE_H
var _predraw_on: bool = false


func _init() -> void:
	super()
	with_close_button = true
	sheet_h = REST_H + UiShopBoosters.STAGE_H
	buy_card = SheetBuyCard.new()
	buy_card.name = "SheetBuy"
	stage = MergeHintStage.new()
	stage.step_changed.connect(_on_step)


## Dugme i pozornica nastaju u _init, a u sheet ulaze tek u gradnji (build_steps). Sheet obrisan prije
## gradnje (Shop ugašen prije pripreme huba) bi ih ostavio kao orphane. ShopSheet ima svoj
## _notification (Back, resize) — GDScript zove oba.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Node in [buy_card, stage]:
		if is_instance_valid(n) and n.get_parent() == null:
			n.free()


func is_built() -> bool:
	return _built


func stage_height() -> float:
	return _stage_h


## Komadi gradnje: okvir sheeta, pa pozornica (MergeHintStage.build_steps), pa kraj. Callable(force)
## vraća true kad je komad gotov.
func build_steps() -> Array[Callable]:
	var out: Array[Callable] = [_b_chrome]
	out.append_array(stage.build_steps())
	out.append(_b_finish)
	return out


func _b_chrome(_force: bool = false) -> bool:
	_header = _Header.new()
	_header.name = "Header"
	body.add_child(_header)
	stage.position = Vector2(SIDE, STAGE_Y - HEAD_H)
	body.add_child(stage)
	_frame = _StageFrame.new()
	_frame.name = "StageFrame"
	_frame.sheet = self
	body.add_child(_frame)
	_steps_view = _Steps.new()
	_steps_view.name = "Steps"
	body.add_child(_steps_view)
	_texts = _Texts.new()
	_texts.name = "Texts"
	body.add_child(_texts)
	body.add_child(buy_card)
	buy_card.setup()
	_place()
	return true


func _b_finish(_force: bool = false) -> bool:
	_built = true
	_place()
	return true


# --- raspored ---


func _layout() -> void:
	_fit_height()
	super()
	_place()


## Pozornica 880; na kratkom ekranu se smanji (dno ostaje) da iznad uvijek ostane veo TOP_MIN.
## Telefoni (≥ 1920 visine platna) imaju punih 880; ispod STAGE_MIN_H je samo rezerva (krajnje 260).
func _fit_height() -> void:
	if size.y <= 1.0:
		return
	var avail := size.y - TOP_MIN
	_stage_h = clampf(avail - REST_H, STAGE_FLOOR, UiShopBoosters.STAGE_H)
	sheet_h = REST_H + _stage_h


func _place() -> void:
	if _header == null:
		return
	var w := size.x if size.x > 1.0 else 1080.0
	var top := -HEAD_H
	_header.position = Vector2(0.0, top)
	_header.size = Vector2(w, STAGE_Y)
	stage.position = Vector2(SIDE, STAGE_Y + top)
	stage.size = Vector2(UiShopBoosters.STAGE_W, _stage_h)
	_frame.position = stage.position
	_frame.size = stage.size
	var y := STAGE_Y + _stage_h + GAP_STEPS + top
	_steps_view.position = Vector2(SIDE, y)
	_steps_view.size = Vector2(w - SIDE * 2.0, UiShopBoosters.STEP_H)
	y += UiShopBoosters.STEP_H + GAP_SAY
	_texts.position = Vector2(SIDE, y)
	_texts.size = Vector2(w - SIDE * 2.0, SAY_H + GAP_BUY + BUY_H + GAP_FINE + FINE_H)
	_texts.buy_y = SAY_H + GAP_BUY + BUY_H + GAP_FINE
	buy_card.position = Vector2(SIDE, y + SAY_H + GAP_BUY)
	buy_card.size = Vector2(w - SIDE * 2.0, BUY_H)
	buy_card.place()


# --- stanje ---


func apply(busy_sku: String, restoring: bool, confirm_id: String) -> void:
	buy_card.apply(busy_sku, restoring, confirm_id)
	if _texts != null and _texts.owned != buy_card.is_owned():
		_texts.owned = buy_card.is_owned()
		_texts.queue_redraw()


func fine_text() -> String:
	return UiShopBoosters.S_HINT_FINE_OWNED if buy_card.is_owned() else UiShopBoosters.S_HINT_FINE


func active_step() -> int:
	return _steps_view.active if _steps_view != null else -1


func _on_step(i: int) -> void:
	if _steps_view != null and _steps_view.active != i:
		_steps_view.active = i
		_steps_view.queue_redraw()


func start_stage() -> void:
	stage.start()
	if _frame != null:
		_frame.queue_redraw()


func stop_stage() -> void:
	stage.stop()


# --- prvo crtanje ispod pokrova huba (pravila 14, 16) ---


## Jedan dio po frejmu: okvir sheeta (pozornica skrivena), pa dijelovi pozornice i prvi trenuci
## petlje (MergeHintStage.predraw_parts), pa sve nazad. Dodir prekine pokrov (hub) — sljedeći dio
## ga ponovo uključi.
func predraw_steps(hub: Node) -> Array[Callable]:
	var out: Array[Callable] = [_pd_frame.bind(hub)]
	for part in stage.predraw_parts():
		out.append(_pd_part.bind(hub, part))
	out.append(end_predraw.bind(hub, false))
	return out


func _pd_frame(hub: Node) -> void:
	_predraw_cover(hub)
	stage.visible = false


func _pd_part(hub: Node, part: Callable) -> void:
	_predraw_cover(hub)
	stage.visible = true
	part.call()


func is_predrawing() -> bool:
	return _predraw_on


func _predraw_cover(hub: Node) -> void:
	if is_open():
		return
	_predraw_on = true
	visible = true
	_layout()
	panel.position.y = open_y()
	_veil.modulate.a = 1.0
	if hub != null:
		hub.call("draw_under_cover", self, true, true)


func end_predraw(hub: Node, _aborted: bool) -> void:
	if not _predraw_on:
		return
	_predraw_on = false
	if hub != null:
		hub.call("draw_under_cover", self, false)
	stage.visible = true
	stage.predraw_restore()
	if not is_open():
		visible = false
		panel.position.y = size.y
		_veil.modulate.a = 0.0


## Dugme sheeta kao ShopCard (tok kupovine ga vidi kao karticu: potvrda, oblačić, coin_short).
class SheetBuyCard:
	extends ShopCard

	signal buy_pressed(sku: String)

	var sku: String = MonetizationConfig.SKU_BOOSTER_MERGE_HINT
	var _state: String = ""

	func setup() -> void:
		card_h = ShopBoosterSheet.BUY_H
		_make_buy(UiCoinPrice.L)
		buy.confirm_mint = true
		buy.clicked.connect(_on_buy)
		buy.short_tapped.connect(func() -> void: coin_short.emit(sku))

	func place() -> void:
		_place_buy()

	func row_top() -> float:
		return 0.0

	func _place_buy() -> void:
		if buy == null:
			return
		buy.size = buy.custom_minimum_size
		buy.position = Vector2((size.x - buy.size.x) * 0.5, (ShopBoosterSheet.BUY_H - UiCoinPrice.button_size(UiCoinPrice.L).y) * 0.5)

	func apply(busy_sku: String, restoring: bool, confirm_id: String) -> void:
		if MonetizationConfig.iap_enabled():
			_state = UiShopV2.money_state(sku, busy_sku, false, restoring)
		else:
			_state = UiShopV2.coin_state(sku, confirm_id)
		if buy != null:
			buy.configure(ShopBoosterCard._face(_state), ShopCard.offer_price_text(sku), UiShopV2.S_YOURS)

	func get_state() -> String:
		return _state

	func is_owned() -> bool:
		return _state == UiShopV2.OWNED_STATE

	func _on_buy() -> void:
		clear_status()
		if _state == UiShopV2.MONEY_BUY:
			buy_pressed.emit(sku)
		else:
			_coin_tap(_state, sku)


class _Header:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var d := UiShopBoosters.SHEET_HEAD_ICON
		var r := Rect2(ShopBoosterSheet.ICON_AT, Vector2(d, d))
		draw_style_box(UiShopV2.box(UiShopBoosters.HINT_ICON_BG, 32, 6), r)
		var icon := UiAssets.get_arena_icon("icon_target")
		if icon != null:
			var a := d * 0.66
			draw_texture_rect(icon, Rect2(r.get_center() - Vector2(a, a) * 0.5, Vector2(a, a)), false)
		UiHomeV3.draw_text(self, 900, UiShopBoosters.SHEET_TITLE_FONT, UiShopV2.S_MERGE_HINT,
			Vector2(ShopBoosterSheet.TITLE_X, ShopBoosterSheet.TITLE_Y), UiShopV2.INK)
		UiHomeV3.draw_text(self, 800, UiShopBoosters.SHEET_SUB_FONT, UiShopBoosters.S_HINT_SHEET_SUB,
			Vector2(ShopBoosterSheet.TITLE_X, ShopBoosterSheet.SUB_Y), UiShopV2.INK_SUB)


## Okvir pozornice (uglovi maskirani bojom panela), pilule; crta se samo kad se promijeni RM.
class _StageFrame:
	extends Control

	var sheet: ShopBoosterSheet

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		ShopCard.draw_frame_masked(self, r, UiShopBoosters.STAGE_RADIUS, UiShopBoosters.STAGE_EDGE, UiShopV2.CREAM)
		var def: SeasonDef = SeasonCatalog.get_def(MergeHintStage.SEASON)
		var label := UiShopBoosters.S_STAGE_ARENA % (def.display_name if def != null else "Country Bloom")
		UiShopBoosters.draw_stage_pill(self, Vector2(20, 20), label)
		if sheet != null and sheet.stage.is_rm():
			UiShopBoosters.draw_stage_pill(self, Vector2(size.x - 20.0, 20.0), UiShopBoosters.S_REDUCE_MOTION, true)


## Tri koraka (aktivni breskva): broj u krugu + tekst (do 2 reda).
class _Steps:
	extends Control

	var active: int = -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var n := UiShopBoosters.S_HINT_STEPS.size()
		var gap := UiShopBoosters.STEP_GAP
		var w := (size.x - gap * float(n - 1)) / float(n)
		var f := UiShopBoosters.STEP_FONT
		for i in n:
			var r := Rect2(Vector2((w + gap) * float(i), 0.0), Vector2(w, size.y))
			var on := i == active
			draw_style_box(UiShopV2.box(UiShopBoosters.STEP_ON if on else UiShopBoosters.STEP_OFF, 30, 4), r)
			var disc := 44.0
			var c := Vector2(r.position.x + 16.0 + disc * 0.5, r.get_center().y)
			draw_circle(c, disc * 0.5, UiShopV2.INK)
			var num := str(i + 1)
			var nw := UiHomeV3.text_w(900, 28, num)
			UiHomeV3.draw_text(self, 900, 28, num, c - Vector2(nw, 28.0) * 0.5, UiShopV2.DISC)
			var tx := c.x + disc * 0.5 + 12.0
			var lines := _wrap(UiShopBoosters.S_HINT_STEPS[i], r.end.x - 14.0 - tx, f)
			var lh := f * 1.12
			var y := r.get_center().y - lh * float(lines.size()) * 0.5
			for line in lines:
				UiHomeV3.draw_text(self, 800, f, line, Vector2(tx, y + (lh - f) * 0.5), UiShopV2.INK)
				y += lh

	static func _wrap(text: String, max_w: float, px: int) -> Array[String]:
		var out: Array[String] = []
		var line := ""
		for word in text.split(" "):
			var next := word if line.is_empty() else line + " " + word
			if not line.is_empty() and UiHomeV3.text_w(800, px, next) > max_w:
				out.append(line)
				line = word
			else:
				line = next
		if not line.is_empty():
			out.append(line)
		return out


## „Only you see the mark…" iznad dugmeta i sitni tekst ispod njega (oba centrirana).
class _Texts:
	extends Control

	var owned: bool = false
	var buy_y: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var f := UiShopBoosters.SAY_FONT
		var say := UiShopBoosters.S_HINT_SAY
		var w := UiHomeV3.text_w(800, f, say)
		UiHomeV3.draw_text(self, 800, f, say, Vector2((size.x - w) * 0.5, 0.0), UiShopV2.INK)
		var ff := UiShopBoosters.FINE_FONT
		var fine := UiShopBoosters.S_HINT_FINE_OWNED if owned else UiShopBoosters.S_HINT_FINE
		var fw := UiHomeV3.text_w(800, ff, fine)
		UiHomeV3.draw_text(self, 800, ff, fine, Vector2((size.x - fw) * 0.5, buy_y), UiShopV2.INK_SUB)
