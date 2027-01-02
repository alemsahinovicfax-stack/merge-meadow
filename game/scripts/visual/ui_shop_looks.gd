class_name UiShopLooks
extends RefCounted

## Shop › Looks v3 (U2-a, plan-ugradnje § 6.5): tokeni, tekstovi, stanje stavke i podaci bina.
## Izvor: design/ui-redesign/shop-looks/spec.md (mjere u CSS px telefona 405 široko; u igri × 2,667),
## docs/04-experience/ui-redesign/shop-looks.md (odluke vlasnika). Boje i stanja dugmeta iz UiShopV2 /
## UiCoinPrice (kit v1): NEW roza pilula, potvrda mint, „Wear" breskva, „Wearing" breskva blijeda.

# ── Mreža i kartica (spec § 1.1, § 2.1) ──────────────────────────────────────
const GRID_COLS := 2
const GRID_GAP_X := 28
const GRID_GAP_Y := 32
## (UiShopV2.CARD_W − GRID_GAP_X) / 2.
const CARD_W := 502.0
const CARD_RADIUS := 56
const CARD_BORDER := 6
const CARD_PAD := 18.0
## Izlog: 150 CSS visok, luk gore (elipsa 70 × 44 CSS), 12 dolje; okvir 5 u boji slota + ink linija.
const WINDOW_H := 400.0
const WINDOW_FRAME := 13.0
const WINDOW_ARCH := Vector2(187.0, 117.0)
const WINDOW_BOTTOM_R := 32.0
## „Daska" ispod izloga u boji slota (8 CSS).
const PLANK_H := 21.0
const NAME_PX := 43
const DESC_PX := 35
const DESC_LINE := 42.0
const DESC_MIN_H := 91.0
## Dugme pune širine kartice (48 CSS) — UiCoinPrice „LC".
const BUTTON_KEY := "LC"
const ROW_GAP := 12.0
## Kartica: izlog + daska + ime + 2 reda opisa + dugme (sve kartice iste visine, spec § 8).
const CARD_H := CARD_PAD + WINDOW_H + PLANK_H + ROW_GAP + 52.0 + 4.0 + DESC_MIN_H + ROW_GAP + 128.0 + CARD_PAD

# ── Traka sekcija (spec § 1.2) ───────────────────────────────────────────────
const RAIL_ROW_H := 171.0
const RAIL_H := 117.0
const PILL_ICON := 85.0
const PILL_FONT := 40
const PILL_PAD := 21.0
const PILL_GAP := 16.0
const FILTER_W := 128.0
const MENU_W := 571.0
const MENU_ROW := 128.0
## Traka se zalijepi ispod tende (vidljivi vrh stranice je ispod štanda Shopa).
const RAIL_STICK_Y := UiShopV2.TABBAR_H + 8.0
const RAIL_SHADOW_Y := 8.0
const SLOT_FLASH_SEC := 1.2

# ── Kategorije (meni na vrhu Looksa, vlasnik 31. 12.) ────────────────────────
## Looks pokazuje jednu kategoriju (slot): pilula u traci bira koju, bez dugog skrola kroz sve.
## Prva u sesiji igre: kategorija s NEW stvarima, inače Pip. Promjena: novi sadržaj se pretopi
## (UiMotion.TAB_SEC, K7 — kao sadržaj taba Shopa; uz Reduce motion kraće, bez pomaka).
const DEFAULT_CATEGORY := "pip_skin"
const T_CATEGORY := UiMotion.TAB_SEC

# ── Spotlight (spec § 1.3) ───────────────────────────────────────────────────
const SPOT_H := 288.0
const SPOT_SCENE_W := 373.0
const SPOT_RADIUS := 53

# ── Zaglavlje sekcije (spec § 1.4) ───────────────────────────────────────────
const HEAD_H := 150.0
const MEDAL_D := 123.0
const MEDAL_ICON := 85.0
const HEAD_TITLE_PX := 56
const HEAD_SUB_PX := 35
const CHIP_H := 75.0

# ── Pop-up (spec § 5) ────────────────────────────────────────────────────────
const SHEET_TOP := 75.0
const SHEET_PAD_X := 32.0
const STAGE_RADIUS := 64
const STAGE_BORDER := 6
const SHEET_NAME_PX := 69
const SHEET_DESC_PX := 40
const SHEET_SMALL_PX := 35
const ARROW_D := 128.0
const SHEET_BUTTON_KEY := "LW"
const SHEET_WEARING_KEY := "LH"
const SHEET_TAKE_OFF_KEY := "LT"
const SHEET_BUTTON_H := 140.0
## ‹ › — bina ulazi kao sadržaj taba Shopa (UiMotion.TAB_SEC, TAB_SLIDE_PX).
const T_STEP := 0.2

