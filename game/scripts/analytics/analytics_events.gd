## RET-01 analitika (2026-12-10): koji događaji idu u Aptabase i šta čeka slanje — bez mreže i
## bez sata, pa GUT vrti dane, prekid mreže i odgovore servera bez čekanja. Slanje, fajl i
## timeri su u autoloadu `Analytics` (scripts/autoload/analytics.gd).
##
## Bez ID-a igrača i uređaja: retencija se broji iz samih događaja —
## `day` (jednom po aktivnom danu, d = dan od instalacije, c = datum instalacije = kohorta) i
## `return_d1` / `return_d7` … (samo na tim danima, da se D1 / D7 / D30 vide i bez filtera po
## svojstvu). Lijevak: jednom po instalaciji `tutorial_done`, `first_merge`, `level_5` … `season_2`.
## Plan i tumačenje: docs/06-production/procjena-igraca.md § 8.
class_name AnalyticsEvents
extends RefCounted

const FORMAT := 1
## Aptabase prima najviše 25 događaja po zahtjevu (ograničenje njihovog SDK-a).
const BATCH := 25
## Telefon bez mreže sedmicama: stariji događaji otpadaju, sažeci dana su važniji od lijevka.
const MAX_QUEUE := 200
const RETURN_DAYS: Array[int] = [1, 2, 3, 7, 14, 30]
## Redom kojim ih igrač prolazi; level_N = pređenih levela u prvoj sezoni.
## Build 21 (10h T12): `tutorial_done` = kraj prvog runa (Level 1; ranije poslije 2 Practice runa),
## `level_1` = prvi pređen Level 1 — vidi se ko odustane u prvom levelu.
const MILESTONES: Array[String] = [
	"tutorial_done", "level_1", "first_merge", "level_5", "level_10", "level_15", "level_25", "season_2",
]
const MILESTONE_LEVELS := {"level_1": 1, "level_5": 5, "level_10": 10, "level_15": 15, "level_25": 25}

## Zadnji dan (od instalacije) za koji je `day` stavljen u red; -1 = još nijedan.
var sent_day: int = -1
var marks: Dictionary = {}
## "dan" → {"a": odgledanih rewarded, "i": prikazanih interstitiala}
var ads: Dictionary = {}
## Build 21 (10d): "dan" → [razlozi `ad_fail` već poslani taj dan] — najviše jedan po razlogu dnevno.
var ad_fails: Dictionary = {}
## Gotovi Aptabase događaji (timestamp, sessionId, eventName, systemProps, props).
var queue: Array = []
var dropped: int = 0


## Ključ iz Aptabase dashboarda: A-EU-… / A-US-…; prazan ili drugačiji = analitika isključena.
static func host_for_key(key: String) -> String:
	var parts := key.split("-")
	if parts.size() < 3 or parts[0] != "A" or parts[2].is_empty():
		return ""
	match parts[1]:
		"EU":
			return "https://eu.aptabase.com"
		"US":
			return "https://us.aptabase.com"
	return ""


## Šalje samo prava igra na Androidu: PC build iz kapije (testovi iz paketa), editor i headless
## testovi nikad ne zovu server.
static func should_enable(key: String, on_android: bool, headless: bool) -> bool:
	return on_android and not headless and not host_for_key(key).is_empty()


## "ok" = server primio, "drop" = server odbio (4xx, ponavljanje ne pomaže), "retry" = mreža ili 5xx.
static func classify(result: int, code: int) -> String:
	if result != HTTPRequest.RESULT_SUCCESS:
		return "retry"
	if code >= 200 and code < 300:
		return "ok"
	if code >= 400 and code < 500 and code != 408 and code != 429:
		return "drop"
	return "retry"


static func utc_timestamp(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix, false) + "Z"


func is_marked(name: String) -> bool:
	return marks.has(name)


