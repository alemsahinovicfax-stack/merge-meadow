class_name ShopLookWindow
extends Control

## Shop › Looks · izlog kartice (U2-a, spec § 2): mirna scena stavke u luku.
##   companion — pečena bina skina u veličini izloga (iza + ispred, assets/ui/redesign/looks/cards) i
##               Pip u pozi `pose_<skin>` (UiPip, ne animira se: jedan animiran Pip po ekranu je u pop-upu);
##   meadow / trail / album — ItemPreview kao do sada, u novom okviru (snimak runa je U2-b).
## Lijeno (b24 #126, D4 / N-19): slike i atlas Pipa tek kad je kartica blizu vidljivog dijela skrola, a uz
## LowRamMode i kad je Shop trenutna ili susjedna stranica huba (ItemPreview.near_hub_page). Slike idu kroz
## BackgroundLoad (pravilo #302: nikad load() po putanji u koracima gradnje huba). Bez clip_children:
## luk je maska bojom kartice (UiShopLooks.draw_window_mask), iznad Pipa.

## Iznad Pip riga (HOST_LIFT 4 + dijelovi do 11).
const FRONT_Z := UiPip.HOST_LIFT + 12
const MASK_Z := UiPip.HOST_LIFT + 13
const NEAR_CHECK_FRAMES := 8

var item_id: String = ""
## Ormar (redizajn 2027-01): osnovna stvar slota nema id (Classic Pip, Season colors, Plain Album) —
## izlog tada uzme vrstu i boju iz ovog slota. Prazno = slot iz item_id (Shop).
var default_slot: String = ""
var kind: String = "companion"
var card_fill: Color = Color.WHITE
var actor: UiPip
var preview: ItemPreview

var _skin: String = ""
var _want_skin: String = ""
var _back: Texture2D
var _front: Texture2D
var _front_rect: Rect2
var _front_node: Control
var _mask: Control
var _waiting: bool = false
var _scroll_host: ScrollContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_node = Control.new()
	_front_node.name = "WindowFront"
	_front_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_node.z_index = FRONT_Z
	_front_node.draw.connect(_draw_front)
	add_child(_front_node)
	_mask = Control.new()
	_mask.name = "WindowMask"
	_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mask.z_index = MASK_Z
	_mask.draw.connect(_draw_mask)
	add_child(_mask)


func configure(p_item_id: String, fill: Color) -> void:
	item_id = p_item_id
	card_fill = fill
	var slot := _slot()
	kind = str(CosmeticCatalog.get_slot_def(slot).get("preview", "swatch"))
	if kind == "companion":
		_want_skin = UiShopLooks.skin_key(item_id)
		if preview != null:
			preview.visible = false
		if _want_skin != _skin:
			_request_art()
	else:
		_ensure_preview()
		var args: Dictionary = CosmeticCatalog.get_slot_def(slot).get("preview_args", {})
		var pip := CosmeticCatalog.get_pip_look(GameState.get_equipped_cosmetic(CosmeticCatalog.SLOT_PIP_SKIN))
		preview.set_frame(0.0, 0.0, card_fill, card_fill)
		preview.configure(kind, CosmeticCatalog.get_look(item_id), pip, UiShopLooks.home_season(item_id),
			str(args.get("subject", "pip")))
	_layout()
	_mask.queue_redraw()


## Upravo kupljeno / obučeno: Pip skoči (stage_hop 0,28 s); ostale vrste kao ItemPreview.hop().
func hop() -> void:
	if kind == "companion":
		# stage_hop je overlay: poza (tijelo) ostaje, skok ide preko nje.
		if actor != null and actor.visible:
			actor.play("stage_hop")
		return
	if preview != null:
		preview.hop()


func is_ready() -> bool:
	if kind == "companion":
		return _back != null and actor != null and actor.visible
	return preview != null


## Ukras staze (trail): slike učitane (ItemPreview.decor_loaded) — low_ram_atlas_smoke, N-19.
func decor_loaded() -> bool:
	return preview != null and preview.decor_loaded()


