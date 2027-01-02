extends RefCounted
class_name UiWardrobe
## Ormar (Wardrobe) — design_handoff_wardrobe/README.md · design/Wardrobe.dc.html
## Treći sheet polja sezone (porodica BasketSheet 1326 / UpgradesSheet 922).
## Sve mjere u px baze 1080 x 1920; stranica polja 1080 x 1633 od y 143.
## Boje su postojeće (UiHomeField / UiShop / UiRun); nove su samo boje skinova u cosmetics.json.
## Ekran se gradi iz CosmeticCatalog (game/data/cosmetics/cosmetics.json) — ništa ovdje ne zna za konkretan slot.

# ── Boje (isti nazivi kao u ui_home_field.gd / ui_shop.gd) ────────────────────
const STICKER        := Color("fff8f0")   # = UiHomeField.STICKER / WARM_WHITE
const STICKER_EDGE   := Color("2d3436")   # = UiHomeField.STICKER_EDGE / OUTLINE
const STICKER_DROP   := Color(0.102, 0.102, 0.078, 0.28)
const INK            := Color("2d3436")
const INK_SOFT       := Color("555c5e")
const ACTIVE_RIM     := Color("fff6d6")   # nošena kartica (= picker_row "chosen")
const PEACH          := Color("ffb88c")   # aktivni tab (bivši UiShop.ACTIVE)
const PINK           := Color("ffccd5")   # glyph ormara (= UiHomeField.PINK)
const MINT           := Color("a8e6cf")   # New tag / WardrobeDot
const ROW_FILL       := Color("ffffff")
const ROW_EDGE       := Color(0.176, 0.204, 0.212, 0.18)
const DISABLED       := Color("f1eae0")   # kartica "none"
const DISABLED_EDGE  := Color(0.176, 0.204, 0.212, 0.10)
const LOCK_VEIL      := Color("e3d9cc")   # = UiHomeField.LOCKED_FRAME
const DASH_EDGE      := Color(0.176, 0.204, 0.212, 0.40)  # ShopLink / EmptyState
const WELL_EDGE      := Color("16211b")   # rub ItemPreview (bivši UiShop.WELL_EDGE)
const ALBUM_BG       := Color("2e4733")   # bivši UiShop.PAGE_BG
const SCRIM          := Color(0.102, 0.086, 0.118, 0.55)  # = UiHomeField.SCRIM
const TOAST_BG       := Color("2d3436")
const RING           := Color(1.0, 0.973, 0.941, 0.55)    # ApplyRing, alpha → 0

# ── Polje: WardrobeButton i sukobi (§ Odlučeno) ───────────────────────────────
const WARDROBE_GLYPH     := 84                             # = UiHomeField.TILE_ICON
const WARDROBE_ICON      := 66
const PIP_BASE_ZONE      := Rect2i(151, 1306, 614, 131)   # bilo (151,1306,778,131)
const PIP_DEFAULT_BASE   := Vector2i(756, 1404)           # nepromijenjeno

# ── Sheet ─────────────────────────────────────────────────────────────────────
const SHEET_RADIUS   := 36
const SHEET_PAD      := Vector4i(24, 20, 24, 28)   # l, t, r, b
const TITLE_PX       := 56
const SUB_PX         := 40
const STAGE_GAP      := 28
const STAGE          := Vector2i(1032, 300)
const STAGE_RADIUS   := 28
const STAGE_BORDER   := 3
const STAGE_CHIP_H   := 60            # StageName 40/900
const TAB_H          := 120
const TAB_RADIUS     := 24
const TAB_ICON       := 56
const TAB_GAP        := 12
const GRID_COLS      := 4
const CARD           := Vector2i(240, 272)
const CARD_GAP       := 24            # 4 x 240 + 3 x 24 = 1032
const CARD_PAD       := 12
const CARD_RADIUS    := 28
const BADGE          := 60            # EquippedBadge, rub 4 krem, kvačica 5 px
const MIN_TEXT       := 34
const MIN_TOUCH      := 120

# ── Tajminzi (s) ──────────────────────────────────────────────────────────────
const T_PRESS        := 0.08
const T_OPEN         := 0.32          # sheet +1326 → 0, ease out cubic; scrim 0 → .55
const T_CLOSE        := 0.28          # 0 → +1326, ease in cubic
const DRAG_CLOSE_PX  := 160
const T_SNAP         := 0.18
const T_STAGE_HOP    := 0.28          # stage Pip 1 → 1.12 → 1, y −11 % visine
const STAGE_HOP_SCALE := 1.12
const T_TOAST_HOLD   := 2.6
const TOAST_Y        := 1110
const TOAST_H        := 100

# ── Stanja kartice (stringovi za smoke testove) ───────────────────────────────
const CARD_WORN  := "worn"
const CARD_OWNED := "owned"
const CARD_NONE  := "none"     # samo source != "shop"
const PREVIEW_KINDS: Array[String] = ["companion", "meadow", "album", "trail", "swatch"]