## Prvi put danas (ili prvi put poslije ponoći) → `day` + `return_dN` na dane iz RETURN_DAYS.
## `prev_stats` = ActivityLog unos zadnjeg dana za koji je poslan `day` ({s, sec, r, …}) ili {}.
func check_day(day: int, cohort: String, best_level: int, best_season: String,
		prev_stats: Dictionary, stamp: Dictionary) -> bool:
	if day < 0 or day <= sent_day:
		return false
	var props := {
		"d": day,
		"c": cohort,
		"lv": best_level,
		"se": best_season,
	}
	if sent_day >= 0:
		var a: Dictionary = ads.get(str(sent_day), {})
		props["pd"] = sent_day
		props["gap"] = day - sent_day
		props["pr"] = int(prev_stats.get("r", -1))
		props["pm"] = roundi(float(prev_stats.get("sec", -60)) / 60.0)
		props["ps"] = int(prev_stats.get("s", -1))
		props["pa"] = int(a.get("a", 0))
		props["pi"] = int(a.get("i", 0))
	_enqueue("day", props, stamp)
	if RETURN_DAYS.has(day):
		_enqueue("return_d%d" % day, {"c": cohort}, stamp)
	_prune_ads(sent_day)
	sent_day = day
	return true


## `flags` = {"tutorial_done": bool, "first_merge": bool, "level": int, "season_2": bool}.
## `backfill` = stari save prvi put s analitikom: označi dostignuto, ništa ne šalji.
func check_milestones(flags: Dictionary, day: int, minutes: int, stamp: Dictionary,
		backfill: bool = false) -> int:
	var sent := 0
	var level := int(flags.get("level", 0))
	for name in MILESTONES:
		if marks.has(name):
			continue
		var reached := false
		if MILESTONE_LEVELS.has(name):
			reached = level >= int(MILESTONE_LEVELS[name])
		else:
			reached = bool(flags.get(name, false))
		if not reached:
			continue
		marks[name] = true
		if not backfill:
			_enqueue(name, {"d": maxi(0, day), "m": maxi(0, minutes)}, stamp)
			sent += 1
	return sent


## kind "a" = odgledan rewarded, "i" = prikazan interstitial.
func note_ad(kind: String, day: int) -> void:
	if day < 0 or (kind != "a" and kind != "i"):
		return
	var key := str(day)
	var e: Dictionary = ads.get(key, {"a": 0, "i": 0})
	e[kind] = int(e.get(kind, 0)) + 1
	ads[key] = e


## Build 21 (10d): reklama nije stigla / nije prikazana → `ad_fail` {r, p, d}, najviše jednom dnevno po
## razlogu (403 / no_fill / network / timeout / no_consent / show_failed …). true = stavljen u red.
func note_ad_fail(reason: String, placement: String, day: int, stamp: Dictionary) -> bool:
	if day < 0 or reason.is_empty():
		return false
	var key := str(day)
	var sent: Array = ad_fails.get(key, [])
	if sent.has(reason):
		return false
	sent.append(reason)
	ad_fails[key] = sent
	for k in ad_fails.keys():
		if int(k) < day:
			ad_fails.erase(k)
	_enqueue("ad_fail", {"r": reason, "p": placement, "d": day}, stamp)
	return true


## Build 22 P15: Playev ekran za ažuriranje (AppUpdate) — `update_prompt_shown` / `update_accepted` /
## `update_declined` / `update_blocked` {d: dani od nove verzije}. Bez ličnih podataka. true = u redu.
const UPDATE_EVENTS: Array[String] = ["update_prompt_shown", "update_accepted", "update_declined", "update_blocked"]


func note_update(name: String, props: Dictionary, stamp: Dictionary) -> bool:
	if not UPDATE_EVENTS.has(name):
		return false
	_enqueue(name, {"d": int(props.get("d", 0))}, stamp)
	return true


## Build 23 · G1 Daily Goals: `goals_open` {d, n gotovih}, `goal_done` {d, k vrsta, s mjesto 0–2},
## `goals_bonus` {d}. Najviše 1 / 3 / 1 dnevno (pravila su u DailyGoalsDomain i GameState).
## Napredak u igri, bez ličnih podataka (politika: „game milestones"). true = u redu.
const GOAL_EVENTS: Array[String] = ["goals_open", "goal_done", "goals_bonus"]


