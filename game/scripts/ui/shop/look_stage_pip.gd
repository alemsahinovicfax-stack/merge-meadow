class_name LookStagePip
extends Control

## Shop › Looks · bina skina u pop-upu (U2-a, spec § 4, § 5): pečena scena skina u 3 sloja (nebo · iza ·
## ispred, assets/ui/redesign/looks/stages/<skin>) + dijelovi koji se miču (oblaci i sunce, zastavice,
## latice / zvijezde / pčele…) u tri PartMotion mreže (CPU 0, jedan draw poziv po sloju, ≤ 24 dijela) +
## živi Pip (UiPip) između slojeva iza i ispred.
## Pip na bini:
##   ulaz / ‹ › — proba: spreda `apply`, pa tri četvrtine `stage_idle` (petlja);
##   tap na Pipa ili nebo — potpis skina (`sig_<skin>`) + `pip_pop` (L1 A);
##   tap na tlo — Pip hopa do mjesta (bočno, `hop`, 280 jedinica/s, 0,35–2,8 s), pa `greet` spreda;
##                bliže od `greet_near` samo `greet`. Reduce motion: klizi bez odskoka;
##   tap na ukras — `ui_tap` i mali skok (`stage_hop`);
##   kupovina / Wear / Take off — `stage_hop` (hop()).
## Kadar: „cover" kao u mockupu — k = max(širina / 1060, visina / 1080), tačka (480, 1080) umjetnosti je
## dno sredine bine. GL Compat na laptopu ne reže (`clip_contents`, greske-katalog #24): slike se crtaju
## isječene na pravougaonik bine (draw_texture_rect_region), a dijelovi i Pip koji virnu preko ruba su
## ispod maske u boji pop-upa (uglovi, bočne trake, traka ispod).
## Priprema je u koracima (pravilo 12, ≤ ~2,5 ms po frejmu, osim gradnje riga): počne na pritisak kartice,
## slike u poslu visokog prioriteta (PriorityLoad), atlas dijelova jednom po skinu (keš; LowRamMode drži samo
## trenutni skin, a zatvorena bina pod LowRamMode ne drži ništa).

signal prepared(skin_key: String)
signal pip_tapped
signal walk_started(target_x: float)
signal walk_finished

const CROP := Vector2(-50.0, 0.0)
const STEP_BUDGET_USEC := 2500
## Dio slike koji je „nebo" (tap = potpis kao i tap na Pipa), u jedinicama umjetnosti.
const SKY_LINE := 420.0
## Pip pogodak: oko stopala, širina / visina u udjelu kutije riga.
const PIP_HIT_W := 0.34
const PIP_HIT_H := 0.78
const MASK_EXTRA := 80.0
## `contain`: Pip ne ide iznad vrha bine bliže od ovoga; stopala ostaju bar ovoliko iznad dna.
const CONTAIN_TOP := 16.0
const CONTAIN_GROUND := 36.0
## contain: oblačić „Tap Pip!" ne ide iznad ovoga (vrh bine); kad iznad glave nema mjesta, stoji desno od glave.
const BUBBLE_TOP_MIN := 10.0
const BUBBLE_DELAY := 1.1
const BUBBLE_FONT := 36
const TAP_SLOP := 14.0

const Z_ACTOR := 2
const Z_FRONT := UiPip.HOST_LIFT + 12
const Z_FX := UiPip.HOST_LIFT + 13
const Z_MASK := UiPip.HOST_LIFT + 15

## skin → {layer: {"tex", "regions", "parts"}} (atlas dijelova u jedinicama umjetnosti, bez k / origin).
static var _atlas_cache: Dictionary = {}
static var _cache_order: Array[String] = []
## Oblačić „Tap Pip!" se pokaže dok igrač prvi put ne tapne Pipa u ovom pokretanju igre.
static var _tap_hint_done: bool = false

var skin_key: String = ""
var panel_fill: Color = UiShopV2.CREAM
var actor: UiPip
## Ormar (redizajn 2027-01): bina je široka i niska (16:9 ≈ 1032 × 425), a iznad nje nije puno zaglavlje
## kao u pop-upu nego meni kategorija. Ništa ne smije izaći iznad bine (GL Compat ne reže, #24):
## Pip stane cijeli (slika se spusti, Pip se smanji tek ako ni to nije dosta), dijelovi koji počinju iznad
## vrha bine se ne crtaju, a pad (latice, pahulje) kreće od vrha bine. Pop-up u Looksu: false (kao prije).
var contain: bool = false

