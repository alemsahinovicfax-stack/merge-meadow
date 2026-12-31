## RET-01 analitika (2026-12-10): koji događaji idu u Aptabase i šta čeka slanje — bez mreže i
## bez sata, pa GUT vrti dane, prekid mreže i odgovore servera bez čekanja. Slanje, fajl i
## timeri su u autoloadu `Analytics` (scripts/autoload/analytics.gd).
##
## Bez ID-a igrača i uređaja: retencija se broji iz samih događaja —
## `day` (jednom po aktivnom danu, d = dan od instalacije, c = datum instalacije = kohorta) i
## `return_d1` / `return_d7` … (samo na tim danima, da se D1 / D7 / D30 vide i bez filtera po
## svojstvu). Lijevak: jednom po instalaciji `tutorial_done`, `first_merge`, `level_5` … `season_2`.
## Plan i tumačenje: docs/06-production/procjena-igraca.md § 8.
##
## Build 23 (analitika v2, docs/06-production/build-23/analitika-v2.md): `summary` = zbir od zadnjeg
## slanja (coini po izvoru, prodaja u Campu, pad / prelaz levela 10–25, prihod reklama po mjestu),
## `boost_up`, `season_unlock`, tutorijal T16 (`first_fail`, `guide_skip`, `consent`) i događaji o
## greškama (`err_*`, iza ERROR_EVENTS_ENABLED). Sva svojstva su brojevi ili kategorije iz fiksnih
## lista ispod — nikad slobodan tekst ni ID.
## Build 24 (docs/06-production/build-24/tezina-levela.md): Second wind — u zbiru `sw` (niz padova
## stigao do nove stepenice, broji se i kad je pomoć isključena), `swr` / `swp` (pokušaji / prolazi
## s manje prepreka) i događaj `second_wind` kad se pomoć stvarno uključi igraču.
## Build 24 (J2, docs/06-production/build-24/rewarded-mjesta.md): u `summary` i rewarded po mjestu —
## `q_` zahtjevi igrača, `x_` reklama nije stigla, `w_` nagrada data, `o_` ponuda na ekranu; iz `q` i
## `x` se računa koliko reklama stiže (prag za uključivanje novih mjesta).
class_name AnalyticsEvents
extends RefCounted

## 2 = build 23 (stari fajl 1 se čita; migracije `level_1` / `first_fail` samo za njega).
const FORMAT := 2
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
## Build 23: jednokratni događaji koji nisu u lijevku (isti `marks`).
const ONE_SHOTS: Array[String] = ["first_fail"]

