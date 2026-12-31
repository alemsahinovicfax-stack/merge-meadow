class_name UiSeasonShop
extends RefCounted

## Shop › Seasons (U1, plan-ugradnje § 6.4) — tokeni i stanja kartice i pop-upa sezone.
## Izvor: design/ui-redesign/shop-seasons/spec.md § 2–5 (mock px × 2,6667 = px igre).
## Stanje kartice je jedno od ispod; dugme (ShopBuyButton) dobija stanje iz UiShopV2.
## Pillar 2: bez tajmera, bez „ograničeno", bez popusta. Traka 3 s u potvrdi je samo zaštita od
## slučajnog dvostrukog tapa (UiShopV2.T_CONFIRM_TIMEOUT).

# --- stanja kartice (spec § 3) ---
const BUY := "buy"               # plaćena, ima coina
const CONFIRM := "confirm"       # potvrda 3 s (plaćena ili besplatna)
const SHORT := "short"           # plaćena, fali coina
const OWNED := "owned"           # tvoja (Yours)
const ACTIVE := "active"         # tvoja i aktivna (Playing now)
const PROGRESS := "progress"     # besplatna, uslovi nisu ispunjeni
const READY := "ready"           # besplatna, može se otključati
const CHAIN := "chain"           # besplatna, prethodna besplatna nije otključana
const SOON := "soon"             # Coming soon (test-zaključana / bez SKU-a)
const MONEY := "money"           # kupovina pravim novcem (IAP uključen)

# --- lista (spec § 2) ---
const LIST_BOTTOM := 32
const LIST_GAP := 24
const CARDS_PER_TAB := 3
## Najniža kartica (kad je tab vrlo nizak) — ispod toga red dugmeta i ime ne stanu.
const CARD_MIN_H := 360.0
## Jedan ambijent na kartici u fokusu (vizuelni-jezik § 9: ≤ 24 čestice po ekranu).
const AMBIENT_CAP := 24

# --- kartica (spec § 3) ---
const NAME_PX := 56.0
const NAME_POS := Vector2(32.0, 24.0)
const TAG_PX := 35.0
const TAG_TOP := 88.0
const TEXT_RIGHT_PAD := 320.0
const GLOW_SIZE := 9
const INK_DARK_CARD := Color("#FFF8F0")
const INK_LIGHT_CARD := Color("#1A1A14")
const GLOW_DARK := Color(0.039, 0.024, 0.078, 0.85)
const GLOW_LIGHT := Color(1.0, 0.98, 0.94, 0.95)
const ACTIVE_RING := 8.0
const ACTIVE_RING_COLOR := Color("#FFD56B")

## Oznaka gore desno.
const CHIP_H := 69.0
const CHIP_PX := 35.0
const CHIP_PAD := 27.0
const CHIP_GAP := 13.0
const CHIP_BORDER := 5
const CHIP_RIGHT := 27.0
const CHIP_TOP := 24.0
const CHIP_DOT := 21.0
const CHIP_SHADOW := Color(0.102, 0.102, 0.078, 0.25)
const LAVENDER_SOFT := Color("#EAD2FF")
const PLAYING_DOT := Color("#3DBE8B")

## Info naljepnica dolje lijevo.
const INFO_PX := 35.0
const INFO_PAD := Vector2(24.0, 13.0)
const INFO_MIN_H := 96.0
const INFO_MAX_W := 549.0
const INFO_ROW_GAP := 8.0
const INFO_ICON := 40.0
const INFO_ICON_GAP := 13.0
const INFO_RADIUS := 32
const INFO_BORDER := 5
const INFO_BG := Color(1.0, 0.973, 0.941, 0.94)
const INFO_SHADOW := Color(0.102, 0.102, 0.078, 0.22)
const INFO_SHADOW_Y := 5.0
const BAR_H := 16.0
const BAR_MIN_W := 107.0
const BAR_W := 150.0
const BAR_BG := Color(0.176, 0.204, 0.212, 0.14)
const BAR_FILL := Color("#E8B23A")
const BAR_FULL := Color("#5CC9A0")
const OK_INK := Color("#2E7A5E")