# ── Boje ─────────────────────────────────────────────────────────────────────
const MINT := Color("#A8E6CF")
const PEACH := Color("#FFB88C")
const SKY := Color("#C2E2FA")
const LAVENDER := Color("#E0C4FF")
const NEW_PINK := Color("#FFB3C7")
const NEW_DOT := Color("#FF6F91")
const GOLD := Color("#FFD56B")
const GOLD_FLASH := Color("#FFF6D6")
const SPOT_A := Color("#FFD3DE")
const SPOT_B := Color("#FFE3CF")
const INK := UiShopV2.INK
const INK_SUB := UiShopV2.INK_SUB
const PAPER_LINE := Color(0.176, 0.204, 0.212, 0.16)
const GLASS := Color(1.0, 1.0, 1.0, 0.22)

# ── Tekst ────────────────────────────────────────────────────────────────────
const S_FILTER_ALL := "All looks"
const S_FILTER_NOT_YOURS := "Not yours yet"
const S_FILTER_YOURS := "Yours"
const S_NOTHING := "Nothing here yet"
const S_ALL_YOURS := "All yours"
const S_SPOT_KICKER := "NEW IN THE MEADOW"
const S_SPOT_CTA := "Take a look ›"
const S_END := "New looks arrive with updates."
const S_SHOWS_IN := "Shows in"
const S_LOOKS_ONLY := "Looks only — no effect on play"
const S_TAP_PIP := "Tap Pip!"
const S_TRAIL_EXTRA := "Shows beside the run lane."
const SECTION_TITLES := {"pip_skin": "Pip looks", "meadow_bg": "Meadow tints", "trail": "Trail decor", "journal_frame": "Album frames"}
const SECTION_SUBS := {
	"pip_skin": "One look at a time, everywhere Pip goes",
	"meadow_bg": "Tints the run lanes · every season",
	"trail": "Decor beside the run lane",
	"journal_frame": "Frames the Bloom Album in your Journal",
}
const SPOT_LINES := {"pip_skin": "%d new looks for Pip", "meadow_bg": "%d new tints for the run lanes",
	"trail": "%d new looks beside the run lane", "journal_frame": "%d new frames for your Album"}
## Domaća sezona stavke Meadow / Trail (spec § 2.3, § 2.4, pitanje 11): svaka kartica u drugoj sezoni,
## da se nijansa / ukras vidi na pravoj stazi. Skin: sezona nije bitna (bina je svoja).
const HOME_SEASONS := {
	"meadow_sunset": "amber_canopy", "meadow_lavender": "frost_orchard", "meadow_moon": "moonlit_warren",
	"meadow_peach": "coral_tide", "meadow_mint": "country_bloom",
	"trail_flower_arch": "country_bloom", "trail_paper_lanterns": "lantern_meadow", "trail_windmill": "coral_tide",
	"trail_crystal_post": "starfall_glade",
	# Trail v2: sezonski ukras se vidi samo u runu svoje sezone, pa ga pop-up pokazuje u njoj.
	"trail_scarecrow": "country_bloom", "trail_iceberg": "frost_orchard", "trail_firefly_jar": "lantern_meadow",
	"trail_acorn_house": "amber_canopy", "trail_moon_chimes": "moonlit_warren", "trail_lighthouse": "coral_tide",
	"trail_star_pinwheel": "starfall_glade", "trail_ember_brazier": "ember_fen",
}
## Slotovi koji se grade, a ne vide (nema pilule ni kategorije). Album (okviri Journala) je bio skriven
## dok Journal nije bio gotov (plan § 6.5); od U4 Journal crta nošeni okvir (JournalFrameStyle), pa je
## Album kategorija kao ostale (U2 završetak, 31. 12.: vlasnik ima kupljene okvire).
const HIDDEN_SLOTS: Array[String] = []

const STAGES_PATH := "res://data/cosmetics/look_stages.json"
const BAKE_FILE := "_bake.json"

static var _stages: Dictionary = {}
static var _bake: Dictionary = {}


# ── Slot ─────────────────────────────────────────────────────────────────────


static func slot_color(slot: String) -> Color:
	match slot:
		"pip_skin":
			return MINT
		"meadow_bg":
			return PEACH
		"trail":
			return SKY
	return LAVENDER


