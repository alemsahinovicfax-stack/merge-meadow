class_name LookSheet
extends ShopSheet

## Shop › Looks · pop-up stavke (U2-a, spec § 5). ShopSheet (U0a) s:
##   zaglavlje — coin čip lijevo (stanje novčanika), ručka, X;
##   bina (`stage_slot`) — skin: LookStagePip (pečena scena + živi Pip); Meadow / Trail: ItemPreview u
##                         okviru bine (U2-b ovdje stavlja mini-run, Compare i tačke sezona);
##   ‹ ime › + tačke — stavke iste sekcije redom kao u mreži. Skin: samo `wear` (proba, O6); Meadow /
##                     Trail: `ui_swipe`. Bina ulazi kao sadržaj taba (±48 px, 0,2 s; RM pretapanje);
##   opis (do 2 reda), „Shows in" + čipovi površina, „Looks only — no effect on play" (Pillar 2);
##   dugme — isto stanje kao kartica: coins.buy → potvrda mint (3 s) → kupljeno → „Wear";
##            nošeno: „✓ Wearing" (ne tapa se) + „Take off" (vraća default slota).
## Dugmad su na `holder` (ShopCard bez crteža): ShopPurchaseFlow mu pokaže oblačić „Need N more coins",
## status i show_bought (bina skoči). Pop-up ne kupuje sam — signale vodi stranica (shop_page_looks).
## Visina: bina do 1104 px (pečeno u toj visini, bez uvećanja); na niskom ekranu (tablet 4:3) opis u
## jednom redu, bez reda čipova, vrh panela bliže vrhu stranice.

signal item_shown(item_id: String)
signal buy_requested(item_id: String)
signal buy_confirmed(item_id: String)
signal short_tapped(item_id: String)
signal wear_pressed(item_id: String)
signal take_off_pressed(item_id: String)
signal money_buy_pressed(sku: String)

const STAGE_MAX := 1104.0
const STAGE_MIN := 560.0
const STAGE_GAP := 8.0
const GAP_NAME := 20.0
const DOTS_H := 28.0
const DESC_LINE := 50.0
const CHIPS_H := 64.0
const NOTE_H := 44.0
const BUTTON_GAP := 24.0
const BOTTOM_PAD := 40.0
const TOP_COMPACT := 16.0
const COIN_CHIP_H := 84.0

var item_id: String = ""
var slot: String = ""
## Stavke ‹ › (sekcija stavke, redom kao u mreži).
var items: Array[String] = []
## Mjesto bine (U2-b: mini-run za Meadow / Trail ide ovdje, uz `stage` i `preview`).
var stage_slot: Control
var stage: LookStagePip
var preview: ItemPreview
var holder: LookSheetButtons
var prev_button: HubPressable
var next_button: HubPressable
var compact: bool = false
## Sheet je stao (opened) — do tada proba izgleda na bini čeka.
var _settled: bool = false

var _info: Control
var _coin_chip: Control
var _desc: Array[String] = []
var _page_h: float = 0.0
var _stage_h: float = 0.0
var _confirm_id: String = ""
var _busy_sku: String = ""
var _restoring: bool = false


func _init() -> void:
	super()
	name = "LookSheet"
	with_close_button = true
	stage_slot = Control.new()
	stage_slot.name = "StageSlot"
	stage_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(stage_slot)
	stage = LookStagePip.new()
	stage_slot.add_child(stage)
	_info = Control.new()
	_info.name = "LookInfo"
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.draw.connect(_draw_info)
	body.add_child(_info)
	prev_button = _Arrow.new()
	prev_button.name = "PrevLook"
	(prev_button as _Arrow).left = true
	body.add_child(prev_button)
	prev_button.clicked.connect(step.bind(-1))
	next_button = _Arrow.new()
	next_button.name = "NextLook"
	body.add_child(next_button)
	next_button.clicked.connect(step.bind(1))
	holder = LookSheetButtons.new()
	holder.name = "LookButtons"
	body.add_child(holder)
	holder.buy_requested.connect(func(id: String) -> void: buy_requested.emit(id))
	holder.buy_confirmed.connect(func(id: String) -> void: buy_confirmed.emit(id))
	holder.short_tapped.connect(func(id: String) -> void: short_tapped.emit(id))
	holder.wear_pressed.connect(func(id: String) -> void: wear_pressed.emit(id))
	holder.take_off_pressed.connect(func(id: String) -> void: take_off_pressed.emit(id))
	holder.money_pressed.connect(func(sku: String) -> void: money_buy_pressed.emit(sku))
	holder.bought.connect(_on_bought)
	_coin_chip = Control.new()
	_coin_chip.name = "SheetCoins"
	_coin_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_chip.draw.connect(_draw_coin_chip)
	head.add_child(_coin_chip)
	closing.connect(_on_closing)
	opened.connect(_on_opened)


