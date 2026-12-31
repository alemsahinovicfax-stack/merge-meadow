class_name UiShopBoosters
extends RefCounted

## Shop › Boosters i Support (U3a) — tokeni, tekstovi i crtanje dijelova koji su samo ovog ekrana.
## Izvor: design/ui-redesign/shop-boosters/spec.md § 1–4 (krug 7) + css/shop.css (px igre, baza 1080).
## Zajednički tokeni Shopa su u UiShopV2 (kartica, dugme, sheet, boje); ovdje samo ono što drugi
## tabovi nemaju: naslov sekcije, oznaka i „▶ Preview" na vinjeti, Loot Burst, Merge Hint sheet,
## napomena Supporta.

# --- Naslov sekcije (.sec) ---
const SEC_H := 88.0
const SEC_ICON_D := 72.0
const SEC_ICON_ART := 48.0
const SEC_ICON_EDGE := 6
const SEC_FONT := 46
const SEC_GAP := 18.0
const SEC_PAD_X := 8.0
## Razmak iznad naslova koji nije prvi (.sec.later margin-top 28).
const SEC_LATER_GAP := 28.0

# --- Vinjeta kartice (.vig) ---
const TAG_H := 72.0
const TAG_PAD_X := 24.0
const TAG_EDGE := 6
const TAG_FONT := 36
const TAG_ICON := 40.0
const TAG_GAP := 10.0
const TAG_INSET := 16.0
const PV_PAD_L := 20.0
const PV_PAD_R := 26.0
const PV_TRI := Vector2(22, 28)
const PV_GAP := 12.0

# --- Loot Burst (.loot) ---
const LOOT_PORT := 236.0
const LOOT_PORT_ART := 304.0
const LOOT_PORT_ART_OFF := -34.0
const LOOT_GAP := 28.0
const LOOT_LOCK := 50.0
const LOOT_GOAL_FONT := 42
const LOOT_BAR_H := 60.0
const LOOT_BAR_EDGE := 6
const LOOT_ADD_INSET := 5.0
const LOOT_ADD_FONT := 30
const LOOT_SEASON_PORT := 104.0
const LOOT_SEASON_FLOWER := 76.0
const LOOT_SEASON_LOCK := 48.0
const LOOT_CAP_FONT := 34
## Duga imena (cvijet + sezona) smanje opis cilja / podnaslov do ovoga, pa elipsa (crtani tekst —
## text_clip_audit ga ne vidi; test_loot_card_text provjerava sve stvarne parove).
const LOOT_CAP_MIN := 26.0
const LOOT_SUB_MIN := 28.0
const LOOT_PORT_FILL := Color("#FFDB80")
const LOOT_SEASON_FILL := Color("#E4E4E0")
const LOOT_SEASON_OPEN := Color("#B8D4F0")
## Zeleni opis („Enough to open …", .nm p.ok).
const OK_TEXT := Color("#2E7D5B")

# --- Merge Hint sheet (§ 2) ---
const SHEET_HEAD_ICON := 124.0
const SHEET_TITLE_FONT := 64
const SHEET_SUB_FONT := 38
const STAGE_W := 984.0
const STAGE_H := 880.0
## Na kratkom ekranu pozornica se smanji do 600 (dno ostaje: Pip i sjemenke se vide).
const STAGE_MIN_H := 600.0
const STAGE_RADIUS := 32
const STAGE_EDGE := 6
const STAGE_BAR_H := 10.0
const STAGE_PILL_H := 64.0
const STAGE_PILL_FONT := 32
const STEP_H := 110.0
const STEP_FONT := 30
const STEP_GAP := 16.0
const SAY_FONT := 34
const BUY_BIG_H := 140.0
const FINE_FONT := 34
const STEP_ON := Color("#FFB88C")
const STEP_OFF := Color("#FFF8F0")
const HINT_ICON_BG := Color("#DCF5EC")

# --- Support (§ 3) ---
const NOTE_FONT := 36
const NOTE_I := 56.0
const NOTE_RADIUS := 28
const NOTE_EDGE := 4
const NOTE_PAD := Vector2(26, 22)

# --- Tekstovi (engleski, spec § 1–3) ---
const S_PREVIEW := "Preview"
const S_YOURS_TAG := "Yours"
const S_MERGE_HINT_OWNED_SUB := "On in every Arena"
const S_HINT_SHEET_SUB := "Hold a seed: its closest match gets marked"
const S_HINT_STEPS: Array[String] = ["Hold a seed", "Closest match is marked", "Drop to merge"]
const S_HINT_SAY := "Only you see the mark. You still choose where to drop."
const S_HINT_FINE := "Yours for good, in every season."
const S_HINT_FINE_OWNED := "On automatically whenever you hold a seed."
const S_STAGE_ARENA := "%s · Arena"
const S_REDUCE_MOTION := "Reduce motion"
const S_LOOT_SUB := "+5 ★3 %s, right away"
const S_LOOT_ENOUGH := "Enough to open %s"
const S_LOOT_READY := "%s is ready to open"
const S_LOOT_CAP := "★3 %s needed to open %s"
const S_LOOT_ADD := "+%d"
const S_STORE := "Store"
const S_FREE := "Free"
## Review N-51: kupovine pravim novcem su u v1 isključene SVUGDJE (ne „u tvojoj zemlji"); napomena ne
## obećava rok, a „Everything else" ne tvrdi da se Remove Ads / Starter Pack mogu zaslužiti igrom.
const S_STORE_NOTE := "Store purchases aren’t available yet. Everything else in the game can be earned by playing."
const S_NA := "Not available"
const S_NA_BUBBLE := "Not available yet"
const S_STARTER_SUB := "Coins, a look for Pip and seeds"