var _k: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _box: float = 0.0
var _sky: Texture2D
var _back: Texture2D
var _front: Texture2D
var _rows: Dictionary = {}
var _sky_pm: PartMotion
var _back_pm: PartMotion
var _fx_pm: PartMotion
var _fall_pm: PartMotion
var _front_node: Control
var _mask: Control
var _bubble: Control
var _prep_key: String = ""
var _ready_key: String = ""
## Atlas dijelova spremnog skina OVE bine (isti Dictionary kao u _atlas_cache). Keš je statički i dijele ga
## pop-up Looksa i Ormar: park() ili LRU jedne bine izbaci skin druge, a ta ga i dalje prikazuje, pa ga drži
## sama (#524). Prazno = nije držan (LowRamMode park): prepare() tada sprema skin iznova.
var _ready_cache: Dictionary = {}
## Slike i redovi spremnog skina (sky, back, front, rows). Priprema susjeda ih upiše prije kraja (uz Pipa), pa
## ih povratak na spreman skin vraća odavde (#531, N-77).
var _ready_art: Dictionary = {}
var _token: int = 0
## Slike bine i dijelova pripreme u toku (posao visokog prioriteta); _take ih uzima odavde. Nova priprema
## i izlazak iz stabla ga otkažu (#527).
var _art: PriorityLoad = null
## LowRamMode: park() je tražio da se sve pusti, čim se bina sakrije (kraj animacije zatvaranja, #528).
var _release_pending: bool = false
var _seq: int = 0
var _pip_x: float = 480.0
var _walk_tween: Tween
var _walking: bool = false
var _press_at: Vector2 = Vector2.ZERO
var _pressed: bool = false
var _enter_tween: Tween
## Pop-up se još penje: proba izgleda čeka da sheet stane (spec § 5: apply + `wear` kad sheet stane).
var _hold_try: bool = false
## Proba na otvaranju ima `wear` (kod ‹ › ga LookSheet.step pusti odmah na tap).
var _try_sound: bool = false
var _shown_key: String = ""


func _init() -> void:
	name = "LookStage"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sky_pm = _make_pm("SkyParts", 1)
	_back_pm = _make_pm("BackParts", 1)
	_front_node = Control.new()
	_front_node.name = "StageFront"
	_front_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_node.z_index = Z_FRONT
	_front_node.draw.connect(_draw_front)
	add_child(_front_node)
	_fx_pm = _make_pm("FxParts", Z_FX)
	_fall_pm = _make_pm("FallParts", Z_FX)
	_bubble = Control.new()
	_bubble.name = "TapPipBubble"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.z_index = Z_FX
	_bubble.visible = false
	_bubble.draw.connect(_draw_bubble)
	add_child(_bubble)
	_mask = Control.new()
	_mask.name = "StageMask"
	_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mask.z_index = Z_MASK
	_mask.draw.connect(_draw_mask)
	add_child(_mask)


func _make_pm(n: String, z: int) -> PartMotion:
	var pm := PartMotion.new()
	pm.name = n
	pm.z_index = z
	pm.visible = false
	add_child(pm)
	return pm


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		# Promjena scene usred pripreme (npr. Ormar otvoren → run): priprema staje na sljedećoj provjeri
		# tokena, prije nego zove get_tree() (null van stabla). Isti skin se kasnije sprema iznova.
		_stop_prep()
	elif what == NOTIFICATION_RESIZED:
		_layout()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		var on := is_visible_in_tree()
		for pm: PartMotion in [_sky_pm, _back_pm, _fx_pm, _fall_pm]:
			pm.set_still(not on)
		if not on and _release_pending:
			_release_art()


# ── Javno ────────────────────────────────────────────────────────────────────


## Počni pripremu skina (pritisak kartice, ‹ ›): slike, atlas dijelova, rig. Prikaz tek kroz show_skin.
func prepare(key: String) -> void:
	if key.is_empty():
		key = "classic"
	_release_pending = false
	if key == _prep_key:
		return
	if key == _ready_key:
		if not _ready_cache.is_empty():
			# Nazad na spreman skin (› pa ‹ prije nego je susjed spreman): priprema susjeda staje, inače bi na
			# kraju prepisala slike bine i Pipa preko ovog skina (#529). Slike i Pip spremnog skina se vrate ako
			# ih je susjed već upisao (#531). Vraća se na svakom povratku, ne samo dok priprema teče: tako ni
			# priprema prekinuta drugim putem (izlazak iz stabla) ne ostavi tuđe slike na spremnom skinu.
			if not _prep_key.is_empty():
				_stop_prep()
			_restore_ready()
			return
		# Spreman, ali atlas dijelova je pušten (LowRamMode park): bez ovoga bina bez oblaka i latica (#524).
		_ready_key = ""
	_stop_prep()
	_prep_key = key
	_run_prep(key, _token)


## Vrati slike, redove i Pipa spremnog skina: priprema susjeda ih je možda već upisala prije nego je
## stala (#531; na telefonu dok gradi poglede Pipa, 2–3 frejma; headless čim je atlas Pipa u kešu).
## Kad je na bini već spreman skin, ne radi ništa.
func _restore_ready() -> void:
	if _ready_art.is_empty():
		return
	var sky := _ready_art.get("sky") as Texture2D
	var back := _ready_art.get("back") as Texture2D
	var front := _ready_art.get("front") as Texture2D
	var rows := _ready_art.get("rows", {}) as Dictionary
	var pip_ok := actor == null or actor.skin == _ready_key
	if pip_ok and _sky == sky and _back == back and _front == front and is_same(_rows, rows):
		return
	_sky = sky
	_back = back
	_front = front
	_rows = rows
	if not pip_ok:
		actor.set_skin(_ready_key)
	queue_redraw()
	_front_node.queue_redraw()


