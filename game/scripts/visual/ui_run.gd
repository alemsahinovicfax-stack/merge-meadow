class_name UiRun
extends RefCounted

## Run (lane runner) — docs/04-experience/design-drafts/run-cd-brief.md
## Dizajn: design_handoff_run/README.md · smjer A (kosene staze na tamnoj livadi)
## Sve mjere su u px baze 1080x1920. Run je PUN ekran — nema UiChrome header/footer.
## Dijeljeni hexovi su UiArena konstante (RIM_EDGE, GOLD_EDGE, BAG_BODY).

# --- Tlo i staze -------------------------------------------------------
const GROUND := Color("#26382C")          # livada izvan staza
const LANE := Color("#3A5C41")            # kosena staza
const LANE_EDGE := Color(1.0, 0.973, 0.941, 0.20)   # warm white @ 20 %
const LANE_SEAM := Color(1.0, 0.973, 0.941, 0.16)
const LANE_MOW := Color(1.0, 0.973, 0.941, 0.055)   # pruge — SAMO unutar staze
const TUFT := Color("#436B4A")
const PETAL := Color("#7FB98B")
const BLOB := Color(1.0, 0.973, 0.941, 0.05)        # dalji parallax sloj

# --- HUD chip (Run HUD v2 · design_handoff_run_hud_v2) -------------------
const CHIP_BG := Color("#FFF8F0")
const INK := Color("#2D3436")
const TOAST_BG := Color(0.086, 0.129, 0.106, 0.78)

# --- Pickup ------------------------------------------------------------
const COIN_SIZE := 96                      # icon_coin.svg; fill/edge ostaju za run_token i feed
const COIN_FILL := Color("#FFD56B")
const COIN_EDGE := UiArena.GOLD_EDGE

const SEED_SIZE := 120                    # kutija odrezane sadnice, bez krem kruga
const SEED_FLOWER_SIZE := 120
const SEED_PIP_RADIUS := 78               # samo plant_frame_fit_smoke; raritet = boja oreola (FIX-TEL-8d)
const SEED_SHADOW_OFFSET := 70            # ispod baze stabljike; coin ostaje na PICKUP_SHADOW_OFFSET

const PICKUP_SHADOW := Color(0.071, 0.110, 0.086, 0.30)
const PICKUP_SHADOW_SIZE := Vector2(64, 18)
const PICKUP_SHADOW_OFFSET := 40          # odvojena sjena = "pluta"
## Trajanje Pip reakcija na pickup (animations.json) — prioritet ne pušta nižu da prekine višu.
const PIP_PICKUP_LEN := {"pickup_coin": 0.22, "pickup_seed": 0.30, "pickup_twin": 0.36, "pickup_seed_rare": 0.40}

# --- Obstacle ----------------------------------------------------------
const OBSTACLE_BODY := Vector2(176, 150)
const OBSTACLE_COLLAR := Vector2(240, 52) # izgazena trava, zajednicki sloj
const COLLAR := Color("#C7BE9A")
const COLLAR_EDGE := Color("#A79C78")
const STONE := Color("#A9AFA6")
const STONE_EDGE := Color("#878C85")
const STONE_LIGHT := Color("#C4C9C0")
const STUMP := Color("#9E7A52")
const STUMP_EDGE := Color("#735738")
const STUMP_CAP := UiArena.BAG_NECK
const STUMP_RING := Color("#8A6A46")
const HAY := Color("#D9C98A")
const HAY_EDGE := Color("#AEA06A")
const HAY_LIGHT := Color("#EBDCA6")
const FAIL := Color("#E88B8B")

# --- Layout ------------------------------------------------------------
const SAFE_TOP := 60
const LANE_WIDTH := 200                    # pitch 270 → 70 px tla izmedju
const TRACK_LEFT := 170
const TRACK_RIGHT := 910
const PLAYER_Y_RATIO := 0.82               # nepromijenjen
const PLAYER_SIZE := 150

