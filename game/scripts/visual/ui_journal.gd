class_name UiJournal
extends RefCounted

## Journal / Bloom Album — Claude Design handoff (design_handoff_journal/README.md).
## Izmjene 2026-10-12: design_handoff_settings_fixes (prozor liste, tekst ≥ 34).
## Sve mjere u px baze 1080x1920, prenos 1:1. Smjer 1a (Varijanta A, pastel hub) je default.
## Ide u game/scripts/visual/ui_journal.gd. Isti obrazac kao ui_chrome.gd / ui_camp.gd.

# --- Boje (postojeće iz ui_palette / ui_chrome / ui_camp, ništa novo osim CAPTION_INK iz Camp ScrollHint) ---
const PAGE_BG := Color("#FFF8F0")          # UiPalette.WARM_WHITE — Varijanta A
const PAGE_BG_B := Color("#2E4733")        # Camp MeadowBg — Varijanta B
const INK := Color("#2D3436")              # UiPalette.OUTLINE
const SUB_INK := Color("#555C5E")          # 6,5:1 na krem
const CAPTION_INK := Color("#3F4547")      # ≥ 6,2:1 na sve tri rarity boje
const DISABLED_INK := Color("#5C5C58")     # 5,3:1 na RARITY_BG_LOCKED
## FIX-TEL-8d: raritet reda (podloga + rub) dolazi samo iz UiPalette; tier slotovi su
## neutralni (TIER_FRAME_*) — i kristal T3, njega nosi crtež (natpis „T3“ izbačen, FIX-TEL-9f).
const RIM := UiPalette.TIER_FRAME_BG
const RIM_EDGE := UiPalette.TIER_FRAME_EDGE
const COIN_GOLD := Color("#FFD56B")
const GOLD_EDGE := Color("#D6A82F")
const NEW_PINK := Color("#FFCCD5")         # = UiChrome.BADGE_PINK — "novo" svuda
const CHROME_DEEP := Color("#1A241E")

# --- Page ---
const PAGE_H := 1633
const PAD_X := 24
## Zaglavlje bez reda „Album: N blooms kept · M spotted" (izbačen 2026-10-12, −54 = 8 + 46):
## obično 30 + naslov 64 + 24 + 3; zlatno 40 + pločica 92 + 14 + 19.
const HEAD_H := 121
const HEAD_H_GOLD := 165
const HEAD_H_B := 174
const TITLE_FONT := 60
const ACCENT_W := 10
const ACCENT_H := 56

# --- Lista ---
const LIST_TOP := 16
const ROW_H := 200
const ROW_GAP := 20
const SEASON_HEADER_H := 60
const SEASON_HEADER_GAP := 20   # header → prvi red
const SEASON_GAP := 36          # zadnji red → sljedeći header
const LIST_BOTTOM := 24
const SEASON_NAME_FONT := 40
const SEASON_COUNT_FONT := 36
const SEASON_LOCK_ICON := 34

# --- BloomRow ---
const ROW_W_A := 1032
const ROW_W_B := 992
const NAME_FONT := 44
const CAPTION_FONT := 38
const CAPTION_LINE := 45
const CAPTION_MAX_LINES := 2
const INFO_GAP := 12
const ROW_INNER_GAP := 24       # InfoColumn ↔ TierStrip

# --- TierSlot ---
const SLOT := 136
const SLOT_GAP := 14
const ART := 110                # odrezan crtež, bez tamnog wella
## Zlatni prozor (settings_fixes · A) daje redu 952 umjesto 1032: uz krugove od 136 za ime i
## opis ostaje 434 px, pa se opis od 38 px reže na treći red. Krugovi 120 / razmak 10 /
## crtež 96 → 490 px (opis „Spotted in runs — merge to T2, then Keep in Album." u dva reda).
const SLOT_COMPACT := 120
const SLOT_GAP_COMPACT := 10
const ART_COMPACT := 96
## Lijevi + desni unutrašnji rub reda (row_style content_margin 31 + 27).
const ROW_PAD_X := 58
const CRYSTAL_RADIUS := 36
const HALO_GROW := 9

# --- NewBadge ---
const NEW_BADGE_H := 46
const NEW_BADGE_FONT := 30
const NEW_BADGE_SPACING := 2    # ~0,06em
const NEW_BADGE_OFFSET := Vector2(28, -18)   # od gornjeg lijevog ugla reda (izvan panela)

# --- Journal tab ---
const TAB_DOT := 30             # samo za opciju 1f; 1e = postojeći HubTab badge

# --- Tier label (2026-10-12: 32 → 34) ---
const TIER_LABEL_FONT := 34

# --- Prozor liste (design_handoff_settings_fixes · A) ---
## Igra ne reže crtanje (GL Compatibility): sve van prozora pokrivaju četiri neprozirna
## poklopca (ColorRect PAGE_BG, z iznad ListScroll), pa obrub prozora, pa okvir stranice.
## Rupa u poklopcima = ListScroll (kvadrat); obrub (draw_center=false) prekriva vanjske
## uglove svoje kutije i crta zaobljene unutrašnje uglove. Ništa se ne crta po frejmu.
## Rect = [x, y, w, h] u px stranice 1080 × 1633.
const WIN_GOLD_RIM := Rect2(44, 158, 992, 1403)   # paket: y 212 — zaglavlje je kraće za 54
const WIN_GOLD_RIM_W := 8
const WIN_GOLD_RIM_R := 30
const WIN_PLAIN_RIM := Rect2(24, 121, 1032, 1488)  # paket: y 175 — isto
const WIN_PLAIN_RIM_W := 3
const WIN_PLAIN_RIM_R := 26
const WIN_PLAIN_EDGE := Color("#E3DCD3")   # = INK 10 % na PAGE_BG, ali neprozirno
const WIN_LIST_PAD_X := 12                 # red = širina prozora − 2 × 12 (952 / 1002)
const WIN_GRABBER_W := 8
const WIN_GRABBER_INSET := 6