## Priprema u toku staje (provjera tokena), a njen posao učitavanja se otkaže: posao u redu se ne pokrene,
## pa zadnji skin poslije brzih ‹ › ne čeka ranije (#527).
func _stop_prep() -> void:
	_token += 1
	_prep_key = ""
	if _art != null:
		_art.cancel()
		_art = null


func is_prepared(key: String = "") -> bool:
	var k := skin_key if key.is_empty() else key
	return not k.is_empty() and _ready_key == k and not _ready_cache.is_empty()


## Prikaži skin `key`: kad je spreman, bina uđe (pretapanje + ±48 px u smjeru `dir`, RM samo pretapanje)
## i Pip proba izgled (spreda `apply`, pa `stage_idle`). dir 0 = bez pomaka (otvaranje pop-upa).
## `hold` = pop-up se još otvara: proba (i `wear`) tek na release_try().
func show_skin(key: String, dir: int = 0, hold: bool = false) -> void:
	if key.is_empty():
		key = "classic"
	skin_key = key
	_shown_key = ""
	_hold_try = hold
	_try_sound = hold
	_cancel_walk()
	prepare(key)
	while is_inside_tree() and _ready_key != key and skin_key == key:
		await get_tree().process_frame
	if not is_inside_tree() or skin_key != key:
		return
	_apply_ready(key)
	_shown_key = key
	_enter(dir)
	if not _hold_try:
		_begin_try()


## Sheet je stao: proba izgleda sad (ili čim bina bude spremna — show_skin).
func release_try() -> void:
	if not _hold_try:
		return
	_hold_try = false
	if _shown_key == skin_key and not _shown_key.is_empty():
		_begin_try()


func _begin_try() -> void:
	if _try_sound:
		_try_sound = false
		Sfx.play("wear")
	try_on()


## Proba izgleda: spreda `apply`, pa tri četvrtine `stage_idle`.
func try_on() -> void:
	if actor == null or not actor.visible:
		return
	_cancel_walk()
	_seq += 1
	var seq := _seq
	actor.set_facing(false)
	actor.still = false
	actor.set_view("front")
	actor.play("apply")
	actor.loop_id = "idle"
	await _wait(UiPip.anim_length("apply"))
	if seq == _seq:
		_idle()
	_show_bubble_later(seq)


## Upravo kupljeno / obučeno / skinuto: mali skok (overlay, petlja ostaje).
func hop() -> void:
	if actor != null and actor.visible:
		actor.play("stage_hop")


## Tap na lokalnu tačku bine (testovi i _gui_input).
func tap_at(p: Vector2) -> void:
	if actor == null or not actor.visible or _ready_key.is_empty():
		return
	var art := (p - _origin) / _k
	if _hits_pip(p) or art.y < SKY_LINE:
		_signature()
	elif art.y >= float(UiShopLooks.stages().get("ground_y", 700.0)):
		walk_to(art.x)
	else:
		Sfx.play("ui_tap")
		hop()


## Pip hopa do x (jedinice umjetnosti); blizu = samo pozdrav.
func walk_to(x_art: float) -> void:
	var cfg := UiShopLooks.stages()
	var lim: Array = cfg.get("walk_x", [220.0, 740.0])
	var target := clampf(x_art, float(lim[0]), float(lim[1]))
	var dist := absf(target - _pip_x)
	_cancel_walk()
	_seq += 1
	var seq := _seq
	if dist < float(cfg.get("greet_near", 72.0)):
		_greet(seq)
		return
	var secs: Array = cfg.get("walk_sec", [0.35, 2.8])
	var sec := clampf(dist / float(cfg.get("walk_speed", 280.0)), float(secs[0]), float(secs[1]))
	actor.still = false
	actor.set_view("side")
	actor.set_facing(target < _pip_x)
	# Reduce motion: klizi bez odskoka (petlja mirovanja stoji na prvoj pozi), kao Pip livade (Q3).
	actor.set_loop("idle" if UiPip.reduce_motion() else "hop")
	_walking = true
	walk_started.emit(target)
	var from := _pip_x
	_walk_tween = create_tween()
	_walk_tween.tween_method(_walk_step.bind(from, target), 0.0, 1.0, sec)
	await _walk_tween.finished
	if seq != _seq:
		return
	_walking = false
	walk_finished.emit()
	_greet(seq)


func _walk_step(u: float, from: float, target: float) -> void:
	_pip_x = lerpf(from, target, _walk_ease(u))
	_place_actor()


func is_walking() -> bool:
	return _walking


func pip_art_x() -> float:
	return _pip_x