# --- tekst (strings_en) ---
const S_FLOWERS := "6 flowers"
const S_ONE_EPIC := " · 1 Epic"
const S_ON_HOME := "On your Home now"
const S_TAP_AGAIN := "Tap again to buy"
const S_TAP_AGAIN_FREE := "Tap again to unlock"
const S_ONE_TIME := "One-time · yours to keep"
const S_FREE_KEEP := "Free · yours to keep"
const S_MORE_COINS := " more coins"
const S_AFTER := "After %s"
const S_UNLOCKS := "Free · unlocks with progress"
const S_FREE_SEASON := "Free season"
const S_LATER := "Arrives in a later update"
const S_PLAYING := "Playing now"
const S_YOURS := "Yours"
const S_FREE := "Free"
const S_SOON := "Coming soon"
const S_UNLOCK := "Unlock"
const S_UNLOCKED := "%s unlocked"
const S_GROW := "Grow %d more %s"
const S_PREMIUM := "Premium season"
const S_FREE_KIND := "Free season"
const S_SOON_KIND := "Coming soon · Free"


## Stanje kartice iz GameState / IAPManager i toka kupovine.
static func state_for(def: SeasonDef, confirm_id: String, busy_sku: String = "", restoring: bool = false) -> String:
	if def == null or GameState.is_test_locked_season(def.id):
		return SOON
	if GameState.is_season_playable(def.id):
		return ACTIVE if GameState.active_season_id == def.id else OWNED
	if def.is_paid():
		if def.iap_product_id.is_empty():
			return SOON
		var st := UiShopV2.season_state(def, busy_sku, false, restoring, confirm_id)
		match st:
			"soon":
				return SOON
			UiShopV2.PLAY_STATE, UiShopV2.OWNED_STATE:
				return ACTIVE if GameState.active_season_id == def.id else OWNED
			UiShopV2.COINS_BUY:
				return BUY
			UiShopV2.COINS_CONFIRM:
				return CONFIRM
			UiShopV2.COINS_SHORT_STATE:
				return SHORT
		return MONEY
	if confirm_id == def.id and GameState.can_unlock_free(def.id):
		return CONFIRM
	var prev := SeasonCatalog.previous_free_id(def)
	if not prev.is_empty() and not GameState.is_season_unlocked_free(prev):
		return CHAIN
	return READY if GameState.can_unlock_free(def.id) else PROGRESS


## Stanje dugmeta (UiShopV2.*) za stanje kartice; "" = bez dugmeta (lanac, uskoro).
static func button_state(state: String, def: SeasonDef, busy_sku: String = "", restoring: bool = false) -> String:
	match state:
		BUY:
			return UiShopV2.COINS_BUY
		CONFIRM:
			return UiShopV2.COINS_CONFIRM
		SHORT:
			return UiShopV2.COINS_SHORT_STATE
		OWNED, ACTIVE:
			return UiShopV2.HOME_STATE
		READY:
			return UiShopV2.UNLOCK_STATE
		PROGRESS:
			return UiShopV2.LOCKED_STATE
		MONEY:
			return UiShopV2.season_state(def, busy_sku, false, restoring)
	return ""


## Tekst na dugmetu: cijena (coini / €) za plaćenu, „Unlock" za besplatnu.
static func button_price(def: SeasonDef) -> String:
	if def == null:
		return ""
	if def.is_paid() and not def.iap_product_id.is_empty():
		return ShopCard.offer_price_text(def.iap_product_id)
	return S_UNLOCK


## Oznaka gore desno: [vrsta, tekst]; vrsta "" = bez oznake.
static func chip_for(def: SeasonDef, state: String) -> Array:
	match state:
		ACTIVE:
			return ["playing", S_PLAYING]
		OWNED:
			return ["yours", S_YOURS]
		SOON:
			return ["soon", S_SOON]
	if def != null and def.is_free():
		return ["free", S_FREE]
	return ["", ""]


static func chip_fill(kind: String) -> Color:
	match kind:
		"yours":
			return UiShopV2.MINT
		"playing":
			return UiShopV2.PEACH
		"premium":
			return LAVENDER_SOFT
	return UiShopV2.CREAM


