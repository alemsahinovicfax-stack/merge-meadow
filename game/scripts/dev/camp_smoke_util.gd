class_name CampSmokeUtil
extends RefCounted

## Zajednicko za sve *_smoke: backup/restore pravog save-a (test i igra dijele
## user://, a Camp na izlazu flushuje trade save) i provjera chipa iz
## design_handoff_camp. Vidi greske-katalog #25.

const SAVE_PATH := "user://player_save.json"
## Review N-47: smoke na pravom folderu savea ne piše ništa — ni vraćanje backupa.
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")


## Prazan string = save nije postojao. Usput gasi Reduce motion u memoriji (ne snima settings.cfg):
## testovi animacija ne smiju zavisiti od postavke na računaru (greske-katalog #45). Test koji
## provjerava baš Reduce motion ga sam pali.
static func backup_save() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var gs: Node = tree.get_root().get_node_or_null("GameState") if tree != null else null
	if gs != null and "reduce_motion" in gs:
		gs.set("reduce_motion", false)
	if not FileAccess.file_exists(SAVE_PATH):
		return ""
	return FileAccess.get_file_as_string(SAVE_PATH)


## Build 21 (P2, 10f7): samostalna Camp scena sama otvori Arenu kad su vrata otvorena, a prvi
## spoj još nije urađen (camp_controller._ready → _on_merge_pressed). S kopijom vlasnikovog savea
## (tutorijal resetovan, puna vreća) testovi Campa su zato završavali u Areni („wrong scene",
## „Trade nodes missing"). Camp testovi kreću kao igrač koji je već spajao — samo u memoriji;
## save se vraća na kraju testa.
static func camp_without_arena_jump() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var gs: Node = tree.get_root().get_node_or_null("GameState") if tree != null else null
	if gs == null:
		return
	var tut: Variant = gs.get("tutorial")
	if tut != null:
		tut.set("merged", true)


## Pritisak Trade dugmeta (touch) koji ponavljaju SAMO ručni `_tick_repeat` pozivi testa. Bez ovoga
## dugme ponavlja i u svom `_process` s pravim vremenom frejma — na preopterećenom računaru jedan
## frejm > 0.1 s proda komad viška i test pada nasumično (build 21, P2).
static func press_hold(button: Node) -> void:
	button.call("begin_press", true)
	button.set_process(false)


static func restore_save(tree: SceneTree, backup: String) -> void:
	drain_before_quit(tree)
	if RealSaveGuard.writes_blocked():
		return
	# Odgođeni save iz Arene (save_player_save_soon) ne smije poslije prepisati vraćeni save.
	var pending := tree.get_root().get_node_or_null("GameState")
	if pending and "_save_soon_pending" in pending:
		pending.set("_save_soon_pending", false)
	# Save u pozadinskoj niti (bench / proba s prozorom; headless piše sinhrono) može još pisati
	# tmp → .bak → rename: vraćeni save bi nestao ili bio prepisan (#145).
	if pending and pending.has_method("_join_save_task"):
		pending.call("_join_save_task")
	if backup.is_empty():
		# Savea nije bilo prije testa — obrisi onaj koji je test napravio. Build 21: i .bak / .tmp,
		# jer load_player_save bez zivog fajla sada vraca napredak iz njih (10f2).
		for path in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
	else:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f:
			f.store_string(backup)
			f.close()
	# Izlaz iz _initialize(): GameState jos nije odradio _ready, nema sta ucitati.
	var gs := tree.get_root().get_node_or_null("GameState")
	if gs and gs.is_node_ready():
		gs.call("load_player_save")