## Globalni / lokalni centar Pipa (testovi dodira).
func pip_point() -> Vector2:
	var box := actor.box_px if actor != null else 400.0
	return _art_to_px(Vector2(_pip_x, _feet().y)) - Vector2(0.0, box * 0.35)


func ground_point(x_art: float) -> Vector2:
	return _art_to_px(Vector2(x_art, (float(UiShopLooks.stages().get("ground_y", 700.0)) + 1060.0) * 0.5))


func sky_point() -> Vector2:
	return _art_to_px(Vector2(160.0, 160.0))


func part_count() -> int:
	var n := 0
	for pm: PartMotion in [_sky_pm, _back_pm, _fx_pm, _fall_pm]:
		if pm.visible:
			n += pm.part_count()
	return n


func parts_still() -> bool:
	for pm: PartMotion in [_sky_pm, _back_pm, _fx_pm, _fall_pm]:
		if pm.visible and pm.part_count() > 0 and not pm.is_still():
			return false
	return true


func has_layers() -> bool:
	return _back != null and _front != null


func bubble_shown() -> bool:
	return _bubble.visible


## Zatvaranje pop-upa: Pip stane, mreže mirne, keš atlasa se smanji (LowRamMode: ništa ne ostaje).
func park() -> void:
	_cancel_walk()
	_hold_try = false
	_try_sound = false
	_seq += 1
	_bubble.visible = false
	var keep: Array[String] = []
	if LowRamMode.on():
		# Sve se pusti kad se bina sakrije: za vrijeme animacije zatvaranja bina je još na ekranu (#528).
		_release_pending = true
		if not is_visible_in_tree():
			_release_art()
	else:
		keep.append(skin_key)
	release_cache_except(keep)


## LowRamMode, bina zatvorena: pusti slike bine, atlase dijelova (mreže PartMotion i svoj atlas) i pripremu
## u toku (#528). Ranije se praznio samo rječnik, a teksture su držale mreže i _sky / _back / _front, dok
## obje bine (pop-up Looksa, Ormar) žive cijeli hub: ušteda je bila nula, a ponovno otvaranje istog skina je
## kratko držalo dva atlasa. Isti skin se na sljedećem otvaranju sprema iznova.
func _release_art() -> void:
	_release_pending = false
	_stop_prep()
	_ready_key = ""
	_ready_cache = {}
	_ready_art = {}
	_shown_key = ""
	_sky = null
	_back = null
	_front = null
	_rows = {}
	for pm: PartMotion in [_sky_pm, _back_pm, _fx_pm, _fall_pm]:
		pm.visible = false
		pm.texture = null
		pm.mesh = null
	if actor != null:
		actor.visible = false
	queue_redraw()
	_front_node.queue_redraw()


## Za testove: drži li bina ijednu sliku ili atlas dijelova.
func holds_art() -> bool:
	if _sky != null or _back != null or _front != null or not _ready_cache.is_empty() or not _ready_art.is_empty():
		return true
	for pm: PartMotion in [_sky_pm, _back_pm, _fx_pm, _fall_pm]:
		if pm.texture != null:
			return true
	return false


static func release_cache_except(keep: Array[String]) -> void:
	for key in _atlas_cache.keys():
		if not keep.has(str(key)):
			_atlas_cache.erase(key)
			_cache_order.erase(str(key))


static func cached_skins() -> Array[String]:
	return _cache_order.duplicate()


# ── Priprema (koraci) ────────────────────────────────────────────────────────


