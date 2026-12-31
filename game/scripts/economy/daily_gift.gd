## Dnevni pokloni (build 23 · G2 / G3 / G4, 2026-12-24). Owned by GameState as `daily_gift`.
##
## G2 niz dana: dnevni sanduk (pločica Gift) raste kroz 7 dana (LADDER). Niz broji dane kad je
##    poklon UZET, ne kalendarske dane — propušten dan ne kažnjava (MISSED_STEP_BACK = 0: niz stane;
##    1: padne jedan korak). Poslije 7. dana opet dan 1. „Već uzet danas" i dalje čuva
##    GameState.last_daily_chest_day (hub, testovi i tačka ga već čitaju).
## G3 „Pip te čeka": kad je od zadnjeg viđenog dana prošlo COMEBACK_GAP_DAYS+ kalendarskih dana,
##    Pip drži veći poklon (COMEBACK_*) dok ga igrač ne uzme (nema isteka). Taj dan zamjenjuje G4.
## G4 Pipov dnevni poklon: prvi tap na Pipa na Home polju u danu daje PIP_* (jednom dnevno).
##
## Dan je lokalni ključ „YYYY-MM-DD" (GameState._today_key) — dolazi izvana, pa GUT vrti dane bez
## čekanja. Razlika dana = ActivityLog.day_number (sat vraćen unazad ne pravi povratak).
## Plan: docs/06-production/build-23/G2-G4-dnevni-pokloni.md.
class_name DailyGiftDomain
extends RefCounted

const SAVE_KEY := "daily_gift"
## Dan 1 … 7: coini i sjeme (jedna vrsta aktivne sezone); `rare` = samo vrste ★2 / ★3.
## Dan 1 = poklon prije niza (75 C + 5), pa niko ne dobija manje nego ranije.
const LADDER := [
	{"coins": 75, "seeds": 5},
	{"coins": 80, "seeds": 5},
	{"coins": 85, "seeds": 6},
	{"coins": 90, "seeds": 6},
	{"coins": 100, "seeds": 7},
	{"coins": 110, "seeds": 7},
	{"coins": 150, "seeds": 8, "rare": true},
]
## Propušten kalendarski dan između dva poklona: 0 = niz stane (preporuka), 1 = padne jedan korak.
const MISSED_STEP_BACK := 0
## G3: toliko kalendarskih dana od zadnjeg viđenog dana = povratak (3 = igrao pon, vratio se čet).
const COMEBACK_GAP_DAYS := 3
const COMEBACK_COINS := 150
const COMEBACK_SEEDS := 6
## G4: mali poklon na prvi tap Pipa u danu.
const PIP_COINS := 20
const PIP_SEEDS := 1

const KIND_NONE := ""
const KIND_DAILY := "daily"
const KIND_COMEBACK := "comeback"

## Indeks SLJEDEĆEG dnevnog poklona u LADDER (0 = dan 1).
var step: int = 0
## Dan kad je dnevni sanduk zadnji put uzet (za MISSED_STEP_BACK; „danas uzet" je u GameState).
var last_claim_day: String = ""
## G4: dan kad je Pipov poklon (mali ili za povratak) zadnji put uzet.
var pip_day: String = ""
## G3: zadnji dan kad je igra pitala za poklone (Home / hub tačke).
var last_seen_day: String = ""
## G3: > 0 = Pip čeka s poklonom za povratak (broj dana pauze).
var comeback_days: int = 0


func reset() -> void:
	step = 0
	last_claim_day = ""
	pip_day = ""
	last_seen_day = ""
	comeback_days = 0


## Stari save (prije builda 23) nema ključ; `fallback_claim_day` (GameState.last_daily_chest_day)
## je dan zadnjeg otvorenog sanduka i ujedno zadnji viđeni dan (G3), pa i igrač koji se vrati
## poslije pauze odmah poslije ažuriranja dobije poklon za povratak. Taj stari sanduk (75 C + 5)
## je dan 1 niza, pa je sljedeći dan 2; bez otvorenog sanduka niz kreće od dana 1. Ranije je i
## tada bio korak 0, pa je igrač koji je otvorio sanduk i ažurirao isti dan vidio „svih 7 dana
## uzeto" (greske-katalog #230).
func apply_from_save(data: Dictionary, fallback_claim_day: String = "") -> void:
	reset()
	var raw: Variant = data.get(SAVE_KEY, null)
	if not raw is Dictionary:
		last_claim_day = _day(fallback_claim_day)
		last_seen_day = last_claim_day
		if not last_claim_day.is_empty():
			step = 1
		return
	var d := raw as Dictionary
	step = posmod(_int(d.get("step", 0)), LADDER.size())
	last_claim_day = _day(d.get("claim", ""))
	pip_day = _day(d.get("pip", ""))
	last_seen_day = _day(d.get("seen", ""))
	comeback_days = maxi(0, _int(d.get("comeback", 0)))