## Prozor liste: ListScroll rect i četiri poklopca za stanje (golden / plain).
## → {"scroll": Rect2, "rim": Rect2, "rim_w": int, "rim_r": int, "caps": [Rect2 ×4]}
## `page_h`: stvarna visina stranice (u hubu 1633; samostalna scena je viša) — prozor se
## produži za razliku, donji poklopac ostaje iste visine.
static func list_window(golden: bool, page_h: float = PAGE_H) -> Dictionary:
	var rim := WIN_GOLD_RIM if golden else WIN_PLAIN_RIM
	rim.size.y += page_h - float(PAGE_H)
	var bw := WIN_GOLD_RIM_W if golden else WIN_PLAIN_RIM_W
	var hole := rim.grow(-float(bw))
	var page := Vector2(1080, page_h)
	return {
		"scroll": hole,
		"rim": rim,
		"rim_w": bw,
		"rim_r": WIN_GOLD_RIM_R if golden else WIN_PLAIN_RIM_R,
		"caps": [
			Rect2(0, 0, page.x, hole.position.y),
			Rect2(0, hole.end.y, page.x, page.y - hole.end.y),
			Rect2(0, hole.position.y, hole.position.x, hole.size.y),
			Rect2(hole.end.x, hole.position.y, page.x - hole.end.x, hole.size.y),
		],
	}


## Grabber skrola: 8 px, r 4, tinta 22 % (Album.dc.html · ScrollGrabber).
static func grabber_style() -> StyleBoxFlat:
	return _cached("grabber", func() -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(INK, 0.22)
		s.set_corner_radius_all(4)
		return s)


static func window_rim_style(golden: bool) -> StyleBoxFlat:
	return _cached("rim:%s" % golden, _make_window_rim_style.bind(golden))