# TopHud v2: jedan red na y 60 — LevelChip · CoinChip · SeedChip · Pause. Bez Pip portreta,
# prstena, sekundi i korpe (design_handoff_run_hud_v2 § Šta se briše).
const TOP_HUD_Y := 60
const TOP_HUD_H := 128
const LEVEL_CHIP_RECT := Rect2(40, 60, 200, 128)   # širina raste s tekstom, max 464
const LEVEL_CHIP_MAX_W := 464
const LEVEL_CHIP_PAD_X := 32
const LEVEL_FLAG := Vector2(38, 57)
const LEVEL_GAP := 12
const COIN_CHIP_RECT := Rect2(520, 60, 180, 128)
const SEED_CHIP_RECT := Rect2(716, 60, 180, 128)
const PAUSE_RECT := Rect2(912, 60, 128, 128)       # 128 ≥ 120 px hit
const PAUSE_ICON := 60
const CHIP_ICON := 52
const CHIP_GAP := 10
const FEED_RECT := Rect2(462, 214, 440, 150)       # toast centar x 806 (ispod SeedChip), y 214
const CUE_TOP := 1218                              # Pip speech bubble, iznad magneta

const FONT_LEVEL := 48
const FONT_LEVEL_ENDLESS := 42
const FONT_COUNTER := 56
const FONT_TOAST := 38

# --- ProgressRail (lijevi pojas x 24–150, tamni pojas do 168; staze počinju na 170, kragna na 150) ---
# Build 22 P8 ciklus 2: kamenovi, Pip koji skače, cvijet kroz faze — mjere u RunProgressRail.
const RAIL_RECT := Rect2(24, 200, 116, 1540)
const RAIL_FILL := Color("#A8E6CF")

# --- Build 24 · K11: mod za ljevake (GameState.left_handed) ---------------------------------------
# Pauza ide na lijevi kraj gornjeg reda; Level · Coin · Seed (i toast ispod Seed) se pomjere desno za
# širinu pauze + razmak, isti redoslijed: pauza 40–168, Level 184 (max 648), Coin 664–844, Seed 860–1040.
# Traka napretka (s tamnim pojasom) je zrcalna slika u desnom pojasu: staze su 170–910, simetrične oko
# 540, pa desni pojas 912–1080 ima isto mjesta kao lijevi. Swipe, tap i staze se ne mijenjaju.
const BASE_W := 1080.0
const PAUSE_RECT_LEFT_HANDED := Rect2(40, 60, 128, 128)
const LEFT_HANDED_SHIFT := 144.0   # PAUSE_RECT.size.x + 16


static func pause_rect(left_handed: bool) -> Rect2:
	return PAUSE_RECT_LEFT_HANDED if left_handed else PAUSE_RECT


## Review N-21: poruka plijena. Ljevak: Seed čip je iznad zrcaljene trake (x 860–1040), pa poruka ispod
## njega prekriva cvijet cilja (x ~964, y 312–472). Desni rub poruke = desni rub staza (TRACK_RIGHT),
## centar toasta pada pod Coin čip.
static func feed_rect(left_handed: bool) -> Rect2:
	if not left_handed:
		return FEED_RECT
	return Rect2(Vector2(TRACK_RIGHT - FEED_RECT.size.x, FEED_RECT.position.y), FEED_RECT.size)


## Čip gornjeg reda / toast (LEVEL_CHIP_RECT, COIN_CHIP_RECT, SEED_CHIP_RECT, FEED_RECT) u modu.
static func hud_rect(rect: Rect2, left_handed: bool) -> Rect2:
	if not left_handed:
		return rect
	return Rect2(rect.position + Vector2(LEFT_HANDED_SHIFT, 0.0), rect.size)


## Traka napretka: položaj i skala čvora (px baze × s). Ljevak: zrcalno oko sredine ekrana
## (scale.x < 0, lokalni x 0 → BASE_W − RAIL_RECT.position.x).
static func rail_position(left_handed: bool, s: float) -> Vector2:
	var x := (BASE_W - RAIL_RECT.position.x) if left_handed else RAIL_RECT.position.x
	return Vector2(x, RAIL_RECT.position.y) * s


static func rail_scale(left_handed: bool, s: float) -> Vector2:
	return Vector2(-s if left_handed else s, s)