func _run_prep(key: String, token: int) -> void:
	var dir := UiShopLooks.stage_dir()
	var paths: Array[String] = []
	for layer in ["sky", "back", "front"]:
		paths.append(dir.path_join("stages/%s/%s.png" % [key, layer]))
	UiPip.request_atlas(key)
	var need_parts := not _atlas_cache.has(key)
	# Keš druge bine se može isprazniti dok ova čeka (park, LRU): uzmi ga sada (#524).
	var have: Dictionary = _atlas_cache.get(key, {})
	var part_paths: Dictionary = {}
	var want: Array[String] = []
	for p in paths:
		if ResourceLoader.exists(p):
			want.append(p)
	if need_parts:
		for layer in ["sky", "back", "fx"]:
			var rels := UiShopLooks.part_rows(key, layer)
			var full: Array[String] = []
			for rel in rels:
				var p := dir.path_join(rel)
				if ResourceLoader.exists(p):
					want.append(p)
					full.append(p)
			part_paths[layer] = full
	# Slike bine u poslu visokog prioriteta, ne u redu BackgroundLoada: tamo su čekale iza run scene
	# (prewarm huba), muzike i cvijeća ~3 s, a bina Ormara je za to vrijeme bila prazna (#517).
	var art := PriorityLoad.start(want, "look stage art")
	_art = art
	while is_inside_tree() and not art.is_done():
		await get_tree().process_frame
		if token != _token:
			return
	if not is_inside_tree():
		return
	var tex := {}
	for p in paths:
		tex[p] = await _take(p)
		if token != _token:
			return
	var cache: Dictionary = {} if need_parts else have
	if need_parts:
		for layer in ["sky", "back", "fx"]:
			var lp: Array[String] = []
			lp.assign(part_paths.get(layer, []))
			cache[layer] = await _pack_layer(key, layer, lp, token)
			if token != _token:
				return
		_atlas_cache[key] = cache
		_cache_order.erase(key)
		_cache_order.append(key)
		if LowRamMode.on():
			var only: Array[String] = [key]
			release_cache_except(only)
		else:
			while _cache_order.size() > 2:
				_atlas_cache.erase(_cache_order.pop_front())
	while is_inside_tree() and not UiPip.atlas_ready(key):
		await get_tree().process_frame
		if token != _token:
			return
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if token != _token:
		return
	_rows = {
		"sky": UiShopLooks.bake_row("stages/%s/sky.png" % key),
		"back": UiShopLooks.bake_row("stages/%s/back.png" % key),
		"front": UiShopLooks.bake_row("stages/%s/front.png" % key),
	}
	_sky = tex.get(paths[0]) as Texture2D
	_back = tex.get(paths[1]) as Texture2D
	_front = tex.get(paths[2]) as Texture2D
	_ensure_actor(key)
	await get_tree().process_frame
	if token != _token:
		return
	# Pogledi spreda (proba) i bočno (hod) unaprijed: prvi set_view ih vrati za ~1,5 ms (ne 5–9 ms).
	# Uz LowRamMode samo spreda (bočno se sagradi tek na prvi hod).
	for v in (["front"] if LowRamMode.on() else ["front", "side"]):
		actor.prebuild_view(v)
		await get_tree().process_frame
		if token != _token:
			return
	_prep_key = ""
	_ready_key = key
	_ready_cache = cache
	_ready_art = {"sky": _sky, "back": _back, "front": _front, "rows": _rows}
	if _art == art:
		_art = null
	prepared.emit(key)


## Slike dijelova jednog sloja → atlas (jednom po skinu, u koracima do STEP_BUDGET_USEC).
func _pack_layer(key: String, layer: String, paths: Array[String], token: int) -> Dictionary:
	var parts: Array = []
	var images: Array = []
	var t0 := Time.get_ticks_usec()
	var i := 0
	for p in paths:
		var tex := await _take(p)
		if token != _token:
			return {}
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		var rel := p.trim_prefix(UiShopLooks.stage_dir() + "/")
		var row := UiShopLooks.bake_row(rel)
		var id := p.get_file().get_basename()
		var part := _part_for(id, row, i)
		if part.is_empty():
			continue
		parts.append(part)
		images.append(img)
		i += 1
		if Time.get_ticks_usec() - t0 > STEP_BUDGET_USEC:
			await get_tree().process_frame
			if token != _token:
				return {}
			t0 = Time.get_ticks_usec()
	if parts.is_empty():
		return {"parts": [], "regions": [], "tex": null}
	var packed := PartMotion.pack_atlas(images)
	return {"parts": parts, "regions": packed["regions"], "tex": packed["tex"]}


## Dio u jedinicama umjetnosti s pokretom iz look_stages.json (`motion`, prvo poklapanje id-a).
func _part_for(id: String, row: Dictionary, i: int) -> Dictionary:
	if row.is_empty():
		return {}
	var m := UiShopLooks.motion_for(id)
	var pos := UiShopLooks.art_origin(row, CROP)
	var sz := UiShopLooks.art_size(row)
	var pair_id := id.trim_suffix("-o")
	var seed := float(absi(hash(pair_id)) % 1000) / 1000.0
	var secs: Array = m.get("sec", [6.0, 6.0])
	var part := {
		"id": id,
		"kind": str(m.get("kind", "drift")) if not m.is_empty() else "breathe",
		"cx": pos.x + sz.x * 0.5, "cy": pos.y + sz.y * 0.5, "w": sz.x, "h": sz.y,
		"sec": lerpf(float(secs[0]), float(secs[-1]), seed),
		"a": float(m.get("a", 1.0 if m.is_empty() else 0.0)), "b": float(m.get("b", 0.0)),
		"sway": float(m.get("sway", 1.0)), "rot": float(m.get("rot", seed * TAU if str(m.get("kind", "")) == "breathe" else 0.0)),
		# Par (obrub + zastavica) ima istu fazu i indeks: miču se kao jedno.
		"ph": seed, "i": absi(hash(pair_id)) % 97, "n": i,
	}
	return part


## Tekstura iz pozadinskog učitavanja (ili null ako je nema u paketu).
func _take(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	if _art != null:
		var got := _art.take(path) as Texture2D
		if got != null:
			return got
	while is_inside_tree() and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path) as Texture2D
	return load(path) as Texture2D


func _ensure_actor(key: String) -> void:
	if actor == null:
		actor = UiPip.new()
		actor.name = "StagePip"
		actor.view = "three_q"
		actor.follow_equipped = false
		actor.skin = key
		actor.z_index = Z_ACTOR
		add_child(actor)
		move_child(actor, _front_node.get_index())
	actor.visible = true
	actor.set_skin(key)
	_place_actor()