# --- Pečena umjetnost (redesign-bake: design/ui-redesign/bake/boosters.json) ---
const ART_DIR := "res://assets/ui/redesign/boosters/"
const HAND_POINT := ART_DIR + "merge_hint/hand_point.png"
const HAND_PRESS := ART_DIR + "merge_hint/hand_press.png"
## Prst je pečen na skali 0,8 kadra (-160..160 → 256 px); vrh prsta je MergeHintStage.FINGER_TIP od sredine.
const HAND_PX := 256.0
## Mirna vinjeta kartice Merge Hinta: isječak polja Arene (Country Bloom) 984 x 300, pečen iz
## art/boosters/merge_hint/vignette_meadow.svg (živa ArenaMeadowBg 1080 x 1633 na listi je u jednom
## koraku pripreme trošila do 36 ms — pravilo 12).
const VIGNETTE_MEADOW := ART_DIR + "merge_hint/vignette_meadow.png"


## Učitane teksture (put → Texture2D) i putevi kojih nema u paketu. `ResourceLoader.exists` za
## uvezenu sliku svaki put čita njen `.import` — prewarm ga ne smije zvati iz frejma u frejm.
static var _tex: Dictionary = {}
static var _missing: Dictionary = {}


## Tekstura u pozadinskom threadu (BackgroundLoad); uzima se s take_tex kad je tex_ready.
static func request_tex(path: String) -> void:
	if _tex.has(path) or _missing.has(path):
		return
	if ResourceLoader.has_cached(path):
		return
	if not ResourceLoader.exists(path):
		_missing[path] = true
		return
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		BackgroundLoad.request(path)


## true = take_tex ne čeka (već uzeta, u kešu, učitana u threadu, ili je nema / nije ni tražena).
static func tex_ready(path: String) -> bool:
	if _tex.has(path) or _missing.has(path) or ResourceLoader.has_cached(path):
		return true
	return ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Tekstura (null ako je nema). Još u threadu: null, osim `wait = true` (samo rezerva kad stvar
## treba odmah — tap prije kraja pripreme). Glavni thread inače NIKAD ne čeka thread učitavanja:
## red WorkerThreadPoola zna stajati iza dugih poslova (atlasi), pa je čekanje bilo i 1,8 s.
static func take_tex(path: String, wait: bool = false) -> Texture2D:
	if _tex.has(path):
		return _tex[path] as Texture2D
	if _missing.has(path):
		return null
	var tex: Texture2D = null
	var st := ResourceLoader.load_threaded_get_status(path)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS and not wait:
		return null
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
		tex = ResourceLoader.load_threaded_get(path) as Texture2D
	elif ResourceLoader.has_cached(path) or ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		_missing[path] = true
		return null
	_tex[path] = tex
	return tex


## Veličina fonta (px naniže do min_px) da crtani tekst stane u `room` px.
static func fit_px(weight: int, px: float, text: String, room: float, min_px: float) -> float:
	var w := UiHomeV3.text_w(weight, px, text)
	if w <= room or w <= 0.0:
		return px
	return maxf(min_px, floorf(px * room / w))


## Tekst koji stane u `room` na `px` (elipsa „…" kad ni najmanji font ne stane).
static func fit_text(weight: int, px: float, text: String, room: float) -> String:
	if UiHomeV3.text_w(weight, px, text) <= room:
		return text
	var cut := text
	while cut.length() > 1 and UiHomeV3.text_w(weight, px, cut.strip_edges() + "…") > room:
		cut = cut.left(cut.length() - 1)
	return cut.strip_edges() + "…"


## Ikona Loot Bursta za sezonu iz koje se ide (null = nema pečene → portret cvijeta).
static func loot_icon(from_season: String) -> Texture2D:
	var path := ART_DIR + "loot/%s.png" % from_season
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func hand(pressed: bool, wait: bool = false) -> Texture2D:
	return take_tex(HAND_PRESS if pressed else HAND_POINT, wait)


## Ikona po putanji (sekcija kataloga); null ako je nema. Mala SVG ikona: sinhrono (~0,2 ms).
static func icon(path: String) -> Texture2D:
	return null if path.is_empty() else take_tex(path)


## Krug s ikonom (naslov sekcije, zaglavlje sheeta): krem disk, ivica `edge`, ikona `art` u sredini.
static func draw_icon_disc(ci: CanvasItem, center: Vector2, d: float, tex: Texture2D, art: float,
		fill: Color = UiShopV2.DISC, edge: int = SEC_ICON_EDGE) -> void:
	var r := Rect2(center - Vector2(d, d) * 0.5, Vector2(d, d))
	ci.draw_style_box(UiShopV2.box(fill, int(d * 0.5), edge), r)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(center - Vector2(art, art) * 0.5, Vector2(art, art)), false)