static func _make_window_rim_style(golden: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = GOLD_EDGE if golden else WIN_PLAIN_EDGE
	s.set_border_width_all(WIN_GOLD_RIM_W if golden else WIN_PLAIN_RIM_W)
	s.set_corner_radius_all(WIN_GOLD_RIM_R if golden else WIN_PLAIN_RIM_R)
	s.anti_aliasing = true
	return s


# --- Golden Album ---
const GOLD_FRAME_INSET := 12
const GOLD_EDGE_W := 13         # 3 edge + 7 gold + 3 edge
const GOLD_BAND_W := 7
const PLAQUE_H := 92
const PLAQUE_FONT := 56

const CAPTION := {
	"locked": "Keep playing to discover this bloom.",
	"seen": "Spotted in runs — merge to T2, then Keep in Album.",
	"album_t2": "In your Album (T2 bloom). Merge to T3 for crystal.",
	"album_t3": "Crystal bloom saved in Album!",
}
## Build 22 (izmjena 16): ★3 nagrada čeka tap na kristal.
const CLAIM_CAPTION := "Tap the crystal for %d coins!"
const NEW_CAPTION := {
	1: "New discovery!",
	2: "New bloom kept in Album!",
	3: "New crystal in Album!",
}


static func caption_for(entry: Dictionary, show_new: bool) -> String:
	var state := str(entry.get("state", "locked"))
	var new_tier := int(entry.get("new_tier", 0))
	if state == "album_t3" and bool(entry.get("t3_claimable", false)):
		return CLAIM_CAPTION % int(entry.get("t3_reward", 0))
	if show_new and state != "locked" and new_tier > 0:
		return str(NEW_CAPTION.get(clampi(new_tier, 1, 3), CAPTION[state]))
	return str(CAPTION.get(state, CAPTION["locked"]))


## Koliko tiera je popunjeno (0–3). T1 je popunjen za svako stanje osim locked (isto kao danas).
static func filled_tiers(state: String) -> int:
	match state:
		"album_t3":
			return 3
		"album_t2":
			return 2
		"seen":
			return 1
	return 0


## StyleBoxovi reda su nepromjenjivi i dijele se između redova (keš po ključu) —
## Journal gradi do 48 redova, a svaki je tražio 5 novih StyleBoxova.
static var _styles: Dictionary = {}


static func _cached(key: String, make: Callable) -> StyleBoxFlat:
	if not _styles.has(key):
		_styles[key] = make.call()
	return _styles[key]


static func row_style(rarity: int, locked: bool) -> StyleBoxFlat:
	return _cached("row:%d:%s" % [rarity, locked], _make_row_style.bind(rarity, locked))


static func _make_row_style(rarity: int, locked: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UiPalette.rarity_bg_color(rarity, locked)
	s.border_color = UiPalette.rarity_edge_color(rarity, locked)
	s.set_border_width_all(3)
	s.set_corner_radius_all(26)
	s.content_margin_left = 31.0
	s.content_margin_right = 27.0
	s.content_margin_top = 23.0
	s.content_margin_bottom = 23.0
	s.shadow_color = _a(INK, 0.12)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 4)
	return s


## kind: "empty" | "bloom" (T1/T2) | "crystal" (T3). Kristal je isti neutralni krem kao
## bloom (FIX-TEL-8d: tier se ne boji), samo zaobljen kvadrat (natpis „T3“ izbačen, FIX-TEL-9f).
static func tier_frame_style(kind: String) -> StyleBoxFlat:
	return _cached("frame:" + kind, _make_tier_frame_style.bind(kind))


static func _make_tier_frame_style(kind: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	match kind:
		"bloom":
			s.bg_color = RIM
			s.border_color = RIM_EDGE
			s.set_border_width_all(3)
			s.set_corner_radius_all(SLOT / 2)
		"crystal":
			s.bg_color = RIM
			s.border_color = RIM_EDGE
			s.set_border_width_all(3)
			s.set_corner_radius_all(CRYSTAL_RADIUS)
		_:
			s.bg_color = _a(INK, 0.05)
			s.border_color = _a(INK, 0.32)
			s.set_border_width_all(4)
			s.set_corner_radius_all(SLOT / 2)
	return s


static func tier_halo_style(crystal: bool) -> StyleBoxFlat:
	return _cached("halo:%s" % crystal, _make_tier_halo_style.bind(crystal))


static func _make_tier_halo_style(crystal: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = NEW_PINK
	s.border_color = INK
	s.set_border_width_all(3)
	s.set_corner_radius_all(CRYSTAL_RADIUS + HALO_GROW if crystal else (SLOT + HALO_GROW * 2) / 2)
	return s


static func new_badge_style() -> StyleBoxFlat:
	return _cached("badge", _make_new_badge_style)


static func _make_new_badge_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = NEW_PINK
	s.border_color = INK
	s.set_border_width_all(3)
	s.set_corner_radius_all(NEW_BADGE_H / 2)
	s.content_margin_left = 21.0
	s.content_margin_right = 21.0
	s.shadow_color = _a(INK, 0.22)
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 3)
	return s


static func flat(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	return s


## Varijanta B — krem "stranica albuma" (isti recept kao Camp StashSection).
static func album_page_style(golden: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PAGE_BG
	if golden:
		s.border_color = GOLD_EDGE
		s.set_border_width_all(GOLD_EDGE_W)
		s.set_corner_radius_all(34)
	else:
		s.border_color = _a(INK, 0.16)
		s.set_border_width_all(2)
		s.set_corner_radius_all(26)
	s.shadow_color = Color(0.078, 0.125, 0.102, 0.26)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 8)
	return s


## GoldenFrame: dva Panela bez centra — edge (13, r 38) pa gold (7, r 35) uvučen 3 px.
static func golden_frame_style(gold_band: bool, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = COIN_GOLD if gold_band else GOLD_EDGE
	s.set_border_width_all(GOLD_BAND_W if gold_band else GOLD_EDGE_W)
	s.set_corner_radius_all(radius)
	return s


## Build 24 (kozmetika 2): boje okvira iz look.frame opremljene stavke. Bez "edge" (Golden
## Album) su to stare zlatne boje, pa Golden izgleda isto kao prije.
## → {band, edge, plaque, ink}
static func album_colors(frame: Dictionary) -> Dictionary:
	if not frame.has("edge"):
		return {"band": COIN_GOLD, "edge": GOLD_EDGE, "plaque": COIN_GOLD, "ink": INK}
	var band := Color(str(frame.get("color", "#FFD56B")))
	var ink: Color = INK
	if frame.has("plaque_ink"):
		ink = Color(str(frame["plaque_ink"]))
	return {
		"band": band,
		"edge": Color(str(frame["edge"])),
		"plaque": Color(str(frame.get("plaque", frame.get("color", "#FFD56B")))),
		"ink": ink,
	}


## Isti oblik kao golden_frame_style, boja iz album_colors (keš po boji).
static func album_frame_style(gold_band: bool, radius: int, colors: Dictionary) -> StyleBoxFlat:
	var c: Color = colors["band"] if gold_band else colors["edge"]
	return _cached("aframe:%s:%d:%s" % [gold_band, radius, c.to_html()], func() -> StyleBoxFlat:
		var s := golden_frame_style(gold_band, radius)
		s.border_color = c
		return s)


static func album_plaque_style(colors: Dictionary) -> StyleBoxFlat:
	var bg: Color = colors["plaque"]
	var edge: Color = colors["edge"]
	return _cached("aplaque:%s:%s" % [bg.to_html(), edge.to_html()], func() -> StyleBoxFlat:
		var s := golden_plaque_style()
		s.bg_color = bg
		s.border_color = edge
		s.shadow_color = edge
		return s)


## Obrub prozora liste u boji ivice okvira (Golden: GOLD_EDGE, kao window_rim_style(true)).
static func album_rim_style(colors: Dictionary) -> StyleBoxFlat:
	var edge: Color = colors["edge"]
	return _cached("arim:%s" % edge.to_html(), func() -> StyleBoxFlat:
		var s := _make_window_rim_style(true)
		s.border_color = edge
		return s)


static func golden_plaque_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = COIN_GOLD
	s.border_color = GOLD_EDGE
	s.set_border_width_all(3)
	s.set_corner_radius_all(22)
	s.content_margin_left = 47.0
	s.content_margin_right = 47.0
	s.shadow_color = GOLD_EDGE
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 5)
	return s


static func tab_dot_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = NEW_PINK
	s.border_color = CHROME_DEEP
	s.set_border_width_all(3)
	s.set_corner_radius_all(TAB_DOT / 2)
	return s


## y reda u sadržaju liste (redovi idu sezona po sezona, 6 po sezoni u seasons.json).
## Redoslijed sezona u Albumu: aktivna sezona prva, pa sezone s bar jednim (ali ne svim)
## otključanim cvijetom, pa potpune, pa one bez ijednog (zaključane). Unutar grupe red
## kataloga. Cvijet je otključan kad nije „locked". → [{sid, entries, kept, total, unlocked}]
static func order_seasons(entries: Array, active_id: String) -> Array[Dictionary]:
	var by_sid := {}
	var sids: Array[String] = []
	for entry in entries:
		var sid := SeedCatalog.season_id_for(str(entry.get("type_id", "")))
		if not by_sid.has(sid):
			var list: Array[Dictionary] = []
			by_sid[sid] = {"sid": sid, "entries": list, "kept": 0, "total": 0, "unlocked": 0}
			sids.append(sid)
		var s: Dictionary = by_sid[sid]
		(s["entries"] as Array[Dictionary]).append(entry)
		s["total"] = int(s["total"]) + 1
		var state := str(entry.get("state", "locked"))
		if state != "locked":
			s["unlocked"] = int(s["unlocked"]) + 1
		if state == "album_t2" or state == "album_t3":
			s["kept"] = int(s["kept"]) + 1
	var buckets: Array = [[], [], [], []]
	for sid in sids:
		var s: Dictionary = by_sid[sid]
		var unlocked := int(s["unlocked"])
		var rank := 3
		if sid == active_id:
			rank = 0
		elif unlocked > 0 and unlocked < int(s["total"]):
			rank = 1
		elif unlocked > 0:
			rank = 2
		(buckets[rank] as Array).append(s)
	var out: Array[Dictionary] = []
	for b in buckets:
		for s in b:
			out.append(s)
	return out


static func row_y(season_index: int, row_in_season: int) -> int:
	var group_h := SEASON_HEADER_H + SEASON_HEADER_GAP + 6 * ROW_H + 5 * ROW_GAP
	return LIST_TOP + season_index * (group_h + SEASON_GAP) + SEASON_HEADER_H + SEASON_HEADER_GAP + row_in_season * (ROW_H + ROW_GAP)


static func _a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, alpha)

# ══════════════════════════════════════════════════════════════════════════════════════════════
# Redizajn Journala (U4, spec `design/ui-redesign/journal/spec.md`). Mjere su CSS px mockupa × 2,667
# (telefon 405 → 1080). Gore su konstante starog Journala (red 1032 × 200) — ostaju dok ih koriste
# stari testovi (UZ ih briše).
# ══════════════════════════════════════════════════════════════════════════════════════════════

const KIND_FREE := "free"
const KIND_PAID := "paid"
## Sezona događaja (festival, build 25): SeasonDef.kind == "event". Stranica postoji samo dok
## festival kaže da je faza `active` ili `after` (event_phase).
const KIND_EVENT := "event"

# --- Školjka ---
const J_PAD_X := 32.0                 # 12 CSS px uvlake sadržaja (traka okvira + papir)
const J_HEAD_H := 139.0               # 52: pločica naslova + „N / M blooms kept"
const J_PLAQUE_H := 99.0
const J_TITLE_FONT := 67              # 25
const J_TOTAL_FONT := 45              # 17
const J_TOTAL_SUB_FONT := 35          # 13
const J_RIBBON := Vector2(40.0, 107.0)  # 15 × 40
const J_TABS_H := 133.0               # 50: segment Album · Seasons · Blooms
const J_TAB_FONT := 43                # 16
const J_TAB_BADGE := 51.0
const J_GAP := 21.0                   # 8 između zaglavlja, segmenta i panela

# --- Album: rail ---
const RAIL_H := 133.0                 # 50 (meta dodira = cijela traka)
const RAIL_TAB_H := 107.0             # 40
const RAIL_TAB_ON_H := 128.0          # 48
const RAIL_TAB_W := 107.0
const RAIL_EMBLEM := 80.0             # 30
const RAIL_EMBLEM_ON := 91.0          # 34
const RAIL_GAP := 16.0
const RAIL_NAME_FONT := 37            # 14
const RAIL_DOT := 45.0                # 17 (zlatna s brojem)
const RAIL_NEW_DOT := 37.0            # 14 (roza)

# --- Album: stranica ---
const SCENE_H := 277.0                # 104
const SCENE_H_SHORT := 213.0          # 80 (16:9)
const BAR_H := 171.0                  # 64
const BAR_NAME_FONT := 56             # 21
const BAR_SUB_FONT := 35              # 13
const CHAPTER_FONT := 35              # 13, verzal
const TAGLINE_FONT := 37              # 14
const SCENE_FLOWER := Vector2(224.0, 229.0)  # 84 × 86
const PAGE_PAD := 24.0                # 9: mreža od ivice stranice
const GRID_GAP := Vector2(21.0, 27.0) # 8 × 10
const CARD_H := 475.0                 # ≈ 178
const CARD_PLATE_H := 261.0           # 98
const CARD_ART := Vector2(245.0, 229.0)  # 92 × 86
const CARD_NAME_FONT := 37            # 14, do 2 reda
const CARD_RADIUS := 37               # 14
const PILL_H := 83.0                  # 31 (meta 50 = 133)
const PILL_FONT := 40                 # 15
const SECTION_GAP := 27.0
const BLOCK_PAD := 32.0               # unutrašnji rub kartica (uslov, tema, festival, livada)
const BLOCK_RADIUS := 43              # 16
const BLOCK_TITLE_FONT := 45          # 17
const BLOCK_TEXT_FONT := 35           # 13
const MEADOW_FIELD_H := 229.0         # 86
const BTN_H := 133.0                  # 50 (široko dugme)
const BTN_FONT := 45                  # 17
const STAMP_FONT := 37

# --- Seasons (sadržaj) i Blooms (indeks) ---
const CHAPTER_ROW_H := 235.0          # 88
const INDEX_HEAD_H := 123.0           # 46
const INDEX_TILE := 325.0             # 122
const INDEX_COLS := 4
const CHIP_H := 117.0                 # 44 meta
const CHIP_FONT := 40                 # 15

# --- Pokret (spec § 10; tokeni igre su u UiMotion) ---
const TURN_SEC := 0.52                # okret stranice, CUBIC IN-OUT; RM × 0,55 (UiMotion.dur)
const RAIL_CENTER_SEC := 0.28         # = SwipePager.SNAP_DURATION
const BOOK_RUBBER := 0.35             # = gumica SwipePagera na krajevima
## Prag listanja = swipe_pager.gd (O4): 18 % širine ili 320 px/s, os 1,15, pokret 20 px prije odluke.
const SWIPE_RATIO := 0.18
const SWIPE_VELOCITY := 320.0
const SWIPE_DOMINANCE := 1.15
const SWIPE_LOCK_PX := 20.0

# --- Boje stranice ---
const MINT_DEEP := Color("#5FB98E")
const OK_INK := Color("#2E7D5B")
const MINT_SOFT := Color("#DDF3E8")
const PEACH := Color("#FFB88C")
const PEACH_EDGE := Color("#E08A5C")
const PINK_DEEP := Color("#F2899F")
const METER_BG := Color(0.176, 0.204, 0.212, 0.12)
const SOFT_INK := Color("#8A8F90")
## Ploča kartice po rijetkosti (kit tokens: r1 plava, r2 ljubičasta, r3 zlatna; r0 = neotkriven).
const RARITY_PLATE := {
	0: [Color("#EEE9E2"), Color("#CFC8BE")],
	1: [Color("#DCEBFA"), Color("#8DB4DE")],
	2: [Color("#EADCFA"), Color("#A98AD6")],
	3: [Color("#FFEDB8"), Color("#D6A82F")],
}

## Izgled sezone u knjizi: boja jezička, tinta na njemu, tamna scena (veo i tekst svijetli),
## fokus scene po visini (0 = vrh karte, 1 = dno). Sezona bez reda: iz kita (page) ili neutralno.
const SEASON_LOOK := {
	"country_bloom": {"tab": "#CFE6B6", "ink": "#1A1A14", "dark": false, "focus": 0.42},
	"frost_orchard": {"tab": "#D8E6F6", "ink": "#1A1A14", "dark": false, "focus": 0.40},
	"lantern_meadow": {"tab": "#3B2F55", "ink": "#FFF8F0", "dark": true, "focus": 0.38},
	"amber_canopy": {"tab": "#F4CB7A", "ink": "#1A1A14", "dark": false, "focus": 0.52},
	"rainpetal_hollow": {"tab": "#AFD8D8", "ink": "#1A1A14", "dark": false, "focus": 0.50},
	"moonlit_warren": {"tab": "#4A5290", "ink": "#FFF8F0", "dark": true, "focus": 0.30},
	"coral_tide": {"tab": "#F8B9AC", "ink": "#1A1A14", "dark": false, "focus": 0.44},
	"starfall_glade": {"tab": "#342C5C", "ink": "#FFF2BF", "dark": true, "focus": 0.30},
	"ember_fen": {"tab": "#8C4426", "ink": "#FFF8F0", "dark": true, "focus": 0.46},
	"bloom_festival": {"tab": "#FFCCD5", "ink": "#1A1A14", "dark": false, "focus": 0.50},
}

const T_KEPT := "blooms kept"
const T_TABS := ["Album", "Seasons", "Blooms"]


static func season_look(sid: String) -> Dictionary:
	if SEASON_LOOK.has(sid):
		return SEASON_LOOK[sid]
	var page := UiSeasons.page_color(sid, Color("#EFE8DC"))
	var dark := UiSeasons.is_dark(sid)
	return {"tab": page.to_html(false), "ink": "#FFF8F0" if dark else "#1A1A14", "dark": dark, "focus": 0.45}


## Faza događaja (festival): "off" / "before" / "active" / "after". Igra bez festivala → "off".
## Ugovor za build 25 (festival-plan § 3.6): GameState ima `festival` s `phase() -> String`.
static func event_phase(_sid: String) -> String:
	var fest := _fest()
	if fest == null or not fest.has_method("phase"):
		return "off"
	return str(fest.call("phase"))


## Autoload preko /root, ne imenom: UiJournal učitavaju i testovi bez autoloada (kao stari red Journala).
static func gs() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("GameState") if tree != null else null


## Knjiga: stranica po sezoni, stalnim redoslijedom (spec § 3.1): festival (prvi dok traje) →
## besplatne po redu → teme → festival (zadnji poslije). Svaka stranica:
## {sid, kind, chapter, entries, kept, total, crystals, rewards, coins, fresh, playable, status, phase}
## status: "play" · "locked" (besplatna, uslov nije ispunjen) · "ready" (može se otključati) ·
## "theme" (tema koju igrač nema) · "event".
static func book_pages(entries: Array) -> Array[Dictionary]:
	var by_sid: Dictionary = {}
	for e in entries:
		var entry := e as Dictionary
		var sid := SeedCatalog.season_id_for(str(entry.get("type_id", "")))
		if sid.is_empty():
			continue
		if not by_sid.has(sid):
			by_sid[sid] = []
		(by_sid[sid] as Array).append(entry)
	var free: Array[SeasonDef] = []
	var paid: Array[SeasonDef] = []
	var events: Array[SeasonDef] = []
	for def in SeasonCatalog.all_defs():
		if def == null or not by_sid.has(def.id):
			continue
		if def.kind == KIND_EVENT:
			events.append(def)
		elif def.is_paid():
			paid.append(def)
		else:
			free.append(def)
	free.sort_custom(func(a: SeasonDef, b: SeasonDef) -> bool: return a.order < b.order)
	var lead: Array[Dictionary] = []
	var tail: Array[Dictionary] = []
	for def in events:
		var phase := event_phase(def.id)
		if phase == "active":
			lead.append(_page(def, by_sid[def.id], 0, phase))
		elif phase == "after":
			tail.append(_page(def, by_sid[def.id], 0, phase))
	var out: Array[Dictionary] = []
	out.append_array(lead)
	var chapter := 0
	for def in free:
		chapter += 1
		out.append(_page(def, by_sid[def.id], chapter, ""))
	for def in paid:
		chapter += 1
		out.append(_page(def, by_sid[def.id], chapter, ""))
	out.append_array(tail)
	return out


static func _page(def: SeasonDef, entries: Array, chapter: int, phase: String) -> Dictionary:
	var sid := def.id
	var kept := 0
	var crystals := 0
	var rewards := 0
	var coins := 0
	var fresh := 0
	var g := gs()
	var playable := g != null and bool(g.call("is_season_playable", sid))
	# Kartice zaključane sezone su „???" (kao mockup): NEW i nagrade se tu ne vide ni ne uzimaju, pa se
	# ne broje — ulazak ne vodi na stranicu bez vidljivog NEW, traka ne nudi Collect.
	var open := playable or def.kind == KIND_EVENT
	for e in entries:
		var entry := e as Dictionary
		var state := str(entry.get("state", "locked"))
		if state == "album_t2" or state == "album_t3":
			kept += 1
		if state == "album_t3":
			crystals += 1
		if open and bool(entry.get("t3_claimable", false)):
			rewards += 1
			coins += int(entry.get("t3_reward", 0))
		if open and bool(entry.get("is_new", false)) and state != "locked":
			fresh += 1
	var status := "play"
	if def.kind == KIND_EVENT:
		status = "event"
	elif not playable:
		if def.is_paid():
			status = "theme"
		elif g != null and bool(g.call("can_unlock_free", sid)):
			status = "ready"
		else:
			status = "locked"
	return {
		"sid": sid, "kind": def.kind if def.kind == KIND_EVENT else (KIND_PAID if def.is_paid() else KIND_FREE),
		"chapter": chapter, "name": def.display_name, "tagline": def.tagline,
		"entries": entries, "kept": kept, "total": entries.size(), "crystals": crystals,
		"rewards": rewards, "coins": coins, "fresh": fresh, "playable": playable or def.kind == KIND_EVENT,
		"status": status, "phase": phase,
	}


## Ulazak u Album (spec § 3.2): aktivna ako ima NEW → prva s NEW → prva s nagradom → aktivna.
## `last` = stranica iz iste sesije (igrač se vraća gdje je bio), ako i dalje postoji; NEW ima prednost.
static func entry_page(pages: Array[Dictionary], active_id: String, last: String = "") -> String:
	if pages.is_empty():
		return ""
	var act := page_index(pages, active_id)
	if act >= 0 and int(pages[act]["fresh"]) > 0:
		return active_id
	for p in pages:
		if int(p["fresh"]) > 0:
			return str(p["sid"])
	# Povratak u istoj sesiji: stranica na kojoj je igrač bio — osim kad je u međuvremenu stiglo NEW
	# (gore): novi cvijet vodi na svoju stranicu.
	if not last.is_empty() and page_index(pages, last) >= 0:
		return last
	for p in pages:
		if int(p["rewards"]) > 0:
			return str(p["sid"])
	return active_id if act >= 0 else str(pages[0]["sid"])


static func page_index(pages: Array[Dictionary], sid: String) -> int:
	for i in pages.size():
		if str(pages[i]["sid"]) == sid:
			return i
	return -1


## Zbir za zaglavlje i Seasons (spec § 2.1, § 4): sve sezone koje igrač vidi.
static func book_totals(pages: Array[Dictionary]) -> Dictionary:
	var t := {"kept": 0, "total": 0, "crystals": 0, "rewards": 0, "fresh": 0, "meadows": 0}
	for p in pages:
		t["kept"] = int(t["kept"]) + int(p["kept"])
		t["total"] = int(t["total"]) + int(p["total"])
		t["crystals"] = int(t["crystals"]) + int(p["crystals"])
		t["rewards"] = int(t["rewards"]) + int(p["rewards"])
		t["fresh"] = int(t["fresh"]) + int(p["fresh"])
		var g := gs()
		if str(p["kind"]) != KIND_EVENT and bool(p["playable"]) and g != null and bool(g.call("is_meadow_complete", str(p["sid"]))):
			t["meadows"] = int(t["meadows"]) + 1
	return t


# --- tekstovi stranice ---

static func chapter_text(p: Dictionary) -> String:
	var kind := str(p.get("kind", ""))
	if kind == KIND_EVENT:
		return "Festival"
	if kind == KIND_PAID:
		return "Theme · Chapter %d" % int(p.get("chapter", 0))
	return "Chapter %d" % int(p.get("chapter", 0))


static func tagline_text(p: Dictionary) -> String:
	if str(p.get("kind", "")) == KIND_EVENT:
		return event_text("page_tagline", "Comes back every year. Nothing is lost.")
	return str(p.get("tagline", ""))


## Cvijet na sceni stranice: najrjeđi u rosteru (mockup JR.signature), prvi takav po redu.
static func signature_flower(p: Dictionary) -> String:
	var best := ""
	var best_r := -1
	for e in p.get("entries", []):
		var entry := e as Dictionary
		var r := int(entry.get("rarity", 1))
		if r > best_r:
			best_r = r
			best = str(entry.get("type_id", ""))
	return best


## Nebo iza scene (dok se tekstura učitava, i sezona bez pečene scene): boja kita ili jezička.
static func scene_sky(sid: String) -> Color:
	var pal := UiSeasons.palette(sid)
	for key in ["sky_3", "sky3", "sky", "page"]:
		if not pal.has(key):
			continue
		var v: Variant = pal[key]
		# Kit: `sky` je niz od 4 tačke gradijenta (vrh → horizont); ravna podloga uzme srednju.
		if v is Array:
			var stops := v as Array
			if stops.is_empty():
				continue
			v = stops[stops.size() / 2]
		return UiSeasons.col(str(v))
	return Color(str(season_look(sid).get("tab", "#EFE8DC")))


static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


# --- festival (build 25, festival-plan § 3.6): sve iz GameState.festival i festival.json ---

const FESTIVAL_JSON := "res://data/festival/festival.json"
static var _festival: Dictionary = {}


static func _fest() -> Object:
	var g := gs()
	if g == null:
		return null
	var f: Variant = g.get("festival")
	return f as Object if f is Object else null


static func _festival_data() -> Dictionary:
	if _festival.is_empty() and FileAccess.file_exists(FESTIVAL_JSON):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FESTIVAL_JSON))
		if parsed is Dictionary:
			_festival = parsed
	return _festival


