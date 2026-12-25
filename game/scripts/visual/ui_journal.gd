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