## Build 23: događaji o greškama traže novu politiku privatnosti i Data safety (*Crash logs*).
## ISKLJUČENO dok vlasnik ne objavi politiku (analitika-v2.md § 5, 6, 8) — tada jedan red: true.
const ERROR_EVENTS_ENABLED := false
## Review N-46: `err_clock` = sat je bio više od 2 dana ispred i dan igre se vratio na današnji.
const ERROR_EVENTS: Array[String] = ["err_unclean", "err_save_restored", "err_save_unreadable", "err_clock"]
## `summary` na pauzi najviše ovoliko puta dnevno (ostatak ide na prelazu dana) — Aptabase budžet.
const SUMMARY_MAX_PER_DAY := 2
## Pad / prelaz se broji samo za ove levele (BAL-01: zid na 15–20).
const LEVEL_TALLY_FROM := 10
const LEVEL_TALLY_TO := 25
## Izvori zarade (`e_<izvor>`) i namjene potrošnje (`s_<namjena>`); sve drugo je `other`.
## goals / streak: dnevni zadaci i niz dana (paralelni rad za build 23) — ključ postoji tek kad ih ima.
## week: Weekly bloom sjemenke sedmice (build 24 § 8.4, 150 C jednom sedmično).
const COIN_SOURCES: Array[String] = [
	"run", "ad", "field", "chest", "path", "camp", "arena", "journal", "goals", "streak", "week", "other",
]
const COIN_SINKS: Array[String] = ["season", "upgrade", "look", "shop", "seed", "other"]
const AD_PLACEMENTS: Array[String] = ["double_loot", "revive", "loot_retry", "free_coins", "chest_double"]
## Build 24 (J2): rewarded po mjestu (`<vrsta>_<mjesto>` u zbiru): q = igrač je tražio reklamu,
## x = reklama nije stigla / nije prikazana (razlog iz ad_fail, ne „zatvorio prije kraja"),
## w = nagrada data, o = ponuda na ekranu (Free coins red spreman, ×2 na sanduku).
const AD_TALLY_KINDS: Array[String] = ["q", "x", "w", "o"]
const BOOST_TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]
const CONSENT_OUTCOMES: Array[String] = ["not_required", "obtained", "required", "unknown"]
## Aptabase odbacuje događaj stariji od 24 h (i sesiju stariju od 7 dana) — a vrati 200. Stariji od
## ovoga dobiju vrijeme slanja, trenutnu sesiju i `late` (sati). Katalog grešaka #109.
const STALE_SEC := 72000
## Kategorija iz koda (sezona, lekcija vodiča): samo a–z, 0–9, _ i najviše ovoliko znakova.
const CATEGORY_MAX := 32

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
## Build 23: zbir od zadnjeg `summary` (ključ → broj; vidi summary_key_ok), dan kad je počeo.
var tally: Dictionary = {}
var tally_day: int = -1
## Koliko je `summary` poslano na pauzi kojeg dana (limit SUMMARY_MAX_PER_DAY).
var summary_day: int = -1
var summary_sent: int = 0
## Sezone koje su već bile igrive (id → true); false = još nijedna provjera (prva samo upiše).
var seasons_known: Dictionary = {}
var seasons_ready: bool = false
## Lekcije vodiča za koje je `guide_skip` poslan.
var guide_skips: Dictionary = {}
## Zadnji poslani ishod pristanka ("outcome|ok"), "" = nijedan.
var consent_last: String = ""
## Greške: vrsta → {"day": dan zadnjeg slanja, "n": slučajeva na čekanju}.
var errors: Dictionary = {}
## Testovi uključe; igra slijedi konstantu.
var errors_enabled: bool = ERROR_EVENTS_ENABLED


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
## testovi nikad ne zovu server. Ni mjerni APK (preset „Android Phone Perf", feature `phone_perf`,
## review N-08): to je cijela igra s dev scenom kao glavnom, a ne smije slati na ključ igre.
static func should_enable(key: String, on_android: bool, headless: bool, perf_build: bool = false) -> bool:
	return on_android and not headless and not perf_build and not host_for_key(key).is_empty()


## `isDebug` koji ide Aptabaseu: debug build, ili release APK za emulator i probu (preset „Android
## Release APK", feature `test_apk`, review N-33). Aptabase debug sesije drži odvojeno, pa se proba
## ne broji kao igrač, a događaji se i dalje vide. AAB za Play nema tag (kapija to provjerava), pa
## pravi igrači šalju kao i do sada.
static func debug_send(debug_build: bool, test_apk: bool) -> bool:
	return debug_build or test_apk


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


## Build 23 K1: zamolili smo Play za prozor za ocjenu (InAppReview) — `review_prompt_shown`
## {m: reward | season}. Play ne kaže je li prozor viđen ni je li igrač ocijenio. Bez ličnih podataka.
const REVIEW_EVENTS: Array[String] = ["review_prompt_shown"]
const REVIEW_MOMENTS: Array[String] = ["reward", "season"]


func note_review(name: String, props: Dictionary, stamp: Dictionary) -> bool:
	if not REVIEW_EVENTS.has(name):
		return false
	var moment := str(props.get("m", ""))
	_enqueue(name, {"m": moment if REVIEW_MOMENTS.has(moment) else "other"}, stamp)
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


# --- Build 24: rijetki događaji ------------------------------------------------------

## `weekly_bloom` {s, d} (§ 8.4): ★ sjemenke sedmice spojen u Areni, najviše jednom sedmično; `s` =
## sezona te vrste. `look_buy` {it, c, d} (§ 8.2): izgled kupljen za coine — `it` id iz kataloga,
## `c` cijena (zbir `s_look` ide i bez ovoga). Oba su rijetka: sedmica / broj izgleda u katalogu.
const RARE_EVENTS: Array[String] = ["weekly_bloom", "look_buy"]


