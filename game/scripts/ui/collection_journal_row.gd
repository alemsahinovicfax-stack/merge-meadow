class_name CollectionJournalRow
extends Control

## BloomRow 1032 x 200. Info lijevo, tri TierSlot desno. Prazan tier je prsten.
## Nema tamnog wella — biljka sjedi na neutralnom krem okviru (FIX-TEL-8d: tier se ne boji;
## kristal T3 = zaobljen kvadrat + mali natpis „T3“). Raritet = samo boja reda, bez zvjezdica.

const BloomIcon := preload("res://scripts/ui/collection_bloom_icon.gd")
const ClaimFx := preload("res://scripts/ui/journal_claim_fx.gd")
const HUB_PRESSABLE := "res://scripts/ui/hub_pressable.gd"

## Build 22 (izmjena 16): tap na ★3 kristal pokupio nagradu (coini su već u novčaniku).
signal t3_claimed(type_id: String, coins: int)
## Build 24 (§ 8.6 · H5): tap na red otkrivenog cvijeta (ne na kristal koji čeka claim) — detalj.
signal details_requested(type_id: String)

var _panel: PanelContainer
var _name: Label
var _caption: Label
var _badge: PanelContainer
var _badge_label: Label
var _frames: Array[Panel] = []
var _icons: Array[Control] = []
var _halos: Array[Panel] = []
var _entry: Dictionary = {}
var _built: bool = false
var _strip: HBoxContainer
var _slot_boxes: Array[Control] = []
var _slot := float(UiJournal.SLOT)
var _art := float(UiJournal.ART)
## Širina reda iz prozora Albuma (0 = nepoznata). Ime se uklapa prema njoj, ne prema
## trenutnoj širini linije — ta zna ostati šira iz ranijeg rasporeda pa red viri iz prozora.
var row_width: float = 0.0
## Ključevi zadnjeg stila — _refresh ne dira theme override koji se nije promijenio
## (svaki override ponovo računa raspored, a Journal ima do 48 redova).
var _applied: Dictionary = {}
var _entry_hash: int = 0
## ★3 nagrada: efekat preko trećeg kruga i zona za tap (HubPressable — u skrolu okida na
## puštanje, povlačenje ne okida).
var _claim_fx: Control
## Tip je Control, a skripta se učitava u runtimeu: HubPressable zavisi od SceneRouter (autoload),
## a red kompajliraju i testovi bez autoloada (plant_frame_fit_smoke).
var _claim_zone: Control
## Build 24 · E3: bedž „This week“ (sjemenka sedmice) — naljepnica u gornjem desnom uglu reda, kao
## NEW u lijevom (pregled #6: u liniji imena je uzimao ~168 px, pa je skoro svako ime ★2 / ★3 bilo
## skraćeno, npr. „Harvest Pu…“).
const WEEK_GAP := 12.0
var _week_badge: WeekBadge
## Build 24 · K10: znak rijetkosti u gornjem lijevom uglu reda (zaključan red ga nema — siv je).
var _rarity_mark: RarityMark
## Build 24 (§ 8.6): zona za detalj — cijeli red, PRVO dijete (ispod panela), pa zona claima
## (dublje u stablu, crta se poslije) pobijedi kad je vidljiva. Isti HubPressable: u skrolu okida
## na puštanje, povlačenje ne okida. Zaključan red („???") nema detalj.
var _detail_zone: Control


func apply(entry: Dictionary) -> void:
	# Isti podaci kao prošli put → ništa (FIX-TEL 2026-11): svaki ulazak na Journal zove apply
	# na svim redovima, a _refresh dira labele i raspored i kad se ništa nije promijenilo.
	var h := entry.hash()
	if _built and h == _entry_hash:
		_entry = entry
		_claim_fx.call("sync_motion")
		return
	_entry_hash = h
	_entry = entry
	if _built:
		_refresh()
	elif is_inside_tree():
		_ensure_built()
		_refresh()


func _ready() -> void:
	if not _entry.is_empty() and not _built:
		_ensure_built()
		_refresh()


func get_tier_icon(tier: int) -> Control:
	var idx := tier - 1
	if idx < 0 or idx >= _icons.size():
		return null
	return _icons[idx]


func get_caption_text() -> String:
	return _caption.text if _caption else ""


func get_name_text() -> String:
	return _name.text if _name else ""


func get_type_id() -> String:
	return str(_entry.get("type_id", ""))


func is_new_visible() -> bool:
	return _badge != null and _badge.visible