# ── Tekst (strings_en) ────────────────────────────────────────────────────────
const BUTTON_LABEL := "Looks"
const TITLE        := "Wardrobe"
const TOAST_MANY   := "New looks are on"

# ── Asseti ────────────────────────────────────────────────────────────────────
const ICON_DIR       := "res://assets/ui/wardrobe/"
const ICON_WARDROBE  := "res://assets/ui/wardrobe/icon_wardrobe.svg"
const ICON_SHOP      := "res://assets/ui/wardrobe/icon_shop_ink.svg"
const ICON_GENERIC   := "res://assets/ui/wardrobe/slot_generic.svg"
const PRESSED_TINT   := Color(0.176, 0.204, 0.212, 0.06)   # ShopLink :active

static var _icons: Dictionary = {}


## Ikona slota iz JSON-a (res://…); bez ikone ili nedostaje → slot_generic.svg.
static func icon(path: String) -> Texture2D:
	var p := path if not path.is_empty() and ResourceLoader.exists(path) else ICON_GENERIC
	if _icons.has(p):
		return _icons[p] as Texture2D
	var tex: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	_icons[p] = tex
	return tex


# ── Pravila (gradi se iz kataloga) ────────────────────────────────────────────


static func card_state(item_id: String, owned: bool, worn_id: String) -> String:
	if not owned:
		return CARD_NONE
	return CARD_WORN if item_id == worn_id else CARD_OWNED


## Tekst "gdje se vidi" iz slot.applies_to (bez "shop", bez duplikata).
static func where_text(applies_to: Array, surfaces: Dictionary) -> String:
	var seen: Array[String] = []
	for s in applies_to:
		if s == "shop":
			continue
		var l := str(surfaces.get(s, s))
		if not seen.has(l):
			seen.append(l)
	return " · ".join(seen)


## Toast poslije zatvaranja: samo za slotove koji se NE vide na polju (Pip skače umjesto toga).
static func toast_text(changed: Array, slots: Dictionary, pending: Dictionary) -> String:
	var off: Array = []
	for s in changed:
		var sd: Dictionary = slots.get(s, {})
		if not (sd.get("applies_to", []) as Array).has("field"):
			off.append(s)
	if off.is_empty():
		return ""
	if off.size() > 1:
		return TOAST_MANY
	var sl: Dictionary = slots.get(off[0], {})
	var id := str(pending.get(off[0], ""))
	var title := CosmeticCatalog.get_title(id) if not id.is_empty() else str(sl.get("default_title", ""))
	return str(sl.get("toast", "{title}")).replace("{title}", title)


## Da li je ijedan promijenjeni slot vidljiv na polju (→ Pip skok + prsten).
static func changed_on_field(changed: Array, slots: Dictionary) -> bool:
	for s in changed:
		var sd: Dictionary = slots.get(s, {})
		if (sd.get("applies_to", []) as Array).has("field"):
			return true
	return false


## Pravilo dvostrukog ruba za skin: L(tijelo) >= L(#A8E6CF) → najgori slučaj >= 3,00 : 1.
static func skin_body_ok(body: Color) -> bool:
	return _lum(body) >= _lum(Color("a8e6cf")) - 0.0005


static func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


