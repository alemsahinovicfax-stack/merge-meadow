class_name RewardedSpots
extends RefCounted

## Build 24 (J2, docs/06-production/build-24/rewarded-mjesta.md): dva nova rewarded mjesta.
##   free_coins — Shop · Looks, red „Free coins": FREE_COINS_AMOUNT coina po odgledanoj reklami,
##     najviše FREE_COINS_DAILY puta po lokalnom danu (GameState.today_key), bez odbrojavanja;
##   chest_double — Level Path · popup sanduka: „×2 coins" ispod Claim (samo coini sanduka, jednom,
##     u trenutku claima — zato ne treba poseban zapis u saveu), samo na sanducima iz
##     CHEST_DOUBLE_LEVELS (spec: svih 5; pod-plan § 8 preporučuje 5–15 — mijenja se u data fajlu).
## Oba prekidača su u data/ads/rewarded_spots.json i ISKLJUČENA dok analitika ne pokaže da
## reklame stižu (pod-plan § 6). Isključeno = igrač ne vidi ništa novo i AdManager odbije mjesto.
## Save: `free_coins` {day, count}.

const DATA_PATH := "res://data/ads/rewarded_spots.json"
const SAVE_KEY := "free_coins"
const DEFAULT_AMOUNT := 40
const DEFAULT_DAILY := 3
const ALL_CHESTS: Array[int] = [5, 10, 15, 20, 25]

var free_coins_on: bool = false
var chest_double_on: bool = false
var free_coins_amount: int = DEFAULT_AMOUNT
var free_coins_daily: int = DEFAULT_DAILY
## Sanduci (level) na kojima se nudi ×2.
var chest_double_levels: Array[int] = ALL_CHESTS.duplicate()
## Lokalni dan zadnjeg odgledanog „Free coins" i koliko ih je tog dana bilo.
var free_day: String = ""
var free_count: int = 0


func _init() -> void:
	load_config()


## Čita prekidače i brojeve iz data fajla (nema fajla ili je pokvaren = sve isključeno).
func load_config() -> void:
	free_coins_on = false
	chest_double_on = false
	free_coins_amount = DEFAULT_AMOUNT
	free_coins_daily = DEFAULT_DAILY
	chest_double_levels = ALL_CHESTS.duplicate()
	if not FileAccess.file_exists(DATA_PATH):
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_warning("RewardedSpots: %s is not a JSON object — both spots off" % DATA_PATH)
		return
	var d := parsed as Dictionary
	free_coins_on = d.get("free_coins", false) == true
	chest_double_on = d.get("chest_double", false) == true
	free_coins_amount = clampi(int(d.get("free_coins_amount", DEFAULT_AMOUNT)), 1, 500)
	free_coins_daily = clampi(int(d.get("free_coins_daily", DEFAULT_DAILY)), 1, 10)
	var levels: Variant = d.get("chest_double_levels", ALL_CHESTS)
	if levels is Array:
		chest_double_levels.clear()
		for v in levels:
			if ALL_CHESTS.has(int(v)) and not chest_double_levels.has(int(v)):
				chest_double_levels.append(int(v))


## Samo za testove: prekidači bez data fajla (load_config vraća pravo stanje).
func set_switches(free_coins: bool, chest_double: bool) -> void:
	free_coins_on = free_coins
	chest_double_on = chest_double


func is_on(placement: String) -> bool:
	match placement:
		MonetizationConfig.PLACEMENT_FREE_COINS:
			return free_coins_on
		MonetizationConfig.PLACEMENT_CHEST_DOUBLE:
			return chest_double_on
	return false


## Nudi li se ×2 na sanduku `n` (prekidač + lista sanduka).
func chest_double_for(n: int) -> bool:
	return chest_double_on and chest_double_levels.has(n)


## Koliko je „Free coins" ostalo danas (novi dan = puni limit). Datum vraćen unazad nije novi dan
## (review N-16): vrijedi brojač zadnjeg dana gledanja.
func free_coins_left(today: String) -> int:
	var used := 0 if ActivityLog.is_new_day(free_day, today) else free_count
	return clampi(free_coins_daily - used, 0, free_coins_daily)


func can_take_free_coins(today: String) -> bool:
	return free_coins_on and not today.is_empty() and free_coins_left(today) > 0


## Odgledana reklama „Free coins": broji dan i vraća iznos (0 = isključeno ili limit — ništa).
func take_free_coins(today: String) -> int:
	if not can_take_free_coins(today):
		return 0
	if ActivityLog.is_new_day(free_day, today):
		free_day = today
		free_count = 0
	free_count += 1
	return free_coins_amount


func to_save_dict() -> Dictionary:
	return {SAVE_KEY: {"day": free_day, "count": free_count}}


## Stari save (prije builda 24) nema ključ; pokvaren red = kao da danas nije gledano.
func apply_from_save(data: Dictionary) -> void:
	free_day = ""
	free_count = 0
	var row: Variant = data.get(SAVE_KEY, {})
	if not row is Dictionary:
		return
	var day := str((row as Dictionary).get("day", ""))
	var count := int((row as Dictionary).get("count", 0))
	if day.is_empty() or count <= 0:
		return
	free_day = day
	free_count = mini(count, 100)