## T3 cvijet prethodne besplatne sezone (uslov otključavanja) — id ili "".
static func unlock_flower_id(def: SeasonDef) -> String:
	if def == null or not def.is_free():
		return ""
	return GameState.star3_type_id_for_season(SeasonCatalog.previous_free_id(def)) if not SeasonCatalog.previous_free_id(def).is_empty() else ""


## Redovi info naljepnice. Red: {"icon": Texture2D | null, "bold": String, "text": String,
## "bar": float (−1 = bez trake), "full": bool, "ok": bool, "sub": bool}.
static func info_rows(def: SeasonDef, state: String) -> Array:
	if def == null:
		return []
	var flower_icon := UiAssets.get_chrome_icon("icon_flower")
	match state:
		BUY, OWNED, MONEY:
			return [_row(flower_icon, S_FLOWERS, S_ONE_EPIC)]
		ACTIVE:
			return [_row(UiAssets.get_chrome_icon("tab_home"), S_ON_HOME)]
		CONFIRM:
			if def.is_paid():
				return [_row(null, S_TAP_AGAIN), _sub(S_ONE_TIME)]
			return [_row(null, S_TAP_AGAIN_FREE), _sub(S_FREE_KEEP)]
		SHORT:
			var price := IAPManager.get_coin_price(def.iap_product_id)
			var have := int(GameState.wallet_coins)
			var miss := maxi(1, price - have)
			var r := _row(null, UiChrome.format_count(miss), S_MORE_COINS)
			var b := _row(null, "", "")
			b["bar"] = clampf(float(have) / maxf(1.0, float(price)), 0.0, 1.0)
			return [r, b]
		PROGRESS, READY:
			return _progress_rows(def)
		CHAIN:
			var prev := SeasonCatalog.get_def(SeasonCatalog.previous_free_id(def))
			return [_row(UiAssets.get_chrome_icon("icon_lock_ink"), S_AFTER % (prev.display_name if prev != null else "")), _sub(S_UNLOCKS)]
		SOON:
			return [_row(null, S_FREE_SEASON), _sub(S_LATER)]
	return []


static func _progress_rows(def: SeasonDef) -> Array:
	var have := int(GameState.wallet_coins)
	var cost := def.coins_cost
	var coins := _row(UiAssets.get_chrome_icon("icon_coin"), UiChrome.format_count(mini(have, cost)), "/" + UiChrome.format_count(cost))
	coins["bar"] = clampf(float(have) / maxf(1.0, float(cost)), 0.0, 1.0)
	coins["full"] = have >= cost
	coins["ok"] = have >= cost
	var need := def.t3_flowers_required
	var got := GameState.star3_flower_count_for_unlock(def.id)
	var fid := unlock_flower_id(def)
	var tex: Texture2D = FlowerAssets.get_texture(fid, 3) if not fid.is_empty() else null
	var fl := _row(tex, str(mini(got, need)), "/" + str(need))
	fl["bar"] = clampf(float(got) / maxf(1.0, float(need)), 0.0, 1.0)
	fl["full"] = got >= need
	fl["ok"] = got >= need
	fl["crop"] = tex != null
	return [coins, fl]


static func _row(icon: Texture2D, bold: String, text: String = "") -> Dictionary:
	return {"icon": icon, "bold": bold, "text": text, "bar": -1.0, "full": false, "ok": false, "sub": false, "crop": false}


static func _sub(text: String) -> Dictionary:
	var r := _row(null, "", text)
	r["sub"] = true
	return r


## Šta fali za besplatnu sezonu (oblačić na tap „🔒 Unlock"): coini prvo, pa cvijeće.
static func free_need_text(def: SeasonDef) -> String:
	if def == null:
		return ""
	var have := int(GameState.wallet_coins)
	if have < def.coins_cost:
		return UiShopV2.need_coins_text(def.coins_cost)
	var miss := def.t3_flowers_required - GameState.star3_flower_count_for_unlock(def.id)
	if miss > 0:
		var fid := unlock_flower_id(def)
		return S_GROW % [miss, GameState.get_seed_display_name(fid) if not fid.is_empty() else ""]
	return ""


