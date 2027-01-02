extends RefCounted

## Build 23 (B15) — Endless ciljevi (docs/06-production/build-23/male-stavke.md § B15). Po sezoni
## pet ciljeva: preživi 1:00 / 2:00 / 3:00 / 4:00 / 5:00 u jednom Endless runu → jednokratno
## 50 / 100 / 150 / 250 / 400 coina (950 po sezoni). Brojevi iz ekonomija-brojevi.md: Endless plijen
## ≈ 21,5 coina / min (average), zbir < nagrada levela 25 (2000). Bez roka, niza i reklame (Pillar 2).
## Pređeni ciljevi su u LevelPathDomain ("season_endless_goals"); ovdje su tabela i čiste funkcije.
## Bez class_name (preload): nova globalna klasa traži osvježen keš klasa prije prvog pokretanja.

## [sekunde, coini], rastuće.
const GOALS: Array = [[60, 50], [120, 100], [180, 150], [240, 250], [300, 400]]

## Tekstovi (run, loot, Level Path). Vrijeme kao UiLevels.clock („2:00").
const S_RUN_TOAST := "Goal %s!"
const S_LOOT_ONE := "Goal %s"
const S_LOOT_MANY := "%d goals"
const S_LOOT_NEXT := "Next goal %s · +%d"
## Level Path poslije 25 levela: pilula s ∞ (Endless) ikonom — „Goal 3:00" + coin „+150".
const S_PATH_GOAL := "Goal %s"
const S_PATH_ALL := "All goals done"


static func count() -> int:
	return GOALS.size()


static func secs() -> Array[int]:
	var out: Array[int] = []
	for g in GOALS:
		out.append(int(g[0]))
	return out


static func coins_of(sec: int) -> int:
	for g in GOALS:
		if int(g[0]) == sec:
			return int(g[1])
	return 0


static func total_coins() -> int:
	var n := 0
	for g in GOALS:
		n += int(g[1])
	return n


## Ciljevi (sekunde, rastuće) koje vrijeme `sec` dostiže, a nisu u `done`.
static func reached(sec: float, done: Array) -> Array[int]:
	var out: Array[int] = []
	for g in GOALS:
		var s := int(g[0])
		if sec + 1e-6 >= float(s) and not done.has(s):
			out.append(s)
	return out


## Zbir coina za listu ciljeva (sekunde).
static func coins_for(goal_secs: Array) -> int:
	var n := 0
	for s in goal_secs:
		n += coins_of(int(s))
	return n


## Pilula na loot ekranu za ciljeve pređene u runu: „Goal 2:00" ili „3 goals".
static func loot_label(goal_secs: Array) -> String:
	if goal_secs.is_empty():
		return ""
	if goal_secs.size() == 1:
		return S_LOOT_ONE % UiLevels.clock(float(goal_secs[0]))
	return S_LOOT_MANY % goal_secs.size()


## Prvi cilj koji nije u `done` → {"sec", "coins"}; {} kad su svi pređeni.
static func next_goal(done: Array) -> Dictionary:
	for g in GOALS:
		if not done.has(int(g[0])):
			return {"sec": int(g[0]), "coins": int(g[1])}
	return {}
