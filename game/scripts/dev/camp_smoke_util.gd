class_name CampSmokeUtil
extends RefCounted

## Zajednicko za sve *_smoke: backup/restore pravog save-a (test i igra dijele
## user://, a Camp na izlazu flushuje trade save) i provjera chipa iz
## design_handoff_camp. Vidi greske-katalog #25.

const SAVE_PATH := "user://player_save.json"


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


static func restore_save(tree: SceneTree, backup: String) -> void:
	# Odgođeni save iz Arene (save_player_save_soon) ne smije poslije prepisati vraćeni save.
	var pending := tree.get_root().get_node_or_null("GameState")
	if pending and "_save_soon_pending" in pending:
		pending.set("_save_soon_pending", false)
	if backup.is_empty():
		# Savea nije bilo prije testa — obrisi onaj koji je test napravio.
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(SAVE_PATH)
	else:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f:
			f.store_string(backup)
			f.close()
	# Izlaz iz _initialize(): GameState jos nije odradio _ready, nema sta ucitati.
	var gs := tree.get_root().get_node_or_null("GameState")
	if gs and gs.is_node_ready():
		gs.call("load_player_save")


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