func note_rare(name: String, props: Dictionary, day: int, stamp: Dictionary) -> bool:
	if not RARE_EVENTS.has(name) or day < 0:
		return false
	var p := {"d": day}
	match name:
		"weekly_bloom":
			p["s"] = category(str(props.get("s", "")))
		"look_buy":
			p["it"] = category(str(props.get("it", "")))
			p["c"] = clampi(_int(props.get("c", 0)), 0, 1000000)
	_enqueue(name, p, stamp)
	return true


# --- Build 23: zbir (`summary`) -----------------------------------------------------

## Coini: `delta` > 0 zarada (`e_<izvor>`), < 0 potrošnja (`s_<namjena>`). Izuzetak: negativan `run`
## (Revive vrati pola plijena koji je pad već dao) umanji `e_run`, da zbir zarade ostane tačan.
func note_coins(delta: int, source: String, day: int) -> void:
	if delta == 0 or day < 0:
		return
	if delta > 0:
		_tally_add("e_" + _pick(source, COIN_SOURCES), delta, day)
	elif source == "run":
		_tally_add("e_run", delta, day)
	else:
		_tally_add("s_" + _pick(source, COIN_SINKS), -delta, day)


## Prodaja u Campu: broj cvjetova (`cf`) i sjemenki (`cx`); coini idu kroz note_coins(…, "camp").
func note_camp_sale(flowers: int, seeds: int, day: int) -> void:
	if day < 0:
		return
	if flowers > 0:
		_tally_add("cf", flowers, day)
	if seeds > 0:
		_tally_add("cx", seeds, day)


## Kraj runa. `frontier` = level je bio onaj na kojem Pip stoji (ne ponavljanje pređenog); `counted` =
## prvi kraj ovog runa (false = kraj poslije Revivea, pad je već brojan). Levele 10–25 broji u zbir
## (`f<L>` / `p<L>`); prvi pad u levelu (T16) jednom po instalaciji. true = `first_fail` u redu.
## `quit` = izlaz iz runa (Pauza → Quit): nije pad ni pokušaj (bez `f<L>`, `swr`, `first_fail`; #5).
func note_run(level: int, failed: bool, endless: bool, counted: bool, frontier: bool,
		day: int, minutes: int, runs: int, stamp: Dictionary, second_wind: bool = false, golden: int = 0,
		quit: bool = false) -> bool:
	# Build 24 (§ 8.1): zlatni grmovi uzeti u runu (i u Endlessu) — zbir `gb`, bez novog događaja.
	if golden > 0 and day >= 0:
		_tally_add("gb", golden, day)
	if endless or day < 0 or level < 1:
		return false
	if frontier and level >= LEVEL_TALLY_FROM and level <= LEVEL_TALLY_TO:
		if not failed:
			_tally_add("p%d" % level, 1, day)
		elif counted and not quit:
			_tally_add("f%d" % level, 1, day)
	# Build 24: pokušaj s manje prepreka (prvi kraj) i prolaz s njim.
	if frontier and second_wind and not quit:
		if counted:
			_tally_add("swr", 1, day)
		if not failed:
			_tally_add("swp", 1, day)
	if not failed or not counted or quit or marks.has("first_fail"):
		return false
	marks["first_fail"] = true
	_enqueue("first_fail", {"l": level, "r": maxi(0, runs), "d": day, "m": maxi(0, minutes)}, stamp)
	return true


## AdMob paid event: procijenjena zarada jednog prikaza u mikro jedinicama valute (`r_<mjesto>`),
## broj prikaza (`n_<mjesto>`), valuta `rc` (MIX ako se promijeni) i najslabija preciznost `rp`.
func note_ad_paid(placement: String, value_micros: int, currency: String, precision: int, day: int) -> void:
	if day < 0 or value_micros < 0:
		return
	var p := _pick(placement, AD_PLACEMENTS)
	if p == "other":
		return
	_tally_add("r_" + p, value_micros, day)
	_tally_add("n_" + p, 1, day)
	var cur := _currency(currency)
	var had: String = str(tally.get("rc", ""))
	tally["rc"] = cur if had.is_empty() or had == cur else "MIX"
	tally["rp"] = clampi(precision, 0, 3) if not tally.has("rp") else mini(int(tally["rp"]), clampi(precision, 0, 3))