func to_save_dict() -> Dictionary:
	return {SAVE_KEY: save_value()}


## Vrijednost ključa SAVE_KEY (GameState je piše uz `last_daily_chest_day`).
func save_value() -> Dictionary:
	return {
		"step": step,
		"claim": last_claim_day,
		"pip": pip_day,
		"seen": last_seen_day,
		"comeback": comeback_days,
	}


static func _int(v: Variant) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return int(v)
	return 0


static func _day(v: Variant) -> String:
	var s := str(v) if (v is String or v is StringName) else ""
	return s if ActivityLog.day_number(s) >= 0 else ""


## Dani od `from` do `to` (oba „YYYY-MM-DD"); -1 kad jedan ne valja.
static func days_between(from: String, to: String) -> int:
	var a := ActivityLog.day_number(from)
	var b := ActivityLog.day_number(to)
	if a < 0 or b < 0:
		return -1
	return b - a


## `day` minus n dana („YYYY-MM-DD"; testovi i smoke vraćaju dane unazad).
static func days_ago(day: String, n: int) -> String:
	var unix := int(Time.get_unix_time_from_datetime_string(day + "T12:00:00"))
	return Time.get_date_string_from_unix_time(unix - n * 86400)


# --- G3: viđen dan / povratak ---

## Igra je danas viđena. Prvi put poslije pauze od COMEBACK_GAP_DAYS+ dana Pip dobije poklon za
## povratak. Vraća true kad se stanje promijenilo (treba snimiti). Sat vraćen unazad ne mijenja ništa.
func touch(today: String) -> bool:
	if ActivityLog.day_number(today) < 0 or today == last_seen_day:
		return false
	if last_seen_day.is_empty():
		last_seen_day = today
		return true
	var gap := days_between(last_seen_day, today)
	if gap <= 0:
		return false
	if gap >= COMEBACK_GAP_DAYS:
		comeback_days = gap
	last_seen_day = today
	return true


func has_comeback() -> bool:
	return comeback_days > 0


# --- G2: niz dana ---

## Korak niza koji bi sanduk dao kad se otvori `today` (0…6) — uzima u obzir MISSED_STEP_BACK.
func step_for(today: String, step_back: int = MISSED_STEP_BACK) -> int:
	if step_back <= 0 or last_claim_day.is_empty():
		return step
	var gap := days_between(last_claim_day, today)
	if gap <= 1:
		return step
	return maxi(0, step - step_back)


## Nagrada niza za korak (0…6): {coins, seeds, rare, day}.
static func ladder_reward(index: int) -> Dictionary:
	var i := posmod(index, LADDER.size())
	var row: Dictionary = LADDER[i]
	return {
		"coins": int(row.get("coins", 0)),
		"seeds": int(row.get("seeds", 0)),
		"rare": bool(row.get("rare", false)),
		"day": i + 1,
	}


## Sanduk otvoren `today`: vraća nagradu ovog koraka i pomjeri niz (poslije 7. dana → dan 1).
func claim_daily(today: String, step_back: int = MISSED_STEP_BACK) -> Dictionary:
	var i := step_for(today, step_back)
	var reward := ladder_reward(i)
	step = (i + 1) % LADDER.size()
	last_claim_day = today
	return reward


## Prosječan dnevni poklon kroz jednu sedmicu (simulator balansa).
static func ladder_average_coins() -> float:
	var sum := 0
	for row in LADDER:
		sum += int(row.get("coins", 0))
	return float(sum) / float(LADDER.size())


static func ladder_average_seeds() -> float:
	var sum := 0
	for row in LADDER:
		sum += int(row.get("seeds", 0))
	return float(sum) / float(LADDER.size())


# --- G4: Pipov poklon ---

## Šta Pip danas drži: KIND_COMEBACK (povratak čeka), KIND_DAILY (mali dnevni još nije uzet) ili
## KIND_NONE. Ne provjerava tutorijal ni polje — to radi GameState.
func pip_kind(today: String) -> String:
	if has_comeback():
		return KIND_COMEBACK
	# Datum vraćen unazad nije novi dan (review N-16) — kao touch().
	if ActivityLog.day_number(today) >= 0 and ActivityLog.is_new_day(pip_day, today):
		return KIND_DAILY
	return KIND_NONE


## Pip predaje poklon: {kind, coins, seeds, rare, days} ili {} kad nema ničega.
## Povratak zamjenjuje današnji mali poklon i troši ga (isti dan ništa više).
func claim_pip(today: String) -> Dictionary:
	var kind := pip_kind(today)
	if kind == KIND_NONE:
		return {}
	pip_day = today
	if kind == KIND_COMEBACK:
		var days := comeback_days
		comeback_days = 0
		return {"kind": kind, "coins": COMEBACK_COINS, "seeds": COMEBACK_SEEDS, "rare": true, "days": days}
	return {"kind": kind, "coins": PIP_COINS, "seeds": PIP_SEEDS, "rare": false, "days": 0}
