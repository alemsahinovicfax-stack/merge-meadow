class_name ShopLootCard
extends ShopCard

## Shop › Boosters · Loot Burst (U3a; spec shop-boosters § 1, css .loot). Ponovljiva kupovina:
## +5 ★3 cvijeta sezone iz koje se ide (Boosters.loot_target) za sljedeću zaključanu besplatnu sezonu.
##   lijevo: medaljon (pečen art/boosters/loot_burst/<from>/icon.svg, 304 na krugu 236; bez arta
##     krug s ★3 cvijetom i „+5")
##   desno: katanac + ime sezone + „have / need" · traka (have mint, „+5" isprekidano) · siv
##     medaljon sljedeće sezone (★3 cvijet te sezone, katanac) · „★3 <Cvijet> needed to open <Sezona>"
##   red: „Loot Burst" + „+5 ★3 <Cvijet>, right away" / zeleno „Enough to open <S>" (kad +5 dosta) /
##     zeleno „<S> is ready to open" (cilj dostignut); dugme M: coini (dva tapa) ili „Open on Home".
## Bez leta i bez otključavanja (P10, B3 B): Shop samo doda cvijeće; sezonu otvara igrač na Homeu
## (`home_pressed(season_id)` → stranica vodi na Home). Kartica nestaje kad su sve besplatne sezone
## otvorene (to odlučuje stranica). Nema stanja „Kupljeno" (consumable, kao u igri).

signal buy_pressed(sku: String)
signal home_pressed(season_id: String)

const TOP := 4.0 + ShopCard.PAD + 8.0
const PORT_X := 4.0 + ShopCard.PAD + 8.0
const GOAL_X := PORT_X + UiShopBoosters.LOOT_PORT + UiShopBoosters.LOOT_GAP
const GOAL_R := UiShopV2.CARD_W - 4.0 - ShopCard.PAD - 8.0
const TRACK_GAP := 18.0

var booster_id: String = ""
var sku: String = ""
var _state: String = ""
var _target: Dictionary = {}
var _icon_from: String = ""
var _icon: Texture2D
var _flower_tex: Texture2D
var _season_tex: Texture2D


func setup(p_booster_id: String) -> void:
	booster_id = p_booster_id
	sku = MonetizationConfig.booster_sku(booster_id)
	set_card_height(TOP + UiShopBoosters.LOOT_PORT + ShopCard.PAD + float(UiShopV2.BUTTON_H) + ShopCard.PAD + 4.0)
	_make_buy(UiCoinPrice.M)
	buy.confirm_mint = true
	buy.clicked.connect(_on_buy)
	buy.short_tapped.connect(func() -> void: coin_short.emit(sku))


func apply(busy_sku: String, pending: bool, restoring: bool, confirm_id: String = "") -> void:
	_target = GameState.get_loot_burst_target()
	_sync_art()
	var prev := _state
	if is_ready():
		_state = UiShopV2.HOME_STATE
	elif MonetizationConfig.iap_enabled():
		_state = UiShopV2.money_state(sku, busy_sku, pending, restoring)
	else:
		_state = UiShopV2.coin_state(sku, confirm_id)
	if prev == UiShopV2.COINS_CONFIRM and _state == UiShopV2.HOME_STATE:
		# Loot Burst nema „✓ Yours" iz potvrde (dugme bi ga pokazalo 0,6 s prije „Open on Home").
		buy.configure(UiShopV2.COINS_BUY, ShopCard.offer_price_text(sku), UiShopV2.S_YOURS, false)
	buy.configure(_state, ShopCard.offer_price_text(sku), UiShopV2.S_YOURS)
	queue_redraw()


func _sync_art() -> void:
	var from := str(_target.get("from", ""))
	if from != _icon_from:
		_icon_from = from
		_icon = UiShopBoosters.loot_icon(from) if not from.is_empty() else null
	var flower := str(_target.get("flower", ""))
	_flower_tex = FlowerAssets.get_texture(flower, 3) if _icon == null and not flower.is_empty() else null
	var next_flower := GameState.star3_type_id_for_season(str(_target.get("next", ""))) if not _target.is_empty() else ""
	_season_tex = FlowerAssets.get_texture(next_flower, 3) if not next_flower.is_empty() else null


func get_state() -> String:
	return _state


func get_loot_target() -> Dictionary:
	return _target


## Cilj dostignut (have ≥ need): dugme vodi na Home.
func is_ready() -> bool:
	return not _target.is_empty() and int(_target["have"]) >= int(_target["need"])


## +5 je dovoljno za otvaranje (opis zelen).
func unlocks_with_one() -> bool:
	return not _target.is_empty() and int(_target["have"]) + int(_target["add"]) >= int(_target["need"])


func season_name() -> String:
	var def: SeasonDef = SeasonCatalog.get_def(str(_target.get("next", "")))
	return def.display_name if def != null else ""


func flower_name() -> String:
	return GameState.get_seed_display_name(str(_target.get("flower", "")))


