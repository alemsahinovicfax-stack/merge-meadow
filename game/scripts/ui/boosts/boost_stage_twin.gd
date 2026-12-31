class_name BoostStageTwin
extends BoostStageRun

## U3b · pregled Twin Seeds (spec § 2, run.js twinScript): 25 sjemenki Country Bloom u srednjoj
## stazi (razmak 0,38 s); na nivou pada tačno round(šansa · 25) parova, raspoređenih po petlji
## (indeksi floor((j + 0,5) · 25 / k)) — Lv 1–4 = 2 / 4 / 6 / 8 parova od 25. Par je događaj igre
## seed_rN_twin (dvije sadnice + pečat „x2", Pip pickup_twin) i dva komada u HUD. Brojač na
## pozornici: „N pairs in M seeds" (UiBoosts.S_TWIN_COUNT). Odluka 16: Magnet Lv 0, Loot ×1.

const TWIN_N := 25
const TWIN_GAP := 0.38
const TWIN_T0 := 1.5
## Redoslijed sjemenki (★3 bundeva je rijetka) — run.js TWIN_TYPES.
const TWIN_TYPES: Array[String] = [
	"clover", "daisy", "tulip", "buttercup", "clover", "sunflower", "daisy", "buttercup", "tulip", "clover",
	"daisy", "pumpkin", "buttercup", "clover", "sunflower", "daisy", "tulip", "clover", "buttercup", "daisy",
	"sunflower", "clover", "tulip", "daisy", "buttercup",
]
## Riječi brojača (jednina / množina, kao run.js).
const S_PAIR := "pair"
const S_PAIRS := "pairs"
const S_SEED := "seed"
const S_SEEDS := "seeds"
## Brojač u isječku (shop.css .rtally: lijevo 18, gore 104).
const TALLY_AT := Vector2(18, 104)
## Vinjeta: Pip niže u isječku (iznad njega par i pečat „x2").
const CARD_PIP_DOWN := 170.0
const CARD_AFTER_TOUCH := 0.2

var _tally: Tally = null


## Brojač parova (shop.css .rtally): krem pilula 64 px, ink rub 4, tekst 800 / 34, brojevi 900.
## Crta se samo kad se broj promijeni.
class Tally:
	extends Control

	const H := 64.0
	const PAD := 24.0
	const BORDER := 4
	const PX := 34
	const GAP := 8.0

	var pairs: int = -1
	var seeds: int = -1
	var _parts: Array = []
	var _box: StyleBoxFlat

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box = UiShopV2.box(Color(1.0, 0.973, 0.941, 0.94), int(H * 0.5), BORDER)

	func text() -> String:
		var out := PackedStringArray()
		for p: Array in _parts:
			out.append(str(p[0]).strip_edges())
		return " ".join(out)

	func set_counts(p: int, s: int) -> void:
		if p == pairs and s == seeds:
			return
		pairs = p
		seeds = s
		_parts = BoostStageRun.fmt_runs(UiBoosts.S_TWIN_COUNT, [p, S_PAIR if p == 1 else S_PAIRS, s, S_SEED if s == 1 else S_SEEDS])
		var w := 2.0 * (PAD + BORDER)
		for i in _parts.size():
			var part: Array = _parts[i]
			w += UiPopups.text_w(900 if bool(part[1]) else 800, PX, str(part[0]).strip_edges())
			if i > 0:
				w += GAP
		size = Vector2(ceilf(w), H)
		queue_redraw()

	func _draw() -> void:
		draw_style_box(_box, Rect2(Vector2.ZERO, size))
		var x := PAD + BORDER
		var y := (H - PX) * 0.5
		for i in _parts.size():
			var part: Array = _parts[i]
			var bold := bool(part[1])
			var txt := str(part[0]).strip_edges()
			if i > 0:
				x += GAP
			UiPopups.draw_text(self, 900 if bold else 800, PX, txt, Vector2(x, y), UiShopV2.INK)
			x += UiPopups.text_w(900 if bold else 800, PX, txt)


# --- BoostStage ---


func loop_sec() -> float:
	return TWIN_T0 + float(TWIN_N - 1) * TWIN_GAP + 0.9


## Mirne slike: prva sjemenka, prvi par, sredina, kraj (run.js twinScript.stills).
func still_times() -> Array[float]:
	var first := _first_twin(level)
	var at_pair := TWIN_T0 + float(first) * TWIN_GAP + 0.22 if first >= 0 else 3.0
	return [TWIN_T0 + 0.1, at_pair, TWIN_T0 + 12.0 * TWIN_GAP + 0.15, TWIN_T0 + float(TWIN_N - 1) * TWIN_GAP + 0.6]


## Vinjeta: Pip je upravo uhvatio par (pečat „x2").
func vignette_time() -> float:
	var te := first_twin_touch()
	return te + CARD_AFTER_TOUCH if te >= 0.0 else 3.0


func vignette_offset() -> Vector2:
	return _vignette_at(CARD_PIP_DOWN)


func result() -> Dictionary:
	var run := level_run()
	if run == null:
		return {}
	return {"pairs": run.pairs, "seeds": run.seeds}


## Tekst brojača na pozornici (testovi).
func tally_text() -> String:
	return _tally.text() if _tally != null else ""


# --- BoostStageRun ---


func _script() -> Array:
	var out: Array = []
	for i in TWIN_N:
		out.append({"kind": "seed", "type": TWIN_TYPES[i], "lane": 1, "ta": TWIN_T0 + float(i) * TWIN_GAP})
	return out


## Tačno round(šansa · 25) parova, raspoređenih po petlji (run.js twinIndices).
func _twins_for(lv: int) -> Dictionary:
	var out := {}
	var k := roundi(UiCamp.twin_chance(lv) * TWIN_N)
	for j in k:
		out[int(floor((float(j) + 0.5) * TWIN_N / float(k)))] = true
	return out


func _first_twin(lv: int) -> int:
	var tw := _twins_for(lv)
	var first := -1
	for i: int in tw:
		if first < 0 or i < first:
			first = i
	return first


func _extra_jobs() -> Array:
	return [["tally", _job_tally, false]]


func _render_extra(at: float) -> void:
	if _tally == null:
		return
	var run := level_run()
	var seeds := 0
	var pairs := 0
	for i in run.seed_te.size():
		if run.seed_te[i] > at:
			break
		seeds += 1
		pairs += run.seed_twin[i]
	_tally.set_counts(pairs, seeds)


func _job_tally() -> int:
	if _tally == null:
		_tally = Tally.new()
		_tally.name = "TwinTally"
		_tally.position = TALLY_AT
		_tally.set_counts(0, 0)
		_hud.add_child(_tally)
	return JOB_DONE