func _ready() -> void:
	panel_fill = UiShopV2.CREAM
	super()
	stage.panel_fill = panel_fill


## Visina stranice (dio Shopa ispod headera huba) — bina i panel se prilagode (nikad 1633).
func fit(page_h: float) -> void:
	_page_h = page_h
	var below := _below_h(false)
	var top := UiShopLooks.SHEET_TOP
	_stage_h = page_h - top - HEAD_H - STAGE_GAP - below
	compact = _stage_h < STAGE_MIN
	if compact:
		top = TOP_COMPACT
		below = _below_h(true)
		_stage_h = page_h - top - HEAD_H - STAGE_GAP - below
	_stage_h = clampf(_stage_h, 320.0, STAGE_MAX)
	sheet_h = minf(page_h - top, HEAD_H + STAGE_GAP + _stage_h + below)
	_layout()


func _below_h(is_compact: bool) -> float:
	var h := GAP_NAME + UiShopLooks.ARROW_D + DOTS_H + 8.0
	h += DESC_LINE * (1.0 if is_compact else 2.0) + 16.0
	if not is_compact:
		h += CHIPS_H + 14.0
	h += NOTE_H + BUTTON_GAP + UiShopLooks.SHEET_BUTTON_H + BOTTOM_PAD
	return h


## Pokaži stavku (otvaranje s kartice ili ‹ ›). `dir` = smjer ‹ › (0 = otvaranje).
func show_item(p_item_id: String, list: Array[String], dir: int = 0) -> void:
	item_id = p_item_id
	items = list
	slot = CosmeticCatalog.get_slot(item_id)
	var kind := str(CosmeticCatalog.get_slot_def(slot).get("preview", "swatch"))
	var is_skin := kind == "companion"
	stage.visible = is_skin
	if is_skin:
		stage.show_skin(UiShopLooks.skin_key(item_id), dir, not _settled)
	else:
		_ensure_preview()
		preview.visible = true
		var args: Dictionary = CosmeticCatalog.get_slot_def(slot).get("preview_args", {})
		var pip := CosmeticCatalog.get_pip_look(GameState.get_equipped_cosmetic(CosmeticCatalog.SLOT_PIP_SKIN))
		preview.configure(kind, CosmeticCatalog.get_look(item_id), pip, UiShopLooks.home_season(item_id),
			str(args.get("subject", "pip")))
		_enter_preview(dir)
	if preview != null and is_skin:
		preview.visible = false
	sync_state(_confirm_id, _busy_sku, _restoring)
	item_shown.emit(item_id)


## Priprema bine na pritisak kartice (prije puštanja, pravilo 6).
func prepare(p_item_id: String) -> void:
	if str(CosmeticCatalog.get_slot_def(CosmeticCatalog.get_slot(p_item_id)).get("preview", "")) == "companion":
		stage.prepare(UiShopLooks.skin_key(p_item_id))


## ‹ › — susjedna stavka sekcije (u krug).
func step(delta: int) -> void:
	if items.size() < 2 or not is_open() or is_closing():
		return
	var i := items.find(item_id)
	var next := items[posmod(i + delta, items.size())]
	var skin := str(CosmeticCatalog.get_slot_def(slot).get("preview", "")) == "companion"
	Sfx.play("wear" if skin else "ui_swipe")
	show_item(next, items, delta)


## Stanje dugmeta, teksta i coin čipa iz GameState / flow (stranica: refresh).
func sync_state(confirm_id: String, busy_sku: String = "", restoring: bool = false) -> void:
	_confirm_id = confirm_id
	_busy_sku = busy_sku
	_restoring = restoring
	if item_id.is_empty():
		return
	holder.configure(item_id, confirm_id, busy_sku, false, restoring)
	_desc = UiShopLooks.wrap(CosmeticCatalog.get_description(item_id), 700, UiShopLooks.SHEET_DESC_PX,
		size.x - UiShopLooks.SHEET_PAD_X * 2.0 - 40.0, 1 if compact else 2)
	prev_button.visible = items.size() > 1
	next_button.visible = items.size() > 1
	_info.queue_redraw()
	_coin_chip.queue_redraw()


func get_state() -> String:
	return holder.get_state()


func is_worn() -> bool:
	return holder.is_worn()