# ── StyleBoxFlat ──────────────────────────────────────────────────────────────
static func _box(fill: Color, radius: int, border: int = 0, edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.corner_detail = 12
	s.anti_aliasing = true
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = edge
	return s


## WardrobeButton = UiHomeField.tile(); glyph = UiHomeField.tile_icon(PINK).
static func wardrobe_glyph() -> StyleBoxFlat:
	return _box(PINK, 18, 3, STICKER_EDGE)


## Popups v2: sheet sistema (rub 4 gore umjesto 3).
static func sheet() -> StyleBoxFlat:
	return UiPopups.sheet_panel()


static func stage() -> StyleBoxFlat:
	return _box(Color.TRANSPARENT, STAGE_RADIUS, STAGE_BORDER, STICKER_EDGE)


static func tab(active: bool) -> StyleBoxFlat:
	return _box(PEACH, TAB_RADIUS, 3, STICKER_EDGE) if active else _box(ROW_FILL, TAB_RADIUS, 3, ROW_EDGE)


static func card(state: String) -> StyleBoxFlat:
	match state:
		CARD_WORN:
			return _box(ACTIVE_RIM, CARD_RADIUS, 4, STICKER_EDGE)
		CARD_NONE:
			return _box(DISABLED, CARD_RADIUS, 3, DISABLED_EDGE)
		_:
			return _box(ROW_FILL, CARD_RADIUS, 3, ROW_EDGE)


static func badge() -> StyleBoxFlat:
	return _box(INK, BADGE / 2, 4, STICKER)


static func close_button(pressed: bool = false) -> StyleBoxFlat:
	return _box(DISABLED if pressed else STICKER, 28, 3, STICKER_EDGE)


static func toast() -> StyleBoxFlat:
	return _box(TOAST_BG, 28)


# ══ Redizajn 2027-01 (docs/04-experience/ui-redesign/garderoba.md, varijanta A) ═════════════════
# Mockup: design/ui-redesign/wardrobe/ (CSS px telefona 405 široko; u igri × 2,667). Sheet je ShopSheet
# (U0a) do vrha stranice, meni kategorija je LooksRail (U2), mreža ima samo tvoje stvari (3 kolone),
# tap = obuci odmah (nema više snimanja na Close), Trail su redovi s prekidačem (više uključenih).

## Razmak sheeta od vrha stranice Homea (stranica je viša na visokim telefonima — nikad 1633).
const TOP_GAP := 24.0
const PAD_X := 24.0
## „Looks only — no effect on play" ispod naslova (prvi red tijela sheeta).
const SUB_LINE_H := 44.0
const SUB_LINE_PX := 32
const TITLE2_PX := 64
## Vrh pilula menija u tijelu sheeta (LooksRail ima red od RAIL_ROW_H; pilula je u sredini).
const RAIL_TOP := 52.0
const STAGE_TOP_GAP := 20.0
const STAGE_MIN_H := 420.0
const STAGE_MAX_H := 1000.0
const STAGE_SHARE := 0.42
## LookStagePip maska ide 24 ispod bine (boja panela): zaglavlje sekcije počinje tek ispod nje.
const STAGE_BELOW := 32.0
const STAGE2_RADIUS := 64
const STAGE2_BORDER := 6
const CHIP2_H := 70.0
const CHIP2_PX := 32
const CHIP2_INSET := 20.0
## Zaglavlje sekcije: „Your Pip looks" 48/900 + podnaslov 30/800 + čip broja desno.
const SECTION_H := 108.0
const SECTION_TITLE_PX := 48
const SECTION_SUB_PX := 30
const COUNT_CHIP_H := 64.0
## Mreža: 3 kolone (1032 = 3 × 328 + 2 × 24); kartica = izlog (ShopLookWindow) + ime (2 reda) + dugme.
const GRID3_COLS := 3
const GRID3_GAP := 24.0
const CARD3 := Vector2(328.0, 466.0)
const CARD3_PAD := 10.0
## Visina izloga = širina × 400 / 466 (pečena slika kartice U2 je 466 × 400): slika stane bez reza.
const CARD3_WINDOW_H := 264.0
const CARD3_NAME_PX := 37
const CARD3_NAME_LINE := 42.0
const CARD3_BUTTON_H := 80.0
const CARD3_RADIUS := 40
## Koliko redova mreže mora ostati vidljivo ispod bine (i na 16:9).
const ROWS_SHOWN := 1.5
const GRID_BOTTOM_PAD := 40.0
## Trail: red 1032 × 176 (sličica 150, ime 42/900, stanje 30/800, prekidač kao u Settingsu).
const TRAIL_ROW_H := 176.0
const TRAIL_ROW_GAP := 20.0
const TRAIL_THUMB := 150.0
const TRAIL_NOTE_PX := 30
## Toast u sheetu: traka iznad dna (PopupToast, kao Shop).
const TOAST_LANE_UP := 170.0
const T_STAGE_SWAP := 0.25
## Trail bina: uključeni ukrasi se smjenjuju nasumičnim redom (kao vreća u runu), jedan po jedan.
const TRAIL_CYCLE_SEC := 2.4

const WEAR_TEXT := "Wear"
const WEARING_TEXT := "Wearing"
const SECTION_TITLES := {
	"pip_skin": "Your Pip looks", "meadow_bg": "Your meadow tints",
	"journal_frame": "Your album frames", "trail": "Your trail decor",
}
const SECTION_SUBS := {
	"meadow_bg": "One at a time · colors the run lanes",
	"journal_frame": "One at a time · frames your Bloom Album",
	"trail": "Turn on as many as you like · runs mix them at random",
}
const SHOP_NOUNS := {
	"pip_skin": "Pip looks", "meadow_bg": "meadow tints", "journal_frame": "album frames", "trail": "trail decor",
}
const MORE_LINE := "more in the Shop"
const MORE_SUB := "Looks you get there show up here."
const MORE_CTA := "See them ›"
const TRAIL_ON := "On · shows in runs"
const TRAIL_ON_SEASON := "On · %s runs"
const TRAIL_OFF := "Off"
const TRAIL_NONE_ON := "No decor on"
const TRAIL_N_ON := "%d on"
const TRAIL_N_OF := "%d of %d on"
const TRAIL_MORE_SUB := "New decor arrives with the seasons"
const TRAIL_NOTE := "Runs show the ones that are on, in random order beside the lane."
const TRAIL_TOAST_ON := "%s on · %d on"
const TRAIL_TOAST_OFF := "%s off · %d on"
const COMPARE_TEXT := "Hold to compare"