func _apply_ready(key: String) -> void:
	var cache: Dictionary = _ready_cache if key == _ready_key else _atlas_cache.get(key, {})
	var layers := {"sky": _sky_pm, "back": _back_pm}
	for layer in layers:
		_setup_pm(layers[layer] as PartMotion, cache.get(layer, {}) as Dictionary, false)
	var fx: Dictionary = cache.get("fx", {})
	_setup_pm(_fx_pm, _split(fx, false), false)
	_setup_pm(_fall_pm, _split(fx, true), true)
	_pip_x = float((UiShopLooks.stages().get("feet", [480.0, 880.0]) as Array)[0])
	_place_actor()
	queue_redraw()
	_front_node.queue_redraw()
	_mask.queue_redraw()


## Latice / lišće / pahulje (FALL) idu u svoju mrežu u „jedinicama pada" (vidi _setup_pm).
func _split(layer: Dictionary, fall: bool) -> Dictionary:
	var parts: Array = []
	var regions: Array = []
	var src: Array = layer.get("parts", [])
	for idx in src.size():
		var is_fall := str((src[idx] as Dictionary).get("kind", "")) == "fall"
		if is_fall == fall:
			parts.append(src[idx])
			regions.append((layer.get("regions", []) as Array)[idx])
	return {"parts": parts, "regions": regions, "tex": layer.get("tex")}


## FALL u shaderu pada kroz [-40, 760] jedinica (kartica sezone je 720 visoka). Bina je 1080: mreža pada
## je u jedinicama × fall_field (1,35), pomjerena da -40 pada na vrh bine — latica nikad nije iznad bine.
func _setup_pm(pm: PartMotion, layer: Dictionary, fall: bool) -> void:
	var parts: Array = layer.get("parts", [])
	var tex := layer.get("tex") as Texture2D
	if parts.is_empty() or tex == null:
		pm.visible = false
		return
	var k := _k
	var origin := _origin
	var use: Array = parts
	var regions: Array = layer.get("regions", [])
	if fall:
		var f := float(UiShopLooks.stages().get("fall_field", 1.35))
		k = _k * f
		# contain: -40 pada na vrh BINE (ne vrh slike, koji je iznad nje).
		origin = (Vector2(_origin.x, 0.0) if contain else _origin) + Vector2(0.0, 40.0 * f * _k)
		use = []
		for p: Dictionary in parts:
			var q := p.duplicate()
			q["cx"] = float(p["cx"]) / f
			q["cy"] = float(p["cy"]) / f - 40.0
			q["w"] = float(p["w"]) / f
			q["h"] = float(p["h"]) / f
			q["a"] = float(p.get("a", 0.0)) / f
			q["sway"] = float(p.get("sway", 0.0)) / f
			use.append(q)
	elif contain:
		# Dio koji počinje iznad vrha bine bi se crtao preko menija kategorija: ne crta se.
		var keep: Array = []
		var keep_regions: Array = []
		for idx in parts.size():
			var p: Dictionary = parts[idx]
			if origin.y + (float(p["cy"]) - float(p["h"]) * 0.5) * k >= -2.0:
				keep.append(p)
				keep_regions.append(regions[idx])
		use = keep
		regions = keep_regions
		if use.is_empty():
			pm.visible = false
			return
	pm.setup(use, tex, regions, k, origin)
	pm.visible = true
	pm.set_still(not is_visible_in_tree())


# ── Raspored ─────────────────────────────────────────────────────────────────


func _layout() -> void:
	var w := float(UiShopLooks.stages().get("art_w", 1060.0))
	var h := float(UiShopLooks.stages().get("art_h", 1080.0))
	var cx := float(UiShopLooks.stages().get("art_cx", 480.0))
	_k = maxf(size.x / w, size.y / h)
	_origin = Vector2(size.x * 0.5 - cx * _k, size.y - h * _k)
	_box = roundf(float(UiShopLooks.stages().get("pip_units", 410.0)) * _k)
	if contain:
		_contain_pip()
	_front_node.size = size
	_mask.size = size
	_bubble.size = size
	if not _ready_key.is_empty() and _ready_key == skin_key and not _ready_cache.is_empty():
		_apply_ready(_ready_key)
	queue_redraw()


## contain: glava Pipa bar CONTAIN_TOP ispod vrha bine. Prvo se cijela slika spusti (stopala najviše do
## CONTAIN_GROUND iznad dna; vrh slike ostaje iznad bine), pa se Pip smanji za ostatak.
func _contain_pip() -> void:
	var feet := _origin.y + _feet().y * _k
	var over := CONTAIN_TOP - (feet - _box)
	if over <= 0.0:
		return
	var d := clampf(over, 0.0, maxf(0.0, size.y - CONTAIN_GROUND - feet))
	_origin.y += d
	_box = minf(_box, roundf(feet + d - CONTAIN_TOP))