func sub_text() -> String:
	if _target.is_empty():
		return ""
	if is_ready():
		return UiShopBoosters.S_LOOT_READY % season_name()
	if unlocks_with_one():
		return UiShopBoosters.S_LOOT_ENOUGH % season_name()
	return UiShopBoosters.S_LOOT_SUB % flower_name()


func caption_text() -> String:
	if _target.is_empty():
		return ""
	return UiShopBoosters.S_LOOT_CAP % [flower_name(), season_name()]


func _on_buy() -> void:
	clear_status()
	match _state:
		UiShopV2.HOME_STATE:
			home_pressed.emit(str(_target.get("next", "")))
		UiShopV2.MONEY_BUY:
			buy_pressed.emit(sku)
		_:
			_coin_tap(_state, sku)


func _draw() -> void:
	_draw_card_bg(UiShopV2.CARD)
	if _target.is_empty():
		return
	_draw_port()
	_draw_goal()
	var ok := is_ready() or unlocks_with_one()
	_draw_name_block_ink(UiShopV2.S_LOOT_BURST, sub_text(), UiShopBoosters.OK_TEXT if ok else UiShopV2.INK_SUB)


## Ime + opis u boji (zelen kad je cilj blizu); isti raspored kao ShopCard._draw_name_block.
func _draw_name_block_ink(name_text: String, sub: String, sub_ink: Color) -> void:
	if not status_text.is_empty():
		_draw_name_block(name_text)
		return
	var x := 4.0 + PAD
	var top := row_top()
	var lines := NAME_PX * 1.05
	var sub_h := SUB_PX * 1.1
	var y := top + (float(UiShopV2.BUTTON_H) - (lines + 10.0 + sub_h)) * 0.5
	UiHomeV3.draw_text(self, 900, NAME_PX, name_text, Vector2(x, y + (lines - NAME_PX) * 0.5), UiShopV2.INK)
	# Dugo ime cvijeta / sezone ne smije ući pod dugme.
	var room := sub_room()
	var px := UiShopBoosters.fit_px(800, SUB_PX, sub, room, UiShopBoosters.LOOT_SUB_MIN)
	UiHomeV3.draw_text(self, 800, px, UiShopBoosters.fit_text(800, px, sub, room),
		Vector2(x, y + lines + 10.0 + (sub_h - px) * 0.5), sub_ink)


## Širina podnaslova: od lijeve ivice do dugmeta (razmak 16); dugme kao ShopCard._layout_buy
## (desno, širina po minimumu — i prije prvog rasporeda).
func sub_room() -> float:
	var right := GOAL_R
	if buy != null:
		right = UiShopV2.CARD_W - 4.0 - PAD - maxf(buy.size.x, buy.get_combined_minimum_size().x)
	return right - 16.0 - (4.0 + PAD)


## Opis cilja: od trake do desne ivice sadržaja.
static func caption_room() -> float:
	return GOAL_R - GOAL_X


func _draw_port() -> void:
	var d := UiShopBoosters.LOOT_PORT
	var r := Rect2(Vector2(PORT_X, TOP), Vector2(d, d))
	if _icon != null:
		var a := UiShopBoosters.LOOT_PORT_ART
		draw_texture_rect(_icon, Rect2(r.position + Vector2.ONE * UiShopBoosters.LOOT_PORT_ART_OFF, Vector2(a, a)), false)
		return
	draw_style_box(UiShopV2.box(UiShopBoosters.LOOT_PORT_FILL, int(d * 0.5), 6), r)
	if _flower_tex != null:
		draw_texture_rect(_flower_tex, Rect2(r.get_center() - Vector2(85, 85), Vector2(170, 170)), false)
	var plus := UiShopBoosters.S_LOOT_ADD % int(_target.get("add", MonetizationConfig.LOOT_BURST_STAR3))
	var w := 20.0 * 2.0 + UiHomeV3.text_w(900, 44, plus)
	var pr := Rect2(Vector2(r.end.x + 12.0 - w, r.end.y - 4.0 - 76.0), Vector2(w, 76))
	draw_style_box(UiShopV2.box(UiShopV2.INK, 38, 4, UiShopV2.DISC), pr)
	UiHomeV3.draw_text(self, 900, 44, plus, pr.position + Vector2(20.0, (76.0 - 44.0) * 0.5), UiShopV2.DISC)


