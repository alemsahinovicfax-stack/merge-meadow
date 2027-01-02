## Build 24 · E3 — sjemenka sedmice ([[dizajn-sljedeci-talas]] § 8.4, brojke § 11.6).
## Owned by GameState as `weekly_seed`.
##
## Sedmica = ISO sedmica po lokalnom datumu (ključ „2027-W06“). Po sezoni jedna vrsta: kandidati su
## otključane vrste sezone rijetkosti ★2 / ★3 (redom iz seasons.json), indeks
## `(iso_year * 53 + iso_week + season_order) % broj_kandidata`. Nema kandidata → nema sjemenke.
## U runovima te sezone vrsta nosi težinu ×1,5 (s korpom ×1,8; grm isto). Šansa da nagrada bude
## sjeme se ne mijenja — mijenja se samo KOJA vrsta padne.
## „Weekly bloom“: prvi T3 sjemenke sedmice u Areni, u bilo kojoj sezoni → +150 C, JEDNOM sedmično
## ukupno. Bez odbrojavanja; propuštena sedmica ništa ne oduzima. Save: `weekly_seed`
## {week, bloomed, picks_week, picks} — stari save bez ključa = ništa pokupljeno, ništa izabrano.
## Izbor vrste se pamti za sedmicu (build 24 pregled #3): otključavanje nove ★2 / ★3 usred sedmice
## produži listu kandidata, pa bi formula dala drugu vrstu — zato vrijedi prvi izbor do kraja sedmice.
class_name WeeklySeedDomain
extends RefCounted

const SAVE_KEY := "weekly_seed"
const WEEKLY_SEED_MULT := 1.5
const WEEKLY_BLOOM_COINS := 150
## Formula indeksa: godina × 53, da prelaz sedmice 53 → 1 ne ponovi istu vrstu.
const YEAR_STRIDE := 53
const MAX_BLOOM_WEEKS := 12

## Sedmica u kojoj je zadnji put pokupljen bloom (ključ ISO sedmice) i da li je pokupljen.
var week: String = ""
var bloomed: bool = false
## Review N-46: zadnjih MAX_BLOOM_WEEKS sedmica s bloomom. Sat koji je bio ispred pa se vratio vrati i
## sedmicu — bloom ranije sedmice tada ne smije ponovo (jedna oznaka „week" to ne zna).
var bloomed_weeks: Array[String] = []
## Izbor ove sedmice po sezoni ({sezona: vrsta}) i ISO sedmica kojoj pripada. Nova sedmica ga briše.
var picks_week: String = ""
var picks: Dictionary = {}
## Testovi / smoke: false = sjemenka sedmice ne djeluje (provjere tačnih formula korpe).
var active: bool = true
## Dev sat (testovi, smoke): „YYYY-MM-DD“ umjesto današnjeg datuma; prazno = sistemski datum.
var debug_date: String = ""

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner


func apply_from_save(data: Dictionary) -> void:
	var raw: Variant = data.get(SAVE_KEY, {})
	var d: Dictionary = raw if raw is Dictionary else {}
	week = str(d.get("week", ""))
	bloomed = bool(d.get("bloomed", false))
	bloomed_weeks.clear()
	var raw_weeks: Variant = d.get("weeks", [])
	if raw_weeks is Array:
		for w: Variant in raw_weeks:
			_note_bloom_week(str(w))
	if bloomed:
		_note_bloom_week(week)
	picks_week = str(d.get("picks_week", ""))
	picks = {}
	var raw_picks: Variant = d.get("picks", {})
	if raw_picks is Dictionary:
		for sid: Variant in raw_picks:
			picks[str(sid)] = str(raw_picks[sid])


func to_save_dict() -> Dictionary:
	return {SAVE_KEY: {
		"week": week, "bloomed": bloomed, "weeks": bloomed_weeks.duplicate(), "picks_week": picks_week,
		"picks": picks.duplicate(),
	}}


# ── Sedmica ──────────────────────────────────────────────────────────────────

## Datum „YYYY-MM-DD“ za koji se računa sedmica (dev sat ili lokalni datum).
func today() -> String:
	if not debug_date.is_empty():
		return debug_date
	# Review N-23: dan igre (najveći viđeni) — sedmica se ne vraća kad se sat vrati unazad.
	if _owner != null and _owner.has_method("game_day"):
		return str(_owner.game_day())
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func current_week_key() -> String:
	return week_key(today())