## Build 24 (J2): jedan rewarded korak na mjestu (vidi AD_TALLY_KINDS). Interstitial (loot_retry) i
## nepoznato mjesto se ne broje. true = upisano.
func note_rewarded(kind: String, placement: String, day: int) -> bool:
	if day < 0 or not AD_TALLY_KINDS.has(kind):
		return false
	var p := _pick(placement, AD_PLACEMENTS)
	if p == "other" or p == "loot_retry":
		return false
	_tally_add("%s_%s" % [kind, p], 1, day)
	return true


func has_tally() -> bool:
	return not tally.is_empty()


## Pauza aplikacije: `summary` ako ima nešto novo i danas ih nije već SUMMARY_MAX_PER_DAY.
## true = u redu (zbir je ispražnjen).
func flush_summary(day: int, wallet: int, stamp: Dictionary) -> bool:
	if tally.is_empty() or day < 0:
		return false
	if summary_day != day:
		summary_day = day
		summary_sent = 0
	if summary_sent >= SUMMARY_MAX_PER_DAY:
		return false
	summary_sent += 1
	_send_summary(wallet, stamp)
	return true


## Prelaz dana (ili povratak poslije pauze od više dana): ostatak starog zbira ide bez limita.
func flush_summary_rollover(day: int, wallet: int, stamp: Dictionary) -> bool:
	if tally.is_empty() or tally_day < 0 or day <= tally_day:
		return false
	_send_summary(wallet, stamp)
	return true


# --- Build 24: Second wind ---------------------------------------------------------------

## Niz padova na kamenu na kojem Pip stoji stigao je do nove stepenice (3 / 6 / 9 padova).
## Zbir `sw` uvijek (i kad je pomoć isključena: koliko često bi pomogla); kad je uključena
## (`on`) i događaj `second_wind` {l, st, f, g, d}. true = događaj u redu.
func note_second_wind(level: int, fails: int, step: int, on: bool, gentle: bool, day: int,
		stamp: Dictionary) -> bool:
	if day < 0 or level < 1 or step < 1:
		return false
	_tally_add("sw", 1, day)
	if not on:
		return false
	_enqueue("second_wind", {
		"l": level, "st": step, "f": maxi(0, fails), "g": 1 if gentle else 0, "d": day,
	}, stamp)
	return true


# --- Build 23: rijetki događaji -------------------------------------------------------

## Kupljen nivo staze boosta → `boost_up`.
func note_boost_up(track: String, level: int, season_id: String, day: int, stamp: Dictionary) -> bool:
	if day < 0 or level < 1 or not BOOST_TRACKS.has(track):
		return false
	_enqueue("boost_up", {"b": track, "lv": level, "se": category(season_id), "d": day}, stamp)
	return true


## `playable` = id igrive sezone → plaćena (bool). Prva provjera ikad (nova instalacija ili stari
## fajl iz builda 20–22) samo upiše; poslije svaka nova (osim `default_id`) → `season_unlock`.
func check_seasons(playable: Dictionary, default_id: String, day: int, minutes: int,
		stamp: Dictionary) -> int:
	var sent := 0
	var backfill := not seasons_ready
	seasons_ready = true
	for id in playable:
		var sid := str(id)
		if seasons_known.has(sid):
			continue
		seasons_known[sid] = true
		if backfill or sid == default_id or day < 0:
			continue
		_enqueue("season_unlock", {
			"se": category(sid),
			"paid": 1 if bool(playable[id]) else 0,
			"n": playable.size(),
			"d": day,
			"m": maxi(0, minutes),
		}, stamp)
		sent += 1
	return sent


## T16: Skip u lekciji vodiča — jednom po lekciji. `step` je 1…, `steps` broj koraka lekcije.
func note_guide_skip(lesson: String, step: int, steps: int, day: int, stamp: Dictionary) -> bool:
	var g := category(lesson)
	if day < 0 or g.is_empty() or guide_skips.has(g):
		return false
	guide_skips[g] = true
	_enqueue("guide_skip", {"g": g, "st": maxi(1, step), "n": maxi(1, steps), "d": day}, stamp)
	return true