static func section_title(slot: String) -> String:
	return str(SECTION_TITLES.get(slot, CosmeticCatalog.get_slot_def(slot).get("title", slot)))


static func section_sub(slot: String) -> String:
	return str(SECTION_SUBS.get(slot, ""))


static func home_season(item_id: String) -> String:
	var sid := str(HOME_SEASONS.get(item_id, ""))
	if sid.is_empty():
		# Sezonska stvar koje nema u tabeli (novi paket): njena sezona iz kataloga.
		sid = CosmeticCatalog.get_item_season(item_id)
	if not sid.is_empty() and SeasonCatalog.get_def(sid) != null:
		return sid
	return "country_bloom"


static func slot_shown(slot: String) -> bool:
	return not HIDDEN_SLOTS.has(slot)


## Slot u kojem je više stvari uključeno odjednom (Trail v2: `"multi": true` u cosmetics.json; API
## `GameState.set_trail_enabled` / `is_trail_enabled`). Kupljena stvar takvog slota ima prekidač On / Off
## na mjestu dugmeta (kartica i pop-up): stanje daju is_worn() / item_state(), radnju
## ShopPageLooks.set_worn(). Ostali slotovi: Wear / ✓ Wearing / Take off (jedna stvar po slotu).
static func is_multi_wear(slot: String) -> bool:
	return CosmeticCatalog.is_multi_slot(slot)


## Ime stavke u traci / pop-upu za default slota („Classic Pip", „Season colors", „No decor").
static func default_title(slot: String) -> String:
	return str(CosmeticCatalog.get_slot_def(slot).get("default_title", ""))


## Toast slota: „Pip wears {title}", „Runs use {title}" … (cosmetics.json `toast`).
static func slot_toast(slot: String, title: String) -> String:
	var fmt := str(CosmeticCatalog.get_slot_def(slot).get("toast", UiShopV2.S_TOAST_WEARS.replace("%s", "{title}")))
	return fmt.replace("{title}", title)


## Toast kad se stvar skine: slot s više uključenih kaže koja je stvar otišla („Crystal Posts left your
## runs", `toast_off`); ostali kažu šta je sad na slotu (default: „Pip wears Classic Pip").
static func slot_toast_off(slot: String, title: String) -> String:
	var fmt := str(CosmeticCatalog.get_slot_def(slot).get("toast_off", ""))
	if is_multi_wear(slot) and not fmt.is_empty():
		return fmt.replace("{title}", title)
	return slot_toast(slot, default_title(slot))


## Površine iz `applies_to` slota (bez „shop"), imena iz `surfaces` bez ponavljanja: Home · Arena · Runs · Camp.
static func shows_in(slot: String) -> Array[String]:
	var out: Array[String] = []
	var names := CosmeticCatalog.surfaces()
	for s in CosmeticCatalog.slot_applies_to(slot):
		if str(s) == "shop":
			continue
		var n := str(names.get(str(s), str(s).capitalize()))
		if not out.has(n):
			out.append(n)
	return out


# ── Stanje stavke (kartica i pop-up isto, spec § 3) ──────────────────────────


## Stanje dugmeta stavke. Kupljeno = „Wear" (breskva); nošeno = „✓ Wearing" (breskva blijeda).
## Sir Pip (IAP SKU) bez kupovina pravim novcem ide za coine istim dugmetom (coin_state).
static func item_state(item_id: String, confirm_id: String, busy_sku: String = "", pending: bool = false,
		restoring: bool = false) -> String:
	var base := ""
	if GameState.owns_cosmetic(item_id):
		base = UiShopV2.OWNED_STATE
	elif not locked_reason(item_id).is_empty():
		return UiShopV2.LOCKED_STATE
	elif CosmeticCatalog.is_iap_item(item_id):
		var sku := CosmeticCatalog.get_sku(item_id)
		if MonetizationConfig.iap_enabled():
			base = UiShopV2.money_state(sku, busy_sku, pending, restoring)
		else:
			base = UiShopV2.coin_state(sku, confirm_id)
	else:
		base = UiShopV2.cosmetic_state(CosmeticCatalog.get_item(item_id), confirm_id)
	if base == UiShopV2.OWNED_STATE:
		if is_multi_wear(CosmeticCatalog.get_slot(item_id)):
			return UiShopV2.SWITCH_ON_STATE if is_worn(item_id) else UiShopV2.SWITCH_OFF_STATE
		return UiShopV2.WEARING_STATE if is_worn(item_id) else UiShopV2.WEAR_STATE
	return base