func is_t3_claim_waiting() -> bool:
	return _claim_fx != null and bool(_claim_fx.call("is_waiting"))


func get_claim_zone() -> Control:
	return _claim_zone


func get_claim_fx() -> Control:
	return _claim_fx


func get_detail_zone() -> Control:
	return _detail_zone


func empty_slot_count() -> int:
	var n := 0
	for icon in _icons:
		if not icon.visible:
			n += 1
	return n


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(0, UiJournal.ROW_H)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false

	_detail_zone = (load(HUB_PRESSABLE) as GDScript).new() as Control
	_detail_zone.name = "DetailZone"
	_detail_zone.set("tap_sfx", "")
	_detail_zone.visible = false
	_detail_zone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_detail_zone)
	_detail_zone.connect("clicked", _on_detail_tapped)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var row := HBoxContainer.new()
	row.name = "RowHBox"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiJournal.ROW_INNER_GAP)
	_panel.add_child(row)

	var info := VBoxContainer.new()
	info.name = "InfoColumn"
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", UiJournal.INFO_GAP)
	row.add_child(info)

	var name_line := HBoxContainer.new()
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_theme_constant_override("separation", 0)
	info.add_child(name_line)
	# Build 24 · K10: znak rijetkosti ispred imena (u uglu reda bi pokrio prvo slovo imena).
	_rarity_mark = RarityMark.inline(1, UiPalette.RARITY_MARK_SIZE, WEEK_GAP)
	name_line.add_child(_rarity_mark)
	_name = Label.new()
	_name.name = "BloomName"
	_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiTextLayout.ellipsize(_name)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_line.add_child(_name)
	# Build 24 · E3: bedž „This week“ — u gornjem desnom uglu reda (iste visine kao NEW), ne u liniji
	# imena (#6).
	_week_badge = WeekBadge.new()
	_week_badge.name = "WeekBadge"
	_week_badge.font_px = UiJournal.NEW_BADGE_FONT
	_week_badge.z_index = 2
	_week_badge.visible = false
	add_child(_week_badge)
	resized.connect(_place_week_badge)
	var name_rest := Control.new()
	name_rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_line.add_child(name_rest)
	name_line.resized.connect(_fit_name)
	# Prekidač „Rarity shapes“ mijenja širinu znaka → ime se ponovo mjeri.
	_rarity_mark.minimum_size_changed.connect(_fit_name)

	_caption = Label.new()
	_caption.name = "RowCaption"
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.max_lines_visible = UiJournal.CAPTION_MAX_LINES
	_caption.custom_minimum_size.y = float(UiJournal.CAPTION_LINE * UiJournal.CAPTION_MAX_LINES)
	info.add_child(_caption)

	var strip := HBoxContainer.new()
	strip.name = "TierStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", UiJournal.SLOT_GAP)
	row.add_child(strip)
	_strip = strip

	for tier in [1, 2, 3]:
		var slot := Control.new()
		slot.name = "SlotBox"
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(slot)
		_slot_boxes.append(slot)
		var halo := Panel.new()
		halo.name = "NewHalo"
		halo.visible = false
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.position = Vector2(-UiJournal.HALO_GROW, -UiJournal.HALO_GROW)
		slot.add_child(halo)
		var frame := Panel.new()
		frame.name = "Frame"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(frame)
		var icon: Control = BloomIcon.new()
		icon.name = "TierIcon%d" % tier
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_halos.append(halo)
		_frames.append(frame)
		_icons.append(icon)
	# FIX-TEL-9f: natpis „T3“ na trećem slotu izbačen (na zahtjev) — tier se vidi po crtežu i
	# redoslijedu slotova (1 · 2 · 3), raritet po boji.
	_claim_fx = ClaimFx.new()
	_claim_fx.name = "T3ClaimFx"
	_claim_fx.set("slot", _icons[2])
	_claim_fx.set("radius", float(UiJournal.CRYSTAL_RADIUS))
	_slot_boxes[2].add_child(_claim_fx)
	_claim_zone = (load(HUB_PRESSABLE) as GDScript).new() as Control
	_claim_zone.name = "T3ClaimZone"
	_claim_zone.set("tap_sfx", "")
	_claim_zone.visible = false
	_slot_boxes[2].add_child(_claim_zone)
	_claim_zone.connect("clicked", _on_claim_tapped)
	_layout_slots()

	_badge = PanelContainer.new()
	_badge.name = "NewBadge"
	_badge.visible = false
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.z_index = 2
	_badge.position = UiJournal.NEW_BADGE_OFFSET
	_badge.add_theme_stylebox_override("panel", UiJournal.new_badge_style())
	add_child(_badge)
	_badge_label = Label.new()
	_badge_label.text = "NEW"
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_child(_badge_label)