## ISO godina i sedmica datuma „YYYY-MM-DD“ (Vector2i(godina, sedmica)); loš datum → (0, 0).
static func iso_week(date_key: String) -> Vector2i:
	var parts := date_key.split("-")
	if parts.size() != 3:
		return Vector2i.ZERO
	var unix := Time.get_unix_time_from_datetime_dict({"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 12})
	var weekday := int(Time.get_datetime_dict_from_unix_time(unix).weekday)  # 0 = nedjelja
	var iso_wd := (weekday + 6) % 7 + 1  # 1 = ponedjeljak … 7 = nedjelja
	# Sedmica pripada godini svog četvrtka.
	var thursday := unix + (4 - iso_wd) * 86400
	var year := int(Time.get_datetime_dict_from_unix_time(thursday).year)
	var jan1 := Time.get_unix_time_from_datetime_dict({"year": year, "month": 1, "day": 1, "hour": 12})
	var doy := int(floor(float(thursday - jan1) / 86400.0))
	return Vector2i(year, doy / 7 + 1)


static func week_key(date_key: String) -> String:
	var w := iso_week(date_key)
	return "%04d-W%02d" % [w.x, w.y]


## Indeks kandidata za sedmicu (testovi i simulacija koriste istu formulu).
static func pick_index(iso_year: int, iso_week_n: int, season_order: int, count: int) -> int:
	if count <= 0:
		return -1
	return posmod(iso_year * YEAR_STRIDE + iso_week_n + season_order, count)


# ── Vrsta po sezoni ──────────────────────────────────────────────────────────

## Kandidati sezone: otključane ★2 / ★3 vrste, redom iz seasons.json.
func candidates(season_id: String) -> Array[String]:
	var out: Array[String] = []
	if _owner == null:
		return out
	for type_id in _owner.get_unlocked_loadout_types_for_season(season_id):
		if int(_owner.get_seed_rarity(type_id)) >= 2:
			out.append(type_id)
	return out


## Sjemenka sedmice za sezonu ("" kad je nema ili je sistem isključen). Prvi izbor u sedmici se
## pamti i vrijedi dok je vrsta kandidat, i kad lista kandidata naraste (#3).
func seed_for_season(season_id: String) -> String:
	if not active or season_id.is_empty():
		return ""
	var list := candidates(season_id)
	if list.is_empty():
		return ""
	var wk := current_week_key()
	if picks_week != wk:
		picks_week = wk
		picks = {}
	var kept := str(picks.get(season_id, ""))
	if not kept.is_empty() and list.has(kept):
		return kept
	var def: SeasonDef = _owner.get_season_def(season_id)
	var order := def.order if def != null else 0
	var w := iso_week(today())
	var picked: String = list[pick_index(w.x, w.y, order, list.size())]
	picks[season_id] = picked
	return picked


## Sve sjemenke sedmice (po jedna po sezoni koja je ima) → {vrsta: true}; Journal i korpa.
func week_seeds() -> Dictionary:
	var out: Dictionary = {}
	if not active:
		return out
	for def in SeasonCatalog.all_defs():
		var t := seed_for_season(def.id)
		if not t.is_empty():
			out[t] = true
	return out


func is_week_seed(type_id: String) -> bool:
	if type_id.is_empty():
		return false
	return seed_for_season(SeedCatalog.season_id_for(type_id)) == type_id


## Težina vrste u runu (×1,5 za sjemenku sedmice, inače 1).
func weight_mult(type_id: String) -> float:
	return WEEKLY_SEED_MULT if is_week_seed(type_id) else 1.0


# ── Weekly bloom ─────────────────────────────────────────────────────────────

func bloomed_this_week() -> bool:
	var wk := current_week_key()
	if (bloomed and week == wk) or bloomed_weeks.has(wk):
		return true
	# N-46: iskorišten dan igre (sat vraćen, pa opet naprijed) iz sedmice prije zadnjeg blooma — bloom
	# te sedmice je možda uzet prije nego što je ispao sa liste; ne daje se ponovo.
	return (
		not bloomed_weeks.is_empty() and wk < bloomed_weeks.back()
		and _owner != null and _owner.has_method("is_game_day_reused") and bool(_owner.is_game_day_reused())
	)


func _note_bloom_week(wk: String) -> void:
	if wk.is_empty() or bloomed_weeks.has(wk):
		return
	bloomed_weeks.append(wk)
	bloomed_weeks.sort()
	while bloomed_weeks.size() > MAX_BLOOM_WEEKS:
		bloomed_weeks.remove_at(0)


## Prvi T3 sjemenke sedmice u Areni ove sedmice → coini (vraća iznos; 0 = ništa).
func try_bloom(type_id: String) -> int:
	if not active or bloomed_this_week() or not is_week_seed(type_id):
		return 0
	week = current_week_key()
	bloomed = true
	_note_bloom_week(week)
	_owner._add_coins(WEEKLY_BLOOM_COINS, "week")
	_owner.save_player_save_soon()
	return WEEKLY_BLOOM_COINS
