extends RefCounted

## Build 24 (docs/06-production/build-24/run.md): pravila zlatnog grma, niza grmova, tijesnog
## izbjegavanja i niza korpe — mali trackeri bez scene, da ih GUT provjeri bez runa. Brojke su u
## RunBalance (§ 8.1 / § 8.7 / § 11). Run ih drži i prenosi kroz Revive (to_dict / from_dict u
## GameState.carry_run_bonus); scena ih samo pita.

const S_GOLDEN := "Golden bush!"
const S_COMBO := "Bush ×%d"
const S_CLOSE := "Close!"
const S_BASKET := "Basket ×%d!"
## Loot pečat (uz „N twins").
const S_LOOT_GOLDEN_ONE := "1 golden bush"
const S_LOOT_GOLDEN := "%d golden bushes"


## Kad dolazi zlatni grm: run levela jedan (25–50 % trajanja, ne u prvom runu tutorijala),
## Endless po rasporedu 45 / 105 / 165 … Zamjenjuje sljedeći obični grm.
class GoldenPlan:
	extends RefCounted

	## Elapsed kad je sljedeći zlatni grm na redu (INF = nema više u ovom runu).
	var next_at: float = INF
	var endless: bool = false
	## Koliko je zlatnih grmova izašlo (k u Endless rasporedu) i koliko ih je Pip pokupio.
	var seen: int = 0
	var taken: int = 0

	func start_level(duration: float, first_run: bool, roll_time: float, roll_chance: float = 0.0) -> void:
		endless = false
		seen = 0
		taken = 0
		var allowed := not first_run and roll_chance < RunBalance.GOLDEN_BUSH_CHANCE and duration > 0.0
		next_at = RunBalance.golden_bush_level_at(duration, roll_time) if allowed else INF

	## #18: Brisk (start_sec 120) zadrži ritam Calma — prvi zlatni grm 45 s od starta (165 s).
	func start_endless(start_sec: float = 0.0) -> void:
		endless = true
		seen = 0
		taken = 0
		var k := 0
		while RunBalance.golden_bush_endless_at(k) < start_sec + RunBalance.GOLDEN_BUSH_ENDLESS_FIRST:
			k += 1
		next_at = RunBalance.golden_bush_endless_at(k)

	func is_due(elapsed: float) -> bool:
		return elapsed >= next_at

	## Zlatni grm je izašao na stazu u `at`: level → nema više; Endless → sljedeći termin rasporeda
	## poslije njega (zakašnjeli grm ne povlači dva zaredom).
	func spawned(at: float) -> void:
		seen += 1
		if not endless:
			next_at = INF
			return
		var k := 0
		while RunBalance.golden_bush_endless_at(k) <= maxf(at, next_at):
			k += 1
		next_at = RunBalance.golden_bush_endless_at(k)

	func to_dict() -> Dictionary:
		return {"next_at": next_at, "endless": endless, "seen": seen, "taken": taken}

	func from_dict(d: Dictionary) -> void:
		next_at = float(d.get("next_at", INF))
		endless = bool(d.get("endless", false))
		seen = int(d.get("seen", 0))
		taken = int(d.get("taken", 0))


## Niz grmova pokupljenih zaredom (zlatni se broji). Prekida ga grm koji prođe ispod Pipa i novi run;
## Revive ne prekida.
class BushCombo:
	extends RefCounted

	var streak: int = 0
	var best: int = 0

	## Grm pokupljen → koji je po redu u nizu.
	func collected() -> int:
		streak += 1
		best = maxi(best, streak)
		return streak

	func missed() -> void:
		streak = 0

	## Coini grma koji SADA izlazi na stazu (bio bi streak + 1. zaredom) — crtež = nagrada.
	func coins_for_next(base: int) -> int:
		return RunBalance.combo_coins(base, streak + 1)

	## Naljepnica poslije zadnjeg pokupljenog grma („" = bez naljepnice).
	func label() -> String:
		var n := RunBalance.combo_label_n(streak)
		return "" if n == 0 else S_COMBO % n

	func to_dict() -> Dictionary:
		return {"streak": streak, "best": best}

	func from_dict(d: Dictionary) -> void:
		streak = int(d.get("streak", 0))
		best = int(d.get("best", 0))


## „Close!": prepreka u stazi koju je Pip napustio stigne do njegove visine najviše 0,30 s od
## početka poteza. Najviše jednom u 2 s; ne poslije udarca (run je gotov); Revive briše praćenje.
class NearMiss:
	extends RefCounted

	var _change_t: float = -INF
	var _last_fire: float = -INF
	var _dead: bool = false

	func lane_changed(t: float) -> void:
		_change_t = t

	## Prepreka iz napuštene staze je stigla do visine Pipa u trenutku `t` → true = „Close!".
	func obstacle_reached(t: float) -> bool:
		if _dead:
			return false
		var since := t - _change_t
		if since < 0.0 or since > RunBalance.NEAR_MISS_WINDOW + 1e-6:
			return false
		if t - _last_fire < RunBalance.NEAR_MISS_COOLDOWN - 1e-6:
			return false
		_last_fire = t
		return true

	func hit() -> void:
		_dead = true

	func reset() -> void:
		_change_t = -INF
		_last_fire = -INF
		_dead = false


## „Basket ×3!": sjeme iz korpe sa staze 3 puta zaredom. Drugo sjeme prekida; coini i grmovi se ne
## javljaju ovdje (ne prekidaju). Bez korpe nikad.
class BasketStreak:
	extends RefCounted

	var count: int = 0

	## `basket` = vrsta iz korpe koja djeluje u ovom runu („" = nema). true = niz pun, kreće ispočetka.
	func on_seed(type_id: String, basket: String) -> bool:
		if basket.is_empty() or type_id != basket:
			count = 0
			return false
		count += 1
		if count >= RunBalance.BASKET_STREAK:
			count = 0
			return true
		return false

	func to_dict() -> Dictionary:
		return {"count": count}

	func from_dict(d: Dictionary) -> void:
		count = int(d.get("count", 0))