# --- crtanje (kartica i pop-up) ---


static func text_w(weight: int, px: float, text: String) -> float:
	return UiHomeV3.text_w(weight, px, text)


## Tekst s mekim sjajem (spec: tamne kartice krem tekst + tamni sjaj, svijetle obrnuto).
static func draw_glow_text(ci: CanvasItem, weight: int, px: float, text: String, pos: Vector2, ink: Color, glow: Color, max_w: float = -1.0) -> void:
	var n := maxi(1, ceili(px - 0.001))
	var f := UiStage.font(weight, n)
	var k := px / float(n)
	var shown := text
	if max_w > 0.0 and UiHomeV3.text_w(weight, px, shown) > max_w:
		while shown.length() > 1 and UiHomeV3.text_w(weight, px, shown + "…") > max_w:
			shown = shown.substr(0, shown.length() - 1)
		shown += "…"
	ci.draw_set_transform(pos, 0.0, Vector2(k, k))
	var base := Vector2(0.0, f.get_ascent(n))
	ci.draw_string_outline(f, base, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, n, GLOW_SIZE, Color(glow, glow.a * 0.55))
	ci.draw_string_outline(f, base, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, n, maxi(2, GLOW_SIZE / 3), glow)
	ci.draw_string(f, base, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, n, ink)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Širina oznake (chip) za tekst.
static func chip_w(kind: String, text: String) -> float:
	var w := CHIP_PAD * 2.0 + UiHomeV3.text_w(900, CHIP_PX, text)
	if kind == "playing":
		w += CHIP_DOT + CHIP_GAP
	return w


## Oznaka (pilula, rub 5, tvrda sjena 5) s desnom ivicom na `right_x`.
static func draw_chip(ci: CanvasItem, kind: String, text: String, right_x: float, top: float) -> Rect2:
	var w := chip_w(kind, text)
	var r := Rect2(Vector2(right_x - w, top), Vector2(w, CHIP_H))
	ci.draw_style_box(UiShopV2.box(CHIP_SHADOW, roundi(CHIP_H * 0.5)), Rect2(r.position + Vector2(0.0, 5.0), r.size))
	ci.draw_style_box(UiShopV2.box(chip_fill(kind), roundi(CHIP_H * 0.5), CHIP_BORDER), r)
	if kind == "soon":
		ci.draw_style_box(UiShopV2.box(chip_fill(kind), roundi(CHIP_H * 0.5)), r)
		UiHomeV3.draw_dashed_round_rect(ci, r, CHIP_H * 0.5, float(CHIP_BORDER), UiShopV2.INK)
	var x := r.position.x + CHIP_PAD
	if kind == "playing":
		var c := Vector2(x + CHIP_DOT * 0.5, r.get_center().y)
		ci.draw_circle(c, CHIP_DOT * 0.5 + 5.0, UiShopV2.CREAM)
		ci.draw_circle(c, CHIP_DOT * 0.5, PLAYING_DOT)
		x += CHIP_DOT + CHIP_GAP
	UiHomeV3.draw_text(ci, 900, CHIP_PX, text, Vector2(x, r.get_center().y - CHIP_PX * 0.5), UiShopV2.INK)
	return r


## Veličina info naljepnice za redove.
static func info_size(rows: Array) -> Vector2:
	if rows.is_empty():
		return Vector2.ZERO
	var w := 0.0
	var h := 0.0
	for r in rows:
		w = maxf(w, _row_w(r))
		h += INFO_PX * 1.15
	h += INFO_ROW_GAP * float(rows.size() - 1)
	var sz := Vector2(minf(INFO_MAX_W, w + INFO_PAD.x * 2.0), maxf(INFO_MIN_H, h + INFO_PAD.y * 2.0))
	return sz


