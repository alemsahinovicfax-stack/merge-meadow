class_name UiCamp
extends RefCounted

## Camp — docs/04-experience/design-drafts/camp-cd-brief.md
## Dizajn: design_handoff_camp/README.md · smjer 1b (tabovi + hero sezona)
## Sve mjere su u px baze 1080x1920. Camp zauzima 1633 px izmedju
## headera (143) i footera (144) iz UiChrome.
##
## Prenos iz paketa, s ispravkama gdje se ui_camp.gd razilazi s .dc.html crtezom:
## - CD je "UI_TEXT" citao kao #2D3436; u ui_palette.gd je to OUTLINE (UI_TEXT je
##   #4A4A4A) — ovdje INK.
## - Rubovi panela su OUTLINE @ 16–18 %, ne puni OUTLINE.
## - shadow_size 0 u Godotu ne crta sjenu — sjene imaju mali blur.
## - Okvir arta je boja rariteta (UiPalette, FIX-TEL-8d), brojac taba 60 × 88 · r 14,
##   rub spremnog Unlock dugmeta #BA9D3B.
## Pravila nisu mijenjana: tap = 1, drzanje = 10/s; cijena sezone je iz seasons.json.

# --- Nijanse (izvedene iz ui_palette.gd) ---
const INK := Color("#2D3436")              # = UiPalette.OUTLINE
const COIN_GOLD := Color("#FFD56B")        # novcic, isti kao u headeru
const GOLD_EDGE := Color("#D6A82F")        # COIN_GOLD, 20 % tamnije
const UNLOCK_GOLD_EDGE := Color("#BA9D3B") # UiPalette.GOLD, 20 % tamnije
const RIM_EDGE := Color("#CBC2B6")         # WARM_WHITE #FFF8F0, 20 % tamnije
const WELL := Color("#22342A")             # livada #293D2E, 20 % tamnije
const WELL_EDGE := Color("#16211B")        # WELL, 30 % tamnije
const MEADOW_BG := Color("#2E4733")        # stara livada; Camp stranica je PAGE_BG
const PAGE_BG := Color("#4E3F5A")          # dusk heather, uz chrome #2A2233
const PAGE_SHADOW := Color(0.078, 0.055, 0.102, 0.34)
const DARK_INK := Color("#1A1A14")         # tekst na tintu sezone
const SUB_INK := Color("#555C5E")          # INK posvijetljen do 6,5:1 na krem
const TAB_INK := Color("#4A5153")          # neaktivan tab, 7,7:1 na krem
const SEASON_INK := Color("#3D3D33")       # DARK_INK posvijetljen, 7,3:1 na tintu
const SEASON_INK_DIM := Color("#44443A")   # Unlock kad nedostaje, 8,0:1
const DISABLED_EDGE := Color("#B6B6B2")
const DISABLED_INK := Color("#5C5C58")     # 5,3:1 na RARITY_BG_LOCKED
const TRADE_DISABLED_INK := Color("#5C6264")
const TAB_INACTIVE_BG := Color("#F1EBE4")       # INK 6 % na krem, puna boja
const TAB_INACTIVE_EDGE := Color("#D9D3CC")
const TAB_COUNT_INACTIVE_BG := Color("#E6DFD8")
const TRADE_DISABLED_BG := Color("#EAE4DD")
const TRADE_DISABLED_EDGE := Color("#C9C4BE")
const COIN_BUMP := Color("#FFF5D1")
const MINT_EDGE := Color("#7FC9AC")        # MINT, 20 % tamnije
const HOLD_FREEZE := Color("#FFDCC2")      # PEACH desaturisan, zamrznut fill
const WARN_PINK := Color("#FFCCD5")        # prodaja rezervisanog
const WARN_PINK_EDGE := Color("#E89AAA")
const BURST := Color(1.0, 0.961, 0.820, 0.55)       # #FFF5D1 @ 55 %
const SHADOW := Color(0.078, 0.102, 0.086, 0.26)    # #141A16 @ 26 %
const SHADOW_CHIP := Color(0.078, 0.102, 0.086, 0.24)

# --- Tintovi sezona (kartica SeasonLink) ---
const SEASON_FROST := Color("#C5D5E8")
const SEASON_FROST_EDGE := Color("#9FB4CC")
const SEASON_LANTERN := Color("#C9B8E0")
const SEASON_LANTERN_EDGE := Color("#A193B3")
const SEASON_AMBER := Color("#E8C48A")
const SEASON_AMBER_EDGE := Color("#BA9D6E")

# --- Vertikalni budzet: 24 + 318 + 20 + 1247 + 24 = 1633 ---
const PAGE_H := 1633
const PAGE_PAD := 24
const CONTENT_H := 1585                # PAGE_H - 2 * PAGE_PAD
const SEASON_H := 318                  # hero: ikona 128 + ime cvijeta (bilo 276)
const SECTION_GAP := 20                # fiksan razmak; StackGap vise ne postoji
const SECTION_H := 1247                # CONTENT_H - SEASON_H - SECTION_GAP
const SECTION_H_NO_SEASON := 1585      # kad nema kartice sezone
const SECTION_PAD := 18
## HTML je border-box (rub unutar 1032); u Godotu content margin ne ukljucuje rub.
const SECTION_BORDER := 2
const SECTION_INNER_GAP := 14
const SECTION_W := 1032
const SECTION_INNER_W := 992

