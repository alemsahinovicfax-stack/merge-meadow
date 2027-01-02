class_name UiMotion
extends RefCounted

## FIX-TEL-6b (2026-12-08): jedno mjesto za pravila Reduce motiona (Settings → Gameplay).
## Vlasnik ima prekidač uključen i javio je „poboljšati jačinu": do sada ga je pitalo 19 skripti,
## a ~40 drugih je i dalje odskakalo, treslo i bacalo konfete. Pravila (plan-fix-tel-6b):
##   · odskok / prebačaj (TRANS_BACK, scale 0,6 → 1)      → bez odskoka, kraći fade
##   · tresenje, klimanje, trzaj                            → nema
##   · konfete, iskre, zrake, prstenovi koji se šire        → nema (statičan znak ostaje)
##   · petlje u mirovanju (treptanje, lebdenje, njihanje)   → nema; oznaka ostaje mirna
##   · prelazi ekrana i sheetova                            → ~55 % vremena, bez prebačaja
##   · letovi (coin / cvijet / sjeme do brojača)            → jedan komad, kraće
##   · igra (traka runa, čipovi u Areni, sipanje)           → ostaje
## Bez Reduce motiona svaka funkcija vraća ono što je dobila (ponašanje kao prije).

## Prelazi s Reduce motion: dio prvobitnog vremena (ne nula — skok bez prelaza zbunjuje).
const DUR_FACTOR := 0.55
const DUR_MIN := 0.06

# ── Tokeni redizajna Shopa i Journala (plan-ugradnje § 6.2, U0b) ─────────────────────────────
## Brojevi su iz igre (pokret-i-zvuk.md § 2, fajl:linija u komentaru); kit ih ponavlja. Ekrani
## redizajna čitaju samo ove konstante i nemaju svoju logiku Reduce motiona (plan § 8.5).

## Pritisak kartice / taba (K5, O7): skala 0,97 kroz 0,08 s linear i isto nazad, oko centra
## (`wardrobe/wardrobe_card.gd`, `UiWardrobe.T_PRESS`). Ne ide kroz `dur`: isto i uz Reduce motion.
const PRESS_SEC := 0.08
const PRESS_SCALE := 0.97
## Hub tab (`hub_tab.gd:106`).
const PRESS_SCALE_HUB := 0.96
## Sheet (P12): ulaz 0,32 s CUBIC OUT, izlaz 0,28 s CUBIC IN (`sheet_slide.gd`, `main_menu.gd:1583`).
const SHEET_IN_SEC := 0.32
const SHEET_OUT_SEC := 0.28
## Veo sheeta: Ormar / detalj cvijeta = SHEET_IN × 0,62 (Looks, Journal); Basket / Upgrades 0,22 (Boosters).
const SHEET_SCRIM_SEC := 0.198
const SHEET_SCRIM_BOOSTS_SEC := 0.22
## Povlačenje sheeta dolje (K3): više od 160 px igre zatvara; inače nazad 0,18 s CUBIC OUT, uz RM odmah
## (`main_menu.gd:1604–1624`, `flower_detail_sheet.gd:410–447`).
const SHEET_CLOSE_DRAG_PX := 160.0
const SHEET_SNAP_SEC := 0.18
## Pop-up sezone raste iz kartice: 0,56 s ulaz, 0,44 s izlaz, CUBIC IN-OUT (`ui_home_v3.gd:159–167`).
const SEASON_POPUP_IN_SEC := 0.56
const SEASON_POPUP_OUT_SEC := 0.44
## Shop toast (samo alpha, linear): ulaz 0,2 · vidljiv 1,6 · izlaz 0,25 (`shop_screen.gd:979–999`).
## Igra ga ne vodi kroz UiMotion (toast je tih i bez pokreta), pa je isti uz RM.
const TOAST_IN_SEC := 0.2
const TOAST_HOLD_SEC := 1.6
const TOAST_OUT_SEC := 0.25
## Promjena taba u ekranu: 0,2 s CUBIC OUT; novi sadržaj dolazi s ±48 px (smjer taba). K7: uz RM
## bez pomaka, samo pretapanje (`shop_screen.gd:340–372`).
const TAB_SEC := 0.2
const TAB_SLIDE_PX := 48.0
## Grupa čvorova koji sami prate Reduce motion (PartMotion, SeasonAmbient s follow_reduce_motion):
## `on_reduce_motion_changed()`. Settings je zove kad se prekidač promijeni (UZ: jedan red u
## ui_settings.gd, kao za "ui_pip"); do tada se stanje osvježi kad se čvor opet pokaže.
const RM_GROUP := "reduce_motion_listeners"