## N-70 (Trail v2): sezonska stvar sezone koju igrač nema — "" = tvoja je ili se smije kupiti; inače tekst
## za igrača („Unlock Frost Orchard first."). Dugme je tada zaključano (katanac) umjesto cijene, a tap kaže
## razlog u oblačiću umjesto „Need N more coins" (kupovina bi vratila isti tekst i ne bi trošila coine).
static func locked_reason(item_id: String) -> String:
	if GameState.owns_cosmetic(item_id) or GameState.is_cosmetic_for_sale(item_id):
		return ""
	return GameState.cosmetic_locked_reason(item_id)


## Tekst zaključanog dugmeta: kartica (uska) — katanac + ime sezone; pop-up (puna širina) — cijeli razlog.
static func locked_label(item_id: String, long: bool) -> String:
	var reason := locked_reason(item_id)
	if reason.is_empty() or long:
		return reason
	var def := SeasonCatalog.get_def(CosmeticCatalog.get_item_season(item_id))
	return def.display_name if def != null else UiCoinPrice.S_UNLOCK


## Stanje dugmeta znači „nosi se" (✓ Wearing ili uključen prekidač) — značka na kartici, „Wearing".
static func is_wearing_state(state: String) -> bool:
	return state == UiShopV2.WEARING_STATE or state == UiShopV2.SWITCH_ON_STATE


static func is_worn(item_id: String) -> bool:
	var slot := CosmeticCatalog.get_slot(item_id)
	if is_multi_wear(slot):
		return GameState.is_trail_enabled(item_id)
	return GameState.get_equipped_cosmetic(slot) == item_id


static func is_yours(item_id: String) -> bool:
	return GameState.owns_cosmetic(item_id)


## Cijena na dugmetu: coini kao u headeru; Sir Pip uz uključene kupovine pravim novcem ima €.
static func price_text(item_id: String) -> String:
	if CosmeticCatalog.is_iap_item(item_id):
		return ShopCard.offer_price_text(CosmeticCatalog.get_sku(item_id))
	return UiCoinPrice.price_text(CosmeticCatalog.get_coin_cost(item_id))


## Cijena u coinima (oblačić „Need N more coins").
static func coin_price(item_id: String) -> int:
	if CosmeticCatalog.is_iap_item(item_id):
		return IAPManager.get_coin_price(CosmeticCatalog.get_sku(item_id))
	return CosmeticCatalog.get_coin_cost(item_id)


## Stavke sekcije u Shopu, redom iz kataloga (za coine + Sir Pip dok se nudi).
static func shop_items(slot: String) -> Array[String]:
	var out: Array[String] = []
	for it in CosmeticCatalog.items_in_slot(slot):
		var iid := str(it.get("id", ""))
		if CosmeticCatalog.is_shop_item(iid):
			out.append(iid)
		elif CosmeticCatalog.is_iap_item(iid) \
				and MonetizationConfig.shows_paid_offer(GameState.owns_cosmetic(iid), CosmeticCatalog.get_sku(iid)):
			out.append(iid)
	return out


## Filter: 0 = All looks · 1 = Not yours yet · 2 = Yours.
static func passes_filter(item_id: String, filter: int) -> bool:
	match filter:
		1:
			return not GameState.owns_cosmetic(item_id)
		2:
			return GameState.owns_cosmetic(item_id)
	return true


# ── Bine (look_stages.json + _bake.json) ─────────────────────────────────────


static func stages() -> Dictionary:
	if _stages.is_empty():
		_stages = _read_json(STAGES_PATH)
	return _stages


## Ključ bine stavke iz slota Pip (skin iz looka; recolor skinovi Blossom / Sky imaju svoj ključ).
static func skin_key(item_id: String) -> String:
	if item_id.is_empty():
		return "classic"
	return UiPip.skin_key_from_look(CosmeticCatalog.get_look(item_id))


static func has_stage(key: String) -> bool:
	return (stages().get("stages", {}) as Dictionary).has(key)


static func stage_dir() -> String:
	return str(stages().get("dir", "res://assets/ui/redesign/looks"))


## Red iz _bake.json za sliku (put od foldera grupe, npr. "stages/frost/back.png"); {} = nema.
static func bake_row(rel: String) -> Dictionary:
	if _bake.is_empty():
		_bake = _read_json(stage_dir().path_join(BAKE_FILE))
	return (_bake.get("items", {}) as Dictionary).get(rel, {}) as Dictionary