## Tekst festivala (`texts` u festival.json); bez podataka → fallback.
static func event_text(key: String, fallback: String) -> String:
	var texts: Dictionary = _festival_data().get("texts", {})
	return str(texts.get(key, fallback))


## Put do asseta festivala (`assets` u festival.json), "" ako ga nema u igri.
static func event_asset(key: String) -> String:
	var assets: Dictionary = _festival_data().get("assets", {})
	var path := str(assets.get(key, ""))
	if path.is_empty():
		return ""
	if not path.begins_with("res://"):
		path = "res://assets/festival/" + path
	return path if res_exists(path) else ""


static func event_grown() -> int:
	var f := _fest()
	if f != null and f.has_method("grown_count"):
		return int(f.call("grown_count"))
	return 0


## [{at, id, title, icon, owned}] iz FestivalDomain.reward_rows(); bez domene: iz festival.json, ništa uzeto.
static func event_rewards() -> Array:
	var f := _fest()
	if f != null and f.has_method("reward_rows"):
		return f.call("reward_rows")
	var out: Array = []
	for r in _festival_data().get("rewards", []):
		var row := (r as Dictionary).duplicate()
		row["owned"] = false
		out.append(row)
	return out


# --- stilovi (jedan StyleBoxFlat po vrsti, keš) ---

