class_name ShopBoosterCard
extends ShopCard

## Shop › Boosters · kartica Merge Hinta (U3a; spec shop-boosters § 1). Loot Burst je ShopLootCard,
## 4 traka su kartice iz U3b.
##   vinjeta 984 x 300 (radius 34, ivica 6): livada Arene (Country Bloom; pečen isječak polja,
##   UiShopBoosters.VIGNETTE_MEADOW), 5 sjemenki (prva u ruci, krem puls na istima), MergeHintMark na
##   najbližoj, prst (pečen hand_press). Mirna: slike se učitaju u pozadinskom threadu (prewarm_step),
##   crta se jednom i ne mijenja se (nema petlje na listi).
##   gore lijevo „✓ Yours" (mint) kad je tvoj; gore desno „▶ Preview".
##   ime + „Marks the closest match" / kupljen „On in every Arena"; dugme M (coini, dva tapa).
##   Tap van dugmeta (`tappable`, pritisak 0,97, na puštanje) → `card_tapped` → stranica otvara sheet.
## Bez kupovina pravim novcem (v1) kupuje se coinima, dva tapa kao kozmetika (ShopCard.coin_*).

signal buy_pressed(sku: String)

const VIGNETTE := [["daisy", 150.0, "drag"], ["clover", 330.0, "idle"], ["daisy", 516.0, "pulse"],
	["tulip", 704.0, "idle"], ["daisy", 880.0, "pulse"]]
const VIS_POS := Vector2(24, 24)
const VIS_RADIUS := 34
const VIS_EDGE := 6
## Mali prst na vinjeti (mockup: skala 0,62 kadra 320; pečeno na 0,8).
const FINGER_SCALE := 0.62 / 0.8
const FINGER_AT := Vector2(156.0 + 6.0, 160.0 + 8.0)
## Boja zemlje polja dok pečena livada nije učitana (field-ground, Country Bloom).
const GROUND := Color("#F0F7E8")

var booster_id: String = ""
var sku: String = ""
var _state: String = ""
var _visual: Control
var _meadow_tex: Texture2D
var _overlay: Control


func setup(p_booster_id: String) -> void:
	booster_id = p_booster_id
	sku = MonetizationConfig.booster_sku(booster_id)
	tappable = true
	var vis_h := UiShopV2.PREVIEW_SIZE.y
	set_card_height(4.0 + PAD + vis_h + PAD + float(UiShopV2.BUTTON_H) + PAD + 4.0)
	_visual = Control.new()
	_visual.name = "MergeHintVignette"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.clip_contents = true
	_visual.position = VIS_POS
	_visual.size = Vector2(UiShopV2.PREVIEW_SIZE.x, vis_h)
	add_child(_visual)
	UiShopBoosters.request_tex(UiShopBoosters.VIGNETTE_MEADOW)
	UiShopBoosters.request_tex(UiShopBoosters.HAND_PRESS)
	_overlay = _Overlay.new()
	_overlay.card = self
	_overlay.size = _visual.size
	_visual.add_child(_overlay)
	_make_buy(UiCoinPrice.M)
	buy.confirm_mint = true
	buy.clicked.connect(_on_buy)
	buy.short_tapped.connect(func() -> void: coin_short.emit(sku))


## Slike vinjete iz pozadinskog threada; true = spremne (prvo crtanje ništa ne učitava na glavnom).
func prewarm_step() -> bool:
	if not UiShopBoosters.tex_ready(UiShopBoosters.VIGNETTE_MEADOW) or not UiShopBoosters.tex_ready(UiShopBoosters.HAND_PRESS):
		return false
	if _meadow_tex == null:
		_meadow_tex = UiShopBoosters.take_tex(UiShopBoosters.VIGNETTE_MEADOW)
		UiShopBoosters.hand(true)
		if _overlay != null:
			_overlay.queue_redraw()
	return true


func meadow_texture() -> Texture2D:
	if _meadow_tex == null:
		_meadow_tex = UiShopBoosters.take_tex(UiShopBoosters.VIGNETTE_MEADOW)
	return _meadow_tex


