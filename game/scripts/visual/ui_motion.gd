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
