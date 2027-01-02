extends RefCounted

## Build 24 · § 8.5 (D2) — Pip živi na Home polju: planer bez čvorova (GUT ga testira sam).
## Čita data/pip/behaviors.json → field:
##   idle.variants   — težine i cooldown; između lutanja, razmak idle.gap_s (3–7 s)
##   flower.sneeze   — poslije njuškanja, šansa 30 %
##   flower.admire   — kad cvijet izraste dok je polje otvoreno (walk_to)
##   season.by_season — 2 po sezoni, razmak season.gap_s (14–28 s), cooldown po klipu (35–50 s)
## Sat je u sekundama igre (`clock`): SeasonField ga pomjera u _physics_process, pa stoji kad je
## polje zatvoreno i ubrza se s Engine.time_scale (smoke s „ubrzanim satom").
## Pravila izbora: cooldown se poštuje, ista interakcija nikad dvaput zaredom (po vrsti: idle /
## sezonska), Reduce motion bira samo klipove čiji je reduce_motion „expr" (lice, bez rekvizita).

const KIND_IDLE := "idle"
const KIND_SEASON := "season"

var rng := RandomNumberGenerator.new()
var clock: float = 0.0
## Zadnja odigrana interakcija po vrsti (idle / season).
var last: Dictionary = {KIND_IDLE: "", KIND_SEASON: ""}
## anim → sat (s) kad mu je cooldown gotov.
var ready_at: Dictionary = {}
## Kad smije sljedeća sezonska (s); -1 = zakaži na prvom pitanju.
var season_due: float = -1.0


func _init() -> void:
	rng.randomize()


static func field_cfg() -> Dictionary:
	return UiPip.behaviors().get("field", {})


static func _range(arr: Variant, lo: float, hi: float) -> Vector2:
	if arr is Array and (arr as Array).size() >= 2:
		return Vector2(float(arr[0]), float(arr[1]))
	return Vector2(lo, hi)


func idle_gap() -> float:
	var g := _range(field_cfg().get("idle", {}).get("gap_s", []), 3.0, 7.0)
	return rng.randf_range(g.x, g.y)


func season_gap() -> float:
	var g := _range(field_cfg().get("season", {}).get("gap_s", []), 14.0, 28.0)
	return rng.randf_range(g.x, g.y)


## Klipovi sezone iz by_season: [{anim, prop, cooldown_s}] (prazno za sezonu bez unosa).
static func season_options(season_id: String) -> Array:
	var by: Variant = field_cfg().get("season", {}).get("by_season", {})
	if not (by is Dictionary):
		return []
	var arr: Variant = (by as Dictionary).get(season_id, [])
	return arr if arr is Array else []


static func idle_options() -> Array:
	var arr: Variant = field_cfg().get("idle", {}).get("variants", [])
	return arr if arr is Array else []


static func sneeze_anim() -> String:
	return str(field_cfg().get("flower", {}).get("sneeze", {}).get("anim", "sneeze"))


static func admire_anim() -> String:
	return str(field_cfg().get("flower", {}).get("admire", {}).get("anim", "admire"))


static func admire_walks() -> bool:
	return bool(field_cfg().get("flower", {}).get("admire", {}).get("walk_to", true))


## Klip smije pod Reduce motion samo ako mu je reduce_motion „expr" (lice; UiPip izbaci rekvizite).
static func is_expr(anim: String) -> bool:
	UiPip.data()
	var a: Dictionary = UiPip._anims.get(anim, {})
	return str(a.get("reduce_motion", {}).get("type", "")) == "expr"


static func exists(anim: String) -> bool:
	UiPip.data()
	return UiPip._anims.has(anim)


func is_cooling(anim: String) -> bool:
	return clock < float(ready_at.get(anim, -1.0))


func _free(entry: Dictionary, kind: String, reduce_motion: bool) -> bool:
	var anim := str(entry.get("anim", ""))
	if anim.is_empty() or not exists(anim) or is_cooling(anim) or anim == str(last.get(kind, "")):
		return false
	return not reduce_motion or is_expr(anim)


## Sezonska je na redu (razmak od zadnje prošao). Prvo pitanje samo zakaže prvu.
func season_is_due() -> bool:
	if season_due < 0.0:
		season_due = clock + season_gap()
		return false
	return clock >= season_due


## Sljedeća sezonska za otvorenu sezonu ili "" (nije na redu, sve na cooldownu, ili bi bila ista).
func pick_season(season_id: String, reduce_motion: bool) -> String:
	if not season_is_due():
		return ""
	var pool: Array = []
	for e in season_options(season_id):
		if e is Dictionary and _free(e, KIND_SEASON, reduce_motion):
			pool.append(e)
	if pool.is_empty():
		return ""
	return str((pool[rng.randi() % pool.size()] as Dictionary)["anim"])


## Idle varijanta po težinama (bez onih na cooldownu i zadnje), ili "".
func pick_idle(reduce_motion: bool) -> String:
	var pool: Array = []
	var total := 0.0
	for e in idle_options():
		if e is Dictionary and _free(e, KIND_IDLE, reduce_motion) and float(e.get("w", 1.0)) > 0.0:
			pool.append(e)
			total += float(e.get("w", 1.0))
	if pool.is_empty():
		return ""
	var roll := rng.randf() * total
	for e in pool:
		roll -= float(e.get("w", 1.0))
		if roll <= 0.0:
			return str(e["anim"])
	return str((pool[pool.size() - 1] as Dictionary)["anim"])


func sneeze_roll() -> bool:
	var s: Dictionary = field_cfg().get("flower", {}).get("sneeze", {})
	return rng.randf() < float(s.get("chance", 0.3))


func _cooldown_of(anim: String) -> float:
	for e in idle_options():
		if e is Dictionary and str(e.get("anim", "")) == anim:
			return float(e.get("cooldown_s", 0.0))
	var by: Variant = field_cfg().get("season", {}).get("by_season", {})
	if by is Dictionary:
		for sid in by:
			for e in (by as Dictionary)[sid]:
				if e is Dictionary and str(e.get("anim", "")) == anim:
					return float(e.get("cooldown_s", 0.0))
	return 0.0


## Interakcija je krenula: cooldown, „zadnja" po vrsti i (za sezonsku) sljedeći razmak.
func mark_played(anim: String, kind: String) -> void:
	last[kind] = anim
	var cd := _cooldown_of(anim)
	if cd > 0.0:
		ready_at[anim] = clock + cd
	if kind == KIND_SEASON:
		season_due = clock + season_gap()


func reset() -> void:
	clock = 0.0
	last = {KIND_IDLE: "", KIND_SEASON: ""}
	ready_at.clear()
	season_due = -1.0