## Visina Pipa na bini u pikselima (testovi: contain drži glavu u bini).
func pip_box_px() -> float:
	return _box


## Vrh glave Pipa u koordinatama bine (testovi).
func pip_top_px() -> float:
	return _origin.y + _feet().y * _k - _box


func _feet() -> Vector2:
	var f: Array = UiShopLooks.stages().get("feet", [480.0, 880.0])
	return Vector2(float(f[0]), float(f[1]))


func _art_to_px(a: Vector2) -> Vector2:
	return _origin + a * _k


func _place_actor() -> void:
	if actor == null:
		return
	actor.set_box(_box)
	actor.position = _art_to_px(Vector2(_pip_x, _feet().y))
	if _bubble.visible:
		_bubble.queue_redraw()


func _hits_pip(p: Vector2) -> bool:
	var box := actor.box_px
	var feet := _art_to_px(Vector2(_pip_x, _feet().y))
	var r := Rect2(feet.x - box * PIP_HIT_W, feet.y - box * PIP_HIT_H, box * PIP_HIT_W * 2.0, box * PIP_HIT_H)
	return r.has_point(p)


# ── Pip ──────────────────────────────────────────────────────────────────────


func _idle() -> void:
	actor.still = false
	actor.set_facing(false)
	actor.set_view("three_q")
	actor.set_loop("stage_idle")


func _signature() -> void:
	_cancel_walk()
	_seq += 1
	_tap_hint_done = true
	_bubble.visible = false
	Sfx.play("pip_pop")
	pip_tapped.emit()
	actor.still = false
	actor.set_facing(false)
	actor.set_view("three_q")
	actor.loop_id = "stage_idle"
	actor.play(UiPip.signature_for_skin(skin_key))


func _greet(seq: int) -> void:
	actor.still = false
	actor.set_facing(false)
	actor.set_view("front")
	actor.play("greet")
	actor.loop_id = "idle"
	await _wait(UiPip.anim_length("greet"))
	if seq == _seq:
		_idle()


func _cancel_walk() -> void:
	if _walk_tween != null and _walk_tween.is_valid():
		_walk_tween.kill()
	_walk_tween = null
	if _walking:
		_walking = false
		if actor != null:
			_idle()


## Rampa 15 % na početku i kraju (kao Pip livade, season_field._walk_ease).
static func _walk_ease(u: float) -> float:
	var r := 0.15
	var v := 1.0 / (1.0 - r)
	if u < r:
		return v * u * u / (2.0 * r)
	if u > 1.0 - r:
		var q := 1.0 - u
		return 1.0 - v * q * q / (2.0 * r)
	return v * (u - r * 0.5)


func _wait(sec: float) -> void:
	await get_tree().create_timer(maxf(0.05, sec)).timeout


func _enter(dir: int) -> void:
	if _enter_tween != null and _enter_tween.is_valid():
		_enter_tween.kill()
	var slide := 0.0 if UiMotion.on() or dir == 0 else float(UiMotion.TAB_SLIDE_PX) * signf(float(dir))
	modulate.a = 0.0
	# Bina leži na (0, 0) u StageSlotu: baza je uvijek 0 (prekinut ulaz ne pomjera binu trajno).
	var base := 0.0
	position.x = base + slide
	_enter_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_enter_tween.tween_property(self, "modulate:a", 1.0, UiMotion.dur(UiMotion.TAB_SEC))
	if slide != 0.0:
		_enter_tween.tween_property(self, "position:x", base, UiMotion.dur(UiMotion.TAB_SEC))


func _show_bubble_later(seq: int) -> void:
	if _tap_hint_done:
		return
	await _wait(BUBBLE_DELAY)
	if seq != _seq or _tap_hint_done or not is_inside_tree():
		return
	_bubble.visible = true
	_bubble.queue_redraw()


# ── Dodir ────────────────────────────────────────────────────────────────────


func _gui_input(event: InputEvent) -> void:
	var pressed := false
	var released := false
	var at := Vector2.ZERO
	# Telefon: emulirani miš stiže uz dodir — tap ide samo kroz dodir (kao ShopCard / HubPressable).
	if event is InputEventMouse and (event as InputEventMouse).device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed = (event as InputEventMouseButton).pressed
		released = not pressed
		at = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
		released = not pressed
		at = (event as InputEventScreenTouch).position
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		var pos: Vector2 = event.position
		if _pressed and pos.distance_to(_press_at) > TAP_SLOP:
			_pressed = false
		return
	else:
		return
	if pressed:
		_pressed = true
		_press_at = at
	elif released and _pressed:
		_pressed = false
		accept_event()
		tap_at(at)


# ── Crtanje ──────────────────────────────────────────────────────────────────


func _draw() -> void:
	if _back == null:
		draw_rect(Rect2(Vector2.ZERO, size), UiShopLooks.MINT.lerp(Color.WHITE, 0.5))
		return
	_draw_layer(self, _sky, _rows.get("sky", {}))
	_draw_layer(self, _back, _rows.get("back", {}))


