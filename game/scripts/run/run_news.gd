extends RefCounted

## Build 23 (B9): „New seed!" u runu — sjemenka je nova kad njena vrsta još nije u Journalu
## (`GameState.discovered_blooms`). Vrsta pripada jednoj sezoni (SeedCatalog), pa je nova i u
## svojoj sezoni. Pickup odmah upiše vrstu u Journal (record_seed_pickup_lifetime), zato run
## pita PRIJE upisa i poruka iskoči jednom po vrsti. Plan: docs/06-production/build-23/male-stavke.md.
## Bez class_name (preload): nova globalna klasa traži osvježen keš klasa prije prvog pokretanja.


static func is_new_seed(type_id: String) -> bool:
	if type_id.is_empty():
		return false
	return not bool(GameState.discovered_blooms.get(type_id, false))