# --- Sekcija: tabovi, grid, Trade bar ---
const TABS_H := 120
const TAB_ICON := 76
const TAB_ICON_ART := 44
const TAB_COUNT_H := 56
const TAB_COUNT_MIN_W := 80
const TAB_PAD := 18
const TAB_GAP := 14
const GRID_COLS := 2
const GRID_GAP := 14
const TRADE_H := 152
const TRADE_H_STRIP := 224             # + ReservedWarning 60 + gap 12
const MERGE_MIN := 4
const GATE_MIN := 50
## Build 21 (10h T7): vrata prije prvog spoja (gate_min).
const FIRST_GATE_MIN := 8
## Najviše sjemenki u jednoj merge rundi (FIX-TEL-2 2026-11-12). Ostatak čeka sljedeću rundu.
const GATE_MAX := 200
const MERGE_MARK := Vector2(64, 42)
const MERGE_MARK_ICON := 40
const MERGE_LINE_H := 48
const MERGE_LINE_GAP := 12
const MERGE_LINE_ICON := 34
const MINT := Color("#A8E6CF")
const MERGE_LAST := Color("#FFE8B8")
const T_MERGE_MARK := 0.14
const T_MERGE_LINE := 0.16                   # TradeBar 152 ↔ 212 kad se linija pojavi / nestane
const UP_LEVELS := 4
## Cijena nivoa nadogradnje (indeks = trenutni nivo 0…3): ★3 cvjetovi sezone + coini. Balans
## ciklus 1 (2026-10-21): ranije 2 ★3 + 10 / 20 / 40 / 60 — coini su bili u velikom višku.
## Cijena Boosta po levelu (FIX-TEL-3 2026-11-12, na zahtjev) — T3 cvjetovi sezone:
##   level 1 = 5 × prvi ljubičasti (★2), level 2 = 10 × drugi ljubičasti (★2),
##   level 3 = 2 × zlatni (★3), level 4 = 5 × zlatni (★3). Ranije ★3 × 2, 2, 3, 3.
## UP_FLOWER_SLOT: koji cvijet sezone plaća level (0 = prvi ★2, 1 = drugi ★2, 2 = ★3).
const UP_FLOWER_COSTS: Array[int] = [5, 10, 2, 5]
const UP_FLOWER_SLOT: Array[int] = [0, 1, 2, 2]
const UP_SLOT_STAR3 := 2
const UP_COIN_COST: Array[int] = [100, 250, 500, 800]
const TWIN_STEP := 0.08
## Boost „Auto Merge“ (build 22, na zahtjev vlasnika): sekunde između dva auto spoja u Areni po
## nivou (0 = isključeno). docs/06-production/build-22/boost-auto-merge.md
const AUTO_MERGE_SEC: Array[float] = [0.0, 8.0, 6.0, 4.0, 2.0]
const UP_CAN := "can"
const UP_SHORT_FLOWER := "short_flower"
const UP_SHORT_COIN := "short_coin"
const UP_SHORT_BOTH := "short_both"
const UP_MAX := "max"
const TRADE_PAD := 14
const TRADE_ROW_H := 120
const TRADE_ART := 104
const TRADE_ART_SEED := 84
const TRADE_ART_FLOWER := 88
const TRADE_BTN := Vector2(300, 120)
const TRADE_BTN_ICON := 40
const WARN_STRIP_H := 60
const WARN_ICON := 32
const FEEDBACK_H := 62
const FEEDBACK_OFFSET := Vector2(-16, -20)   # gornji desni ugao bara
const FEEDBACK_COIN := 30
## Novcic koji na svaki tik drzanja odleti do coin chipa u headeru (max 3 ziva).
const FLY_COIN := 44
const FLY_COIN_MAX := 3
const COIN_BUMP_RING := 6
const EMPTY_ART := 120
const EMPTY_ART_ICON := 56
const EMPTY_CTA_H := 120            # dodir
const EMPTY_CTA_VISUAL_H := 100     # panel unutar dodira
const EMPTY_GAP := 28

# --- Chip ---
const CHIP_SIZE := Vector2(489, 176)
const CHIP_H_RESERVED := 176           # v2: badge ide u red pipsa, visina ista
const CHIP_PAD := 14
const CHIP_PAD_SELECTED := 11          # border 2 -> 5, ukupna sirina ista
const CHIP_BORDER := 2
const CHIP_BORDER_SELECTED := 5
const CHIP_ART_FRAME := 128
const CHIP_ART_FRAME_RADIUS := 28      # cvijet; sjeme je krug
const CHIP_ART_SEED := 104
const CHIP_ART_FLOWER := 108
const CHIP_BODY_W := 315               # 489 - 2*(14+2) - 128 - 14
const CHIP_LIFT := 0                   # bez pomaka — gornji rub odabira ostaje u chipu
## Razmak iznad prvog reda. Scroll reze sve sto viri iznad y=0, a tabovi su
## odmah iznad, pa bi gornji okvir odabranog chipa inace nestao.
const GRID_TOP_PAD := 12
const PILL_H := 52
const PILL_GAP := 10
const PILL_ICON := 30
const PRICE_COIN := 32
const BADGE_H := 42
const BADGE_ICON := 28
const FONT_CHIP_NAME := 38
const FONT_COUNT := 42
const FONT_PRICE := 42
const FONT_BADGE := 34

# --- Tekst ---
const FONT_TAB := 46
const FONT_TAB_COUNT := 42
const FONT_TRADE_LABEL := 42
const FONT_BTN := 46
## Podnaslov na CampButtonu Camp vise ne koristi; Shop ga koristi (ui_shop_buttons).
const FONT_BTN_SUB := 38
const FONT_WARN := 36
const FONT_FEEDBACK := 42
const FONT_EMPTY_TITLE := 46
const FONT_EMPTY_CTA := 42
const FONT_SEASON_NAME := 56
const FONT_SEASON_FLOWER := 42
const FONT_SEASON_VALUE := 48
const FONT_UNLOCK := 48
## Emboldening za 800/900 tezine (Nunito u mockupu, default font u igri).
const HEAVY := 0.5
const SEMI := 0.25

# --- SeasonLink ---
const SEASON_W := 1032
const SEASON_PAD := 22
const SEASON_GAP := 20
const SEASON_HEAD_H := 120
const SEASON_PROGRESS_H := 128
const SEASON_PROGRESS_GAP := 24
const SEASON_ICON := 56
const SEASON_ART_FRAME := 128
const SEASON_ART_RADIUS := 28
const SEASON_ART_BORDER := 3
const SEASON_ART := 108
const SEASON_BAR_H := 18
const SEASON_SPLIT_W := 5
const SEASON_SPLIT_H := 128
const SEASON_COIN_COL_W := 310
const SEASON_COIN_BAR_INDENT := 70
const SEASON_FLOWER_GAP := 20
const SEASON_NAME_W := 471
const UNLOCK_BTN := Vector2(300, 120)
const UNLOCK_LOCK_ICON := 40
const BURST_SIZE := 520
const BURST_BORDER := 14

