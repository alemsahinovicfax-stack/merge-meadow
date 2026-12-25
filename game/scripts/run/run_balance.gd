class_name RunBalance
extends RefCounted

## Balans runa (ciklus 1, 2026-10-21) — pravila koja dijele run, GameState i provjere.
##
## Sjeme: tip se bira TEŽINSKI po rijetkosti, ne ravnomjerno. ★1 nosi težinu 1, ★2 i ★3 nose
## rare2_mult / rare3_mult iz levela (rastu do levela 20 i kroz Endless). Ranije je ★3 padao
## jednako često kao ★1 (1/6), pa je zlatno sjeme stizalo prije ★1/★2 (playtest 2026-10-21).
##
## Brojevi: data/run_levels/levels.json. Simulacija: scripts/dev/economy_sim.gd.

## Brzina levela raste svakih RAMP_EVERY s (speed_ramp iz levela).
const RAMP_EVERY := 15.0
## Kad nema runa (dnevni poklon, Loot Burst bez cilja) i u tutorijal runovima. ★3 ×2 (2026-10-27,
## na zahtjev: dupli spawn ★3 sjemena — kao i rare3_mult u levels.json).
const BASE_RARE2 := 0.40
const BASE_RARE3 := 0.24

# --- Build 24 · zlatni grm i kombo grmova (dizajn-sljedeci-talas § 8.1, brojke iz § 11.3 / § 11.4) ---
## Zlatni grm: sigurno jedan po runu levela (ne u prvom runu tutorijala), u 25–50 % trajanja levela.
const GOLDEN_BUSH_CHANCE := 1.0
const GOLDEN_BUSH_WINDOW := Vector2(0.25, 0.50)
## Endless: prvi na 45 s, pa svakih 60 s (45, 105, 165 …).
const GOLDEN_BUSH_ENDLESS_FIRST := 45.0
const GOLDEN_BUSH_ENDLESS_EVERY := 60.0
## Nagrada: 1 sjeme najrjeđe vrste u spawn poolu + 5 coina (Twin i magnet ne važe, Loot Boost na kraju).
const GOLDEN_BUSH_SEEDS := 1
const GOLDEN_BUSH_COINS := 5
## Kombo: 2. grm zaredom i svaki dalje — coini × 1,5 (nagore), bez ×2; sjeme se ne množi.
const BUSH_COMBO_MULT := 1.5
const BUSH_COMBO_FROM := 2
## Naljepnica broji niz do „Bush ×3" (i za 4., 5. … grm).
const BUSH_COMBO_LABEL_MAX := 3

# --- Build 24 · tijesno izbjegavanje i niz korpe (§ 8.7) — bez nagrade ---
## Od početka poteza do trenutka kad prepreka u napuštenoj stazi dođe do visine Pipa (s).
const NEAR_MISS_WINDOW := 0.30
const NEAR_MISS_COOLDOWN := 2.0
## Sjeme iz korpe zaredom (drugo sjeme sa staze prekida; coini i grmovi ne).
const BASKET_STREAK := 3


## Trenutak zlatnog grma u runu levela: `roll` ∈ [0, 1] kroz prozor 25–50 % trajanja.
static func golden_bush_level_at(duration: float, roll: float) -> float:
	return duration * lerpf(GOLDEN_BUSH_WINDOW.x, GOLDEN_BUSH_WINDOW.y, clampf(roll, 0.0, 1.0))


## Endless: trenutak k-tog zlatnog grma (k = 0, 1, 2 …).
static func golden_bush_endless_at(k: int) -> float:
	return GOLDEN_BUSH_ENDLESS_FIRST + GOLDEN_BUSH_ENDLESS_EVERY * float(maxi(0, k))


## Coini grma koji bi bio `streak`-ti zaredom (1 = prvi): od drugog × 1,5 nagore (3 → 5, 4 → 6, 5 → 8).
static func combo_coins(base: int, streak: int) -> int:
	if streak < BUSH_COMBO_FROM:
		return base
	return ceili(float(base) * BUSH_COMBO_MULT - 1e-6)


## Broj na naljepnici kombo niza (0 = bez naljepnice): 2, 3, pa 3 i dalje.
static func combo_label_n(streak: int) -> int:
	return 0 if streak < BUSH_COMBO_FROM else mini(streak, BUSH_COMBO_LABEL_MAX)