func _refresh() -> void:
	var state := str(_entry.get("state", "locked"))
	var locked := state == "locked"
	var rarity := int(_entry.get("rarity", 1))
	var type_id := str(_entry.get("type_id", ""))
	var show_new := bool(_entry.get("is_new", false)) and not locked
	var new_tier := int(_entry.get("new_tier", 0))
	var filled := UiJournal.filled_tiers(state)
	var ink := UiJournal.DISABLED_INK if locked else UiJournal.INK
	var caption_ink := UiJournal.DISABLED_INK if locked else (UiJournal.INK if show_new else UiJournal.CAPTION_INK)
	var caption_weight := 800 if show_new else 700

	if _changed("panel", "%d:%s" % [rarity, locked]):
		_panel.add_theme_stylebox_override("panel", UiJournal.row_style(rarity, locked))
		_rarity_mark.rarity = rarity
		_rarity_mark.visible = not locked
	_name.text = str(_entry.get("display_name", "???"))
	_caption.text = UiJournal.caption_for(_entry, show_new)
	if _changed("ink", str(locked)):
		UiStage.style(_name, 900, UiJournal.NAME_FONT, ink)
	if _changed("caption", "%s:%s" % [locked, show_new]):
		UiStage.style(_caption, caption_weight, UiJournal.CAPTION_FONT, caption_ink, float(UiJournal.CAPTION_LINE) / float(UiJournal.CAPTION_FONT))

	for i in 3:
		var tier := i + 1
		var on := tier <= filled
		var crystal := on and tier == 3
		var kind := "crystal" if crystal else ("bloom" if on else "empty")
		if _changed("frame%d" % i, kind):
			_frames[i].add_theme_stylebox_override("panel", UiJournal.tier_frame_style(kind))
		var icon := _icons[i]
		icon.visible = on
		if icon.has_method("apply"):
			icon.call("apply", type_id, tier if on else 0, not on)
		_halos[i].visible = show_new and tier == new_tier
		if _halos[i].visible and _changed("halo%d" % i, str(crystal)):
			_halos[i].add_theme_stylebox_override("panel", UiJournal.tier_halo_style(crystal))

	var claim := bool(_entry.get("t3_claimable", false)) and filled >= 3
	# Pomak faze po vrsti: dva reda koja čekaju ne trepću u istom taktu.
	_claim_fx.set("phase", float(absi(hash(type_id)) % 997) / 997.0 * 1.9)
	_claim_fx.call("set_waiting", claim)
	_claim_zone.visible = claim
	_detail_zone.visible = not locked

	var week := bool(_entry.get("week_seed", false)) and not locked
	_week_badge.visible = week
	_place_week_badge()

	_badge.visible = show_new
	if show_new:
		if _changed("badge", "on"):
			UiStage.style(_badge_label, 900, UiJournal.NEW_BADGE_FONT, UiJournal.INK, 1.0, 0.06)
		_badge.reset_size()
	_fit_name()


func _changed(slot: String, key: String) -> bool:
	if _applied.get(slot, "") == key:
		return false
	_applied[slot] = key
	return true


## Krugovi tiera: 136 (obično) ili 124 (zlatni prozor Albuma, uži red).
func set_slot_size(slot: float, art: float) -> void:
	if is_equal_approx(slot, _slot) and is_equal_approx(art, _art):
		return
	_slot = slot
	_art = art
	if _built:
		_layout_slots()
		_fit_name()


func _layout_slots() -> void:
	var gap := UiJournal.SLOT_GAP if _slot >= float(UiJournal.SLOT) else UiJournal.SLOT_GAP_COMPACT
	_strip.add_theme_constant_override("separation", gap)
	_strip.custom_minimum_size = Vector2(_slot * 3.0 + gap * 2, _slot)
	for i in _slot_boxes.size():
		_slot_boxes[i].custom_minimum_size = Vector2(_slot, _slot)
		_halos[i].size = Vector2(_slot + UiJournal.HALO_GROW * 2, _slot + UiJournal.HALO_GROW * 2)
		_frames[i].size = Vector2(_slot, _slot)
		_icons[i].position = Vector2((_slot - _art) * 0.5, (_slot - _art) * 0.5)
		_icons[i].size = Vector2(_art, _art)
		_icons[i].custom_minimum_size = _icons[i].size
	_claim_fx.size = Vector2(_slot, _slot)
	# Zona: krug + oznaka „Tap!" ispod njega (prst je širok).
	_claim_zone.position = Vector2(-8.0, -8.0)
	_claim_zone.size = Vector2(_slot + 16.0, _slot + 36.0)