# --- Trajanja animacija (sekunde) ---
const T_CHIP_SELECT := 0.12
const T_CHIP_PRESS := 0.08
const T_TAP_POP := 0.09
const T_TAP_FLY := 0.26
const T_TAP_FADE := 0.08
const T_HOLD_RESET := 0.14
const T_AUTO_SWITCH := 0.20
const T_HOLD_STOP := 0.14
const T_TAB_CHANGE := 0.16
const T_TAP_FILL_DRAIN := 0.30
const T_HOLD_RAMP := 0.30
const T_FLY_COIN := 0.26
const T_COIN_BUMP := 0.14
const TAB_SLIDE_PX := 24.0
const T_UNLOCK_BURST := 0.42
const T_UNLOCK_FILL := 0.20
## Poslije bursta ostane toliko prije skoka na Home (da se "unlocked" procita).
const T_UNLOCK_LINGER := 0.45

# --- Stanja (stringovi da smoke testovi mogu porediti) ---
const CHIP_IDLE := "idle"
const CHIP_SELECTED := "selected"
const CHIP_PRESSED := "pressed"
const CHIP_DISABLED := "disabled"

const TRADE_IDLE := "idle"
const TRADE_HOLD := "hold"
const TRADE_WARN := "warn"
const TRADE_HOLD_STOP := "holdstop"
const TRADE_DISABLED := "disabled"

const SEASON_SHORT := "short"
const SEASON_READY := "ready"
const SEASON_UNLOCKING := "unlocking"

const TAB_SEEDS := "seeds"
const TAB_FLOWERS := "flowers"


# --- Pomocne ---

## Visina Trade bara za dato stanje. Stanja s upozorenjem su 224 px.
static func trade_height(state: String) -> int:
	return TRADE_H_STRIP if state == TRADE_WARN or state == TRADE_HOLD_STOP else TRADE_H


## Sekcija je fiksna (v2): ne zavisi od broja tipova, pa nema rupe u sredini stranice.
static func section_height(hero_visible: bool) -> int:
	return SECTION_H if hero_visible else SECTION_H_NO_SEASON


## Visina liste unutar fiksne sekcije — ostatak poslije tabova i Trade bara.
static func grid_budget(state: String, hero_visible: bool = true) -> int:
	var chrome := 2 * (SECTION_PAD + SECTION_BORDER) + TABS_H + 2 * SECTION_INNER_GAP
	return section_height(hero_visible) - chrome - trade_height(state)


static func is_mergeable(count: int) -> bool:
	return count >= MERGE_MIN


## Cijeli stog ulazi samo ako ga ima >= 4. Sitni daju 0.
static func gate_count(counts: Array) -> int:
	var n := 0
	for c in counts:
		if int(c) >= MERGE_MIN:
			n += int(c)
	return n


static func gate_open(counts: Array, first_merge_done: bool = true) -> bool:
	return gate_count(counts) >= gate_min(first_merge_done)


## Build 21 (10h T7): prva runda Arene (dok prvi spoj nije urađen) traži FIRST_GATE_MIN — dvije gomile
## po 4, prvi spoj za ~2 runa umjesto 10+ min. Poslije GATE_MIN kao prije. Stanje daje GameState.arena_gate_min().
static func gate_min(first_merge_done: bool) -> int:
	return GATE_MIN if first_merge_done else FIRST_GATE_MIN