## Nagrada zlatnog grma: vrsta najveće rijetkosti u poolu (pool = samo otključane vrste sezone, pa
## ★3 samo kad je otključan); više vrsta iste rijetkosti → `roll` ∈ [0, 1) bira. Korpa ne utiče.
static func rarest_type(pool: Array[String], rarities: Array[int], roll: float) -> String:
	if pool.is_empty():
		return ""
	var best := 0
	for i in pool.size():
		best = maxi(best, rarities[i] if i < rarities.size() else 1)
	var picks: Array[String] = []
	for i in pool.size():
		if (rarities[i] if i < rarities.size() else 1) == best:
			picks.append(pool[i])
	return picks[mini(int(clampf(roll, 0.0, 0.999999) * picks.size()), picks.size() - 1)]


static func rarity_weight(rarity: int, rare2_mult: float, rare3_mult: float) -> float:
	if rarity >= 3:
		return rare3_mult
	if rarity == 2:
		return rare2_mult
	return 1.0


## Tip iz `pool` (paralelno `rarities`), težinski. `roll` ∈ [0, 1).
## `boost_type` (sjeme u korpi) nosi težinu × `boost_mult` — pada češće, ali i dalje po svojoj
## rijetkosti (zlatno ostaje najrjeđe). Korpa (9g): boost_mult = 1 + bonus, uz basket_seed_chance.
## `extra_mults` {vrsta: ×}: dodatne težine koje se množe s korpom (build 24 · E3 sjemenka
## sedmice ×1,5 → s korpom ×1,8).
static func pick_weighted(pool: Array[String], rarities: Array[int], rare2_mult: float, rare3_mult: float, roll: float, boost_type: String = "", boost_mult: float = 1.0, extra_mults: Dictionary = {}) -> String:
	if pool.is_empty():
		return ""
	var total := 0.0
	for i in pool.size():
		total += _w(pool, rarities, i, rare2_mult, rare3_mult, boost_type, boost_mult, extra_mults)
	if total <= 0.0:
		return pool[mini(int(roll * pool.size()), pool.size() - 1)]
	var left := roll * total
	for i in pool.size():
		left -= _w(pool, rarities, i, rare2_mult, rare3_mult, boost_type, boost_mult, extra_mults)
		if left < 0.0:
			return pool[i]
	return pool[pool.size() - 1]


static func _w(pool: Array[String], rarities: Array[int], i: int, rare2_mult: float, rare3_mult: float, boost_type: String, boost_mult: float, extra_mults: Dictionary = {}) -> float:
	var w := rarity_weight(rarities[i] if i < rarities.size() else 1, rare2_mult, rare3_mult)
	if not boost_type.is_empty() and pool[i] == boost_type:
		w *= boost_mult
	if not extra_mults.is_empty() and extra_mults.has(pool[i]):
		w *= float(extra_mults[pool[i]])
	return w


## Udio tipa `type_id` u `pool` (za provjere i natpis korpe).
static func type_share(pool: Array[String], rarities: Array[int], type_id: String, rare2_mult: float, rare3_mult: float, boost_type: String = "", boost_mult: float = 1.0, extra_mults: Dictionary = {}) -> float:
	var total := 0.0
	var part := 0.0
	for i in pool.size():
		var w := _w(pool, rarities, i, rare2_mult, rare3_mult, boost_type, boost_mult, extra_mults)
		total += w
		if pool[i] == type_id:
			part += w
	return 0.0 if total <= 0.0 else part / total


## FIX-TEL-9g · korpa: izabrano sjeme pada (1 + `bonus`) puta češće nego inače, a ostala sjemena
## TAČNO kao bez korpe. Dva dijela zajedno: težina izabrane vrste × (1 + bonus) (pick_weighted) i
## šansa da nagrada bude sjeme × (1 + bonus · `share`), gdje je `share` udio te vrste BEZ korpe.
## Razliku plaćaju coini (na levelu 10 zlatno sjeme: −0,7 coina na 100 nagrada).
static func basket_seed_chance(base_chance: float, share: float, bonus: float) -> float:
	return base_chance * (1.0 + bonus * clampf(share, 0.0, 1.0))


## Udio ★r u `pool` pri datim težinama (za provjere i izvještaj).
static func rarity_share(rarities: Array[int], rarity: int, rare2_mult: float, rare3_mult: float) -> float:
	var total := 0.0
	var part := 0.0
	for r in rarities:
		var w := rarity_weight(r, rare2_mult, rare3_mult)
		total += w
		if r == rarity:
			part += w
	return 0.0 if total <= 0.0 else part / total


## Druga staza za par prepreka: susjedna ili suprotna, nikad ista. `roll` ∈ [0, 1).
static func pair_lane(lane: int, roll: float) -> int:
	var others: Array[int] = []
	for i in 3:
		if i != lane:
			others.append(i)
	return others[mini(int(roll * 2.0), 1)]