## Slike dijelova jednog sloja bine (stages/<skin>/parts/<layer>/…), redom kao u umjetnosti.
static func part_rows(key: String, layer: String) -> Array[String]:
	if _bake.is_empty():
		bake_row("")
	var prefix := "stages/%s/parts/%s/" % [key, layer]
	var out: Array[String] = []
	for rel in (_bake.get("items", {}) as Dictionary).keys():
		if str(rel).begins_with(prefix):
			out.append(str(rel))
	# Obrub zastavice (-o) ispod zastavice; inače abecedno (fx-petal-1, fx-petal-2 …).
	out.sort_custom(_part_order)
	return out


static func _part_order(a: String, b: String) -> bool:
	var an := a.trim_suffix("-o.png").trim_suffix(".png")
	var bn := b.trim_suffix("-o.png").trim_suffix(".png")
	if an == bn:
		return a.ends_with("-o.png") and not b.ends_with("-o.png")
	return an.naturalnocasecmp_to(bn) < 0


## Pokret dijela po id-u (look_stages.json `motion`, prvo poklapanje); {} = stoji.
static func motion_for(part_id: String) -> Dictionary:
	for m in stages().get("motion", []):
		var re := RegEx.create_from_string(str((m as Dictionary).get("match", "")))
		if re.search(part_id) != null:
			return m as Dictionary
	return {}


## Gornji lijevi ugao slike u jedinicama umjetnosti (kadar `crop` + pomak / skala iz _bake.json).
static func art_origin(row: Dictionary, crop: Vector2) -> Vector2:
	var off: Array = row.get("offset", [0, 0])
	var sc := maxf(0.0001, float(row.get("scale", 1.0)))
	return crop + Vector2(float(off[0]), float(off[1])) / sc


static func art_size(row: Dictionary) -> Vector2:
	var sz: Array = row.get("size", [0, 0])
	var sc := maxf(0.0001, float(row.get("scale", 1.0)))
	return Vector2(float(sz[0]), float(sz[1])) / sc


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


# ── Crtanje ──────────────────────────────────────────────────────────────────


