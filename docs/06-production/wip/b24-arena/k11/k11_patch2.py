import pathlib

def patch(rel, pairs):
    p = pathlib.Path(rel)
    raw = p.read_bytes().decode("utf-8"); nl = "\r\n" if "\r\n" in raw else "\n"; s = raw.replace("\r\n", "\n")
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (rel, old[:90], n)
        s = s.replace(old, new)
    p.write_bytes(s.replace("\n", nl).encode("utf-8"))
    print("ok", rel, repr(nl))

patch("game/scripts/visual/ui_arena.gd", [
("""const PIP_KEEPOUT_GROW := Vector2(120, 97)
""", """const PIP_KEEPOUT_GROW := Vector2(120, 97)


## Pipov gornji lijevi ugao u polju. Build 24 · K11: ljevak → dolje desno (zrcalno, isti razmak od ruba);
## korpa je u sredini pa ostaje gdje jeste.
static func pip_position(field_size: Vector2, left_handed: bool) -> Vector2:
	var y := field_size.y - PIP_INSET.y - PIP_SIZE
	if left_handed:
		return Vector2(field_size.x - PIP_INSET.x - PIP_SIZE, y)
	return Vector2(PIP_INSET.x, y)
"""),
])

patch("game/scripts/camp/merge_arena_controller.gd", [
("""	_seed_lean = ArenaSeedLean.new()
	_cue = ArenaCue.new(self)
""", """	_seed_lean = ArenaSeedLean.new()
	_cue = ArenaCue.new(self)
	add_to_group(UiSettings.LEFT_HANDED_GROUP)
"""),
("""func _add_session_t3() -> void:
""", """## Build 24 · K11: Settings → Left-handed dok je Arena otvorena (hub stranica): Pip i značka pređu na
## drugu stranu odmah, a sjemenka koja bi ostala ispod Pipa se izgura (kao iz zone korpe).
func on_left_handed_changed() -> void:
	_geo_frame = -1
	_layout_arena_pip()
	_repel_chips_from_bag()


func _add_session_t3() -> void:
"""),
])

patch("game/scripts/run/run_controller.gd", [
("""	pause_button.clicked.connect(_on_pause_pressed)
""", """	pause_button.clicked.connect(_on_pause_pressed)
	add_to_group(UiSettings.LEFT_HANDED_GROUP)
"""),
("""func _layout_hud() -> void:
""", """## Build 24 · K11: Settings → Left-handed (Settings se iz runa ne otvara, ali raspored ne smije zaostati).
func on_left_handed_changed() -> void:
	_layout_hud()


func _layout_hud() -> void:
"""),
])

patch("game/scripts/ui/settings_screen.gd", [
("""	if sound_only:
		# Pauza u runu je niža od zupčanika u hubu: X ostaje iznad pauze (x), ali u traci (y).
		_close.position.y = _inset_top + (UiSettings.BAR_H - close_rect.size.y) * 0.5
""", """	if sound_only:
		# Pauza u runu je niža od zupčanika u hubu: X ostaje iznad pauze (x), ali u traci (y).
		_close.position.y = _inset_top + (UiSettings.BAR_H - close_rect.size.y) * 0.5
	if close_rect.get_center().x < 540.0:
		# Build 24 · K11: X lijevo (pauza ljevaka) — naslov počinje desno od njega, ne ispod.
		_bar_title.position.x = close_rect.end.x + 24.0
"""),
])