## Tap na ★3 kristal: coini u novčanik (GameState), pa prsten / iskre, mali skok kruga i
## rasipanje novčića do brojača u headeru — ISTO kao berba na Home polju (P11-A, želja vlasnika
## 2026-12-23): hubov ScatterBurst (lepeza, „tik" po komadu, brojač raste, čip poskoči), zvuk i
## vibracija. Reduce motion: jedan novčić ravno do čipa (kao berba). Bez huba (testovi) stari let.
## Unos u listi Journala se ažurira na mjestu (isti Dictionary), pa ni izlazak sa stranice ni
## sljedeći ulazak ne vraćaju „Tap!".
func _on_claim_tapped() -> void:
	var type_id := get_type_id()
	# Autoloadi preko /root, ne imenom: red učitavaju i testovi koji ga kompajliraju bez
	# autoloada (plant_frame_fit_smoke) — ime autoloada bi tamo bilo greška kompajliranja.
	var gs := get_node_or_null("/root/GameState")
	var coins := int(gs.call("claim_journal_t3", type_id)) if gs != null else 0
	if coins <= 0:
		return
	# Autoload zvuka je /root/AudioManager (Sfx je samo statička klasa-omotač). Bilo je
	# /root/Sfx → null, pa je claim bio potpuno nijem (P11-A, katalog #100).
	var sfx := get_node_or_null("/root/AudioManager")
	if sfx != null:
		# Berba: „seed_pick" + vibracija; ★3 nagrada dobija i zvonce poklona.
		sfx.call("play", "seed_pick")
		sfx.call("play", "gift")
		sfx.call("haptic", 18)
	_entry["t3_claimable"] = false
	_entry_hash = _entry.hash()
	_claim_zone.visible = false
	_claim_fx.call("play_burst")
	_caption.text = UiJournal.caption_for(_entry, bool(_entry.get("is_new", false)))
	var box := _slot_boxes[2]
	box.pivot_offset = box.size * 0.5
	var peak := UiMotion.peak(1.18)
	if peak > 1.0:
		var tw := box.create_tween()
		tw.tween_property(box, "scale", Vector2.ONE * peak, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(box, "scale", Vector2.ONE, 0.2).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	var at := box.get_global_transform_with_canvas() * (box.size * 0.5)
	var hub := get_tree().get_first_node_in_group("meta_hub")
	if hub != null and hub.has_method("show_harvest_from"):
		hub.call("show_harvest_from", at, coins)
	else:
		ClaimFx.fly_coins(self, at, coins)
	t3_claimed.emit(type_id, coins)


func _on_detail_tapped() -> void:
	if str(_entry.get("state", "locked")) == "locked":
		return
	details_requested.emit(get_type_id())


## „This week“ u gornjem desnom uglu reda, izvan panela kao NEW (UiJournal.NEW_BADGE_OFFSET).
func _place_week_badge() -> void:
	if _week_badge == null:
		return
	_week_badge.position = Vector2(
		size.x - _week_badge.size.x - UiJournal.NEW_BADGE_OFFSET.x, UiJournal.NEW_BADGE_OFFSET.y
	)


## Ime zauzima cijelu liniju (zvjezdice rariteta izbačene, FIX-TEL-8d); ako ne stane, reže se.
func _fit_name() -> void:
	if _name == null:
		return
	var line := _name.get_parent() as Control
	if line == null or line.size.x < 120.0:
		return
	var line_w := line.size.x
	if row_width > 0.0:
		line_w = row_width - UiJournal.ROW_PAD_X - _strip.custom_minimum_size.x - UiJournal.ROW_INNER_GAP
	var natural := UiStage.text_w(UiStage.font(900, UiJournal.NAME_FONT), UiJournal.NAME_FONT, _name.text)
	var max_w := line_w
	if _rarity_mark != null and _rarity_mark.visible:
		max_w -= _rarity_mark.get_combined_minimum_size().x
	if max_w < 80.0:
		return
	_name.custom_minimum_size.x = minf(natural, max_w)