func apply(busy_sku: String, pending: bool, restoring: bool, confirm_id: String = "") -> void:
	if MonetizationConfig.iap_enabled():
		_state = UiShopV2.money_state(sku, busy_sku, pending, restoring)
	else:
		_state = UiShopV2.coin_state(sku, confirm_id)
	var was := yours
	yours = _state == UiShopV2.OWNED_STATE
	buy.configure(_face(_state), ShopCard.offer_price_text(sku), UiShopV2.S_YOURS)
	if was != yours or _overlay == null:
		queue_redraw()
		if _overlay != null:
			_overlay.queue_redraw()


## Kupljen: lice „✓ Yours" (svijetla mint, bez sjene); stanje kartice ostaje `owned` (testovi, tok).
static func _face(state: String) -> String:
	return UiShopV2.YOURS_STATE if state == UiShopV2.OWNED_STATE else state


func get_state() -> String:
	return _state


## Stari API sondi (Loot Burst je sada ShopLootCard).
func get_loot_target() -> Dictionary:
	return {}


func _on_buy() -> void:
	clear_status()
	if _state == UiShopV2.MONEY_BUY:
		buy_pressed.emit(sku)
	else:
		_coin_tap(_state, sku)


func _draw() -> void:
	_draw_card_bg(UiShopV2.CARD_YOURS if yours else UiShopV2.CARD)
	_draw_name_block(UiShopV2.S_MERGE_HINT, UiShopBoosters.S_MERGE_HINT_OWNED_SUB if yours else UiShopV2.S_MERGE_HINT_SUB)


## Sloj iznad livade: sjemenke, oznaka, prst; okvir s maskiranim uglovima; oznaka i „▶ Preview".
class _Overlay:
	extends Control

	var card: ShopBoosterCard

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if card == null:
			return
		var fill := UiShopV2.CARD_YOURS if card.yours else UiShopV2.CARD
		var meadow := card.meadow_texture()
		if meadow != null:
			draw_texture_rect(meadow, Rect2(Vector2.ZERO, size), false)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), ShopBoosterCard.GROUND)
		for v in ShopBoosterCard.VIGNETTE:
			var c := Vector2(float(v[1]) - 4.0, 150.0 - 4.0)
			var ring := ArenaChipDraw.Ring.PULSE if str(v[2]) == "pulse" else ArenaChipDraw.Ring.NONE
			# FIX-TEL-8d: rim u boji stvarnog rariteta vrste (tulip = ljubičasta), kao u Areni.
			var rarity := SeedCatalog.rarity(str(v[0]))
			var drag := str(v[2]) == "drag"
			if drag:
				draw_set_transform(c, deg_to_rad(ArenaSeedChip.DRAG_ROT), Vector2.ONE * ArenaSeedChip.DRAG_SCALE)
				ArenaChipDraw.draw_chip(self, Vector2.ZERO, str(v[0]), 1, rarity, ring, 1.0, true)
				draw_set_transform_matrix(Transform2D.IDENTITY)
			else:
				ArenaChipDraw.draw_chip(self, c, str(v[0]), 1, rarity, ring, 1.0, false)
		UiShopV2.draw_merge_hint(self, Vector2(516.0 - 4.0, 150.0 - 4.0))
		var hand := UiShopBoosters.hand(true)
		if hand != null:
			# Vrh prsta (MergeHintStage.FINGER_TIP, u slici od sredine) stoji na dodiru FINGER_AT.
			var px := UiShopBoosters.HAND_PX * ShopBoosterCard.FINGER_SCALE
			var mid := ShopBoosterCard.FINGER_AT - Vector2(4, 4) - MergeHintStage.FINGER_TIP * ShopBoosterCard.FINGER_SCALE
			draw_texture_rect(hand, Rect2(mid - Vector2(px, px) * 0.5, Vector2(px, px)), false)
		ShopCard.draw_frame_masked(self, Rect2(Vector2.ZERO, size), ShopBoosterCard.VIS_RADIUS, ShopBoosterCard.VIS_EDGE, fill)
		var inset := UiShopBoosters.TAG_INSET
		if card.yours:
			UiShopBoosters.draw_tag(self, Vector2(inset, inset), UiShopBoosters.S_YOURS_TAG, true,
				UiAssets.get_chrome_icon("check_ink"))
		UiShopBoosters.draw_preview_pill(self, Vector2(size.x - inset, inset))