func _ensure_preview() -> void:
	if preview != null:
		preview.visible = true
		return
	preview = ItemPreview.new()
	preview.name = "WindowPreview"
	preview.preview_size = ItemPreview.SIZE_THUMB
	preview.async_atlas = true
	add_child(preview)
	move_child(preview, 0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _layout() -> void:
	if preview != null:
		preview.position = Vector2.ZERO
		preview.size = size
	_front_node.size = size
	_mask.size = size
	if actor != null:
		_place_actor()
	queue_redraw()
	_mask.queue_redraw()


# ── Lijeno: slike bine i atlas Pipa ──────────────────────────────────────────


func _request_art() -> void:
	if _waiting:
		return
	_waiting = true
	await _until_may_load()
	_waiting = false
	if not is_inside_tree() or kind != "companion":
		return
	var key := _want_skin
	var dir := UiShopLooks.stage_dir()
	var back_path := dir.path_join("cards/%s/back.png" % key)
	var front_path := dir.path_join("cards/%s/front.png" % key)
	for p in [back_path, front_path]:
		if ResourceLoader.exists(p):
			BackgroundLoad.request(p)
	UiPip.request_atlas(key)
	var back := await _take(back_path)
	var front := await _take(front_path)
	while is_inside_tree() and not UiPip.atlas_ready(key):
		await get_tree().process_frame
	if not is_inside_tree() or key != _want_skin:
		return
	# atlas_ready je upravo napravio teksturu: rig frejm kasnije (kao ItemPreview).
	await get_tree().process_frame
	if not is_inside_tree() or key != _want_skin:
		return
	_back = back
	_front = front
	var row := UiShopLooks.bake_row("cards/%s/front.png" % key)
	var off: Array = row.get("offset", [0, 0])
	_front_rect = Rect2(Vector2(float(off[0]), float(off[1])), front.get_size() if front != null else Vector2.ZERO)
	_skin = key
	_sync_actor()
	queue_redraw()
	_front_node.queue_redraw()


## Tekstura iz pozadinskog učitavanja (ili null ako je nema u paketu).
func _take(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	while is_inside_tree() and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path) as Texture2D
	# Već preuzeto (druga kartica istog skina) ili nije traženo: keš resursa.
	return load(path) as Texture2D


## Isto pravilo kao atlas skina u ItemPreview (b24 #126, D4, N-19): blizu vidljivog dijela skrola, a uz
## LowRamMode i na trenutnoj / susjednoj stranici huba. Raspored se slegne prije prve provjere.
func _until_may_load() -> void:
	while is_inside_tree():
		for _i in NEAR_CHECK_FRAMES:
			if not is_inside_tree():
				return
			await get_tree().process_frame
		if not is_inside_tree() or may_load():
			return


func may_load() -> bool:
	if not _near_scroll_view():
		return false
	return not LowRamMode.on() or ItemPreview.near_hub_page(get_global_rect(), get_viewport_rect())


func _near_scroll_view() -> bool:
	if _scroll_host == null or not is_instance_valid(_scroll_host):
		_scroll_host = null
		var p := get_parent()
		while p != null and _scroll_host == null:
			_scroll_host = p as ScrollContainer
			p = p.get_parent()
	var view := _scroll_host.get_global_rect() if _scroll_host != null else get_viewport_rect()
	var ahead := view.size.y * 0.5
	var r := get_global_rect()
	return r.end.y >= view.position.y - ahead and r.position.y <= view.end.y + ahead


func _sync_actor() -> void:
	if actor == null:
		actor = UiPip.new()
		actor.name = "Actor"
		actor.view = "three_q"
		actor.follow_equipped = false
		actor.z_index = UiPip.HOST_LIFT
		actor.skin = _skin
		add_child(actor)
		move_child(actor, _front_node.get_index())
	actor.visible = true
	actor.set_skin(_skin)
	_place_actor()
	actor.pose(UiPip.pose_for_skin(_skin))


## Stopala na (480, 880) umjetnosti, Pip ~410 jedinica visok — u skali izloga (spec § 4).
func _place_actor() -> void:
	var card: Dictionary = UiShopLooks.stages().get("card", {})
	var crop: Array = card.get("crop", [-9.0, 242.0])
	var art: Array = card.get("size", [978.0, 838.0])
	var k := size.y / maxf(1.0, float(art[1]))
	var feet: Array = UiShopLooks.stages().get("feet", [480.0, 880.0])
	actor.set_box(roundf(float(UiShopLooks.stages().get("pip_units", 410.0)) * k))
	actor.position = Vector2((float(feet[0]) - float(crop[0])) * k, (float(feet[1]) - float(crop[1])) * k)


# ── Crtanje ──────────────────────────────────────────────────────────────────


func _draw() -> void:
	if kind != "companion":
		return
	var r := Rect2(Vector2.ZERO, size)
	if _back == null:
		# Dok slika ne stigne: nebo slota (mirno, bez trake učitavanja).
		draw_rect(r, UiShopLooks.slot_color("pip_skin").lerp(Color.WHITE, 0.55))
		return
	# Pečeno u visini izloga; širina poravnata na 4 (višak desno je proziran, ispod maske).
	var k := size.y / maxf(1.0, float(_back.get_height()))
	draw_texture_rect(_back, Rect2(Vector2.ZERO, Vector2(_back.get_size()) * k), false)


func _draw_front() -> void:
	if kind != "companion" or _front == null:
		return
	var k := size.y / maxf(1.0, float(_back.get_height()) if _back != null else size.y)
	_front_node.draw_texture_rect(_front, Rect2(_front_rect.position * k, _front_rect.size * k), false)


func _slot() -> String:
	if item_id.is_empty() and not default_slot.is_empty():
		return default_slot
	return CosmeticCatalog.get_slot(item_id)


func _draw_mask() -> void:
	var slot := _slot() if not _slot().is_empty() else "pip_skin"
	UiShopLooks.draw_window_mask(_mask, Rect2(Vector2.ZERO, size), card_fill, UiShopLooks.slot_color(slot))