## Pip na bini skoči (kupljeno / obučeno / skinuto); Meadow / Trail: skok pregleda.
func hop() -> void:
	if stage.visible:
		stage.hop()
	elif preview != null and preview.visible:
		preview.hop()


func _on_bought() -> void:
	hop()


func _on_opened() -> void:
	_settled = true
	if stage.visible:
		stage.release_try()


func _on_closing() -> void:
	_settled = false
	stage.park()


func _ensure_preview() -> void:
	if preview != null:
		return
	preview = ItemPreview.new()
	preview.name = "SheetPreview"
	preview.preview_size = ItemPreview.SIZE_STAGE
	preview.async_atlas = true
	stage_slot.add_child(preview)
	preview.set_frame(float(UiShopLooks.STAGE_BORDER), float(UiShopLooks.STAGE_RADIUS), UiShopV2.INK, panel_fill)
	_layout()


func _enter_preview(dir: int) -> void:
	var slide := 0.0 if UiMotion.on() or dir == 0 else float(UiMotion.TAB_SLIDE_PX) * signf(float(dir))
	preview.modulate.a = 0.0
	preview.position.x = slide
	var tw := preview.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(preview, "modulate:a", 1.0, UiMotion.dur(UiMotion.TAB_SEC))
	if slide != 0.0:
		tw.tween_property(preview, "position:x", 0.0, UiMotion.dur(UiMotion.TAB_SEC))


# ── Raspored ─────────────────────────────────────────────────────────────────


func _layout() -> void:
	super()
	if stage_slot == null or body == null:
		return
	var pad := UiShopLooks.SHEET_PAD_X
	var w := size.x - pad * 2.0
	var sh := _stage_h if _stage_h > 0.0 else minf(STAGE_MAX, maxf(STAGE_MIN, body.size.y - _below_h(compact) - STAGE_GAP))
	stage_slot.position = Vector2(pad, STAGE_GAP)
	stage_slot.size = Vector2(w, sh)
	stage.position = Vector2.ZERO
	stage.size = stage_slot.size
	if preview != null:
		preview.position = Vector2.ZERO
		preview.size = stage_slot.size
	var y := STAGE_GAP + sh + GAP_NAME
	var ad := UiShopLooks.ARROW_D
	prev_button.position = Vector2(pad, y)
	prev_button.size = Vector2(ad, ad)
	next_button.position = Vector2(size.x - pad - ad, y)
	next_button.size = Vector2(ad, ad)
	_info.position = Vector2(0.0, y)
	var info_h := ad + DOTS_H + 8.0 + DESC_LINE * (1.0 if compact else 2.0) + 16.0 + (0.0 if compact else CHIPS_H + 14.0) + NOTE_H
	_info.size = Vector2(size.x, info_h)
	y += info_h + BUTTON_GAP
	holder.position = Vector2(pad, y - LookSheetButtons.STATUS_ROOM)
	holder.size = Vector2(w, LookSheetButtons.STATUS_ROOM + UiShopLooks.SHEET_BUTTON_H)
	holder.layout_buttons()
	_coin_chip.position = Vector2(pad, 18.0)
	_coin_chip.size = Vector2(360.0, COIN_CHIP_H)
	_info.queue_redraw()


# ── Crtanje ──────────────────────────────────────────────────────────────────


func _draw_info() -> void:
	if item_id.is_empty():
		return
	var w := _info.size.x
	var ad := UiShopLooks.ARROW_D
	var name_px := float(UiShopLooks.SHEET_NAME_PX)
	var name_w := w - (UiShopLooks.SHEET_PAD_X + ad + 16.0) * 2.0
	var title := UiShopLooks.ellipsize(CosmeticCatalog.get_title(item_id), 900, name_px, name_w)
	var tw := UiHomeV3.text_w(900, name_px, title)
	UiHomeV3.draw_text(_info, 900, name_px, title, Vector2((w - tw) * 0.5, (ad - name_px) * 0.5), UiShopV2.INK)
	var y := ad
	# Tačke: jedna po stavci sekcije, trenutna ink.
	if items.size() > 1:
		var d := 14.0
		var gap := 12.0
		var total := float(items.size()) * d + float(items.size() - 1) * gap
		var x := (w - total) * 0.5 + d * 0.5
		for i in items.size():
			var on := items[i] == item_id
			_info.draw_circle(Vector2(x, y + DOTS_H * 0.5), d * 0.5, UiShopV2.INK if on else Color(UiShopV2.INK, 0.22))
			x += d + gap
	y += DOTS_H + 8.0
	var dpx := float(UiShopLooks.SHEET_DESC_PX)
	for line in _desc:
		var lw := UiHomeV3.text_w(700, dpx, line)
		UiHomeV3.draw_text(_info, 700, dpx, line, Vector2((w - lw) * 0.5, y + (DESC_LINE - dpx) * 0.5), UiShopV2.INK_SUB)
		y += DESC_LINE
	if _desc.size() < (1 if compact else 2):
		y += DESC_LINE * float((1 if compact else 2) - _desc.size())
	y += 16.0
	if not compact:
		_draw_shows_in(y, w)
		y += CHIPS_H + 14.0
	var spx := float(UiShopLooks.SHEET_SMALL_PX)
	var note := UiShopLooks.S_LOOKS_ONLY
	var nw := UiHomeV3.text_w(800, spx, note)
	UiHomeV3.draw_text(_info, 800, spx, note, Vector2((w - nw) * 0.5, y + (NOTE_H - spx) * 0.5), UiShopV2.OK_INK)


