## Build 23 · G1 Daily Goals (DG-01): tri mala dnevna zadatka iz radnji koje igra već ima + bonus
## kad su sva tri gotova. Owned by GameState as `daily_goals` (preload, bez class_name — nova
## globalna klasa traži osvježen keš klasa prije prvog pokretanja, vidi home_news.gd).
## Plan i tabela zadataka: docs/06-production/build-23/daily-goals.md.
##
## Domena je čista: ne zna za novčanik, korpu ni sat. GameState daje ključ dana i kontekst
## (šta igrač već može), pa dodaje nagrade koje domena vrati. Tako GUT vrti dane bez čekanja.
##
## Pillar 2: bez odbrojavanja, bez niza i bez kazne — gotov a nepokupljen zadatak se na novi dan
## sam isplati (`ensure` vrati iznos, GameState ga doda i zapamti u `carry` za red u modalu).
## Obrazac (ključ dana, ensure, note, claim) je iz skrivenog Arena zadatka (ArenaDomain.daily_*).
extends RefCounted

const GOAL_COINS := 20
const BONUS_COINS := 40
const BONUS_SEEDS := 3
const SLOTS := 3
## Endless zadatak: jedan Endless run od 2 min (isti prag kao rast polja, GameState.FIELD_ENDLESS_MIN_SEC).
const ENDLESS_GOAL_SEC := 120.0
## Prodaja se nudi tek kad aktivna sezona ima bar ovoliko viška (Recommended to sell).
const SELL_TARGET := 3
## Berba: najviše ovoliko cvjetova (i ne više od izraslih mjesta na polju).
const HARVEST_MAX := 3

const RUNS := "runs"
const LEVELS := "levels"
const ENDLESS := "endless"
const RUN_COINS := "run_coins"
const RUN_SEEDS := "run_seeds"
const HARVEST := "harvest"
const MERGE := "merge"
const BLOOM := "bloom"
const COMBO := "combo"
const SELL := "sell"

const KINDS: Array[String] = [RUNS, LEVELS, ENDLESS, RUN_COINS, RUN_SEEDS, HARVEST, MERGE, BLOOM, COMBO, SELL]

## Ciljevi po vrsti (izbor RNG-om dana). Berba se reže na izrasla mjesta.
const TARGETS := {
	RUNS: [2, 3],
	LEVELS: [1, 2],
	ENDLESS: [1],
	RUN_COINS: [60, 80, 100],
	RUN_SEEDS: [10, 12, 15],
	HARVEST: [2, 3],
	MERGE: [6, 8, 10],
	BLOOM: [1, 2],
	COMBO: [1],
	SELL: [SELL_TARGET],
}

## Ključ dana za koji važe `goals` ("" = još nije izvučeno).
var day: String = ""
## [{k: vrsta, t: cilj, p: napredak, c: pokupljeno}] — uvijek SLOTS unosa kad je `day` postavljen.
var goals: Array[Dictionary] = []
var bonus_claimed: bool = false
## Isplaćeno samo od sebe na prelazu dana: {coins, seeds, type}. Modal ga pokaže jednom.
var carry: Dictionary = {}
## Dan kad je modal zadnji put otvoren (analitika `goals_open` jednom dnevno).
var opened_day: String = ""

## Tekući run (Revive = isti run): šta je već prebrojano. Samo u memoriji.
var _run: Dictionary = {}


func _init() -> void:
	start_run()


func reset() -> void:
	day = ""
	goals.clear()
	bonus_claimed = false
	carry = {}
	opened_day = ""
	start_run()


# --- dan ------------------------------------------------------------------------

## Novi dan → novi zadaci. Vraća isplatu nepokupljenog s prošlog dana
## {rolled: bool, coins: int, seeds: int} (seeds = bonus sjemenke; vrstu bira GameState).
## `ctx`: {arena: bool, endless: bool, harvest_spots: int, extra_flowers: int}.
func ensure(today: String, ctx: Dictionary) -> Dictionary:
	var out := {"rolled": false, "coins": 0, "seeds": 0}
	if not needs_roll(today):
		return out
	if not day.is_empty() and goals.size() == SLOTS:
		var left := unclaimed_payout()
		out["coins"] = int(left["coins"])
		out["seeds"] = int(left["seeds"])
	day = today
	goals = roll(today, ctx)
	bonus_claimed = false
	out["rolled"] = true
	return out