func _draw_front() -> void:
	_draw_layer(_front_node, _front, _rows.get("front", {}))


func _draw_layer(ci: CanvasItem, tex: Texture2D, row: Dictionary) -> void:
	if tex == null or row.is_empty():
		return
	var dest := Rect2(_art_to_px(UiShopLooks.art_origin(row, CROP)), UiShopLooks.art_size(row) * _k)
	var clip := dest.intersection(Rect2(Vector2.ZERO, size))
	if clip.size.x <= 0.0 or clip.size.y <= 0.0:
		return
	var ts := Vector2(tex.get_size())
	var src := Rect2((clip.position - dest.position) / dest.size * ts, clip.size / dest.size * ts)
	ci.draw_texture_rect_region(tex, clip, src)


## Maska u boji pop-upa: uglovi bine (radijus 64), trake lijevo / desno / ispod (dijelovi koji virnu),
## pa ink obrub 6.
func _draw_mask() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var rad := float(UiShopLooks.STAGE_RADIUS)
	var e := MASK_EXTRA
	_mask.draw_rect(Rect2(-e, -0.5, e, size.y + e), panel_fill)
	_mask.draw_rect(Rect2(size.x, -0.5, e, size.y + e), panel_fill)
	_mask.draw_rect(Rect2(0.0, size.y, size.x, e * 0.3), panel_fill)
	for c in 4:
		var corner := Vector2(0.0 if c % 3 == 0 else size.x, 0.0 if c < 2 else size.y)
		var center := Vector2(rad if corner.x == 0.0 else size.x - rad, rad if corner.y == 0.0 else size.y - rad)
		var a0 := [PI, PI * 1.5, 0.0, PI * 0.5][c] as float
		var pts := PackedVector2Array([corner])
		for s in 9:
			var a := a0 + PI * 0.5 * float(s) / 8.0
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		_mask.draw_colored_polygon(pts, panel_fill)
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_corner_radius_all(int(rad))
	sb.set_border_width_all(UiShopLooks.STAGE_BORDER)
	sb.border_color = UiShopV2.INK
	sb.anti_aliasing = true
	_mask.draw_style_box(sb, r)


## Niska bina (Ormar 16:9): oblačić desno od glave, rep ulijevo prema Pipu.
func _draw_side_bubble(head: Vector2, sz: Vector2) -> void:
	var tip := head + Vector2(actor.box_px * 0.16, actor.box_px * 0.14)
	var r := Rect2(Vector2(tip.x + 30.0, tip.y - sz.y * 0.5 - 6.0), sz)
	var cy := r.get_center().y
	_bubble.draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x + 3.0, cy - 14.0), Vector2(r.position.x + 3.0, cy + 14.0), tip]), UiShopV2.INK)
	_bubble.draw_style_box(UiShopV2.box(Color.WHITE, roundi(sz.y * 0.5), 4), r)
	_bubble.draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x + 5.0, cy - 9.0), Vector2(r.position.x + 5.0, cy + 9.0), tip + Vector2(7.0, 0.0)]), Color.WHITE)
	UiHomeV3.draw_text(_bubble, 900, BUBBLE_FONT, UiShopLooks.S_TAP_PIP, Vector2(r.position.x + 24.0, r.position.y + 17.0), UiShopV2.INK)


## „Tap Pip!" — bijeli oblačić iznad glave, ink rub, rep prema Pipu (tiho, bez zvuka).
func _draw_bubble() -> void:
	if actor == null:
		return
	var head := _art_to_px(Vector2(_pip_x, _feet().y)) - Vector2(0.0, actor.box_px * 0.86)
	var tw := UiHomeV3.text_w(900, BUBBLE_FONT, UiShopLooks.S_TAP_PIP)
	var sz := Vector2(tw + 48.0, BUBBLE_FONT + 34.0)
	var r := Rect2(head - Vector2(sz.x * 0.5, sz.y + 18.0), sz)
	if contain and r.position.y < BUBBLE_TOP_MIN:
		_draw_side_bubble(head, sz)
		return
	_bubble.draw_colored_polygon(PackedVector2Array([
		Vector2(head.x - 14.0, r.end.y - 3.0), Vector2(head.x + 14.0, r.end.y - 3.0), Vector2(head.x, head.y)]), UiShopV2.INK)
	_bubble.draw_style_box(UiShopV2.box(Color.WHITE, roundi(sz.y * 0.5), 4), r)
	_bubble.draw_colored_polygon(PackedVector2Array([
		Vector2(head.x - 9.0, r.end.y - 5.0), Vector2(head.x + 9.0, r.end.y - 5.0), Vector2(head.x, head.y - 7.0)]), Color.WHITE)
	UiHomeV3.draw_text(_bubble, 900, BUBBLE_FONT, UiShopLooks.S_TAP_PIP, Vector2(r.position.x + 24.0, r.position.y + 17.0), UiShopV2.INK)
