extends RefCounted

## Build 22 P12 — šta na Homeu čeka igrača (tačka na tabu Home u donjem meniju). Vlasnik: „i sve to …
## treba da ima u meniju tačku dok se ne riješi". Tabela izvora:
## docs/06-production/build-22/P12-automerge-tekst-tacke.md.
##
## Pravilo: tab Home gori dok gori bilo koja tačka na Home polju sezone koju igrač gleda
## (Basket, Boosts, Gift, Play / Level Path, Looks, Goals — build 23) ILI na polju te sezone ima izraslih ★3 cvjetova
## za berbu (polje nema svoju tačku — cvijet se vidi) ILI Pip drži poklon (build 23 · G4 mali dnevni,
## G3 „Pip te čeka": oblačić s kutijom iznad Pipa se vidi, kao cvijet). Sezona = polje otvoreno na
## Homeu, inače
## aktivna sezona (`GameState.upgrade_sheet_season_id`, ista kao Boosts pločica).
## Hub zove `reasons()` jednom u sekundi i na svaku promjenu stranice — sve su to čitanja rječnika.
## Bez class_name (preload): nova globalna klasa traži osvježen keš klasa (import) prije prvog pokretanja.

const BASKET := "basket"
const BOOSTS := "boosts"
const GIFT := "gift"
const HARVEST := "harvest"
const LEVEL_PATH := "level_path"
## Build 24 (§ 8.8 · D9): sljedeća besplatna sezona se može otključati, a igrač još nije otvorio
## njenu karticu (GameState.season_ready). Ne gleda izabranu sezonu — sezona je uvijek sljedeća.
const SEASON_READY := "season_ready"
const LOOKS := "looks"
## Build 23 · G1: nagrada dnevnog zadatka (ili bonus) čeka tap na pločici „Goals".
const GOALS := "goals"
const PIP_GIFT := "pip_gift"
## Build 23 · D3: vijenac pune livade čeka claim (build-23/ember-fen-trofej.md).
const TROPHY := "trophy"


static func season() -> String:
	return GameState.upgrade_sheet_season_id()


## Razlozi koji sada gore (redoslijed = redoslijed u tabeli dokumenta).
static func reasons() -> Array[String]:
	var out: Array[String] = []
	var sid := season()
	if GameState.has_better_basket_seed(sid):
		out.append(BASKET)
	if boost_ready(sid):
		out.append(BOOSTS)
	if GameState.tutorial_complete and GameState.can_claim_daily_chest():
		out.append(GIFT)
	if harvest_ready_count(sid) > 0:
		out.append(HARVEST)
	if GameState.tutorial_complete and GameState.is_season_playable(sid) and GameState.has_level_reward_ready(sid):
		out.append(LEVEL_PATH)
	if GameState.tutorial_complete and GameState.season_ready.dot_on():
		out.append(SEASON_READY)
	if GameState.cosmetics.has_new():
		out.append(LOOKS)
	if GameState.has_daily_goal_reward():
		out.append(GOALS)
	if not GameState.pip_gift_kind().is_empty():
		out.append(PIP_GIFT)
	if GameState.tutorial_complete and GameState.is_season_playable(sid) and GameState.meadow_trophy_ready(sid):
		out.append(TROPHY)
	return out


static func any() -> bool:
	return not reasons().is_empty()


## Ista provjera kao tačka na Boosts pločici (main_menu._refresh_upgrades_button).
static func boost_ready(season_id: String) -> bool:
	for track in GameState.UPGRADE_TRACKS:
		if GameState.upgrade_button_state(track, season_id) == UiCamp.UP_CAN:
			return true
	return false


## Izrasli ★3 cvjetovi spremni za berbu na polju sezone — isto pravilo kao SeasonField
## (mjesto postoji kad igrač ima dovoljno ★3 te vrste; spremno kad je faza READY).
static func harvest_ready_count(season_id: String) -> int:
	var def: SeasonDef = GameState.get_season_def(season_id)
	if def == null or def.seed_type_ids.is_empty():
		return 0
	var pool: Array[String] = def.seed_type_ids
	var n := 0
	var spots := UiSeasons.spots(season_id)
	for i in spots.size():
		var spec: Array = spots[i]
		var type_id := str(pool[clampi(int(spec[3]), 0, pool.size() - 1)])
		if GameState.star3_grown_count(type_id) < int(spec[4]):
			continue
		if GameState.field_spot_stage(season_id, i) >= FieldHarvestDomain.READY:
			n += 1
	return n