static var _book_styles: Dictionary = {}


static func _book_style(key: String, make: Callable) -> StyleBoxFlat:
	if not _book_styles.has(key):
		_book_styles[key] = make.call()
	return _book_styles[key] as StyleBoxFlat


static func meter_style(fill: Color) -> StyleBoxFlat:
	return _book_style("meter" + fill.to_html(), func() -> StyleBoxFlat: return UiStage.box(fill, 13))


static func ok_chip_style(radius: int = 43) -> StyleBoxFlat:
	return _book_style("okchip%d" % radius, func() -> StyleBoxFlat: return UiStage.box(MINT_SOFT, radius, 5, MINT_DEEP))


static func block_style() -> StyleBoxFlat:
	return _book_style("block", func() -> StyleBoxFlat: return UiStage.box(Color("#FFF8F0"), BLOCK_RADIUS, 7, Color(0.176, 0.204, 0.212, 0.14)))


static func block_shadow_style() -> StyleBoxFlat:
	return _book_style("blocksh", func() -> StyleBoxFlat: return UiStage.box(Color(0.102, 0.102, 0.078, 0.12), BLOCK_RADIUS))


static func field_rim_style() -> StyleBoxFlat:
	return _book_style("field", func() -> StyleBoxFlat:
		var sb := UiStage.box(Color.TRANSPARENT, 32, 5, Color(0.176, 0.204, 0.212, 0.12))
		sb.draw_center = false
		return sb)