# --- RewardBush (šav između staza; pravila: run_hud_export.json → bush) ----
const BUSH_SIZE := Vector2(120, 140)
const BUSH_PIVOT := Vector2(60, 124)
const BUSH_HIT := Vector2(120, 160)
const BUSH_IDLE_ROT_DEG := 5.0
const BUSH_IDLE_SCALE_Y := 1.04
const BUSH_IDLE_PERIOD := 0.9
# FIX-TEL-9a · grm pokazuje TAČNO nagradu (plan-fix-tel-9a-grm): N coina nacrtano, cvijet te vrste
# (T2) viri iz grma. Koordinate su crteža 120 × 140 (scripts/art/run_bush_gen.py): vrh kupole ~28,
# prednje grudve počinju na BUSH_FRONT_TOP u svim oblicima, pa nagrada uvijek sjedne isto.
const BUSH_SHAPES := 3                     # oblika po sezoni (back/front, v0 + _v1 + _v2)
const BUSH_FRONT_TOP := 76.0
## Crtež grma je 10 % veći od CD-ovog 120 × 140 (oko pivota, dno ostaje na mjestu) da se N coina
## i vrsta cvijeta čitaju na telefonu; hitbox (BUSH_HIT) i šav se ne mijenjaju. SVG back / front
## su importovani sa svg/scale 1,25 pa crtež ostaje oštar.
const BUSH_ART_SCALE := 1.1
## Coini 1–8: (x, y, veličina, rotacija°) — gornji red prvi (iza), pa donji (zavučen iza grudvi).
## Build 24 (B2): 6–8 za kombo grm (3 → 5, 4 → 6, 5 → 8 coina) — crtež je i dalje tačna nagrada.
const BUSH_COIN_LAYOUT := {
	1: [Vector4(60, 44, 58, 0)],
	2: [Vector4(41, 50, 50, -8), Vector4(79, 48, 50, 8)],
	3: [Vector4(60, 32, 46, 0), Vector4(37, 59, 46, -6), Vector4(83, 59, 46, 6)],
	4: [Vector4(60, 33, 44, 0), Vector4(31, 61, 44, -8), Vector4(89, 61, 44, 8), Vector4(60, 63, 44, 0)],
	5: [Vector4(45, 34, 44, -4), Vector4(75, 34, 44, 4), Vector4(31, 61, 44, -8), Vector4(89, 61, 44, 8),
		Vector4(60, 63, 44, 0)],
	6: [Vector4(40, 30, 40, -6), Vector4(60, 24, 40, 0), Vector4(80, 30, 40, 6), Vector4(31, 60, 42, -8),
		Vector4(60, 63, 42, 0), Vector4(89, 60, 42, 8)],
	7: [Vector4(46, 22, 38, -4), Vector4(74, 22, 38, 4), Vector4(30, 45, 38, -8), Vector4(60, 42, 38, 0),
		Vector4(90, 45, 38, 8), Vector4(44, 66, 40, -4), Vector4(76, 66, 40, 4)],
	8: [Vector4(38, 24, 36, -6), Vector4(60, 19, 36, 0), Vector4(82, 24, 36, 6), Vector4(29, 46, 38, -8),
		Vector4(60, 43, 38, 0), Vector4(91, 46, 38, 8), Vector4(44, 67, 40, -4), Vector4(76, 67, 40, 4)],
}
## Cvijet: kutija u koju stane odrezani T2 crtež; x baze stabljike i nagib (1 ili 2 cvijeta, ista vrsta).
const BUSH_FLOWER_BOX := Vector2(66, 92)
const BUSH_FLOWER_BOX_2 := Vector2(56, 80)
## Niski / široki cvjetovi (lokvanj, bundeva: visina < širina) smiju biti širi — inače su sitni.
const BUSH_FLOWER_WIDE := 1.3
const BUSH_FLOWER_WIDE_2 := 1.12
const BUSH_FLOWER_SLOTS := {
	1: [Vector3(60, 0, 0)],
	2: [Vector3(41, 0, -10), Vector3(79, 4, 9)],
}
## Koliko visine cvijeta se sakrije iza prednjih grudvi, po obliku (visina / širina isječka):
## visoki (stabljika) / žbunasti / niski i široki (lokvanj, bundeva) — glava uvijek viri.
const BUSH_FLOWER_HIDE := Vector3(0.40, 0.28, 0.14)
const BUSH_FLOWER_HIDE_MIN := 5.0
## Gdje je glava cvijeta (udio visine od vrha) po istom obliku — tu ide oreol rariteta.
const BUSH_FLOWER_HEAD := Vector3(0.22, 0.34, 0.5)
## Raritet iza glave (FIX-TEL-8d: raritet SAMO bojom): ravan disk boje rariteta (UiPalette
## rarity_bg) s tankim rubom (rarity_edge) — kao podloga cvijeta u Campu / Albumu. Jagged halo sa
## staze je proban i odbačen: iza glave izgleda kao višak latica (plan-fix-tel-9a-grm § Rezultati).
const BUSH_FLOWER_HALO := true
const BUSH_HALO_ALPHA := 0.85
const BUSH_HALO_SCALE := 0.72
const BUSH_HALO_RIM := 2.5
## Blaga razlika po grmu (pri spawnu, deterministično po `variant`): nijansa (modulate ≤ 1),
## pomak / nagib komada nagrade. Flip lijevo / desno i oblik 0–2 dolaze iz istog broja.
const BUSH_TINT_VALUE := 0.07
const BUSH_TINT_WARM := 0.035
const BUSH_JITTER_PX := 3.0
const BUSH_JITTER_DEG := 4.0
const BUSH_BURST_TIME := 0.25
const BUSH_BURST_RING := 160.0
const BUSH_BURST_RING_W := 6
const BUSH_LEAF := Vector2(36, 24)
const BUSH_LEAF_ANGLES := [-160.0, -115.0, -65.0, -20.0, 25.0, 155.0]
const BUSH_LEAF_DIST := [92.0, 106.0]
const BUSH_FLY_DELAY := 0.15
const BUSH_FLY_TIME := 0.35
const BUSH_FLY_ARC := 140.0
const BUSH_FLY_SIZE := 64.0
const BUSH_FLY_STAGGER := 0.04
const BUSH_FLY_RISE := 150.0
## FIX-TEL-9a: N coina u grmu = N komada u letu (bilo max 4). Budžet: prsten 1 + 6 listova + 5 = 12.
const BUSH_MAX_FLY_SPRITES := 5
const BUSH_FIRST_AFTER := 6.0
const BUSH_GAP_MIN := 8.0
const BUSH_GAP_MAX := 12.0
const BUSH_FAIR_PX := 300.0
const BUSH_COIN_WEIGHT := 0.6
const BUSH_COINS := Vector2i(3, 5)
const BUSH_SEEDS := Vector2i(1, 2)
const CHIP_BUMP := 1.08
const CHIP_BUMP_TIME := 0.18