func note_goal(name: String, props: Dictionary, day: int, stamp: Dictionary) -> bool:
	if not GOAL_EVENTS.has(name) or day < 0:
		return false
	var p := {"d": day}
	match name:
		"goals_open":
			p["n"] = clampi(_int(props.get("n", 0)), 0, 3)
		"goal_done":
			p["k"] = str(props.get("k", ""))
			p["s"] = clampi(_int(props.get("s", 0)), 0, 2)
	_enqueue(name, p, stamp)
	return true


func batch() -> Array:
	return queue.slice(0, mini(BATCH, queue.size()))


## Prvih `n` iz reda je poslano (ili odbijeno) — skini ih.
func ack(n: int) -> void:
	if n <= 0:
		return
	queue = queue.slice(mini(n, queue.size()))


func to_dict() -> Dictionary:
	return {
		"v": FORMAT,
		"sent_day": sent_day,
		"marks": marks.keys(),
		"ads": ads.duplicate(true),
		"af": ad_fails.duplicate(true),
		"queue": queue.duplicate(true),
		"dropped": dropped,
	}


## Pokvaren ili nepoznat fajl → prazno stanje (kao nova instalacija za analitiku).
func from_dict(data: Variant) -> void:
	sent_day = -1
	marks.clear()
	ads.clear()
	ad_fails.clear()
	queue.clear()
	dropped = 0
	if not data is Dictionary:
		return
	var d: Dictionary = data
	sent_day = maxi(-1, _int(d.get("sent_day", -1), -1))
	var m: Variant = d.get("marks", [])
	if m is Array:
		for name in m:
			if MILESTONES.has(str(name)):
				marks[str(name)] = true
		# Build 21: `level_1` je nov — instalacija koja je već prošla tutorijal ga ne šalje kasno
		# (pokvario bi lijevak novih igrača).
		if marks.has("tutorial_done"):
			marks["level_1"] = true
	var a: Variant = d.get("ads", {})
	if a is Dictionary:
		for k in a:
			var e: Variant = a[k]
			if str(k).is_valid_int() and e is Dictionary:
				ads[str(k)] = {"a": maxi(0, _int(e.get("a", 0))), "i": maxi(0, _int(e.get("i", 0)))}
	var af: Variant = d.get("af", {})
	if af is Dictionary:
		for k in af:
			if str(k).is_valid_int() and af[k] is Array:
				var reasons: Array = []
				for r in af[k]:
					reasons.append(str(r))
				ad_fails[str(k)] = reasons
	var q: Variant = d.get("queue", [])
	if q is Array:
		for ev in q:
			if ev is Dictionary and ev.has("eventName") and ev.has("timestamp"):
				queue.append(ev)
	dropped = maxi(0, _int(d.get("dropped", 0)))
	_cap_queue()


# --- unutra ------------------------------------------------------------------

## `stamp` = {"ts": unix, "session": id, "sys": systemProps}
func _enqueue(name: String, props: Dictionary, stamp: Dictionary) -> void:
	queue.append({
		"timestamp": utc_timestamp(int(stamp.get("ts", 0))),
		"sessionId": str(stamp.get("session", "")),
		"eventName": name,
		"systemProps": (stamp.get("sys", {}) as Dictionary).duplicate(),
		"props": props,
	})
	_cap_queue()


func _cap_queue() -> void:
	var over := queue.size() - MAX_QUEUE
	if over > 0:
		queue = queue.slice(over)
		dropped += over


## Brojači reklama trebaju samo za dan koji je upravo sažet; stariji se brišu.
func _prune_ads(keep_day: int) -> void:
	for k in ads.keys():
		if int(k) < keep_day:
			ads.erase(k)


static func _int(v: Variant, fallback: int = 0) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return int(v)
	return fallback