## #39 · 2027-01-02 (arena_nav_lock: OK, pa „Parse Error … seed_pickup.tscn:12" / „coin.tscn:12" pri
## izlazu, 1 od 3 u punom krugu): hub u pozadini učitava run / loot scenu (BackgroundLoad), a igra
## ta učitavanja preuzima tek na root.tree_exiting — u gašenju, kad Godot već prekida učitavanja u
## toku, pa zavisnost scene „ne parsira". restore_save() je zajednički izlaz smokeova (zove se tik
## prije quit): ovdje se učitavanja (i Pip / Muncher poslovi) sačekaju dok je stablo još cijelo.
## Samo ako je igra krenula (GameState spreman) — izlaz iz _initialize() nema šta čekati.
## MM_EXIT_DRAIN=0 ga gasi (A/B: stari izlaz; exit_drain_probe_smoke).
static func drain_before_quit(tree: SceneTree) -> void:
	var gs := tree.get_root().get_node_or_null("GameState")
	if OS.get_environment("MM_EXIT_DRAIN") == "0" or gs == null or not gs.is_node_ready():
		return
	var t0 := Time.get_ticks_msec()
	var in_flight := SmokeWait.drain_background()
	if in_flight > 0:
		print("smoke exit: waited for %d background loads still in flight (%d ms)" % [in_flight, Time.get_ticks_msec() - t0])


## Chip: art lijevo, ime bez zvjezdica, bez ★ pipsa (raritet = boja), count pa price pill.
static func chip_error(chip: Control, kind: String) -> String:
	if chip == null:
		return "%s chip missing" % kind
	if not chip.has_method("get_kind") or str(chip.call("get_kind")) != kind:
		return "%s chip must be CampStashChip of kind %s" % [kind, kind]
	var min_h := chip.custom_minimum_size.y
	# v2: i rezervisan chip je 176 px (badge stoji u redu pipsa).
	if not is_equal_approx(min_h, 176.0):
		return "%s chip min_h %s (expected 176)" % [kind, str(min_h)]
	var art := chip.find_child("ArtFrame", true, false) as Control
	if art == null or art.custom_minimum_size.x < 128.0:
		return "%s ArtFrame must be 128 px" % kind
	var name_lab := chip.find_child("ChipName", true, false) as Label
	if name_lab == null or name_lab.text.is_empty():
		return "%s ChipName missing" % kind
	if name_lab.text.find("★") >= 0:
		return "%s name must not include stars, got '%s'" % [kind, name_lab.text]
	# FIX-TEL-8d: raritet je samo boja — nema ★ pipsa ni ikakvog teksta sa zvjezdicom na chipu.
	if chip.find_child("RarityPips", true, false) != null:
		return "%s chip must not have RarityPips (rarity is color only)" % kind
	for lab in chip.find_children("*", "Label", true, false):
		var t := (lab as Label).text
		if t.find("★") >= 0 or t.find("☆") >= 0:
			return "%s chip label '%s' must not show stars" % [kind, t]
	if name_lab.global_position.x <= art.global_position.x:
		return "%s name must sit right of art" % kind
	# Build 21 (P10): čip rezerve (Not recommended to sell) umjesto pilula nosi „for X".
	if chip.has_method("is_kept_chip") and bool(chip.call("is_kept_chip")):
		var target := chip.find_child("TargetLabel", true, false) as Label
		if target == null or not target.is_visible_in_tree() or not target.text.begins_with("for "):
			return "%s kept chip must read 'for …' instead of pills" % kind
		var row := chip.find_child("PillRow", true, false) as Control
		if row != null and row.is_visible_in_tree():
			return "%s kept chip hides the count / price pills" % kind
		return ""
	var count_pill := chip.find_child("CountPill", true, false) as Control
	var price_pill := chip.find_child("PricePill", true, false) as Control
	# v2: "each" je obrisan — novcic + broj na zlatnoj pilulici znaci cijenu po komadu.
	if count_pill == null or price_pill == null:
		return "%s CountPill / PricePill missing" % kind
	if chip.find_child("EachLabel", true, false) != null:
		return "%s price pill must not say 'each'" % kind
	if name_lab.global_position.x <= art.global_position.x:
		return "%s name must sit right of art" % kind
	if price_pill.global_position.x <= count_pill.global_position.x:
		return "%s price pill must sit right of count pill" % kind
	if count_pill.size.y < 51.0:
		return "%s pill height %s < 52" % [kind, str(count_pill.size.y)]
	return ""