# --- Beat trajanja -----------------------------------------------------
const FAIL_FREEZE := 0.20
const FAIL_SHAKE := 0.24
const FAIL_SHAKE_PX := 14.0
const FAIL_FLASH := 0.12
const FAIL_TOTAL := 0.46                   # prije go_to_scene(LOOT)
const FINISH_BURST := 0.32
const FINISH_STOP := 0.30
const FINISH_TOTAL := 0.62

const PAUSE_DIM := Color(22.0 / 255.0, 33.0 / 255.0, 27.0 / 255.0, 0.82)
const DESIGN_SIZE := Vector2(1080, 1920)


## Build 22 P8 (izmjena 14, smjer D): naljepnice u headeru — svaka svoja boja, debeli tamni rub,
## tvrda tamna sjena i bijeli sjaj pri vrhu (kao pločice na Homeu). Broj je uvijek na svojoj
## podlozi, šta god da je ispod u svijetu.
const STICKER_LEVEL := Color("#A8E6CF")
const STICKER_COIN := Color("#FFD56B")
const STICKER_SEED := Color("#CDEBC0")
const STICKER_PAUSE := Color("#FFCCD5")
const STICKER_RADIUS := 34
const STICKER_RIM := 4
const STICKER_SHADOW := Color(0.176, 0.204, 0.212, 0.9)
const STICKER_SHADOW_Y := 6
const STICKER_GLOSS := Color(1, 1, 1, 0.35)