## T16: ishod Googleovog UMP-a — šalje se kad se ishod (ili smiju li reklame) promijeni od zadnjeg.
func note_consent(outcome: String, form_shown: bool, can_request: bool, day: int, stamp: Dictionary) -> bool:
	if day < 0:
		return false
	var o := outcome if CONSENT_OUTCOMES.has(outcome) else "unknown"
	var key := "%s|%d" % [o, 1 if can_request else 0]
	if key == consent_last:
		return false
	consent_last = key
	_enqueue("consent", {"o": o, "f": 1 if form_shown else 0, "ok": 1 if can_request else 0, "d": day}, stamp)
	return true


## Greška (`err_unclean` / `err_save_restored` / `err_save_unreadable`): jednom dnevno po vrsti, `n` =
## slučajeva od zadnjeg slanja (i oni istog dana koji su čekali). `cal_day` = kalendarski dan (za limit;
## radi i kad je save izgubljen pa dan od instalacije nije poznat), `day` = dan od instalacije ili -1.
## `extra` samo iz fiksnih vrijednosti. Ništa dok je errors_enabled false (ERROR_EVENTS_ENABLED).
## true = u redu.
func note_error(kind: String, cal_day: int, day: int, extra: Dictionary, stamp: Dictionary) -> bool:
	if not errors_enabled or cal_day < 0 or not ERROR_EVENTS.has(kind):
		return false
	var e: Dictionary = errors.get(kind, {"day": -1, "n": 0})
	var pending := int(e.get("n", 0)) + 1
	if int(e.get("day", -1)) == cal_day:
		errors[kind] = {"day": cal_day, "n": pending}
		return false
	var props := {"d": maxi(-1, day), "n": pending}
	for k in extra:
		var v: Variant = extra[k]
		if v is int or v is bool:
			props[str(k)] = int(v)
		elif v is String:
			props[str(k)] = category(v)
	errors[kind] = {"day": cal_day, "n": 0}
	_enqueue(kind, props, stamp)
	return true


## Sezona / lekcija iz koda kao kategorija: mala slova, a–z / 0–9 / _, najviše CATEGORY_MAX.
static func category(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_":
			out += ch
		if out.length() >= CATEGORY_MAX:
			break
	return out


## Ključ zbira iz fiksnih lista (provjera i pri čitanju fajla).
static func summary_key_ok(key: String) -> bool:
	if key == "cf" or key == "cx" or key == "rc" or key == "rp":
		return true
	if key == "sw" or key == "swr" or key == "swp" or key == "gb":
		return true
	if key.begins_with("e_"):
		return COIN_SOURCES.has(key.substr(2))
	if key.begins_with("s_"):
		return COIN_SINKS.has(key.substr(2))
	if key.begins_with("r_") or key.begins_with("n_"):
		return AD_PLACEMENTS.has(key.substr(2))
	if key.length() > 2 and key[1] == "_" and AD_TALLY_KINDS.has(key[0]):
		return AD_PLACEMENTS.has(key.substr(2)) and key.substr(2) != "loot_retry"
	if (key.begins_with("f") or key.begins_with("p")) and key.substr(1).is_valid_int():
		var lv := int(key.substr(1))
		return lv >= LEVEL_TALLY_FROM and lv <= LEVEL_TALLY_TO
	return false


## Najviše BATCH sa početka reda. Sa `now` (unix): događaj stariji od STALE_SEC dobije vrijeme slanja,
## trenutnu sesiju i `late` (sati) — inače ga Aptabase tiho odbaci (#109). Mijenja i sam red.
func batch(now: int = -1, session: String = "") -> Array:
	var n := mini(BATCH, queue.size())
	if now >= 0:
		for i in n:
			_restamp_if_stale(queue[i] as Dictionary, now, session)
	return queue.slice(0, n)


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
		"tally": tally.duplicate(),
		"td": tally_day,
		"sd": summary_day,
		"sn": summary_sent,
		"seasons": seasons_known.keys(),
		"sr": seasons_ready,
		"gs": guide_skips.keys(),
		"cl": consent_last,
		"err": errors.duplicate(true),
	}