func _draw_goal() -> void:
	var gl_h := 50.0
	var track_h := UiShopBoosters.LOOT_SEASON_PORT
	var cap_h := UiShopBoosters.LOOT_CAP_FONT * 1.2
	var total := gl_h + 6.0 + track_h + 14.0 + cap_h
	var y := TOP + (UiShopBoosters.LOOT_PORT - total) * 0.5
	# Katanac + sezona + have / need.
	var lock := UiAssets.get_chrome_icon("icon_lock_ink")
	var x := GOAL_X
	if lock != null:
		draw_texture_rect(lock, Rect2(Vector2(x, y), Vector2(UiShopBoosters.LOOT_LOCK, UiShopBoosters.LOOT_LOCK)), false)
	x += UiShopBoosters.LOOT_LOCK + 14.0
	var f := UiShopBoosters.LOOT_GOAL_FONT
	var ty := y + (gl_h - f) * 0.5
	UiHomeV3.draw_text(self, 900, f, season_name(), Vector2(x, ty), UiShopV2.INK)
	var count := "%d / %d" % [int(_target["have"]), int(_target["need"])]
	var cw := UiHomeV3.text_w(900, f, count, 0.0, true)
	UiHomeV3.draw_text(self, 900, f, count, Vector2(GOAL_R - cw, ty), UiShopV2.INK, 0.0, true)
	# Traka + medaljon sezone.
	y += gl_h + 6.0
	var sp := UiShopBoosters.LOOT_SEASON_PORT
	var port := Rect2(Vector2(GOAL_R - sp, y), Vector2(sp, sp))
	var bar := Rect2(Vector2(GOAL_X, y + (sp - UiShopBoosters.LOOT_BAR_H) * 0.5),
		Vector2(port.position.x - TRACK_GAP - 4.0 - GOAL_X, UiShopBoosters.LOOT_BAR_H))
	_draw_bar(bar)
	_draw_season_port(port)
	# Opis cilja.
	y += track_h + 14.0
	var cap := caption_text()
	var px := UiShopBoosters.fit_px(800, UiShopBoosters.LOOT_CAP_FONT, cap, caption_room(), UiShopBoosters.LOOT_CAP_MIN)
	UiHomeV3.draw_text(self, 800, px, UiShopBoosters.fit_text(800, px, cap, caption_room()),
		Vector2(GOAL_X, y + (UiShopBoosters.LOOT_CAP_FONT - px) * 0.5), UiShopV2.INK_SUB)


## .bar: krem, ivica 6; have = mint s desnom ivicom 6; „+5" = isprekidana pločica (inset 5).
func _draw_bar(bar: Rect2) -> void:
	var edge := float(UiShopBoosters.LOOT_BAR_EDGE)
	var radius := int(bar.size.y * 0.5)
	draw_style_box(UiShopV2.box(UiShopV2.DISC, radius), bar)
	var inner := bar.grow(-edge)
	var need := maxf(1.0, float(_target["need"]))
	var have := minf(float(_target["have"]), need)
	var have_w := roundf(inner.size.x * have / need)
	if have_w > 0.0:
		var hb := UiShopV2.box(UiShopV2.OWNED, 0)
		hb.corner_radius_top_left = radius - int(edge)
		hb.corner_radius_bottom_left = radius - int(edge)
		if have < need:
			hb.border_width_right = int(edge)
			hb.border_color = UiShopV2.INK
		else:
			hb.corner_radius_top_right = radius - int(edge)
			hb.corner_radius_bottom_right = radius - int(edge)
		draw_style_box(hb, Rect2(inner.position, Vector2(have_w, inner.size.y)))
	var add_to := minf(float(_target["have"]) + float(_target["add"]), need)
	var add_w := roundf(inner.size.x * add_to / need) - have_w - 8.0
	if add_w > 12.0:
		var inset := UiShopBoosters.LOOT_ADD_INSET
		var ar := Rect2(inner.position + Vector2(have_w + 4.0, inset), Vector2(add_w, inner.size.y - inset * 2.0))
		draw_style_box(UiShopV2.box(UiShopV2.SEED_TILE, int(ar.size.y * 0.5)), ar)
		UiHomeV3.draw_dashed_round_rect(self, ar, ar.size.y * 0.5, 3.0, UiShopV2.INK)
		var plus := UiShopBoosters.S_LOOT_ADD % int(_target["add"])
		var pw := UiHomeV3.text_w(900, UiShopBoosters.LOOT_ADD_FONT, plus)
		if pw + 8.0 < ar.size.x:
			UiHomeV3.draw_text(self, 900, UiShopBoosters.LOOT_ADD_FONT, plus,
				ar.get_center() - Vector2(pw, UiShopBoosters.LOOT_ADD_FONT) * 0.5, UiShopV2.INK)
	var ring := UiShopV2.box(Color.TRANSPARENT, radius, int(edge))
	ring.draw_center = false
	draw_style_box(ring, bar)


## Siv medaljon sljedeće sezone: njen ★3 cvijet (siv, 55 %), katanac dolje desno.
func _draw_season_port(r: Rect2) -> void:
	draw_style_box(UiShopV2.box(UiShopBoosters.LOOT_SEASON_FILL, int(r.size.x * 0.5), 6), r)
	if _season_tex != null:
		var fd := UiShopBoosters.LOOT_SEASON_FLOWER
		draw_texture_rect(_season_tex, Rect2(r.get_center() - Vector2(fd, fd) * 0.5, Vector2(fd, fd)), false,
			Color(0.5, 0.5, 0.5, 0.55))
	var lock := UiAssets.get_chrome_icon("icon_lock")
	if lock != null:
		var ld := UiShopBoosters.LOOT_SEASON_LOCK
		draw_texture_rect(lock, Rect2(r.end - Vector2(ld - 10.0, ld - 6.0), Vector2(ld, ld)), false)
