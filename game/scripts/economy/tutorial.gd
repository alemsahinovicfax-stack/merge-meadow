## Tutorial domain, extracted from GameState (plan-arhitektura-refaktor.md
## Stage 4.2). Owned by GameState as `tutorial`.
##
## `complete`/`step` are exposed on GameState via property getters/setters
## (see game_state.gd) rather than plain facade methods, because production
## code (main_menu.gd, loot_screen.gd) and several GameState functions read
## GameState.tutorial_complete/tutorial_step as raw properties, not through a
## function call — a property shim keeps all of that working unchanged while
## this class owns the actual storage. TutorialStep itself stays declared on
## GameState (shared vocabulary both sides reference), not duplicated here.
##
## Build 21 (10i, 2026-12-21, na zahtjev vlasnika): nema Practice runova — prvi run je pravi Level 1
## (mirni početak u run_controller: prva prepreka ≥ 8 s, prva 3 reda bez parova) i tutorijal je gotov
## na njegovom kraju (pređen, pad ili izlazak). Lekcije vodiča (GuideOverlay) nose objašnjenja.
## Ranije (2026-10-22 → build 20): dva vođena runa RUN1 (bez prepreka) i RUN2 (jedna prepreka).
## `step` se više ne koristi za ponašanje; enum ostaje zbog starih saveova (RUN1 / RUN2 bez `complete`
## → sljedeći run je Level 1; CAMP_MERGE → gotovo).
## Savjet za prvi merge u Areni (should_prompt_merge) dolazi tek kad su vrata Arene otvorena; dok prvi
## spoj nije urađen (`merged`), vrata traže manje (UiCamp.gate_min) i Muncher spava.
class_name Tutorial
extends RefCounted

## Build 21 (10h T8): lekcije koje je stari „home_field" već pokazao (GuideHub._home / _home_extra).
const HOME_LESSONS_IN_OLD_FIELD: Array[String] = [
	"home_play", "home_gift", "home_basket", "home_boosts", "home_looks", "home_endless",
]

var complete: bool = false
var step: int
var arena_pest_shown: bool = false
## Prvi spoj u Areni urađen (savjet „spoji" se više ne pokazuje).
var merged: bool = false
## FIX-TEL-6e (2026-12-08): lekcije vodiča (GuideOverlay) koje je igrač već vidio — svaka jednom.
var guide_seen: Array[String] = []

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner
	step = _owner.TutorialStep.RUN1


func apply_from_save(data: Dictionary) -> void:
	complete = bool(data.get("tutorial_complete", false))
	step = int(data.get("tutorial_step", _owner.TutorialStep.RUN1))
	# Stari tok: CAMP1 (čeka Play u Campu) → RUN2; CAMP_MERGE (čeka merge u Areni) → gotovo.
	if not complete and step == _owner.TutorialStep.CAMP1:
		step = _owner.TutorialStep.RUN2
	elif not complete and step >= _owner.TutorialStep.CAMP_MERGE:
		complete = true
	if complete:
		step = _owner.TutorialStep.FREE
	arena_pest_shown = bool(data.get("arena_pest_tutorial_shown", false))
	# Stari završeni tutorijal je tražio merge — bez ključa znači da je spajao.
	merged = bool(data.get("first_arena_merge_done", bool(data.get("tutorial_complete", false))))
	guide_seen.clear()
	var raw_seen: Variant = data.get("guide_seen", [])
	if raw_seen is Array:
		for id in raw_seen:
			if not guide_seen.has(str(id)):
				guide_seen.append(str(id))
	# Build 21 (10h T8): stara Home lekcija „home_field" (7 kartica) je pokrila i nove kratke lekcije —
	# ko ju je vidio, ne dobije ih ponovo.
	if guide_seen.has("home_field"):
		for extra in HOME_LESSONS_IN_OLD_FIELD:
			if not guide_seen.has(extra):
				guide_seen.append(extra)


func to_save_dict() -> Dictionary:
	return {
		"tutorial_complete": complete,
		"tutorial_step": step,
		"arena_pest_tutorial_shown": arena_pest_shown,
		"first_arena_merge_done": merged,
		"guide_seen": guide_seen.duplicate(),
	}


func guide_should(id: String) -> bool:
	return not id.is_empty() and not guide_seen.has(id)


func guide_mark(id: String) -> void:
	if id.is_empty() or guide_seen.has(id):
		return
	guide_seen.append(id)
	_owner.save_player_save_soon()


## Settings → Reset tutorial: lekcije vodiča se opet pokažu.
func guide_reset() -> void:
	guide_seen.clear()


## Legacy pre-save-file flags (user://tutorial_flags.json) — only consulted on
## a fresh boot with no player save yet (see GameState._ready()).
func migrate_legacy_flags() -> void:
	if not FileAccess.file_exists(_owner.TUTORIAL_FLAGS_PATH):
		return
	var file := FileAccess.open(_owner.TUTORIAL_FLAGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		complete = bool(parsed.get("tutorial_complete", false))
		if complete:
			step = _owner.TutorialStep.FREE


func mark_complete() -> void:
	if complete:
		return
	complete = true
	step = _owner.TutorialStep.FREE
	_owner.save_player_save()


## Savjet za prvi spoj (Arena, Camp): tek kad igrač ima dovoljno sjemena (vrata Arene otvorena).
func should_prompt_merge() -> bool:
	return not merged and _owner.arena_gate_open()


## Build 21 (10i): prvi run (Level 1) završi tutorijal — bilo kakav kraj. Poziva se iz finish_run.
func advance_after_run() -> void:
	mark_complete()


## Settings → Developer → Reset tutorial: sve kao nov igrač (i prvi spoj, i Muncher poruka, i lekcije).
func reset_for_dev() -> void:
	complete = false
	step = _owner.TutorialStep.RUN1
	merged = false
	arena_pest_shown = false
	guide_seen.clear()


## Prvi spoj u Areni: savjet se gasi; ako je neko spojio prije kraja tutorijala (debug vreća),
## tutorijal se tada i završi kao ranije.
func notify_merge_completed() -> void:
	if not merged:
		merged = true
		_owner.save_player_save()
	if complete:
		return
	mark_complete()


func mark_arena_pest_shown() -> void:
	if arena_pest_shown:
		return
	arena_pest_shown = true
	_owner.save_player_save()


func should_show_arena_pest() -> bool:
	return not arena_pest_shown
