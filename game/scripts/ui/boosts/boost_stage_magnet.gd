class_name BoostStageMagnet
extends BoostStageRun

## U3b · pregled Magneta (spec § 2, run.js magnetScript): Pip dvaput skrene od niza novčića — što
## krug već dohvata povuče, ostalo ostane iza; zatim prođe stupac u susjednoj stazi (njega uzme samo
## domet iznad 270 px). Novčića po petlji (pravilo skupljanja iz igre): Lv 0–4 = 4 / 5 / 6 / 7 / 14.
## Odluka 16: pregled jednog boosta drži ostale na Lv 0 — bez parova, Loot ×1.

const LOOP := 8.6
const STILLS: Array[float] = [2.27, 4.47, 6.0, 7.3]
## Vinjeta kartice: Pip, krug i novčić koji upravo leti k njemu.
const CARD_T := 2.26
const SWIPE_A := 2.2
const SWIPE_B := 4.4


func loop_sec() -> float:
	return LOOP


func still_times() -> Array[float]:
	return STILLS.duplicate()


func vignette_time() -> float:
	return CARD_T


func result() -> Dictionary:
	var run := level_run()
	return {"coins": run.coins if run != null else 0}


func _reach_for(lv: int) -> float:
	return GameState.get_magnet_radius_for_level(lv)


func _swipes() -> Array:
	return [[SWIPE_A, 2], [SWIPE_B, 1]]


func _script() -> Array:
	var out: Array = []
	for k in 5:
		out.append({"kind": "coin", "lane": 1, "ta": SWIPE_A + (15.0 + 110.0 * k) / SPEED})
	out.append({"kind": "seed", "type": "tulip", "lane": 2, "ta": 3.1})
	for k in 4:
		out.append({"kind": "coin", "lane": 2, "ta": SWIPE_B + (60.0 + 105.0 * k) / SPEED})
	for k in 3:
		out.append({"kind": "coin", "lane": 0, "ta": 5.75 + 0.24 * k})
	out.append({"kind": "seed", "type": "daisy", "lane": 0, "ta": 6.55})
	out.append({"kind": "seed", "type": "clover", "lane": 1, "ta": 7.1})
	out.append({"kind": "coin", "lane": 1, "ta": 7.45})
	out.append({"kind": "coin", "lane": 1, "ta": 7.69})
	return out