static func soil_style() -> StyleBoxFlat:
	return _book_style("soil", func() -> StyleBoxFlat: return UiStage.box(Color(0.102, 0.102, 0.078, 0.32), 10))


static func stamp_style() -> StyleBoxFlat:
	return _book_style("stamp", func() -> StyleBoxFlat: return UiStage.box(Color(0.863, 0.961, 0.925, 0.85), 27, 8, MINT_DEEP))


## Kvačica u kružiću / čipu: dva kraka, debljina ~ size / 3,5. `center` = sredina kvačice.
static func draw_check(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var w := maxf(2.0, size * 0.3)
	var pts := PackedVector2Array([center + Vector2(-size * 0.55, 0.0), center + Vector2(-size * 0.15, size * 0.4), center + Vector2(size * 0.6, -size * 0.45)])
	canvas.draw_polyline(pts, color, w, true)


static func chip_style(on: bool) -> StyleBoxFlat:
	return _book_style("chip%s" % on, func() -> StyleBoxFlat:
		return UiStage.box(INK if on else Color("#FFF8F0"), 59, 0 if on else 5, Color(0.176, 0.204, 0.212, 0.2)))


static func badge_style(fill: Color) -> StyleBoxFlat:
	return _book_style("badge" + fill.to_html(), func() -> StyleBoxFlat: return UiStage.box(fill, 32, 5, INK))


static func thumb_rim_style() -> StyleBoxFlat:
	return _book_style("thumb", func() -> StyleBoxFlat:
		var sb := UiStage.box(Color.TRANSPARENT, 32, 5, Color(0.102, 0.102, 0.078, 0.16))
		sb.draw_center = false
		return sb)


## Ploča pločice u Blooms (boja rijetkosti, svijetlija; neotkriven siv), ivica rijetkosti.
static func tile_style(rarity: int, locked: bool) -> StyleBoxFlat:
	return _book_style("tile%d%s" % [rarity, locked], func() -> StyleBoxFlat:
		var bg := Color("#E8E5DF") if locked else UiPalette.rarity_bg_color(rarity).lerp(Color.WHITE, 0.28)
		return UiStage.box(bg, 32, 5, UiPalette.rarity_edge_color(rarity, locked)))


# --- školjka: pločica, segment, okvir ---

static func plaque_style(fill: Color, edge: Color) -> StyleBoxFlat:
	return _book_style("plaque" + fill.to_html() + edge.to_html(), func() -> StyleBoxFlat: return UiStage.box(fill, 35, 7, edge))


static func plaque_shadow_style() -> StyleBoxFlat:
	return _book_style("plaquesh", func() -> StyleBoxFlat: return UiStage.box(Color(0.102, 0.102, 0.078, 0.2), 35))


static func well_style(well: Color) -> StyleBoxFlat:
	return _book_style("well" + well.to_html(), func() -> StyleBoxFlat: return UiStage.box(well, 43))


static func thumb_style() -> StyleBoxFlat:
	return _book_style("thumb_on", func() -> StyleBoxFlat: return UiStage.box(Color("#FFF8F0"), 35))


static func thumb_shadow_style() -> StyleBoxFlat:
	return _book_style("thumb_sh", func() -> StyleBoxFlat: return UiStage.box(Color(0.102, 0.102, 0.078, 0.2), 35))


## Prsten okvira (bez sredine): traka ili ivica trake.
static func band_style(color: Color, radius: int, width: float) -> StyleBoxFlat:
	return _book_style("band%s%d%d" % [color.to_html(), radius, roundi(width)], func() -> StyleBoxFlat:
		var sb := UiStage.box(Color.TRANSPARENT, radius, roundi(width), color)
		sb.draw_center = false
		return sb)


# --- slike Journala: pozadina + keš sesije (U4 FPS, katalog #365) ---

## Pečene slike Journala (grbovi, sličice poglavlja) su bez kompresije: sinhroni load() ih dekodira u
## frejmu pripreme, a hub se poslije svakog runa učita ponovo (nova instanca = ponovo sve). Zato se
## učitavaju u pozadini i drže cijelu sesiju (male su: grb ~15 KB, sličica ~40 KB).
static var _tex_cache: Dictionary = {}
## Odgovor ResourceLoader.exists po putanji za sesiju: za uvezenu sliku čita `.import` fajl svaki put
## (~0,4 ms na laptopu; 12 dijelova scene = 5 ms u jednom komadu pripreme, U4 FPS). Asseti se u igri ne mijenjaju.
static var _exists_cache: Dictionary = {}
static var _tex_wait: Dictionary = {}


## ResourceLoader.exists s kešom sesije (vidi _exists_cache).
static func res_exists(path: String) -> bool:
	if path.is_empty():
		return false
	if not _exists_cache.has(path):
		_exists_cache[path] = ResourceLoader.exists(path)
	return bool(_exists_cache[path])


## Slika za crtanje ili null dok stiže (zahtjev krene na prvi poziv). Nikad ne blokira.
static func tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if _tex_wait.has(path):
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return null
		_tex_wait.erase(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_tex_cache[path] = ResourceLoader.load_threaded_get(path) as Texture2D
		else:
			# Zahtjev je pokupio neko drugi (ista putanja, CACHE_MODE_REUSE) ili nije uspio: iz keša, inače null.
			_tex_cache[path] = load(path) as Texture2D if ResourceLoader.has_cached(path) else null
		return _tex_cache[path] as Texture2D
	if not res_exists(path):
		_tex_cache[path] = null
		return null
	if ResourceLoader.load_threaded_request(path, "Texture2D", false, ResourceLoader.CACHE_MODE_REUSE) == OK:
		_tex_wait[path] = true
		return null
	_tex_cache[path] = load(path) as Texture2D
	return _tex_cache[path] as Texture2D


## Jedan red teksta u širini `w`: predug dobije „…" na granici riječi ili slova, nikad rez usred slova
## (spec § 4: tagline poglavlja je jedan red; 16:9 je uži).
static func fit_line(font: Font, font_size: int, text: String, w: float) -> String:
	if w <= 0.0 or UiStage.text_w(font, font_size, text) <= w:
		return text
	var lo := 0
	var hi := text.length()
	while lo < hi:
		var mid := (lo + hi + 1) / 2
		if UiStage.text_w(font, font_size, text.left(mid).strip_edges(false, true) + "…") <= w:
			lo = mid
		else:
			hi = mid - 1
	return text.left(lo).strip_edges(false, true).trim_suffix(",") + "…"


## Cvijeće stranice sezone u pozadini (FlowerAssets, keš procesa), tier kao na kartici: zaključano ili
## sezona koja se ne igra = silueta T3, inače najviši uzgojen (min T1). Prije koraka koji slažu kartice.
static func prefetch_flowers(p: Dictionary) -> void:
	var by_tier: Dictionary = {}
	var playable := bool(p.get("playable", true))
	for e in p.get("entries", []):
		var st := str((e as Dictionary).get("state", "locked"))
		var tier := 3 if st == "locked" or not playable else maxi(1, filled_tiers(st))
		if not by_tier.has(tier):
			by_tier[tier] = []
		(by_tier[tier] as Array).append(str((e as Dictionary).get("type_id", "")))
	for tier in by_tier:
		FlowerAssets.prefetch(by_tier[tier], int(tier))


static func tex_pending(path: String) -> bool:
	return _tex_wait.has(path)


## Za `_draw`: slika, a dok stiže null i ponovno crtanje u sljedećem frejmu.
static func tex_for_draw(ci: CanvasItem, path: String) -> Texture2D:
	var t := tex(path)
	if t == null and tex_pending(path) and ci.is_inside_tree():
		var tree := ci.get_tree()
		if not tree.process_frame.is_connected(ci.queue_redraw):
			tree.process_frame.connect(ci.queue_redraw, CONNECT_ONE_SHOT)
	return t