static func sticker_style(fill: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = INK
	s.set_border_width_all(STICKER_RIM)
	s.set_corner_radius_all(STICKER_RADIUS)
	s.corner_detail = 12
	s.anti_aliasing = true
	s.shadow_color = STICKER_SHADOW
	s.shadow_size = 1                     # tvrda sjena, kao chip_style
	s.shadow_offset = Vector2(0, STICKER_SHADOW_Y)
	return s


## Sjaj naljepnice: bijela traka pri vrhu (crta se u `draw` signalu čipa, ispod ikone i broja).
static func draw_sticker_gloss(ci: CanvasItem, size: Vector2) -> void:
	if size.x < 40.0:
		return
	var s := StyleBoxFlat.new()
	s.bg_color = STICKER_GLOSS
	s.set_corner_radius_all(7)
	s.anti_aliasing = true
	ci.draw_style_box(s, Rect2(Vector2(14.0, 9.0), Vector2(size.x - 28.0, 14.0)))


## Tekst LevelChipa: „Level N" ili „Endless · 1:23" (preživljeno vrijeme). Build 21 (10i): „Practice"
## više ne postoji — prvi run je Level 1. Konačni izgled Endless HUD-a čeka CD (leveli-endless-cd-brief).
static func mode_text(endless: bool, endless_label: String, level: int) -> String:
	if endless:
		return "Endless · %s" % endless_label
	return "Level %d" % level


## Sat Endlessa: m:ss (sat poslije 60 min: h:mm:ss).
static func endless_clock(sec: float) -> String:
	var s := maxi(0, int(sec))
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


## Endless nema cilj → bez zastavice u čipu i bez trake napretka.
static func has_goal(endless: bool) -> bool:
	return not endless


static func rail_visible(endless: bool) -> bool:
	return not endless


## Šav između staza `left` i `left + 1` (0 → x 405, 1 → x 675 na 1080).
static func bush_seam_x(left: int, viewport_width: float) -> float:
	var i := clampi(left, 0, 1)
	return (lane_x(i, viewport_width) + lane_x(i + 1, viewport_width)) * 0.5


## Mirovanje grma: jedan Tween loop na korijenu (±5°, scale.y 1 ↔ 1,04, 0,9 s ping-pong).
static func bush_idle_tween(node: Node2D) -> Tween:
	var half := BUSH_IDLE_PERIOD * 0.5
	var t := node.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(node, "rotation_degrees", BUSH_IDLE_ROT_DEG, half).from(-BUSH_IDLE_ROT_DEG)
	t.parallel().tween_property(node, "scale:y", BUSH_IDLE_SCALE_Y, half).from(1.0)
	t.tween_property(node, "rotation_degrees", -BUSH_IDLE_ROT_DEG, half)
	t.parallel().tween_property(node, "scale:y", 1.0, half)
	return t


## Nagrada grma: 60 % coin 3–5, 40 % sjeme 1–2. Twin / korpa / magnet se ne primjenjuju.
## `roll`, `amount_roll` ∈ [0, 1).
## `seed_chance` < 0 = 1 − BUSH_COIN_WEIGHT; korpa (9g) ga diže kroz GameState.loadout_seed_chance.
## Bez korpe isti `roll` daje isto kao prije (sjeme kad roll ≥ 1 − seed_chance).
static func roll_bush_reward(roll: float, amount_roll: float, seed_chance: float = -1.0) -> Dictionary:
	var sc := bush_seed_chance() if seed_chance < 0.0 else seed_chance
	var coin := roll < 1.0 - sc
	var span: Vector2i = BUSH_COINS if coin else BUSH_SEEDS
	var n := span.x + mini(int(amount_roll * float(span.y - span.x + 1)), span.y - span.x)
	return {"kind": "coin" if coin else "seed", "amount": n}


static func bush_seed_chance() -> float:
	return 1.0 - BUSH_COIN_WEIGHT


## `shape` 0 = staro ime fajla (CD), 1 / 2 = `_v1` / `_v2` (run_bush_gen.py). List nema oblika.
static func bush_texture_path(season_id: String, part: String, shape: int = 0) -> String:
	var suffix := "" if shape <= 0 or part == "leaf" else "_v%d" % shape
	return "res://assets/run/bush/bush_%s_%s%s.svg" % [season_id, part, suffix]


## Raspored coina u grmu (1–8; više od 8 se crta kao 8 — iznos u čipu je uvijek pun).
static func bush_coin_layout(n: int) -> Array:
	return BUSH_COIN_LAYOUT[clampi(n, 1, 8)]


## Udio visine cvijeta sakriven iza prednjih grudvi, po obliku odrezanog crteža.
static func bush_flower_hide(crop_size: Vector2) -> float:
	var aspect := crop_size.y / maxf(1.0, crop_size.x)
	if aspect >= 1.3:
		return BUSH_FLOWER_HIDE.x
	if aspect >= 1.0:
		return BUSH_FLOWER_HIDE.y
	return BUSH_FLOWER_HIDE.z


## Centar glave cvijeta u lokalnim koordinatama cvijeta (ishodište = baza stabljike, gore = −y).
static func bush_flower_head(crop_size: Vector2, size: Vector2) -> Vector2:
	var aspect := crop_size.y / maxf(1.0, crop_size.x)
	var frac := BUSH_FLOWER_HEAD.z
	if aspect >= 1.3:
		frac = BUSH_FLOWER_HEAD.x
	elif aspect >= 1.0:
		frac = BUSH_FLOWER_HEAD.y
	return Vector2(0.0, -size.y * (1.0 - frac))


## Cvijet `index` od `count` (1 / 2): veličina crteža i transformacija čije je ishodište BAZA
## stabljike (dno-sredina isječka) — crta se u Rect2(-w / 2, -h, w, h). Dno je zavučeno iza
## prednjih grudvi za `bush_flower_hide` visine (min BUSH_FLOWER_HIDE_MIN), nagib oko baze.
static func bush_flower_place(crop_size: Vector2, index: int, count: int) -> Dictionary:
	var two := count >= 2
	var box := BUSH_FLOWER_BOX_2 if two else BUSH_FLOWER_BOX
	if crop_size.y < crop_size.x:
		box.x *= BUSH_FLOWER_WIDE_2 if two else BUSH_FLOWER_WIDE
	var s := minf(box.x / maxf(1.0, crop_size.x), box.y / maxf(1.0, crop_size.y))
	var size := crop_size * s
	var slot: Vector3 = (BUSH_FLOWER_SLOTS[2 if two else 1] as Array)[clampi(index, 0, 1 if two else 0)]
	var bottom := BUSH_FRONT_TOP + maxf(BUSH_FLOWER_HIDE_MIN, bush_flower_hide(crop_size) * size.y) + slot.y
	return {"size": size, "xf": Transform2D(deg_to_rad(slot.z), Vector2(slot.x, bottom))}


## Blaga razlika po grmu iz jednog broja (spawn): oblik 0–2, flip, nijansa, pomak nagrade.
## Isti `variant` → isti izgled (testovi, snimke).
static func bush_look(variant: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(variant)
	var shape := posmod(variant, BUSH_SHAPES)
	var flip := posmod(floori(float(variant) / float(BUSH_SHAPES)), 2) == 1
	var v := 1.0 - rng.randf_range(0.0, BUSH_TINT_VALUE)
	var warm := rng.randf_range(-BUSH_TINT_WARM, BUSH_TINT_WARM)
	var tint := Color(v * (1.0 - maxf(0.0, -warm)), v * (1.0 - absf(warm) * 0.4), v * (1.0 - maxf(0.0, warm)), 1.0)
	return {
		"shape": shape,
		"flip": flip,
		"tint": tint,
		"nudge": Vector2(rng.randf_range(-BUSH_JITTER_PX, BUSH_JITTER_PX), rng.randf_range(-BUSH_JITTER_PX, 1.0)),
		"tilt": rng.randf_range(-BUSH_JITTER_DEG, BUSH_JITTER_DEG),
	}


## Centar lanea. Isto kao run_controller._calculate_lanes(), samo za vizual.
static func lane_x(index: int, viewport_width: float) -> float:
	var ratios := [0.25, 0.5, 0.75]
	return viewport_width * float(ratios[clampi(index, 0, 2)])


## Levo/desno staze u px baze 1080 (Rect2 bez visine — visina je viewport).
static func lane_rect(index: int) -> Rect2:
	var cx := lane_x(index, 1080.0)
	return Rect2(cx - LANE_WIDTH * 0.5, 0.0, LANE_WIDTH, 1920.0)


## Boje jednog motiva prepreke: [fill, edge, light].
## `kind` — "stone" | "stump" | "hay". v1 spawna samo stone i stump.
static func obstacle_colors(kind: String) -> Array:
	match kind:
		"stump":
			return [STUMP, STUMP_EDGE, STUMP_CAP]
		"hay":
			return [HAY, HAY_EDGE, HAY_LIGHT]
		_:
			return [STONE, STONE_EDGE, STONE_LIGHT]