static func merge_mark_style(last: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = MERGE_LAST if last else MINT
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(int(MERGE_MARK.y / 2.0))
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	s.content_margin_top = 1.0
	s.content_margin_bottom = 1.0
	return s


## "" = sakrij (tip ispod 4 ili Flowers tab).
static func merge_line_text(count: int) -> String:
	if count < MERGE_MIN:
		return ""
	if count == MERGE_MIN:
		return "Arena takes all 4 · sell 1 and none go"
	return "Arena takes all %d" % count


static func trade_height_v3(state: String, merge_line: bool) -> int:
	return trade_height(state) + (MERGE_LINE_GAP + MERGE_LINE_H if merge_line else 0)


static func grid_budget_v3(state: String, hero_visible: bool, merge_line: bool) -> int:
	var chrome := 2 * (SECTION_PAD + SECTION_BORDER) + TABS_H + 2 * SECTION_INNER_GAP
	return section_height(hero_visible) - chrome - trade_height_v3(state, merge_line)


static func twin_chance(level: int) -> float:
	return TWIN_STEP * float(clampi(level, 0, UP_LEVELS))


## Interval Auto Merge boosta za nivo (0 = isključeno).
static func auto_merge_interval(level: int) -> float:
	return AUTO_MERGE_SEC[clampi(level, 0, AUTO_MERGE_SEC.size() - 1)]


## spendable_flowers = ★3 te sezone minus Kept (nikad < 0).
static func upgrade_state(level: int, spendable_flowers: int, coins: int) -> String:
	if level >= UP_LEVELS:
		return UP_MAX
	var ok_f := spendable_flowers >= upgrade_flower_cost(level)
	var ok_c := coins >= int(UP_COIN_COST[clampi(level, 0, UP_COIN_COST.size() - 1)])
	if ok_f and ok_c:
		return UP_CAN
	if not ok_f and not ok_c:
		return UP_SHORT_BOTH
	return UP_SHORT_FLOWER if not ok_f else UP_SHORT_COIN


static func upgrade_coin_cost(level: int) -> int:
	return int(UP_COIN_COST[clampi(level, 0, UP_COIN_COST.size() - 1)])


static func upgrade_flower_cost(level: int) -> int:
	return int(UP_FLOWER_COSTS[clampi(level, 0, UP_FLOWER_COSTS.size() - 1)])


## Koji cvijet sezone plaća ovaj level: 0 = prvi ★2, 1 = drugi ★2, UP_SLOT_STAR3 = ★3.
static func upgrade_flower_slot(level: int) -> int:
	return int(UP_FLOWER_SLOT[clampi(level, 0, UP_FLOWER_SLOT.size() - 1)])


## Season Kit faza 2: kartica sezone crta recept "camp" (season_link_card.gd); tint ostaje
## za badge rezervisanog cvijeća (Kept · N / M) i rezervu kartice bez recepta.
static func season_tint(season_id: String) -> Color:
	match season_id:
		"lantern_meadow":
			return SEASON_LANTERN
		"amber_canopy":
			return SEASON_AMBER
		"frost_orchard":
			return SEASON_FROST
		_:
			# Plaćene sezone na link kartici (2026-10-16): svijetla boja livade sezone.
			return UiHomeField.MEADOW_GROUND.get(season_id, SEASON_FROST)


## Pilula s imenom sezone na sheetu nadogradnji (camp v3 SeasonTitle) — radi za svih 8
## sezona: Country Bloom iz paketa, Frost / Lantern / Amber kao kartica u Campu, ostale
## iz Season Kita (page tint, 7 % tamniji, da se vidi na krem sheetu). Tekst je DARK_INK.
const SEASON_COUNTRY := Color("#E6F2DB")
const SEASON_COUNTRY_EDGE := Color("#B8C2AF")


static func sheet_season_tint(season_id: String) -> Color:
	match season_id:
		"country_bloom":
			return SEASON_COUNTRY
		"frost_orchard", "lantern_meadow", "amber_canopy":
			return season_tint(season_id)
		_:
			return UiSeasons.page_color(season_id, SEASON_COUNTRY).darkened(0.07)


static func sheet_season_tint_edge(season_id: String) -> Color:
	match season_id:
		"country_bloom":
			return SEASON_COUNTRY_EDGE
		"frost_orchard", "lantern_meadow", "amber_canopy":
			return season_tint_edge(season_id)
		_:
			return UiSeasons.page_color(season_id, SEASON_COUNTRY).darkened(0.24)


static func season_tint_edge(season_id: String) -> Color:
	match season_id:
		"lantern_meadow":
			return SEASON_LANTERN_EDGE
		"amber_canopy":
			return SEASON_AMBER_EDGE
		"frost_orchard":
			return SEASON_FROST_EDGE
		_:
			return season_tint(season_id).darkened(0.24)


## FIX-TEL-8d: raritet (podloga chipa, okvir arta, pločice plaćene sezone) ide samo kroz
## UiPalette.rarity_* — ovdje nema vlastitih nijansi ni zvjezdica.


static func alpha(color: Color, a: float) -> Color:
	return Color(color.r, color.g, color.b, a)


static var _tight_fonts: Dictionary = {}


## Font s line-heightom kao u mockupu (`font: 900 46px/1`). Default font ima
## visinu reda ~1,36 em — bez ovoga chip od 176 px ne primi ime + red oznake + pillove.
static func tight_font(font_px: int, embolden: float = HEAVY, line_height: float = 1.0) -> Font:
	var key := "%d_%.2f_%.2f" % [font_px, embolden, line_height]
	if _tight_fonts.has(key):
		return _tight_fonts[key] as Font
	var base := ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_embolden = embolden
	var extra := base.get_height(font_px) - float(font_px) * line_height
	var trim := int(ceil(extra * 0.5))
	fv.spacing_top = -trim
	fv.spacing_bottom = -trim
	_tight_fonts[key] = fv
	return fv


## Label u Camp stilu: velicina, tezina, boja; bez automatskog skracivanja.
static func style_label(
	label: Label, font_px: int, color: Color, embolden: float = HEAVY, line_height: float = 1.0
) -> void:
	label.add_theme_font_override("font", tight_font(font_px, embolden, line_height))
	label.add_theme_font_size_override("font_size", font_px)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- StyleBoxFlat fabrike ---

static func _shadow(s: StyleBoxFlat, color: Color, offset: float, blur: int) -> void:
	s.shadow_color = color
	s.shadow_offset = Vector2(0, offset)
	s.shadow_size = blur


## Panel sekcije (StashSection).
static func section_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UiPalette.WARM_WHITE
	s.border_color = alpha(INK, 0.16)
	s.set_border_width_all(SECTION_BORDER)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_CTA)
	s.set_content_margin_all(SECTION_PAD + SECTION_BORDER)
	_shadow(s, PAGE_SHADOW, 8, 8)
	return s