## Treba li za `today` izvući nove zadatke (GameState tek tada računa kontekst — hub i pločica
## pitaju svake sekunde).
## Datum vraćen unazad nije novi dan (review N-16): zadaci zadnjeg dana ostaju, bez nove isplate.
func needs_roll(today: String) -> bool:
	if today.is_empty():
		return false
	return goals.size() != SLOTS or ActivityLog.is_new_day(day, today)


## Šta bi igrač dobio da sad pokupi sve gotovo: {coins, seeds}.
func unclaimed_payout() -> Dictionary:
	var coins := 0
	for g in goals:
		if _is_done(g) and not bool(g.get("c", false)):
			coins += GOAL_COINS
	var seeds := 0
	if can_claim_bonus():
		coins += BONUS_COINS
		seeds = BONUS_SEEDS
	return {"coins": coins, "seeds": seeds}


## Tri različite vrste za dan, deterministički (sjeme = hash ključa dana) i samo od onoga što
## igrač već može. Mjesto 0 = run, 1 = plijen, 2 = vrt (Arena / Camp; bez Arene berba ili plijen).
static func roll(today: String, ctx: Dictionary) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("daily_goals:" + today)
	var spots := int(ctx.get("harvest_spots", 0))
	var arena := bool(ctx.get("arena", false))
	var slot0: Array[String] = [RUNS, LEVELS]
	if bool(ctx.get("endless", false)):
		slot0.append(ENDLESS)
	var slot1: Array[String] = [RUN_COINS, RUN_SEEDS]
	if spots > 0:
		slot1.append(HARVEST)
	var slot2: Array[String] = []
	if arena:
		slot2.append_array([MERGE, BLOOM, COMBO])
		if int(ctx.get("extra_flowers", 0)) >= SELL_TARGET:
			slot2.append(SELL)
	if spots > 0:
		slot2.append(HARVEST)
	var fallback: Array[String] = [RUN_COINS, RUN_SEEDS, RUNS, LEVELS]
	var out: Array[Dictionary] = []
	var used: Array[String] = []
	for pool: Array[String] in [slot0, slot1, slot2]:
		var free := _free_kinds(pool, used)
		if free.is_empty():
			# Bez Arene i s berbom već na mjestu 1: vrt uzima drugi zadatak plijena / runa.
			free = _free_kinds(fallback, used)
		var kind: String = free[rng.randi_range(0, free.size() - 1)]
		used.append(kind)
		out.append({"k": kind, "t": _target_for(kind, rng, spots), "p": 0, "c": false})
	return out


static func _free_kinds(pool: Array[String], used: Array[String]) -> Array[String]:
	var free: Array[String] = []
	for k in pool:
		if not used.has(k):
			free.append(k)
	return free


static func _target_for(kind: String, rng: RandomNumberGenerator, spots: int) -> int:
	var opts: Array = TARGETS.get(kind, [1])
	var t := int(opts[rng.randi_range(0, opts.size() - 1)])
	if kind == HARVEST:
		t = clampi(mini(t, spots), 1, HARVEST_MAX)
	return maxi(1, t)


# --- napredak ---------------------------------------------------------------------

## Svjež run (Play / Retry / Endless): ništa još nije prebrojano.
func start_run() -> void:
	_run = {"run": false, "level": false, "endless": false, "coins": 0, "seeds": 0}


## Kraj runa (i kraj poslije Revivea — isti run). Coini / sjemenke su sirovi zbir runa do sad
## (kao HUD), pa se broji samo razlika od prošlog kraja. Vraća mjesta koja su upravo gotova.
func note_run(failed: bool, elapsed: float, endless: bool, raw_coins: int, raw_seeds: int) -> Array[int]:
	var done: Array[int] = []
	if not bool(_run["run"]):
		_run["run"] = true
		done.append_array(note(RUNS, 1))
	if not endless and not failed and not bool(_run["level"]):
		_run["level"] = true
		done.append_array(note(LEVELS, 1))
	if endless and elapsed >= ENDLESS_GOAL_SEC and not bool(_run["endless"]):
		_run["endless"] = true
		done.append_array(note(ENDLESS, 1))
	var dc := maxi(0, raw_coins - int(_run["coins"]))
	_run["coins"] = maxi(int(_run["coins"]), raw_coins)
	if dc > 0:
		done.append_array(note(RUN_COINS, dc))
	var ds := maxi(0, raw_seeds - int(_run["seeds"]))
	_run["seeds"] = maxi(int(_run["seeds"]), raw_seeds)
	if ds > 0:
		done.append_array(note(RUN_SEEDS, ds))
	return done