## „Shows in" + čipovi površina (Home · Arena · Runs · Camp), centrirano.
func _draw_shows_in(y: float, w: float) -> void:
	var spx := float(UiShopLooks.SHEET_SMALL_PX)
	var names := UiShopLooks.shows_in(slot)
	var label := UiShopLooks.S_SHOWS_IN
	var lw := UiHomeV3.text_w(800, spx, label)
	var chips: Array[float] = []
	var total := lw + 16.0
	for n in names:
		var cw := UiHomeV3.text_w(800, spx, n) + 40.0
		chips.append(cw)
		total += cw + 10.0
	var x := (w - total + 10.0) * 0.5
	UiHomeV3.draw_text(_info, 800, spx, label, Vector2(x, y + (CHIPS_H - spx) * 0.5), UiShopV2.INK_SUB)
	x += lw + 16.0
	var col := UiShopLooks.slot_color(slot)
	for i in names.size():
		var r := Rect2(x, y + 6.0, chips[i], CHIPS_H - 12.0)
		_info.draw_style_box(UiShopV2.box(col.lerp(Color.WHITE, 0.45), roundi(r.size.y * 0.5), 3, Color(UiShopV2.INK, 0.35)), r)
		UiHomeV3.draw_text(_info, 800, spx, names[i], Vector2(r.position.x + 20.0, r.position.y + (r.size.y - spx) * 0.5), UiShopV2.INK)
		x += chips[i] + 10.0


func _draw_coin_chip() -> void:
	var px := 40.0
	var text := UiChrome.format_count(int(GameState.wallet_coins))
	var icon := 56.0
	var w := 22.0 + icon + 12.0 + UiHomeV3.text_w(900, px, text, 0.0, true) + 28.0
	var r := Rect2(Vector2.ZERO, Vector2(w, COIN_CHIP_H))
	_coin_chip.draw_style_box(UiShopV2.box(Color.WHITE, roundi(COIN_CHIP_H * 0.5), 4), r)
	var tex := UiAssets.get_chrome_icon("icon_coin")
	if tex != null:
		_coin_chip.draw_texture_rect(tex, Rect2(22.0, (COIN_CHIP_H - icon) * 0.5, icon, icon), false)
	UiHomeV3.draw_text(_coin_chip, 900, px, text, Vector2(22.0 + icon + 12.0, (COIN_CHIP_H - px) * 0.5), UiShopV2.INK, 0.0, true)


## ‹ / › — krem krug 128, ink rub 4, tvrda sjena; zvuk pušta pop-up (wear / ui_swipe), ne dugme.
class _Arrow:
	extends HubPressable

	var left: bool = false

	func _init() -> void:
		tap_sfx = ""
		action_on_release = true

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var d := minf(size.x, size.y)
		var c := Vector2(d * 0.5, d * 0.5 - 4.0 + down)
		if not is_pressing():
			draw_circle(c + Vector2(0.0, 6.0), d * 0.5 - 6.0, UiShopV2.SHADOW_CARD)
		draw_circle(c, d * 0.5 - 6.0, UiShopV2.CARD)
		draw_arc(c, d * 0.5 - 6.0, 0.0, TAU, 40, UiShopV2.INK, 4.0, true)
		var s := -1.0 if left else 1.0
		draw_polyline(PackedVector2Array([c + Vector2(-8.0 * s, -18.0), c + Vector2(10.0 * s, 0.0), c + Vector2(-8.0 * s, 18.0)]),
			UiShopV2.INK, 8.0, true)