## Oznaka gore lijevo na vinjeti („✓ Yours" mint, „Lv 2 · every 6s", „Off"). Vraća širinu.
static func draw_tag(ci: CanvasItem, at: Vector2, text: String, mint: bool, check: Texture2D = null) -> float:
	var tw := UiHomeV3.text_w(900, TAG_FONT, text)
	var w := TAG_PAD_X * 2.0 + tw + ((TAG_ICON + TAG_GAP) if check != null else 0.0)
	var r := Rect2(at, Vector2(w, TAG_H))
	ci.draw_style_box(UiShopV2.box(UiShopV2.OWNED if mint else UiShopV2.DISC, int(TAG_H * 0.5), TAG_EDGE), r)
	var x := at.x + TAG_PAD_X
	if check != null:
		ci.draw_texture_rect(check, Rect2(Vector2(x, at.y + (TAG_H - TAG_ICON) * 0.5), Vector2(TAG_ICON, TAG_ICON)), false)
		x += TAG_ICON + TAG_GAP
	UiHomeV3.draw_text(ci, 900, TAG_FONT, text, Vector2(x, at.y + (TAG_H - TAG_FONT) * 0.5), UiShopV2.INK)
	return w


## „▶ Preview" ink pilula gore desno na vinjeti; `right` = desna ivica pilule.
static func preview_pill_w() -> float:
	return PV_PAD_L + PV_TRI.x + 2.0 + PV_GAP + UiHomeV3.text_w(900, TAG_FONT, S_PREVIEW) + PV_PAD_R


static func draw_preview_pill(ci: CanvasItem, right_top: Vector2) -> void:
	var w := preview_pill_w()
	var r := Rect2(right_top - Vector2(w, 0.0), Vector2(w, TAG_H))
	ci.draw_style_box(UiShopV2.box(UiShopV2.INK, int(TAG_H * 0.5)), r)
	var x := r.position.x + PV_PAD_L
	var cy := r.position.y + TAG_H * 0.5
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x, cy - PV_TRI.y * 0.5), Vector2(x + PV_TRI.x, cy),
		Vector2(x, cy + PV_TRI.y * 0.5)]), UiShopV2.DISC)
	x += PV_TRI.x + 2.0 + PV_GAP
	UiHomeV3.draw_text(ci, 900, TAG_FONT, S_PREVIEW, Vector2(x, cy - TAG_FONT * 0.5), UiShopV2.DISC)


## Pilula na pozornici („Country Bloom · Arena", „Reduce motion"): krem, ivica 4.
static func draw_stage_pill(ci: CanvasItem, at: Vector2, text: String, align_right: bool = false) -> void:
	var w := 22.0 * 2.0 + UiHomeV3.text_w(900, STAGE_PILL_FONT, text)
	var p := at - Vector2(w if align_right else 0.0, 0.0)
	ci.draw_style_box(UiShopV2.box(Color(UiShopV2.DISC, 0.94), int(STAGE_PILL_H * 0.5), 4), Rect2(p, Vector2(w, STAGE_PILL_H)))
	UiHomeV3.draw_text(ci, 900, STAGE_PILL_FONT, text, p + Vector2(22.0, (STAGE_PILL_H - STAGE_PILL_FONT) * 0.5), UiShopV2.INK)


## Naslov sekcije (Boosters: Arena helpers / Run boosts / Season boosts; Support: Store): disk 72
## (ivica 6, ikona 48) + naslov 46/900; `top_gap` = razmak iznad (.sec.later 28).
class SectionHead:
	extends Control

	var title: String = ""
	var icon: Texture2D
	var top_gap: float = 0.0:
		set(v):
			top_gap = v
			custom_minimum_size = Vector2(UiShopV2.CARD_W, UiShopBoosters.SEC_H + v)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, UiShopBoosters.SEC_H)

	func _draw() -> void:
		var cy := top_gap + UiShopBoosters.SEC_H * 0.5
		var x := UiShopBoosters.SEC_PAD_X
		UiShopBoosters.draw_icon_disc(self, Vector2(x + UiShopBoosters.SEC_ICON_D * 0.5, cy), UiShopBoosters.SEC_ICON_D,
			icon, UiShopBoosters.SEC_ICON_ART)
		x += UiShopBoosters.SEC_ICON_D + UiShopBoosters.SEC_GAP
		UiHomeV3.draw_text(self, 900, UiShopBoosters.SEC_FONT, title, Vector2(x, cy - UiShopBoosters.SEC_FONT * 0.5), UiShopV2.INK)
