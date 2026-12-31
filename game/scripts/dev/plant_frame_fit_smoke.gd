extends SceneTree

## Dimenzije plant-frame prenosa: čip, kolizija i okviri ostaju dovoljno veliki
## da biljka stane unutra, a cvijet kartice Journala (U4: 3 u redu) stane na njenu ploču.


var _backup: String = ""
## Kartica se učita tek u _run (ne preload / class_name): kompajlira HubPressable, a on SceneRouter
## (autoload), koji -s skripta pri svom parsiranju još ne zna.
const CARD_PATH := "res://scripts/ui/journal/journal_flower_card.gd"
var _card_script: GDScript = null


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _run() -> void:
	_card_script = load(CARD_PATH) as GDScript
	if _card_script == null:
		_fail("journal flower card script missing")
		return
	var msg := _constants()
	if not msg.is_empty():
		_fail(msg)
		return
	msg = _crop()
	if not msg.is_empty():
		_fail(msg)
		return
	var card: Control = _card_script.new()
	card.size = Vector2(_card_w(), UiJournal.CARD_H)
	get_root().add_child(card)
	card.call("apply", {
		"state": "album_t3",
		"type_id": "clover",
		"rarity": 1,
		"display_name": "Clover",
		"is_new": false,
	})
	await process_frame
	await process_frame
	msg = _journal_card(card)
	if not msg.is_empty():
		_fail(msg)
		return
	var packed := load("res://scenes/run/seed_pickup.tscn") as PackedScene
	if packed == null:
		_fail("seed pickup scene missing")
		return
	var pickup := packed.instantiate()
	var shape := pickup.get_node("CollisionShape2D").shape as CircleShape2D
	if shape == null or not is_equal_approx(shape.radius, 26.0):
		_fail("seed collision must stay radius 26")
		return
	pickup.free()
	print("plant_frame_fit_smoke OK")
	_quit(0)


func _constants() -> String:
	var diameter := _chip_diameter()
	if not is_equal_approx(diameter, 134.4):
		return "arena chip diameter %.1f, expected 134.4" % diameter
	if UiArena.RIM_BORDER + UiArena.RIM_BAND_T1 != 8:
		return "T1 visible cream must be 8"
	if UiArena.RIM_BORDER + UiArena.RIM_BAND_T2 != 11:
		return "T2 visible cream must be 11"
	if UiArena.HINT_PULSE_W <= float(UiArena.RIM_BORDER + UiArena.RIM_BAND_T2):
		return "hint must be thicker than the T2 cream rim"
	var well_t1 := diameter - float(UiArena.chip_well_inset(1) * 2)
	var well_t2 := diameter - float(UiArena.chip_well_inset(2) * 2)
	if UiArena.FLOWER_SIZE_T1 >= well_t1 - 8.0:
		return "T1 plant %.0f does not fit the well %.0f" % [UiArena.FLOWER_SIZE_T1, well_t1]
	if UiArena.FLOWER_SIZE_T2 >= well_t2 - 8.0:
		return "T2 plant %.0f does not fit the well %.0f" % [UiArena.FLOWER_SIZE_T2, well_t2]
	if not is_equal_approx(CampPlantDraw.FIT_FRAC, 0.36):
		return "Home/basket fit frac must stay 0.36"
	# Kartica Journala (U4): 3 u redu na stranici 1032; cvijet CARD_ART stoji na ploči CARD_PLATE_H.
	var consts := _card_script.get_script_constant_map()
	if UiJournal.CARD_ART.x > _card_w() - 2.0 * float(consts["PAD"]) - 16.0:
		return "journal card art %.0f is wider than the plate" % UiJournal.CARD_ART.x
	if UiJournal.CARD_ART.y + float(consts["ART_BOTTOM"]) > UiJournal.CARD_PLATE_H - 8.0:
		return "journal card art %.0f does not fit the %.0f plate" % [UiJournal.CARD_ART.y, UiJournal.CARD_PLATE_H]
	if not _art_fits(float(UiCamp.CHIP_ART_SEED), float(UiCamp.CHIP_ART_FRAME), 3):
		return "camp seed art overflows the frame"
	if not _art_fits(float(UiCamp.CHIP_ART_FLOWER), float(UiCamp.CHIP_ART_FRAME), 3):
		return "camp flower art overflows the frame"
	if not is_equal_approx(float(UiCamp.CHIP_SIZE.x), 489.0) or not is_equal_approx(float(UiCamp.CHIP_SIZE.y), 176.0):
		return "camp chip size changed"
	if not _art_fits(float(UiCamp.TRADE_ART_SEED), float(UiCamp.TRADE_ART), 3):
		return "trade seed art overflows"
	if not _art_fits(float(UiCamp.TRADE_ART_FLOWER), float(UiCamp.TRADE_ART), 3):
		return "trade flower art overflows"
	if not _art_fits(float(UiCamp.SEASON_ART), float(UiCamp.SEASON_ART_FRAME), 2):
		return "season art overflows"
	if UiRun.SEED_FLOWER_SIZE != 120 or UiRun.SEED_PIP_RADIUS != 78:
		return "run plant box or pip radius drifted"
	return ""


## Čita konstante iz fajla da smoke ne kompajlira ArenaSeedChip (GameState autoload).
func _chip_diameter() -> float:
	var text := FileAccess.get_file_as_string("res://scripts/camp/arena_seed_chip.gd")
	var scale := 0.0
	var base := 0.0
	for line in text.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed.begins_with("const DISPLAY_SCALE"):
			scale = float(trimmed.get_slice(":=", 1).strip_edges())
		elif trimmed.begins_with("const CHIP_RADIUS"):
			base = float(trimmed.get_slice("*", 0).get_slice(":=", 1).strip_edges())
	return base * scale * 2.0


## Širina kartice: 3 u redu na stranici 1032 (razmak GRID_GAP).
func _card_w() -> float:
	return (1032.0 - UiJournal.GRID_GAP.x * 2.0) / 3.0


func _art_fits(art: float, frame: float, border: int) -> bool:
	return art <= frame - float(border * 2) - 4.0


func _crop() -> String:
	var tex := FlowerAssets.get_texture("clover", 1)
	if tex == null:
		return "clover t1 texture missing"
	var image := tex.get_image()
	if image == null:
		return "clover t1 image missing"
	var used := image.get_used_rect()
	if used.size.y >= image.get_height() - 2:
		return "clover t1 crop rect is the full canvas"
	if used.size.y <= used.size.x:
		return "clover t1 crop should be taller than wide"
	return ""


## Prava kartica: ploča CARD_PLATE_H, cvijet tačno CARD_ART i cijeli na ploči (ne viri preko ivice).
func _journal_card(card: Control) -> String:
	var plate: Rect2 = card.call("plate_rect")
	if not is_equal_approx(plate.size.y, UiJournal.CARD_PLATE_H):
		return "journal card plate height %.0f" % plate.size.y
	var art := card.call("get_art") as Control
	if art == null or not art.size.is_equal_approx(UiJournal.CARD_ART):
		return "journal card art size %s" % str(art.size if art != null else Vector2.ZERO)
	if not plate.grow(0.5).encloses(art.get_rect()):
		return "journal card art overflows the plate (%s / %s)" % [str(art.get_rect()), str(plate)]
	return ""


func _find_named(n: Node, wanted: String) -> Node:
	for child in n.get_children():
		if child.name == wanted:
			return child
		var found := _find_named(child, wanted)
		if found != null:
			return found
	return null


func _fail(msg: String) -> void:
	push_error("plant_frame_fit_smoke: %s" % msg)
	_quit(1)