static func on() -> bool:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return false
	var gs := loop.root.get_node_or_null("GameState")
	return gs != null and bool(gs.get("reduce_motion"))


## Trajanje prelaza.
static func dur(sec: float) -> float:
	if not on():
		return sec
	return maxf(DUR_MIN, sec * DUR_FACTOR)


## Početna skala „pop" ulaza (npr. 0,85): s Reduce motion 1 — samo fade.
static func from_scale(s: float) -> float:
	return 1.0 if on() else s


## Vrh odskoka (npr. 1,12): s Reduce motion 1.
static func peak(p: float) -> float:
	return 1.0 if on() else p


## BACK / ELASTIC / BOUNCE → CUBIC s Reduce motion.
static func trans(t: Tween.TransitionType) -> Tween.TransitionType:
	if not on():
		return t
	if t == Tween.TRANS_BACK or t == Tween.TRANS_ELASTIC or t == Tween.TRANS_BOUNCE or t == Tween.TRANS_SPRING:
		return Tween.TRANS_CUBIC
	return t


## Pomak / ugao tresenja ili trzaja: 0 s Reduce motion.
static func shake(v: float) -> float:
	return 0.0 if on() else v


## Ukrasni efekti (konfete, iskre, zrake, prstenovi, prašina): ne s Reduce motion.
static func fx() -> bool:
	return not on()


## Petlje u mirovanju (treptanje, lebdenje, njihanje, „pogledaj me"): ne s Reduce motion.
static func idle_loops() -> bool:
	return not on()


## Broj letećih komada (coini, cvjetovi): 1 s Reduce motion.
static func count(n: int) -> int:
	return mini(n, 1) if on() else n


## Pomak novog sadržaja pri promjeni taba (K7): 0 s Reduce motion — samo pretapanje.
static func tab_slide(px: float = TAB_SLIDE_PX) -> float:
	return 0.0 if on() else px


## Povratak sheeta poslije kratkog povlačenja: 0,18 s, s Reduce motion odmah (0).
static func sheet_snap() -> float:
	return 0.0 if on() else SHEET_SNAP_SEC


## Shader uniform `still` (PartMotion, njihanje, ambijent): 1 s Reduce motion — petlja stoji.
static func still() -> float:
	return 1.0 if on() else 0.0


## Pritisak (K5): `item` ide na `pressed_scale` (dolje) ili 1 (gore) kroz PRESS_SEC, linear, oko
## centra. Prošli tween istog čvora se prekida. Isto uz Reduce motion (igra ga ne vodi kroz `dur`).
## Vraća tween (null ako čvor nije u stablu — tada se skala samo postavi).
static func press(item: Control, down: bool, pressed_scale: float = PRESS_SCALE) -> Tween:
	if item == null:
		return null
	var goal := Vector2.ONE * (pressed_scale if down else 1.0)
	# get_meta(…, null) bez ključa javlja grešku (null = „bez rezerve") — zato has_meta.
	if item.has_meta(&"_ui_press_tw"):
		var prev: Variant = item.get_meta(&"_ui_press_tw")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
	item.pivot_offset = item.size * 0.5
	if not item.is_inside_tree():
		item.scale = goal
		return null
	var tw := item.create_tween()
	tw.tween_property(item, "scale", goal, PRESS_SEC)
	item.set_meta(&"_ui_press_tw", tw)
	return tw