## Pokvaren ili nepoznat fajl → prazno stanje (kao nova instalacija za analitiku).
func from_dict(data: Variant) -> void:
	sent_day = -1
	marks.clear()
	ads.clear()
	ad_fails.clear()
	queue.clear()
	dropped = 0
	tally.clear()
	tally_day = -1
	summary_day = -1
	summary_sent = 0
	seasons_known.clear()
	seasons_ready = false
	guide_skips.clear()
	consent_last = ""
	errors.clear()
	if not data is Dictionary:
		return
	var d: Dictionary = data
	# Fajl iz builda 20–22 (v 1 ili bez v).
	var legacy := _int(d.get("v", 1), 1) < 2
	sent_day = maxi(-1, _int(d.get("sent_day", -1), -1))
	var m: Variant = d.get("marks", [])
	if m is Array:
		for name in m:
			if MILESTONES.has(str(name)) or ONE_SHOTS.has(str(name)):
				marks[str(name)] = true
		# Build 21: `level_1` je nov — instalacija koja je već prošla tutorijal ga ne šalje kasno
		# (pokvario bi lijevak novih igrača). Build 23: isto za `first_fail`. Samo za stari fajl:
		# ranije je išlo na svakom čitanju, pa igrač koji padne prvi run i ponovo otvori igru nikad
		# nije poslao `level_1` (katalog #110).
		if legacy and marks.has("tutorial_done"):
			marks["level_1"] = true
			marks["first_fail"] = true
	_tally_from(d.get("tally", {}))
	tally_day = maxi(-1, _int(d.get("td", -1), -1)) if not tally.is_empty() else -1
	summary_day = maxi(-1, _int(d.get("sd", -1), -1))
	summary_sent = maxi(0, _int(d.get("sn", 0)))
	var sk: Variant = d.get("seasons", [])
	if sk is Array:
		for id in sk:
			seasons_known[str(id)] = true
	var sr: Variant = d.get("sr", false)
	seasons_ready = sr is bool and bool(sr)
	var gsk: Variant = d.get("gs", [])
	if gsk is Array:
		for g in gsk:
			var c := category(str(g))
			if not c.is_empty():
				guide_skips[c] = true
	var cl: Variant = d.get("cl", "")
	consent_last = str(cl) if cl is String else ""
	var er: Variant = d.get("err", {})
	if er is Dictionary:
		for k in er:
			if ERROR_EVENTS.has(str(k)) and er[k] is Dictionary:
				var e: Dictionary = er[k]
				errors[str(k)] = {"day": maxi(-1, _int(e.get("day", -1), -1)), "n": maxi(0, _int(e.get("n", 0)))}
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


func _tally_add(key: String, amount: int, day: int) -> void:
	if tally.is_empty():
		tally_day = day
	tally[key] = int(tally.get(key, 0)) + amount


## `summary` = zbir + dan kad je počeo + novčanik sada; zbir se prazni.
func _send_summary(wallet: int, stamp: Dictionary) -> void:
	var props := tally.duplicate()
	props["d"] = maxi(0, tally_day)
	props["bal"] = maxi(0, wallet)
	tally.clear()
	tally_day = -1
	_enqueue("summary", props, stamp)


func _tally_from(v: Variant) -> void:
	if not v is Dictionary:
		return
	var src: Dictionary = v
	for k in src:
		var key := str(k)
		if not summary_key_ok(key):
			continue
		if key == "rc":
			tally[key] = _currency(str(src[k]))
		elif src[k] is int or src[k] is float:
			tally[key] = int(src[k])


static func _pick(value: String, allowed: Array[String]) -> String:
	return value if allowed.has(value) else "other"


## ISO 4217 kod (3 slova) ili "MIX"; sve drugo "UNK".
static func _currency(code: String) -> String:
	var c := code.strip_edges().to_upper()
	if c == "MIX":
		return c
	if c.length() != 3:
		return "UNK"
	for ch in c:
		if ch < "A" or ch > "Z":
			return "UNK"
	return c


func _restamp_if_stale(ev: Dictionary, now: int, session: String) -> void:
	var ts := str(ev.get("timestamp", "")).trim_suffix("Z")
	if ts.is_empty():
		return
	var unix := Time.get_unix_time_from_datetime_string(ts)
	if now - unix <= STALE_SEC:
		return
	ev["timestamp"] = utc_timestamp(now)
	if not session.is_empty():
		ev["sessionId"] = session
	var props: Variant = ev.get("props", {})
	if props is Dictionary:
		var p: Dictionary = props
		p["late"] = int(p.get("late", 0)) + floori(float(now - unix) / 3600.0)
		ev["props"] = p


static func _int(v: Variant, fallback: int = 0) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return int(v)
	return fallback