## Chip u listi. `state` je jedna od CHIP_* konstanti. `lift` pomjera crtez
## (ne node) prema gore — grid zadrzava raspored.
static func chip_style(state: String, rarity: int, lift: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	var bg := UiPalette.rarity_bg_color(rarity)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	var pad := CHIP_PAD
	match state:
		CHIP_SELECTED:
			s.bg_color = bg.lerp(Color.WHITE, 0.14)
			s.border_color = UiPalette.PEACH
			s.set_border_width_all(CHIP_BORDER_SELECTED)
			pad = CHIP_PAD_SELECTED
			_shadow(s, alpha(SHADOW_CHIP, 0.30), 10, 8)
		CHIP_PRESSED:
			s.bg_color = Color(bg.r * 0.92, bg.g * 0.92, bg.b * 0.92, bg.a)
			s.border_color = UiPalette.PEACH
			s.set_border_width_all(CHIP_BORDER_SELECTED)
			pad = CHIP_PAD_SELECTED
			_shadow(s, SHADOW_CHIP, 3, 3)
		CHIP_DISABLED:
			s.bg_color = UiPalette.RARITY_BG_LOCKED
			s.border_color = DISABLED_EDGE
			s.set_border_width_all(CHIP_BORDER)
			_shadow(s, alpha(SHADOW_CHIP, 0.16), 4, 4)
		_:
			s.bg_color = bg
			s.border_color = UiPalette.rarity_edge_color(rarity)
			s.set_border_width_all(CHIP_BORDER)
			_shadow(s, SHADOW_CHIP, 6, 6)
	s.set_content_margin_all(pad)
	if lift > 0.0:
		s.expand_margin_top = lift
		s.expand_margin_bottom = -lift
		s.content_margin_top = pad - lift
		s.content_margin_bottom = pad + lift
	return s


## Ink na chipu — jedini slucaj kad se mijenja je "nema zaliha".
static func chip_ink(state: String) -> Color:
	return DISABLED_INK if state == CHIP_DISABLED else INK


## Okvir za art (FIX-TEL-8d): oblik kaže šta je (sjeme = krug, cvijet = zaobljen kvadrat), boja
## kaže raritet — podloga UiPalette.rarity_bg_color, rub rarity_deep_color (na chipu iste boje
## rub drži disk čitljivim). `rarity` 0 = bez rariteta (ikona taba) → neutralni krem tiera.
static func art_frame_style(seed: bool, side: float, radius: int, border: int = 3, rarity: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	if rarity > 0:
		s.bg_color = UiPalette.rarity_bg_color(rarity)
		s.border_color = UiPalette.rarity_deep_color(rarity)
	else:
		s.bg_color = UiPalette.TIER_FRAME_BG
		s.border_color = UiPalette.TIER_FRAME_EDGE
	s.set_border_width_all(border)
	s.set_corner_radius_all(int(side / 2.0) if seed else radius)
	s.corner_detail = 16
	return s


## Tamni well u okviru (isti obrazac kao Arena chip).
static func art_well_style(seed: bool, side: float, radius: int, border: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = WELL
	s.border_color = WELL_EDGE
	s.set_border_width_all(border)
	s.set_corner_radius_all(int(side / 2.0) if seed else radius)
	s.corner_detail = 16
	return s


## Brojac (sjeme ili kristal) na chipu.
static func count_pill_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(UiPalette.WARM_WHITE, 0.70)
	s.border_color = alpha(INK, 0.20)
	s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS + 2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s


## Cijena po komadu. Uvijek nosi rijec "each".
static func price_pill_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UiPalette.PRICE_BG
	s.border_color = GOLD_EDGE
	s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS + 2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	return s


## Badge za rezervisano cvijece. `at_floor` = broj je na granici. `boost` = cuva ga samo boost
## (FIX-TEL-9e): tint sezone sheeta boostova (ista pilula kao naslov sheeta), ne sljedece sezone.
static func reserved_badge_style(season_id: String, at_floor: bool, boost: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	if at_floor:
		s.bg_color = UiPalette.PRICE_BG
		s.border_color = GOLD_EDGE
		s.set_border_width_all(3)
	elif boost:
		s.bg_color = sheet_season_tint(season_id)
		s.border_color = sheet_season_tint_edge(season_id)
		s.set_border_width_all(2)
	else:
		s.bg_color = season_tint(season_id)
		s.border_color = season_tint_edge(season_id)
		s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS + 2)
	s.content_margin_left = 16
	s.content_margin_right = 16
	return s


## Uvijek "Kept · N / M"; na granici se mijenja samo stil (amber), ne tekst.
static func reserved_badge_text(have: int, need: int, _at_floor: bool = false) -> String:
	return "Kept · %d / %d" % [mini(have, need), need]


## Overlay koji pojacava odabir (iznad chipa, bez hit-testa).
static func select_mark_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = alpha(INK, 0.55)
	s.set_border_width_all(4)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL - 5)
	return s


## Tab u redu Seeds | Flowers.
static func tab_style(active: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	if active:
		s.bg_color = UiPalette.PEACH
		s.border_color = UiPalette.PEACH_EDGE
		s.set_border_width_all(4)
	else:
		# Puna boja umjesto alpha podloge — kontrast teksta ne ovisi o pozadini.
		s.bg_color = TAB_INACTIVE_BG
		s.border_color = TAB_INACTIVE_EDGE
		s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	s.content_margin_left = TAB_PAD
	s.content_margin_right = TAB_PAD
	return s


static func tab_ink(active: bool) -> Color:
	return INK if active else TAB_INK


static func tab_sub_ink(active: bool) -> Color:
	return INK if active else SUB_INK


## Brojac tipova na tabu.
static func tab_count_style(active: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(UiPalette.WARM_WHITE, 0.80) if active else TAB_COUNT_INACTIVE_BG
	s.border_color = alpha(INK, 0.20)
	s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS + 2)
	s.content_margin_left = 16
	s.content_margin_right = 16
	return s


## "Merge" precica na kraju reda tabova. Vodi na Arena tab.
static func shortcut_style(pressed: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = MINT_EDGE.lerp(UiPalette.MINT, 0.5) if pressed else UiPalette.MINT
	s.border_color = MINT_EDGE
	s.set_border_width_all(3)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	return s


## Panel Trade bara.
static func trade_bar_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UiPalette.WARM_WHITE
	s.border_color = alpha(INK, 0.18)
	s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	s.set_content_margin_all(TRADE_PAD)
	_shadow(s, SHADOW_CHIP, 6, 6)
	return s


## Trade dugme. `state` je jedna od TRADE_* konstanti.
static func trade_button_style(state: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	s.set_border_width_all(3)
	match state:
		TRADE_HOLD:
			s.bg_color = UiPalette.PEACH_EDGE
			s.border_color = UiPalette.PEACH_EDGE
		TRADE_HOLD_STOP:
			s.bg_color = HOLD_FREEZE
			s.border_color = UiPalette.PEACH_EDGE
		TRADE_WARN:
			s.bg_color = WARN_PINK
			s.border_color = WARN_PINK_EDGE
		TRADE_DISABLED:
			s.bg_color = TRADE_DISABLED_BG
			s.border_color = TRADE_DISABLED_EDGE
		_:
			s.bg_color = UiPalette.PEACH
			s.border_color = UiPalette.PEACH_EDGE
	return s


static func trade_button_ink(state: String) -> Color:
	return TRADE_DISABLED_INK if state == TRADE_DISABLED else INK


## Jedna rijec, bez podnaslova — stanje nose boja i ikona.
static func trade_button_text(state: String) -> String:
	match state:
		TRADE_HOLD:
			return "Trading"
		TRADE_HOLD_STOP:
			return "Sell 1"
	return "Trade"


## Ime ikone na dugmetu ("" = bez ikone). Rjesava ga UiAssets u trade baru.
static func trade_button_icon(state: String) -> String:
	match state:
		TRADE_WARN:
			return "icon_lock"
		TRADE_HOLD_STOP:
			return "icon_hold_stop"
	return ""


## Fill = prodani dio gomile tokom ovog drzanja (sold / (sold + ostatak)).
static func hold_fill_ratio(sold: int, sellable_left: int) -> float:
	var total := sold + sellable_left
	return 0.0 if total <= 0 else clampf(float(sold) / float(total), 0.0, 1.0)


## Fill koji prati drzanje. Kad drzanje stane, fill se zamrzne u HOLD_FREEZE.
static func hold_fill_color(state: String) -> Color:
	return HOLD_FREEZE if state == TRADE_HOLD_STOP else UiPalette.PEACH


## Strip iznad reda u Trade baru. `stop` = amber (drzanje stalo); inace pink.
static func warn_strip_style(stop: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UiPalette.PRICE_BG if stop else WARN_PINK
	s.border_color = GOLD_EDGE if stop else WARN_PINK_EDGE
	s.set_border_width_all(2)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS + 2)
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s


## Tekst stripa. `season_name` je citljivo ime onoga ko cuva (sezona, boost ili oboje — vidi
## reserve_who_text), ne id. `plural` = vise imena („Frost Orchard & Magnet need …").
static func warn_strip_text(stop: bool, season_name: String, need: int, left: int, plural: bool = false) -> String:
	if stop:
		return "Hold stopped · %s %s %d" % [season_name, "keep" if plural else "keeps", need]
	return "%s %s %d more of these" % [season_name, "need" if plural else "needs", left]


## FIX-TEL-9e · imena boostova (kartice sheeta na Homeu i tekstovi rezerve u Campu).
const BOOST_NAMES := {"magnet": "Magnet", "loot": "Loot Boost", "twin": "Twin Seeds", "automerge": "Auto Merge"}
const S_BOOSTS := "Boosts"


static func boost_name(track: String) -> String:
	return str(BOOST_NAMES.get(track, track.capitalize()))


## Ko čuva cvijet: sezona i / ili boostovi. Jedan boost = njegovo ime, dva = „A & B", tri = „Boosts";
## sezona ide prva („Frost Orchard & Magnet", „Frost Orchard & Boosts"). Vraća [tekst, plural].
static func reserve_who(season_name: String, tracks: Array) -> Array:
	var boosts := ""
	if tracks.size() == 1:
		boosts = boost_name(str(tracks[0]))
	elif tracks.size() == 2 and season_name.is_empty():
		boosts = "%s & %s" % [boost_name(str(tracks[0])), boost_name(str(tracks[1]))]
	elif tracks.size() >= 2:
		boosts = S_BOOSTS
	if season_name.is_empty():
		return [boosts, tracks.size() >= 2]
	if boosts.is_empty():
		return [season_name, false]
	return ["%s & %s" % [season_name, boosts], true]


## "+N" pop iznad Trade dugmeta, leti do coin chipa u headeru.
static func feedback_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = COIN_GOLD
	s.border_color = GOLD_EDGE
	s.set_border_width_all(3)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS + 4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	_shadow(s, alpha(SHADOW_CHIP, 0.28), 6, 6)
	return s


## Kartica sljedece sezone (hero, 1032 x 422).
static func season_card_style(season_id: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = season_tint(season_id)
	s.border_color = season_tint_edge(season_id)
	s.set_border_width_all(3)
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_CTA)
	s.set_content_margin_all(SEASON_PAD)
	_shadow(s, PAGE_SHADOW, 8, 8)
	return s


## Kartica sezone s kitom (Season Kit faza 2): panel ne crta ništa osim razmaka — recept
## "camp", rub 3 #2D3436 i jedna tvrda sjena 0 8 0 crta season_link_card.gd.
static func season_card_kit_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_CTA)
	s.set_content_margin_all(SEASON_PAD)
	return s


static func split_line_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(DARK_INK, 0.22)
	s.set_corner_radius_all(3)
	return s


## Podloga trake napretka na kartici sezone.
static func progress_track_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(DARK_INK, 0.20)
	s.set_corner_radius_all(int(SEASON_BAR_H / 2.0))
	return s


## Ispuna trake. `coins` = novcici (gold), inace cvijece (krem).
static func progress_fill_style(coins: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = COIN_GOLD if coins else UiPalette.WARM_WHITE
	s.set_corner_radius_all(int(SEASON_BAR_H / 2.0))
	return s


## Unlock dugme. `state` je jedna od SEASON_* konstanti.
static func unlock_button_style(state: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	s.set_border_width_all(3)
	match state:
		SEASON_READY:
			s.bg_color = UiPalette.GOLD
			s.border_color = UNLOCK_GOLD_EDGE
		SEASON_UNLOCKING:
			s.bg_color = COIN_GOLD
			s.border_color = GOLD_EDGE
		_:
			s.bg_color = alpha(UiPalette.WARM_WHITE, 0.55)
			s.border_color = alpha(DARK_INK, 0.30)
	return s


static func unlock_button_ink(state: String) -> Color:
	if state == SEASON_READY or state == SEASON_UNLOCKING:
		return INK
	return SEASON_INK_DIM


## Plaćena sezona na link kartici (sve besplatne otključane): dugme = cijena.
const S_PREMIUM_SEASON := "Premium season"
const S_PREMIUM_FLOWERS := "%d new flowers"
const S_BUYING := "…"
const S_PURCHASE_CANCELLED := "Purchase cancelled"

## Plaćena kartica (design_handoff_run_pickups · camp_paid_card.json): red ispod imena = oznaka
## „Special" (SpecialTag M, design_handoff_ads_only) + „6 new flowers" (kolona 312) i red od 6
## cvjetova sezone u okvirima po rijetkosti.
const PAID_OFFER_H := 128
const PAID_LEFT_W := 312
const PAID_GAP := 20
const PAID_COUNT_FONT := 42
const PAID_TILE := 100
const PAID_TILE_GAP := 10
const PAID_TILE_RADIUS := 22
const PAID_WELL_INSET := 6
const PAID_WELL_RADIUS := 15
const PAID_WELL := Color("#22342A")
const PAID_ART := 84
const PAID_BTN_PRICE := Color("#E8C44A")
const PAID_BTN_PRICE_EDGE := Color("#BA9D3B")
const PAID_BTN_BUSY := Color("#FFD56B")
const PAID_BTN_BUSY_EDGE := Color("#D6A82F")
const PAID_DROP := Color(18.0 / 255.0, 28.0 / 255.0, 22.0 / 255.0, 0.42)
const PAID_TOAST_LIFE := 1.6


## Dugme s cijenom. price: zlatno + tvrda sjena 0 6 0; buying / burst: svjetlije zlato, bez sjene.
static func paid_button_style(busy: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(20)
	s.set_border_width_all(3)
	s.anti_aliasing = true
	s.bg_color = PAID_BTN_BUSY if busy else PAID_BTN_PRICE
	s.border_color = PAID_BTN_BUSY_EDGE if busy else PAID_BTN_PRICE_EDGE
	if not busy:
		s.shadow_color = PAID_DROP
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, 6)
	return s


## Okvir cvijeta plaćene sezone = boja rariteta (FIX-TEL-8d; bilo krem / mint / coin gold).
static func paid_tile_style(rarity: int) -> StyleBoxFlat:
	return UiPalette.rarity_frame_style(rarity, PAID_TILE_RADIUS, 3)


static func paid_well_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PAID_WELL
	s.set_corner_radius_all(PAID_WELL_RADIUS)
	s.anti_aliasing = true
	return s


## „Purchase cancelled": krem pilula, rub 3, tvrda sjena 0 6 0.
static func paid_toast_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UiPalette.WARM_WHITE
	s.border_color = INK
	s.set_border_width_all(3)
	s.set_corner_radius_all(20)
	s.content_margin_left = 24.0
	s.content_margin_right = 24.0
	s.shadow_color = PAID_DROP
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 6)
	s.anti_aliasing = true
	return s


## Jedna rijec. Koliko fali vec pisu trake napretka iznad dugmeta.
static func unlock_button_text(state: String) -> String:
	return "Unlocked" if state == SEASON_UNLOCKING else "Unlock"


## Prsten koji pukne kad sezona bude otkljucana (bez blura, samo border).
static func unlock_burst_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = BURST
	s.set_border_width_all(BURST_BORDER)
	s.set_corner_radius_all(int(BURST_SIZE / 2.0))
	s.corner_detail = 24
	return s


## Prazno stanje: okvir za ikonu (mockup je isprekidan; ovdje pun rub).
static func empty_art_style(seed: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(INK, 0.05)
	s.border_color = alpha(INK, 0.28)
	s.set_border_width_all(4)
	s.set_corner_radius_all(int(EMPTY_ART / 2.0) if seed else 26)
	s.corner_detail = 16
	return s


## CTA u praznom stanju: panel 100 px unutar 120 px dodira ("Open meadow" + ikona strelice).
const EMPTY_CTA_ICON := 40.0
static func empty_cta_style(pressed: bool = false) -> StyleBoxFlat:
	var s := shortcut_style(pressed)
	s.content_margin_left = 36
	s.content_margin_right = 36
	s.expand_margin_top = -0.5 * (EMPTY_CTA_H - EMPTY_CTA_VISUAL_H)
	s.expand_margin_bottom = -0.5 * (EMPTY_CTA_H - EMPTY_CTA_VISUAL_H)
	return s


## Prsten preko coin chipa u headeru dok drzanje prodaje (bez blura).
static func coin_bump_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = COIN_BUMP
	s.set_border_width_all(COIN_BUMP_RING)
	s.set_corner_radius_all(26)
	return s


## Prazan TradeArt kad nema sta prodati.
static func trade_art_empty_style(seed: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(INK, 0.05)
	s.border_color = alpha(INK, 0.28)
	s.set_border_width_all(4)
	s.set_corner_radius_all(int(TRADE_ART / 2.0) if seed else 24)
	s.corner_detail = 16
	return s


# --- FIX-TEL-9d · „fali za boost": oznaka u Campu (čip / duh čip / coin čip gore) ---
## Prsten oko onoga što fali: zasićena roza iz porodice upozorenja (WARN_PINK), da se ne miješa s
## peach odabirom ni s bojama rariteta. Na čipu u listi leži NA rubu (skrol reže sve van chipa);
## oko coin čipa gore stoji MISSING_RING_OUT px van ruba.
const MISSING_RING := Color("#EF5D7A")
const MISSING_RING_W := 7
const MISSING_RING_OUT := 6.0
## Shake (isti obrazac kao Shop „fali coina", UiCoinPrice.T_SHAKE): −12 / 12 / −8 / 8 / 0.
const MISSING_SHAKE: Array[float] = [-12.0, 12.0, -8.0, 8.0, 0.0]
const T_MISSING_SHAKE := 0.32
## Blink prstena: BLINKS puta (gore / dolje po T_MISSING_BLINK), pa ostane upaljen.
const MISSING_BLINKS := 3
const T_MISSING_BLINK := 0.16
const MISSING_BLINK_LOW := 0.15
## Koliko oznaka stoji (s) prije nego se sama ugasi; fade izlaza (auto / dodir).
const T_MISSING_HOLD := 3.2
const T_MISSING_OUT := 0.2
const T_MISSING_TAP_OUT := 0.12
## Duh čip (cvijeta nema u Campu): isprekidan obrub, silueta crteža.
const GHOST_DASH := 18.0
const GHOST_GAP := 12.0
const GHOST_EDGE_W := 4.0
const GHOST_INK := Color(0.176, 0.204, 0.212, 0.45)
const GHOST_FILL := Color(0.176, 0.204, 0.212, 0.04)
const GHOST_SILHOUETTE := Color(0.0, 0.0, 0.0, 0.3)

const S_NEED_MORE := "Need %d more %s"
const S_NEED_FIRST := "Need %d %s"
const S_NEED_COINS := "Need %d more coins"
const S_HINT_MERGE := "Merge its seeds in the Arena"
const S_HINT_CATCH := "Catch its seeds in runs"
const S_HINT_TRADE := "Trade spare seeds for coins"
const S_GHOST_NOTE := "Not in your Camp"


## „Need 3 more Barn Tulip" / „Need 5 Barn Tulip" (nema nijednog).
static func need_flower_text(need: int, have: int, flower_name: String) -> String:
	return (S_NEED_MORE if have > 0 else S_NEED_FIRST) % [need, flower_name]


static func missing_ring_style(radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = MISSING_RING
	s.set_border_width_all(MISSING_RING_W)
	s.set_corner_radius_all(radius)
	s.corner_detail = 12
	s.anti_aliasing = true
	return s


# --- Build 21 (P10 / 10b + g4): Recommended / Not recommended to sell, tačka, Sell all extra ---
# Dizajn bez Claude Design paketa: odluke su u docs/06-production/build-21/P10-10b-camp.md
# (§ Odlučeno). Brief: docs/04-experience/design-drafts/camp-sell-cd-brief.md.

## Crvena za „novo, pogledaj" (topla, uz peach / pink paletu; #E5484D iz briefa je hladniji).
const NOTIFY_RED := Color("#E8504A")
const NOTIFY_RING_W := 4
const TAB_DOT := 36                    # tačka na tabu Flowers
const TAB_DOT_OVERHANG := 10           # koliko viri van taba (gore i desno)
const FOOTER_DOT := 30                 # tačka na Campu u footeru (bez broja)
## Svjetlucanje taba Flowers (shader, TIME): pojas pređe za SWEEP, ciklus PERIOD.
const SHIMMER_PERIOD := 3.0
const SHIMMER_SWEEP := 0.6
const SHIMMER_W := 0.22                # širina pojasa (dio taba)
## Topli breskvasti odsjaj (boja aktivnog taba): bijeli pojas se na kremastom tabu nije vidio
## (slike P10) i izbjeljivao je tekst.
const SHIMMER_COLOR := Color("#FFB88C")  # UiPalette.PEACH
const SHIMMER_ALPHA := 0.55
const SHIMMER_SLOPE := 0.36            # ~20°
const DOT_BREATH := 0.12               # 1 → 1,12 → 1
const DOT_BREATH_SEC := 1.6

## Zaglavlje sekcije (puna širina liste).
const HEAD_MIN_H := 120
const HEAD_RADIUS := 28
const HEAD_BORDER := 2
const HEAD_PAD_X := 20
const HEAD_PAD_Y := 8
const HEAD_DISC := 72
const HEAD_DISC_ICON := 44
const HEAD_GAP := 18
const HEAD_TEXT_GAP := 4
const FONT_HEAD_TITLE := 40
const FONT_HEAD_SUB := 34
const SPLIT_GAP := 28                  # razmak između sekcija
const SPLIT_LINE := 2
const EXTRA_EMPTY_H := 72
const FONT_EXTRA_EMPTY := 36
const SELL_ALL_BTN := Vector2(288, 120)
const FONT_SELL_ALL := 38
const FONT_SELL_ALL_SUB := 34
const FONT_TARGET := 34                # „for Frost Orchard" na čipu rezerve
const HEAD_EXTRA_BG := Color("#DCF1E3")  # MINT 40 % na krem
const HEAD_SEEDS_DISC := MINT

## Skok izbora (rezerva → višak) i Sell all extra.
const T_JUMP_SCROLL := 0.18
const T_JUMP := 0.24
const JUMP_SCALE := 1.06
const JUMP_FLASH := 0.45
const SELL_ALL_COINS_MAX := 6
const SELL_ALL_COIN_GAP := 0.06

const S_EXTRA_TITLE := "Recommended to sell"
const S_EXTRA_SUB := "Extra flowers — sell for coins."
const S_EXTRA_EMPTY := "Nothing extra right now."
const S_KEPT_TITLE := "Not recommended to sell"
const S_KEPT_SUB := "Kept for boosts and the next season."
## Build 22 (izmjena 7): bez „— sell only when the bag is full“.
const S_SEEDS_SUB := "Seeds merge into flowers in the Arena."
## Build 22 (izmjena 6): „Sell all“, a umjesto riječi „coins“ ikona coina uz broj.
const S_SELL_ALL := "Sell all"
const S_SELL_ALL_COINS := "+%s"
const SELL_ALL_COIN := 36
const S_TARGET := "for %s"
const S_SELL_ALL_TITLE := "Sell all?"
const S_SELL_ALL_LINE := "%d %s · %d %s"
const S_SELL_ALL_NOTE := "Kept flowers and seeds stay."
const S_SELL := "Sell"
const S_CANCEL := "Cancel"

const HEAD_EXTRA := "extra"
const HEAD_KEPT := "kept"
const HEAD_SEEDS := "seeds"


static func sell_all_line(flowers: int, kinds: int) -> String:
	return S_SELL_ALL_LINE % [flowers, "flower" if flowers == 1 else "flowers", kinds, "kind" if kinds == 1 else "kinds"]


static func head_style(kind: String, season_id: String = "", boost: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	match kind:
		HEAD_EXTRA:
			s.bg_color = HEAD_EXTRA_BG
			s.border_color = MINT_EDGE
		HEAD_KEPT:
			# Blaga tinta sezone koja čuva cvijeće (kao bedž rezerve), 60 % na krem.
			var tint := sheet_season_tint(season_id) if boost else season_tint(season_id)
			var edge := sheet_season_tint_edge(season_id) if boost else season_tint_edge(season_id)
			s.bg_color = UiPalette.WARM_WHITE.lerp(tint, 0.6)
			s.border_color = edge
		_:
			s.bg_color = TAB_INACTIVE_BG
			s.border_color = TAB_INACTIVE_EDGE
	s.set_border_width_all(HEAD_BORDER)
	s.set_corner_radius_all(HEAD_RADIUS)
	s.content_margin_left = HEAD_PAD_X
	s.content_margin_right = HEAD_PAD_X
	s.content_margin_top = HEAD_PAD_Y
	s.content_margin_bottom = HEAD_PAD_Y
	s.anti_aliasing = true
	return s


static func head_disc_style(kind: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	match kind:
		HEAD_EXTRA:
			s.bg_color = COIN_GOLD
		HEAD_SEEDS:
			s.bg_color = HEAD_SEEDS_DISC
		_:
			s.bg_color = UiPalette.WARM_WHITE
	s.border_color = INK
	s.set_border_width_all(3)
	s.set_corner_radius_all(HEAD_DISC / 2)
	s.anti_aliasing = true
	return s


## Linija između Recommended i Not recommended (INK 15 %).
static func split_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = alpha(INK, 0.15)
	s.set_corner_radius_all(1)
	return s


## Crvena tačka (footer; tab je shader s istim bojama).
static func notify_dot_style(side: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = NOTIFY_RED
	s.border_color = INK
	s.set_border_width_all(NOTIFY_RING_W)
	s.set_corner_radius_all(side / 2)
	s.anti_aliasing = true
	return s


static func sell_all_style(pressed: bool) -> StyleBoxFlat:
	return trade_button_style(TRADE_HOLD if pressed else TRADE_IDLE)