static func _row_w(r: Dictionary) -> float:
	var w := 0.0
	if r.get("icon") != null:
		w += INFO_ICON + INFO_ICON_GAP
	if not str(r["bold"]).is_empty():
		w += UiHomeV3.text_w(900, INFO_PX, str(r["bold"]))
	if not str(r["text"]).is_empty():
		w += UiHomeV3.text_w(700 if bool(r["sub"]) else 800, INFO_PX, str(r["text"]))
	if float(r["bar"]) >= 0.0:
		w += (INFO_ICON_GAP if w > 0.0 else 0.0) + BAR_W
	if bool(r["ok"]):
		w += INFO_ICON_GAP + UiHomeV3.text_w(900, INFO_PX, "✓")
	return w


## Info naljepnica s donjom ivicom na `bottom`, lijevo na `left`. Vraća rect.
static func draw_info(ci: CanvasItem, rows: Array, left: float, bottom: float) -> Rect2:
	var sz := info_size(rows)
	if sz == Vector2.ZERO:
		return Rect2()
	var r := Rect2(Vector2(left, bottom - sz.y), sz)
	ci.draw_style_box(UiShopV2.box(INFO_SHADOW, INFO_RADIUS), Rect2(r.position + Vector2(0.0, INFO_SHADOW_Y), r.size))
	ci.draw_style_box(UiShopV2.box(INFO_BG, INFO_RADIUS, INFO_BORDER), r)
	var line_h := INFO_PX * 1.15
	var content_h := line_h * float(rows.size()) + INFO_ROW_GAP * float(rows.size() - 1)
	var y := r.position.y + (r.size.y - content_h) * 0.5
	var right := r.end.x - INFO_PAD.x
	for row in rows:
		var x := r.position.x + INFO_PAD.x
		var mid := y + line_h * 0.5
		var icon: Texture2D = row.get("icon")
		if icon != null:
			var src := CampPlantDraw._crop_rect(icon) if bool(row.get("crop", false)) else Rect2(Vector2.ZERO, icon.get_size())
			var k := INFO_ICON / maxf(1.0, maxf(src.size.x, src.size.y))
			var dsz := src.size * k
			ci.draw_texture_rect_region(icon, Rect2(Vector2(x + (INFO_ICON - dsz.x) * 0.5, mid - dsz.y * 0.5), dsz), src)
			x += INFO_ICON + INFO_ICON_GAP
		var ty := mid - INFO_PX * 0.5
		var bold := str(row["bold"])
		if not bold.is_empty():
			UiHomeV3.draw_text(ci, 900, INFO_PX, bold, Vector2(x, ty), UiShopV2.INK, 0.0, true)
			x += UiHomeV3.text_w(900, INFO_PX, bold)
		var text := str(row["text"])
		if not text.is_empty():
			var sub := bool(row["sub"])
			UiHomeV3.draw_text(ci, 700 if sub else 800, INFO_PX, text, Vector2(x, ty), UiShopV2.INK_SUB if sub else UiShopV2.INK)
			x += UiHomeV3.text_w(700 if sub else 800, INFO_PX, text)
		var ok_w := UiHomeV3.text_w(900, INFO_PX, "✓") + INFO_ICON_GAP if bool(row["ok"]) else 0.0
		var bar := float(row["bar"])
		if bar >= 0.0:
			var bx := x + (INFO_ICON_GAP if x > r.position.x + INFO_PAD.x else 0.0)
			var bw := maxf(BAR_MIN_W, right - ok_w - bx)
			var br := Rect2(Vector2(bx, mid - BAR_H * 0.5), Vector2(bw, BAR_H))
			ci.draw_style_box(UiShopV2.box(BAR_BG, int(BAR_H * 0.5)), br)
			if bar > 0.0:
				var fw := maxf(BAR_H, bw * bar)
				ci.draw_style_box(UiShopV2.box(BAR_FULL if bool(row["full"]) else BAR_FILL, int(BAR_H * 0.5)), Rect2(br.position, Vector2(fw, BAR_H)))
		if bool(row["ok"]):
			UiHomeV3.draw_text(ci, 900, INFO_PX, "✓", Vector2(right - UiHomeV3.text_w(900, INFO_PX, "✓"), ty), OK_INK)
		y += line_h + INFO_ROW_GAP
	return r