## +amount za vrstu (ako je danas zadatak). Vraća mjesta koja su ovim upravo gotova.
func note(kind: String, amount: int = 1) -> Array[int]:
	var done: Array[int] = []
	if amount <= 0:
		return done
	for i in goals.size():
		var g: Dictionary = goals[i]
		if str(g.get("k", "")) != kind or _is_done(g):
			continue
		g["p"] = mini(int(g.get("t", 1)), int(g.get("p", 0)) + amount)
		if _is_done(g):
			done.append(i)
	return done


static func _is_done(g: Dictionary) -> bool:
	return int(g.get("p", 0)) >= maxi(1, int(g.get("t", 1)))


func is_done(slot: int) -> bool:
	return slot >= 0 and slot < goals.size() and _is_done(goals[slot])


func is_claimed(slot: int) -> bool:
	return slot >= 0 and slot < goals.size() and bool(goals[slot].get("c", false))


func done_count() -> int:
	var n := 0
	for g in goals:
		if _is_done(g):
			n += 1
	return n


func all_done() -> bool:
	return goals.size() == SLOTS and done_count() == SLOTS


# --- nagrade ----------------------------------------------------------------------

func can_claim(slot: int) -> bool:
	return is_done(slot) and not is_claimed(slot)


## Pokupi zadatak: vraća coine (0 = ništa). Coine dodaje GameState.
func claim(slot: int) -> int:
	if not can_claim(slot):
		return 0
	goals[slot]["c"] = true
	return GOAL_COINS


func can_claim_bonus() -> bool:
	return all_done() and not bonus_claimed


## Bonus: true = sad pokupljen (GameState dodaje BONUS_COINS i BONUS_SEEDS).
func claim_bonus() -> bool:
	if not can_claim_bonus():
		return false
	bonus_claimed = true
	return true


## Zadaci + bonus koji čekaju tap (tačka na pločici i tabu Home).
func claimable_count() -> int:
	var n := 0
	for i in goals.size():
		if can_claim(i):
			n += 1
	if can_claim_bonus():
		n += 1
	return n


## Sve pokupljeno (i bonus) → „New goals tomorrow".
func all_claimed() -> bool:
	if not all_done() or not bonus_claimed:
		return false
	for g in goals:
		if not bool(g.get("c", false)):
			return false
	return true


## Red „Added from yesterday" — vrati i zaboravi (modal ga pokaže jednom).
func take_carry() -> Dictionary:
	var c := carry
	carry = {}
	return c


# --- save -------------------------------------------------------------------------

func to_save_dict() -> Dictionary:
	var gs: Array = []
	for g in goals:
		gs.append({"k": str(g.get("k", "")), "t": int(g.get("t", 1)), "p": int(g.get("p", 0)), "c": bool(g.get("c", false))})
	return {
		"daily_goals": {
			"day": day,
			"goals": gs,
			"bonus": bonus_claimed,
			"carry": carry.duplicate(),
			"opened": opened_day,
		}
	}


## Pokvaren ili nepotpun unos → prazno (ensure izvuče zadatke za danas, bez isplate).
func apply_from_save(data: Dictionary) -> void:
	reset()
	var raw: Variant = data.get("daily_goals", {})
	if not raw is Dictionary:
		return
	var d: Dictionary = raw
	var parsed: Array[Dictionary] = []
	var gs: Variant = d.get("goals", [])
	if gs is Array:
		for e in gs:
			if not e is Dictionary:
				continue
			var k := str((e as Dictionary).get("k", ""))
			if not KINDS.has(k):
				continue
			var t := maxi(1, int((e as Dictionary).get("t", 1)))
			parsed.append({
				"k": k,
				"t": t,
				"p": clampi(int((e as Dictionary).get("p", 0)), 0, t),
				"c": bool((e as Dictionary).get("c", false)),
			})
	if parsed.size() == SLOTS:
		goals = parsed
		day = str(d.get("day", ""))
		bonus_claimed = bool(d.get("bonus", false))
	var c: Variant = d.get("carry", {})
	if c is Dictionary and (int((c as Dictionary).get("coins", 0)) > 0 or int((c as Dictionary).get("seeds", 0)) > 0):
		carry = {
			"coins": maxi(0, int((c as Dictionary).get("coins", 0))),
			"seeds": maxi(0, int((c as Dictionary).get("seeds", 0))),
			"type": str((c as Dictionary).get("type", "")),
		}
	opened_day = str(d.get("opened", ""))