## Obris izloga: luk gore (elipsa `arch`), zaobljeno dolje `rb`.
static func arch_outline(r: Rect2, arch: Vector2, rb: float, steps: int = 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var ax := minf(arch.x, r.size.x * 0.5)
	var ay := minf(arch.y, r.size.y * 0.5)
	# gore lijevo → gore desno (luk), pa desno dolje, lijevo dolje
	for i in steps + 1:
		var a := PI + PI * 0.5 * float(i) / float(steps)
		pts.append(Vector2(r.position.x + ax + cos(a) * ax, r.position.y + ay + sin(a) * ay))
	for i in steps + 1:
		var a := PI * 1.5 + PI * 0.5 * float(i) / float(steps)
		pts.append(Vector2(r.end.x - ax + cos(a) * ax, r.position.y + ay + sin(a) * ay))
	for i in 7:
		var a := PI * 0.5 * float(i) / 6.0
		pts.append(Vector2(r.end.x - rb + cos(a) * rb, r.end.y - rb + sin(a) * rb))
	for i in 7:
		var a := PI * 0.5 + PI * 0.5 * float(i) / 6.0
		pts.append(Vector2(r.position.x + rb + cos(a) * rb, r.end.y - rb + sin(a) * rb))
	return pts


## Maska izloga bez clip_children (fps-budzet § 9 pravilo 3; GL Compat na laptopu ne reže, #24):
## sve između pravougaonika `r` i obrisa luka se prefarba bojom kartice, pa okvir u boji slota,
## tanka ink linija i odsjaj stakla.
static func draw_window_mask(ci: CanvasItem, r: Rect2, card_fill: Color, frame: Color) -> void:
	var outline := arch_outline(r, WINDOW_ARCH, WINDOW_BOTTOM_R)
	# Četiri ugla između pravougaonika i obrisa: ugao pravougaonika + njegov dio obrisa (bez
	# ponovljenih tačaka — triangulacija ih ne voli). Obris: 15 + 15 tačaka luka, 7 + 7 donjih uglova.
	var n := outline.size()
	var half := 15
	var left := PackedVector2Array([r.position])
	left.append_array(outline.slice(0, half))
	ci.draw_colored_polygon(left, card_fill)
	var right := PackedVector2Array([Vector2(r.end.x, r.position.y)])
	right.append_array(outline.slice(half, half * 2))
	ci.draw_colored_polygon(right, card_fill)
	var br := PackedVector2Array([r.end])
	br.append_array(outline.slice(half * 2, half * 2 + 7))
	ci.draw_colored_polygon(br, card_fill)
	var bl := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	bl.append_array(outline.slice(half * 2 + 7, n))
	ci.draw_colored_polygon(bl, card_fill)
	var closed := outline.duplicate()
	closed.append(outline[0])
	ci.draw_polyline(closed, frame, WINDOW_FRAME, true)
	var inner := arch_outline(r.grow(-WINDOW_FRAME * 0.5 - 1.0), WINDOW_ARCH - Vector2.ONE * WINDOW_FRAME * 0.5, maxf(4.0, WINDOW_BOTTOM_R - WINDOW_FRAME * 0.5))
	inner.append(inner[0])
	ci.draw_polyline(inner, Color(INK, 0.55), 2.5, true)
	ci.draw_polyline(closed, INK, 3.0, true)
	# Odsjaj stakla: kratak luk gore lijevo.
	var g := PackedVector2Array()
	for i in range(3, 10):
		g.append(inner[i] + Vector2(14.0, 14.0))
	ci.draw_polyline(g, GLASS, 8.0, true)


## Pilula NEW (roza, ink rub 3, tekst ink 900) centrirana na `center`.
static func draw_new_pill(ci: CanvasItem, center: Vector2, px: float = 30.0) -> Rect2:
	var tw := UiHomeV3.text_w(900, px, "NEW", 0.06)
	var sz := Vector2(tw + px * 1.1, px * 1.55)
	var r := Rect2(center - sz * 0.5, sz)
	ci.draw_style_box(UiShopV2.box(NEW_PINK, roundi(sz.y * 0.5), 3), r)
	UiHomeV3.draw_text(ci, 900, px, "NEW", Vector2(r.position.x + (sz.x - tw) * 0.5, r.position.y + (sz.y - px) * 0.5), INK, 0.06)
	return r


## Značka nošenja: breskva krug, ink rub, ink kvačica.
static func draw_worn_badge(ci: CanvasItem, center: Vector2, d: float = 64.0) -> void:
	ci.draw_circle(center, d * 0.5, INK)
	ci.draw_circle(center, d * 0.5 - 4.0, PEACH)
	var s := d / 64.0
	ci.draw_polyline(PackedVector2Array([center + Vector2(-11, 1) * s, center + Vector2(-3, 9) * s, center + Vector2(12, -7) * s]), INK, 6.0 * s, true)


## Čip „2 / 8" ili mint „All yours" — vraća širinu.
static func draw_progress_chip(ci: CanvasItem, right_center: Vector2, have: int, total: int) -> float:
	var all := total > 0 and have >= total
	var text := S_ALL_YOURS if all else "%d / %d" % [have, total]
	var px := 34.0
	var tw := UiHomeV3.text_w(900, px, text, 0.0, true)
	var w := tw + 44.0
	var r := Rect2(right_center - Vector2(w, CHIP_H * 0.5), Vector2(w, CHIP_H))
	ci.draw_style_box(UiShopV2.box(UiShopV2.MINT_SOFT if all else Color.WHITE, roundi(CHIP_H * 0.5), 3, Color(INK, 0.45)), r)
	UiHomeV3.draw_text(ci, 900, px, text, Vector2(r.position.x + 22.0, r.position.y + (CHIP_H - px) * 0.5), UiShopV2.OK_INK if all else INK, 0.0, true)
	return w


## Tekst u `width`, do `lines` redova (riječi), zadnji red s „…".
static func wrap(text: String, weight: int, px: float, width: float, lines: int) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for word in text.split(" ", false):
		var t := word if cur.is_empty() else cur + " " + word
		if UiHomeV3.text_w(weight, px, t) <= width or cur.is_empty():
			cur = t
			continue
		out.append(cur)
		cur = word
		if out.size() >= lines:
			break
	if out.size() < lines and not cur.is_empty():
		out.append(cur)
	elif not cur.is_empty() and out.size() == lines:
		out[lines - 1] = ellipsize(out[lines - 1] + " " + cur, weight, px, width)
	for i in out.size():
		out[i] = ellipsize(out[i], weight, px, width)
	return out


static func ellipsize(text: String, weight: int, px: float, width: float) -> String:
	if UiHomeV3.text_w(weight, px, text) <= width:
		return text
	var t := text
	while t.length() > 1 and UiHomeV3.text_w(weight, px, t + "…") > width:
		t = t.substr(0, t.length() - 1)
	return t.strip_edges() + "…"
