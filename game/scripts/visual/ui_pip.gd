extends Node2D
class_name UiPip
## Pip cutout rig (design_handoff_pip). Jedan čvor za svaku površinu: polje, kartica,
## Arena, run (odozgo), HUD, Shop, Ormar. Podaci: rig / animations / skins.json.
## Atlas se rasterizuje jednom po skinu; po frejmu samo transformacije čvorova.
## Premium skin (Sir Pip, design_handoff_muncher_premium_pip): skins.json `replace` mijenja
## dijelove po pogledu (finalne boje, bez recolora), rig čvorovi sa "skin" se grade samo za
## taj skin, `gz` je njihov z u Godotu, treći player "Skin" vrti ogrtač, `reactions` mijenja
## merge_t3 / finish, `idle_detail` pušta overlay svakih 6–10 s dok Pip miruje.

signal pip_event(event_name: String, arg: Variant)

const DATA_DIR := "res://data/pip/"
const RASTER := 2.0
const ATLAS_W := 1024
const HUD_CROP := Rect2(40, 40, 176, 176)
## Dijelovi idu od z −4 (sjena) do 11. Domaćin koji sam crta pozadinu (pregled u Shopu /
## Ormaru) diže Pipa za ovoliko, inače sjena i ogrtač Sir Pipa (z −1) padnu pod pozadinu.
const HOST_LIFT := 4
const FRAME := {
	"front": 256.0, "three_q": 256.0, "side": 256.0, "back": 256.0, "top": 150.0,
}
## Build 24 #14 (B8): pletena korpa sa sličicom izabranog sjemena — samo pogled odozgo (run) i
## spreda (mali Pip na traci). Dijete kosti `body` (ide s galopom), z relativan prema tijelu:
## odozgo iznad tijela, repa i ogrtača Sir Pipa (svi 1, korpa je kasnije u stablu), ispod glave
## (2); spreda iza tijela (0), iznad ogrtača (−1) i repa (−5). `origin` = gornji lijevi ugao
## viewBoxa SVG-a (kao `offset` dijelova riga); `seed_px` = veća stranica sličice.
const BASKET_ATTACH := {
	"top": {"tex": "res://assets/run/basket/pip_basket_top.svg", "origin": Vector2(-26, -36),
		"pos": Vector2(0, 12), "z": 1, "seed_at": Vector2(0, -1), "seed_px": 24.0},
	"front": {"tex": "res://assets/run/basket/pip_basket_front.svg", "origin": Vector2(-40, -24),
		"pos": Vector2(58, -46), "z": -1, "seed_at": Vector2(1, -21), "seed_px": 30.0},
}
## SVG korpe se uvozi sa svg/scale 2 (oštro na 2× DPI, kao atlas riga).
const BASKET_RASTER := 2.0

@export var view: String = "front"
@export var skin: String = "classic"
## Setter (FIX-TEL-2 2026-11-12): `actor.box_px = N` poslije gradnje ranije NIJE mijenjao skalu
## (samo set_box), pa je Pip u sličicama Ormara / Shopa ostajao na 190 px i ispadao iz okvira.
@export var box_px: float = 190.0:
	set(v):
		box_px = v
		if _built:
			_apply_scale()
@export var still: bool = false
@export var crop_head: bool = false
@export var follow_equipped: bool = true
## false = rig ne crta svoju sjenu (domaćin ima svoju koja ostaje na tlu dok Pip skače — traka runa).
@export var show_shadow: bool = true
## Sličica sjemena u korpi na leđima (null = bez korpe). Vidi BASKET_ATTACH, set_basket().
var basket_seed: Texture2D = null
## Čvor korpe (null kad je nema ili pogled nema mjesto za nju). Gradi se poslije svake build().
var basket_node: Node2D = null

static var _rig: Dictionary = {}
static var _anims: Dictionary = {}
static var _skins: Dictionary = {}
static var _behaviors: Dictionary = {}
static var _atlas: Dictionary = {}
## key → {"task", "raster"} (najviše jedan) i red čekanja za request_atlas.
static var _jobs: Dictionary = {}
static var _job_queue: Array[String] = []
## Biblioteka po "pogled|reduce_motion", puni se po animaciji (_ensure_anim).
static var _libs: Dictionary = {}
static var _by_view: Dictionary = {}
static var _paths: Dictionary = {}
## id animacije → true ako ključa čvor koji vrti sloj skina (ogrtač); takav base klip ima prednost.
static var _keys_skin_nodes: Dictionary = {}

var nodes: Dictionary = {}
var sprites: Dictionary = {}
var body: AnimationPlayer
var overlay: AnimationPlayer
## Treći player (samo skin sa skin_layer): petlja ogrtača, procesira se prije Body.
var skin_layer: AnimationPlayer
var loop_id: String = ""
var _base_id: String = ""
var _idle_timer: Timer
var look_target: Variant = null
var _look := Vector3.ZERO
var _face_left: bool = false
var _after_pose: String = ""
var _built: bool = false
## Rig se ne vidi: AnimationPlayeri i IdleDetail stoje (_sync_hidden).
var _paused_hidden: bool = false
## Skriven rig koji prati obučeno (Level Path, Camp, Arena… dok se ne vide): novi skin se sagradi tek kad se
## rig opet vidi. Ormar (redizajn 2027-01) oblači na svaki tap, a svaki skriven rig je ~4–6 ms gradnje.
var _skin_stale: bool = false
## Vidljiv rig čeka atlas novog skina (pravi se na niti) — prazno = ne čeka.
var _skin_waiting: String = ""
## Sagrađeni pogledi koji se sad ne vide (pogled → dijelovi, playeri, tajmer), van stabla. Polje
## mijenja „front" ↔ „side" na svakom hodu; nova gradnja je 5–9 ms (37–41 čvor), a povratak
## sagrađenog pogleda ~1,5 ms (FPS b24, greske-katalog #200).
var _kept_views: Dictionary = {}
## Build 24 · § 8.5: zvukovi iz klipa — glasnoća (dB) i koliko ih smije još (−1 = bez ograničenja).
## Polje ih postavi za interakciju (−6 dB, jedan); tap i ostalo ostaju puni.
var sfx_db: float = 0.0
var sfx_budget: int = -1
var _lib_view: String = ""
var _lib_rm: bool = false
## Skin s vlastitim čvorovima (Sir Pip) ima svoju biblioteku: AnimationMixer provjerava putanje
## SVIH animacija u biblioteci, pa bi klipovi s k_cape u zajedničkoj biblioteci bacali
## upozorenja na Classic / Blossom / Sky.
var _lib_skin: String = ""


static func reduce_motion() -> bool:
	var gs := _game_state()
	if gs != null and "reduce_motion" in gs:
		return bool(gs.reduce_motion)
	return false


static func _game_state() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null("GameState")


static func _load_json(file_name: String) -> Variant:
	var path := DATA_DIR + file_name
	if not FileAccess.file_exists(path):
		push_error("UiPip: missing %s" % path)
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func data() -> void:
	if not _rig.is_empty():
		return
	var rig_raw: Variant = _load_json("rig.json")
	_rig = rig_raw if rig_raw is Dictionary else {}
	_anims = {}
	var anim_raw: Variant = _load_json("animations.json")
	if anim_raw is Dictionary:
		for a in (anim_raw as Dictionary).get("list", []):
			if a is Dictionary:
				_anims[str(a["id"])] = a
	var skin_raw: Variant = _load_json("skins.json")
	if skin_raw is Dictionary:
		for s in (skin_raw as Dictionary).get("skins", []):
			if s is Dictionary:
				_skins[str(s["key"])] = s
	var beh_raw: Variant = _load_json("behaviors.json")
	_behaviors = beh_raw if beh_raw is Dictionary else {}


static func behaviors() -> Dictionary:
	data()
	return _behaviors


## Dužina klipa u sekundama (0 kad ga nema) — build 21 · g2: koliko Pip reaguje na tap.
static func anim_length(id: String) -> float:
	data()
	return float(_anims.get(id, {}).get("length", 0.0))


static func skin_key_from_cosmetic(cosmetic_id: String) -> String:
	data()
	if cosmetic_id.is_empty():
		return "classic"
	for k in _skins:
		if str(_skins[k].get("cosmetic_id", "")) == cosmetic_id:
			return str(k)
	return "classic"


static func skin_key_from_recolor(recolor: Dictionary) -> String:
	data()
	if recolor.is_empty():
		return "classic"
	## cosmetics.json drži kraću mapu (3 boje Blossom, 2 Sky). skins.json ima svih 7.
	## Traži se da svaki hex iz kataloga postoji u skinu; pobjeđuje najduži pogodak.
	var best := "classic"
	var best_hits := 0
	for k in _skins:
		var rec: Variant = _skins[k].get("recolor", {})
		if not (rec is Dictionary) or (rec as Dictionary).is_empty():
			continue
		var skin_map: Dictionary = rec
		var hits := 0
		var ok := true
		for hex in recolor:
			var want := str(recolor[hex]).to_upper()
			var got := str(skin_map.get(hex, ""))
			if got.is_empty():
				got = str(skin_map.get(str(hex).to_upper(), skin_map.get(str(hex).to_lower(), "")))
			if got.is_empty() or got.to_upper() != want:
				ok = false
				break
			hits += 1
		if ok and hits > best_hits:
			best = str(k)
			best_hits = hits
	return best


static func equipped_skin_key() -> String:
	data()
	return skin_key_from_cosmetic(equipped_cosmetic())


## Id opremljene kozmetike Pipa ("" = classic) iz GameState.
static func equipped_cosmetic() -> String:
	var gs := _game_state()
	if gs == null or not gs.has_method("get_equipped_cosmetic"):
		return ""
	return str(gs.call("get_equipped_cosmetic", CosmeticCatalog.SLOT_PIP_SKIN))


## Zamjena boja (case-insensitive hex) u SVG tekstu dijela — obrub, oči i crtež ostaju.
static func recolor_svg(svg: String, recolor: Dictionary) -> String:
	var out := svg
	for from_hex in recolor:
		var to_hex := str(recolor[from_hex])
		var f := str(from_hex)
		out = out.replace(f.to_upper(), to_hex).replace(f.to_lower(), to_hex)
	return out


## Build 22 P13: portret glave novog dizajna (assets/pip/hud, 88 px, uvezena tekstura — radi i
## u exportu bez rastera). Mala sličica koja se crta u _draw (Ormar: ko trči) i rezerva kad
## atlas riga ne uspije. null samo ako ni classic nema fajl.
const HUD_DIR := "res://assets/pip/hud/pip_hud_%s.svg"
static var _hud_tex: Dictionary = {}


static func hud_texture(key: String) -> Texture2D:
	if key.is_empty():
		key = "classic"
	if _hud_tex.has(key):
		return _hud_tex[key] as Texture2D
	var tex: Texture2D = null
	for k in [key, "classic"]:
		var path := HUD_DIR % k
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
			if tex != null:
				break
	_hud_tex[key] = tex
	return tex


static func pose_for_skin(key: String) -> String:
	data()
	var sk: Dictionary = _skins.get(key, _skins.get("classic", {}))
	return str(sk.get("showcase_anim", "pose_classic"))


static func signature_for_skin(key: String) -> String:
	data()
	var sk: Dictionary = _skins.get(key, _skins.get("classic", {}))
	return str(sk.get("signature_anim", "sig_classic"))


## Skin iz looka kozmetike: {"skin": key} (premium) ili {"recolor": {...}}; gola recolor
## mapa (stari pozivi) i dalje radi.
static func skin_key_from_look(look: Dictionary) -> String:
	data()
	if look.has("skin") and _skins.has(str(look["skin"])):
		return str(look["skin"])
	if look.has("recolor") and look["recolor"] is Dictionary:
		return skin_key_from_recolor(look["recolor"])
	return skin_key_from_recolor(look)


static func skin_def(key: String) -> Dictionary:
	data()
	return _skins.get(key, _skins.get("classic", {}))


## Čvor riga sa "skin" (dodatak premium skina) postoji samo u tom skinu.
static func _node_in_skin(n: Dictionary, key: String) -> bool:
	return not n.has("skin") or str(n["skin"]) == key


static func prewarm() -> void:
	data()
	for k in _skins:
		atlas_for(str(k))


func _ready() -> void:
	add_to_group("ui_pip")
	data()
	if follow_equipped:
		skin = equipped_skin_key()
	build()
	var gs := _game_state()
	if gs != null and gs.has_signal("cosmetics_changed"):
		if not gs.cosmetics_changed.is_connected(_on_cosmetics):
			gs.cosmetics_changed.connect(_on_cosmetics)


func _on_cosmetics(_slots: Array) -> void:
	if not follow_equipped:
		return
	if _built and is_inside_tree() and not is_visible_in_tree():
		_skin_stale = equipped_skin_key() != skin
		return
	_skin_stale = false
	_follow_skin(equipped_skin_key())


## Rig se opet vidi, a skin se promijenio dok je bio skriven: sagradi ga (van obavještenja o vidljivosti).
func _apply_stale_skin() -> void:
	if not _skin_stale or not is_inside_tree() or not is_visible_in_tree():
		return
	_skin_stale = false
	if follow_equipped:
		_follow_skin(equipped_skin_key())


## Vidljiv rig obuče novi skin kad mu je atlas spreman. Atlas koji fali bi se inače napravio u ovom
## frejmu (atlas_for čeka posao na niti ili radi SVG na glavnom threadu): Pip na polju ispod Ormara
## je pri prvom oblačenju skina bio 200–300 ms na laptopu (greske-katalog #503). Rig do tada nosi stari.
func _follow_skin(key: String) -> void:
	if key.is_empty():
		key = "classic"
	if not _built or not is_inside_tree() or (key == skin and _skin_waiting.is_empty()) or atlas_ready(key):
		_skin_waiting = ""
		set_skin(key)
		return
	request_atlas(key)
	var waiting := not _skin_waiting.is_empty()
	_skin_waiting = key
	if not waiting:
		_wait_skin_atlas()


func _wait_skin_atlas() -> void:
	while not _skin_waiting.is_empty():
		if not is_inside_tree():
			# Van stabla: ponovo kad uđe i vidi se (_sync_hidden → _apply_stale_skin).
			_skin_waiting = ""
			_skin_stale = true
			return
		await get_tree().process_frame
		if _skin_waiting.is_empty() or not is_inside_tree():
			continue
		if atlas_ready(_skin_waiting):
			var key := _skin_waiting
			_skin_waiting = ""
			if follow_equipped:
				set_skin(key)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_READY or what == NOTIFICATION_ENTER_TREE:
		_sync_hidden()
	elif what == NOTIFICATION_PREDELETE:
		# Pogledi van stabla nisu djeca: bez ovoga bi ostali kao siročad.
		_drop_kept_views()


## Skriven rig (Pip livade dok je polje zatvoreno, Pip skrivenog Level Patha, pregled u Ormaru…) ne
## vrti AnimationPlayere ni IdleDetail: stoje na istoj fazi i nastave kad se rig opet vidi
## (FPS b24, greske-katalog #193). Pauza ide na kraju frejma (ne usred tuđe promjene vidljivosti), a
## jednokratni klip se prije nje odradi do kraja: ne pusti se pri sljedećem prikazu, a ko čeka
## animation_finished (polje, _after_pose) dobije ga kao i ranije.
func _sync_hidden() -> void:
	if not _built or not is_inside_tree():
		return
	var hidden := not is_visible_in_tree()
	if not hidden and _skin_stale:
		call_deferred("_apply_stale_skin")
	if hidden == _paused_hidden:
		return
	_paused_hidden = hidden
	if hidden:
		call_deferred("_pause_hidden")
	else:
		_set_parts_mode(Node.PROCESS_MODE_INHERIT)


func _pause_hidden() -> void:
	if not _paused_hidden or not is_inside_tree() or is_visible_in_tree():
		return
	_finish_one_shot(body)
	_finish_one_shot(overlay)
	_set_parts_mode(Node.PROCESS_MODE_DISABLED)


func _finish_one_shot(p: AnimationPlayer) -> void:
	if p == null or not p.is_playing() or not p.has_animation(p.current_animation):
		return
	var anim := p.get_animation(p.current_animation)
	var speed := absf(p.get_playing_speed())
	if anim.loop_mode != Animation.LOOP_NONE or speed <= 0.0:
		return
	p.advance((anim.length - p.current_animation_position) / speed + 0.01)


func _set_parts_mode(mode: Node.ProcessMode) -> void:
	for p: Node in [skin_layer, body, overlay, _idle_timer]:
		if p != null and p.process_mode != mode:
			p.process_mode = mode


static func atlas_for(key: String) -> Dictionary:
	data()
	if _atlas.has(key):
		return _atlas[key]
	if _jobs.has(key):
		_finish_job(key)
		return _atlas[key]
	_job_queue.erase(key)
	_atlas[key] = _atlas_from(_raster(key))
	return _atlas[key]


## Atlas bez čekanja na glavnom threadu (perf 2026-10-10): Shop u hubu je rasterizovao 3 skina
## u jednom frejmu (~400 ms). SVG → Image ide u WorkerThreadPool, jedan posao u isto vrijeme
## (ThorVG + slab telefon); tekstura se pravi na glavnom threadu u atlas_ready / atlas_for.
static func request_atlas(key: String) -> void:
	data()
	if _atlas.has(key) or _jobs.has(key) or _job_queue.has(key):
		return
	_job_queue.append(key)
	_pump_jobs()


## true kad je atlas spreman (završen posao se ovdje preuzme); inače pokreće sljedeći u redu.
## Worker SVG raster on Android can sit forever (ThorVG / pck read off the main
## thread). After this, finish on the main thread so the run bunny is not only
## the magnet ring. A finished-but-empty atlas is rebuilt once the same way.
const ATLAS_WAIT_MSEC := 1200
static var _job_since: Dictionary = {}
static var _main_raster: Dictionary = {}
## Tasks we stopped waiting on during play. _drain_jobs still joins them so a
## late GDScript write cannot run while scripts are freed (#31).
static var _abandoned_tasks: Array[int] = []


static func atlas_has_regions(key: String) -> bool:
	if not _atlas.has(key):
		return false
	var regions: Dictionary = _atlas[key].get("regions", {})
	return not regions.is_empty()


static func atlas_ready(key: String) -> bool:
	if _atlas.has(key):
		if atlas_has_regions(key) or bool(_main_raster.get(key, false)):
			return true
		_raster_on_main(key)
		return true
	if _jobs.has(key) and WorkerThreadPool.is_task_completed(int(_jobs[key]["task"])):
		_finish_job(key)
		if not atlas_has_regions(key):
			_raster_on_main(key)
		return true
	if _jobs.has(key):
		var since := int(_job_since.get(key, 0))
		if since > 0 and Time.get_ticks_msec() - since >= ATLAS_WAIT_MSEC:
			_raster_on_main(key)
			return true
	_pump_jobs()
	return false


## Drop a stuck worker without waiting on it, then raster here. The worker may
## still write its own dictionary; nothing reads that after _jobs.erase.
static func _raster_on_main(key: String) -> void:
	data()
	_main_raster[key] = true
	_job_queue.erase(key)
	if _jobs.has(key):
		_abandoned_tasks.append(int(_jobs[key]["task"]))
		_jobs.erase(key)
	_job_since.erase(key)
	_atlas.erase(key)
	_atlas[key] = _atlas_from(_raster(key))
	_reap_abandoned()


## WorkerThreadPool drži callable posla (i u njemu sliku atlasa, 4–8 MB) dok ga niko ne sačeka — napušten
## posao bi je držao do izlaska iz igre. Dok ih ima, svaki frejm se sačeka svaki koji je završio
## (završen posao se sačeka odmah, bez blokiranja); posao koji još radi ostaje u listi za _drain_jobs.
static func _reap_abandoned() -> void:
	for task_id: int in _abandoned_tasks.duplicate():
		if WorkerThreadPool.is_task_completed(task_id):
			WorkerThreadPool.wait_for_task_completion(task_id)
			_abandoned_tasks.erase(task_id)
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null:
		return
	var hooked := loop.process_frame.is_connected(_reap_abandoned)
	if _abandoned_tasks.is_empty():
		if hooked:
			loop.process_frame.disconnect(_reap_abandoned)
	elif not hooked:
		loop.process_frame.connect(_reap_abandoned)


static func _pump_jobs() -> void:
	for k in _jobs:
		if not WorkerThreadPool.is_task_completed(int(_jobs[k]["task"])):
			return
		_finish_job(k)
		break
	if not _jobs.is_empty() or _job_queue.is_empty():
		return
	var key: String = _job_queue.pop_front()
	var job := {}
	# Visok prioritet (FPS b24, greske-katalog #147): poslovi niskog prioriteta dijele
	# max(1, 0,3 × jezgre) threadova — na 4 jezgre JEDAN — s pozadinskim učitavanjem
	# (BackgroundLoad: muzika, zvukovi, cvijeće svih sezona, stranice huba). Raster je čekao
	# iza njih duže od ATLAS_WAIT_MSEC, pa ga je atlas_ready radio na glavnom threadu: 4 frejma
	# po 265–300 ms u prvih 25 s na Homeu (Shop traži 5 skinova). I dalje jedan posao odjednom.
	job["task"] = WorkerThreadPool.add_task(func() -> void: job["raster"] = _raster(key), true, "pip atlas")
	_jobs[key] = job
	_job_since[key] = Time.get_ticks_msec()
	# GDScript u threadu dok se skripte gase pri izlasku = pad (exit 139): sačekaj posao.
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null and not loop.root.tree_exiting.is_connected(_drain_jobs):
		loop.root.tree_exiting.connect(_drain_jobs)


static func _drain_jobs() -> void:
	_job_queue.clear()
	for task_id in _abandoned_tasks:
		WorkerThreadPool.wait_for_task_completion(task_id)
	_abandoned_tasks.clear()
	for k in _jobs.keys():
		WorkerThreadPool.wait_for_task_completion(int(_jobs[k]["task"]))
	_jobs.clear()


static func _finish_job(key: String) -> void:
	var job: Dictionary = _jobs[key]
	WorkerThreadPool.wait_for_task_completion(int(job["task"]))
	_jobs.erase(key)
	_atlas[key] = _atlas_from(job["raster"])


## D4 / D2 (LowRamMode, optimizacija-memorija-start-paket § 8): osloboditi atlase svih skinova osim
## `keep`. Tekstura nestane kad je ne drži nijedan AtlasTexture (pri ulasku u run je hub već obrisan).
## Posao na niti za oslobođeni skin se napusti kao u _raster_on_main (_reap_abandoned ga sačeka čim
## završi), red se očisti. Vraća broj oslobođenih atlasa.
static func release_atlases_except(keep: Array[String]) -> int:
	var released := 0
	for key: String in _atlas.keys():
		if not keep.has(key):
			_atlas.erase(key)
			released += 1
	for key: String in _jobs.keys():
		if not keep.has(key):
			_abandoned_tasks.append(int(_jobs[key]["task"]))
			_jobs.erase(key)
	for key: String in _job_queue.duplicate():
		if not keep.has(key):
			_job_queue.erase(key)
	for d: Dictionary in [_job_since, _main_raster]:
		for key: String in d.keys():
			if not keep.has(key):
				d.erase(key)
	_reap_abandoned()
	return released


## D2: zadržati nošeni skin i skinove živih Pipova (run: igrač, traka napretka), ostale osloboditi.
static func release_unused_atlases() -> int:
	var keep: Array[String] = [equipped_skin_key()]
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null:
		for n in loop.get_nodes_in_group("ui_pip"):
			var p := n as UiPip
			if p != null and not p.is_queued_for_deletion() and not keep.has(p.skin):
				keep.append(p.skin)
	return release_atlases_except(keep)


static func _atlas_from(raster: Dictionary) -> Dictionary:
	var atlas: Image = raster["image"]
	return {"texture": ImageTexture.create_from_image(atlas), "regions": raster["regions"], "subs": {}}


## Samo Image / string operacije — sigurno van glavnog threada.
static func _raster(key: String) -> Dictionary:
	var sk: Dictionary = _skins.get(key, _skins.get("classic", {}))
	var recolor: Dictionary = sk.get("recolor", {})
	var replace: Dictionary = sk.get("replace", {})
	# I dijelovi premium skina nose classic boje krzna (#A8E6CF…) za uši / šape — recolor
	# ide na sve; boje oklopa nisu classic tokeni pa ostaju.
	var files: Dictionary = {}
	for v in _rig.get("views", {}):
		var rep: Dictionary = replace.get(v, {})
		for n in _rig["views"][v]["nodes"]:
			if not _node_in_skin(n, key):
				continue
			# Overlay drugog skina (grančica Blossoma, oblaci Skya) se nikad ne crta u ovom.
			if n.has("overlay") and not _has_overlay(sk, str(n["overlay"])):
				continue
			if rep.has(str(n["id"])):
				files[str(rep[str(n["id"])]["file"])] = true
				continue
			if n.has("sprite") and n["sprite"] is Dictionary:
				files[str(n["sprite"]["file"])] = true
			if n.has("frames"):
				for f in n["frames"]:
					files[str(n["frames"][f]["file"])] = true
	for f in _rig.get("fx_frames", {}):
		var fx: Dictionary = _rig["fx_frames"][f]
		if _node_in_skin(fx, key):
			files[str(fx["file"])] = true
	var imgs: Dictionary = {}
	for f in files:
		var svg := SvgSource.read(str(f))
		if svg.is_empty():
			continue
		var img := Image.new()
		if img.load_svg_from_string(recolor_svg(svg, recolor), RASTER) == OK and not img.is_empty():
			imgs[f] = img
	var order: Array = imgs.keys()
	order.sort_custom(func(a, b): return imgs[a].get_height() > imgs[b].get_height())
	# Build 24: dio ide u prvi red u koji stane (FFDH), ne samo u zadnji — Frost (1060 px) i
	# Gardener (1096 px) tako ostaju 1024 × 1024 umjesto 1024 × 2048 (kozmetika-2.md § 6).
	var shelves: Array = []
	var y := 0
	var regions: Dictionary = {}
	for f in order:
		var im: Image = imgs[f]
		var shelf: Array = []
		for sh: Array in shelves:
			if int(sh[2]) + im.get_width() + 2 <= ATLAS_W and im.get_height() + 2 <= int(sh[1]):
				shelf = sh
				break
		if shelf.is_empty():
			shelf = [y, im.get_height() + 2, 0]
			shelves.append(shelf)
			y += im.get_height() + 2
		regions[f] = Rect2(int(shelf[2]), int(shelf[0]), im.get_width(), im.get_height())
		shelf[2] = int(shelf[2]) + im.get_width() + 2
	var h := nearest_po2(maxi(1, y))
	var atlas := Image.create(ATLAS_W, h, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	for f in regions:
		atlas.blit_rect(imgs[f], Rect2i(Vector2i.ZERO, imgs[f].get_size()), Vector2i(regions[f].position))
	return {"image": atlas, "regions": regions}


## Rig z slaže dijelove unutar lika (±50). Godot ga zbraja na z hosta (polje 20),
## pa FX na 40 izađe iznad korpe i Ormara (z 45) — „zzz" preko inventara.
## Redoslijed ostaje, raspon stane ispod sheeta: emote 11 → efektivno 31.
static func _part_z(rig_z: int) -> int:
	if rig_z >= 42:
		return 11
	if rig_z >= 40:
		return 10
	if rig_z >= 20:
		return 9
	if rig_z <= -50:
		return -4
	if rig_z <= -40:
		return -3
	if rig_z <= -20:
		return -2
	return rig_z


static func _has_overlay(sk: Dictionary, overlay_id: String) -> bool:
	for o in sk.get("overlays", []):
		if str(o.get("id", "")) == overlay_id:
			return true
	return false


static func sub(key: String, sprite: Dictionary) -> AtlasTexture:
	var a := atlas_for(key)
	var f := str(sprite.get("file", ""))
	if a["subs"].has(f):
		return a["subs"][f]
	var t := AtlasTexture.new()
	t.atlas = a["texture"]
	t.region = a["regions"].get(f, Rect2())
	a["subs"][f] = t
	return t


## Nova gradnja trenutnog pogleda. Čuvani pogledi se brišu: build() se zove kad se promijeni
## skin, Reduce motion ili prvi put.
func build() -> void:
	_drop_kept_views()
	_build_view()


func _build_view() -> void:
	data()
	while get_child_count() > 0:
		var c := get_child(0)
		remove_child(c)
		c.free()
	# Novi rječnici (ne clear): čuvan pogled (_kept_views) drži svoje.
	nodes = {}
	sprites = {}
	basket_node = null
	body = null
	overlay = null
	skin_layer = null
	_idle_timer = null
	var views: Dictionary = _rig.get("views", {})
	if not views.has(view):
		push_error("UiPip: unknown view %s" % view)
		return
	var v: Dictionary = views[view]
	_apply_scale()
	var sk: Dictionary = _skins.get(skin, _skins.get("classic", {}))
	var rep: Dictionary = sk.get("replace", {}).get(view, {})
	var gz: Dictionary = sk.get("gz", {}).get(view, {})
	for n in v.get("nodes", []):
		if not _node_in_skin(n, skin):
			continue
		var nd := Node2D.new()
		nd.name = str(n["id"])
		nd.position = Vector2(float(n["pos"][0]), float(n["pos"][1]))
		nd.rotation_degrees = float(n["rot_deg"])
		nd.scale = Vector2(float(n["scale"][0]), float(n["scale"][1]))
		# Paket ima i z 0,5 / 2,5 i ogrtač ispod sjene (−6): skin daje cijeli z za Godot.
		nd.z_index = int(gz[nd.name]) if gz.has(nd.name) else _part_z(int(floorf(float(n["z"]))))
		nd.z_as_relative = true
		nd.visible = bool(n.get("visible", true))
		if not show_shadow and nd.name == "shadow":
			nd.visible = false
		nd.set_meta("rest", [nd.position, nd.rotation_degrees, nd.scale])
		nd.set_meta("rig_z", float(n["z"]))
		var parent_id: Variant = n.get("parent", null)
		var parent: Node = self if parent_id == null else nodes[str(parent_id)]
		parent.add_child(nd)
		if n.has("skin"):
			_insert_by_rig_z(parent, nd)
		nodes[nd.name] = nd
		var is_overlay: bool = bool(n.has("overlay"))
		var show_overlay: bool = (not is_overlay) or _has_overlay(sk, str(n["overlay"]))
		var spr_data: Variant = null
		if n.has("frames"):
			spr_data = n["frames"][str(n["default_frame"])]
		elif rep.has(nd.name):
			spr_data = rep[nd.name]
		elif n.get("sprite") is Dictionary:
			spr_data = n["sprite"]
		var is_fx := str(n.get("sprite", "")) == "fx"
		if (spr_data != null and show_overlay) or is_fx:
			var s := Sprite2D.new()
			s.centered = false
			if spr_data != null and show_overlay:
				s.texture = sub(skin, spr_data)
				var off: Array = spr_data["offset"]
				s.offset = Vector2(float(off[0]), float(off[1])) * RASTER
			s.scale = Vector2.ONE / RASTER
			nd.add_child(s)
			sprites[nd.name] = s
			# Početni okvir: povratak čuvanog pogleda (_reset_parts) vraća ga poslije set_frame.
			s.set_meta("tex0", s.texture)
			s.set_meta("off0", s.offset)
		if is_overlay and not show_overlay:
			nd.visible = false
		nd.set_meta("vis0", nd.visible)
		nd.set_meta("rot0", nd.rotation)
	_lib_view = view
	_lib_rm = reduce_motion()
	_lib_skin = skin if _skin_has_nodes(skin) else ""
	var lib := library(_lib_view, _lib_rm, _lib_skin)
	# Sloj skina prije Body: kad base klip sam ključa ogrtač, njegova vrijednost pobjeđuje.
	if not _skin_loop_id(sk).is_empty():
		skin_layer = AnimationPlayer.new()
		skin_layer.name = "Skin"
		add_child(skin_layer)
		skin_layer.add_animation_library("", lib)
	body = AnimationPlayer.new()
	body.name = "Body"
	add_child(body)
	overlay = AnimationPlayer.new()
	overlay.name = "Overlay"
	add_child(overlay)
	body.add_animation_library("", lib)
	overlay.add_animation_library("", lib)
	# FIX-TEL-6b: koji god put pokrene petlju mirovanja (play, povratak iz reakcije, nova
	# skin / pogled), s Reduce motion ona stoji na prvoj pozi.
	body.animation_started.connect(_on_body_started)
	if not body.animation_finished.is_connected(_on_body_done):
		body.animation_finished.connect(_on_body_done)
	if sk.get("idle_detail") is Dictionary:
		_idle_timer = Timer.new()
		_idle_timer.name = "IdleDetail"
		_idle_timer.one_shot = true
		add_child(_idle_timer)
		_idle_timer.timeout.connect(_on_idle_detail)
		_idle_timer.start(float(sk["idle_detail"].get("first_s", 2.5)))
	set_process(false)
	_built = true
	_sync_skin_layer()
	_attach_basket()
	_sync_hidden()
	if _paused_hidden:
		_set_parts_mode(Node.PROCESS_MODE_DISABLED)


## Dodatak skina ide prije braće s istim Godot z i većim z iz paketa (Godot pri istom z
## crta po redu u stablu; paket ima i z 0,5 između dva cijela).
static func _insert_by_rig_z(parent: Node, nd: Node2D) -> void:
	var z := float(nd.get_meta("rig_z"))
	for c in parent.get_children():
		var sib := c as Node2D
		if sib == null or sib == nd or not sib.has_meta("rig_z"):
			continue
		if sib.z_index == nd.z_index and float(sib.get_meta("rig_z")) > z:
			parent.move_child(nd, sib.get_index())
			return


func _skin_loop_id(sk: Dictionary) -> String:
	var loops: Variant = sk.get("skin_layer", {}).get("loops", {})
	if not (loops is Dictionary):
		return ""
	return str((loops as Dictionary).get(view, (loops as Dictionary).get("default", "")))


## true ako animacija ključa neki čvor koji ključa i petlja sloja skina (npr. k_cape).
func _anim_keys_skin(id: String) -> bool:
	if id.is_empty() or not _anims.has(id):
		return false
	var loop := _skin_loop_id(skin_def(skin))
	if loop.is_empty() or not _anims.has(loop):
		return false
	var cache_key := id + "|" + loop
	if _keys_skin_nodes.has(cache_key):
		return _keys_skin_nodes[cache_key]
	var skin_nodes := {}
	for tr in _anims[loop].get("tracks", []):
		skin_nodes[str(tr["node"])] = true
	var hit := false
	for tr in _anims[id].get("tracks", []):
		if skin_nodes.has(str(tr["node"])):
			hit = true
			break
	_keys_skin_nodes[cache_key] = hit
	return hit


## Petlja ogrtača svira dok Pip nije u mirnoj pozi (Shop lista), nema reduce motion i base
## klip ne ključa ogrtač sam (poza, potpis, T3, cilj) — kao sloj „Skin" u paketu.
func _sync_skin_layer() -> void:
	if skin_layer == null:
		return
	var loop := _skin_loop_id(skin_def(skin))
	if loop.is_empty() or still or reduce_motion() or _anim_keys_skin(_base_id):
		if skin_layer.is_playing():
			skin_layer.pause()
		return
	if str(skin_layer.current_animation) != loop:
		_ensure_anim(loop)
		skin_layer.play(loop)
	elif not skin_layer.is_playing():
		skin_layer.play()


## Idle detalj skina (kaciga sklizne): overlay jednom u 6–10 s dok Pip miruje.
func _on_idle_detail() -> void:
	if _idle_timer == null:
		return
	var idd: Dictionary = skin_def(skin).get("idle_detail", {})
	var gap: Array = idd.get("gap_s", [6, 10])
	_idle_timer.start(randf_range(float(gap[0]), float(gap[1])))
	if still or reduce_motion() or body == null or not is_visible_in_tree():
		return
	if overlay != null and overlay.is_playing():
		return
	if not (idd.get("on", []) as Array).has(str(body.current_animation)):
		return
	play(str(idd.get("anim", "")))


func _apply_scale() -> void:
	var frame_px := float(FRAME.get(view, 256.0))
	var k: float
	if crop_head and view != "top":
		k = box_px / HUD_CROP.size.x
	else:
		k = box_px / frame_px
	scale = Vector2(-k if _face_left else k, k)


func set_box(px: float) -> void:
	box_px = px
	_apply_scale()


func set_facing(left: bool) -> void:
	if _face_left == left:
		return
	_face_left = left
	_apply_scale()


func set_view(v: String) -> void:
	if v == view and _built:
		return
	var cur: String = str(body.current_animation) if body != null else ""
	if _built:
		_swap_view(v)
	else:
		view = v
		build()
	if not cur.is_empty():
		play(cur)
	elif not loop_id.is_empty():
		play(loop_id)


## Sagradi pogled `v` unaprijed i čuva ga van stabla, kao da je rig već bio u njemu: prvi
## set_view(v) ga onda vrati (~1,5 ms) umjesto da gradi (5–9 ms). Prikazani pogled ostaje, ali se
## vrati na stanje gradnje i klip krene ispočetka (kao poslije set_view), pa zovi dok je rig skriven
## ili miruje. false = ništa nije rađeno (rig nije sagrađen, `v` je prikazan ili već čuvan).
func prebuild_view(v: String) -> bool:
	if not _built or v == view or not (_rig.get("views", {}) as Dictionary).has(v):
		return false
	if _kept_fits(_kept_views.get(v, {})):
		return false
	var cur: String = str(body.current_animation) if body != null else ""
	var shown := view
	_swap_view(v)
	_swap_view(shown)
	if not cur.is_empty():
		play(cur)
	elif not loop_id.is_empty():
		play(loop_id)
	return true


func set_skin(key: String) -> void:
	if key.is_empty():
		key = "classic"
	if key == skin and _built:
		return
	skin = key
	var cur: String = str(body.current_animation) if body != null else ""
	build()
	if not cur.is_empty():
		play(cur)
	elif not loop_id.is_empty():
		play(loop_id)


## Trenutni pogled ide van stabla (čuva se), a traženi se vrati ako je sagrađen za isti skin,
## Reduce motion, sjenu i atlas — inače se gradi. Vraćen pogled je kao tek sagrađen: dijelovi u
## mirovanju, početni okviri, playeri zaustavljeni, IdleDetail od početka.
func _swap_view(v: String) -> void:
	var old := _take_view()
	var kept: Dictionary = _kept_views.get(v, {})
	_kept_views.erase(v)
	view = v
	if _kept_fits(kept):
		_put_view(kept)
	else:
		_free_view(kept)
		_build_view()
	_kept_views[str(old["view"])] = old


func _take_view() -> Dictionary:
	# Korpa (#14) ne ide u čuvan pogled: _put_view / _build_view je kače iznova.
	if basket_node != null and is_instance_valid(basket_node):
		basket_node.get_parent().remove_child(basket_node)
		basket_node.queue_free()
	basket_node = null
	for p: AnimationPlayer in [skin_layer, body, overlay]:
		if p != null:
			p.stop(true)
	var kids: Array[Node] = []
	for c in get_children():
		kids.append(c)
	for c in kids:
		remove_child(c)
	return {
		"view": view, "kids": kids, "nodes": nodes, "sprites": sprites, "body": body,
		"overlay": overlay, "skin_layer": skin_layer, "idle": _idle_timer, "skin": skin,
		"rm": _lib_rm, "lib_skin": _lib_skin, "shadow": show_shadow, "atlas": _atlas.get(skin),
	}


func _kept_fits(k: Dictionary) -> bool:
	return (not k.is_empty() and str(k["skin"]) == skin and bool(k["rm"]) == reduce_motion()
		and bool(k["shadow"]) == show_shadow and is_same(k["atlas"], _atlas.get(skin)))


func _put_view(k: Dictionary) -> void:
	nodes = k["nodes"]
	sprites = k["sprites"]
	body = k["body"]
	overlay = k["overlay"]
	skin_layer = k["skin_layer"]
	_idle_timer = k["idle"]
	_lib_view = view
	_lib_rm = bool(k["rm"])
	_lib_skin = str(k["lib_skin"])
	_apply_scale()
	_reset_parts()
	for c: Node in k["kids"]:
		add_child(c)
	for p: AnimationPlayer in [skin_layer, body, overlay]:
		if p != null:
			p.speed_scale = 1.0
	if _idle_timer != null:
		_idle_timer.start(float(skin_def(skin).get("idle_detail", {}).get("first_s", 2.5)))
	set_process(false)
	_sync_skin_layer()
	_attach_basket()
	_sync_hidden()
	_set_parts_mode(Node.PROCESS_MODE_DISABLED if _paused_hidden else Node.PROCESS_MODE_INHERIT)


## Sve što klipovi i polje mijenjaju na dijelovima (položaj, ugao, skala, vidljivost, prozirnost,
## okvir) nazad na stanje iz gradnje.
func _reset_parts() -> void:
	for id in nodes:
		var nd := nodes[id] as Node2D
		var rest: Array = nd.get_meta("rest")
		nd.position = rest[0]
		# Radijani iz gradnje: rotation_degrees iz „rest" vraćen nazad nije bit-isti.
		nd.rotation = float(nd.get_meta("rot0", deg_to_rad(float(rest[1]))))
		nd.scale = rest[2]
		nd.visible = bool(nd.get_meta("vis0", true))
		nd.modulate = Color.WHITE
	for id in sprites:
		var s := sprites[id] as Sprite2D
		s.texture = s.get_meta("tex0", null) as Texture2D
		s.offset = s.get_meta("off0", Vector2.ZERO)


func _free_view(k: Dictionary) -> void:
	for c: Node in k.get("kids", []):
		if is_instance_valid(c):
			c.free()


func _drop_kept_views() -> void:
	for v in _kept_views:
		_free_view(_kept_views[v])
	_kept_views.clear()


## B8: korpa na leđima sa sličicom sjemena (null = skini). Preživi promjenu skina i pogleda.
func set_basket(seed_tex: Texture2D) -> void:
	basket_seed = seed_tex
	if _built:
		_attach_basket()


func has_basket() -> bool:
	return basket_node != null and is_instance_valid(basket_node) and basket_node.visible


func _attach_basket() -> void:
	if basket_node != null and is_instance_valid(basket_node):
		basket_node.get_parent().remove_child(basket_node)
		basket_node.queue_free()
	basket_node = null
	if basket_seed == null or crop_head or not BASKET_ATTACH.has(view):
		return
	var host := nodes.get("body") as Node2D
	var a: Dictionary = BASKET_ATTACH[view]
	var tex: Texture2D = load(str(a["tex"])) as Texture2D if ResourceLoader.exists(str(a["tex"])) else null
	if host == null or tex == null:
		return
	var b := Node2D.new()
	b.name = "Basket"
	b.position = a["pos"]
	b.z_index = int(a["z"])
	b.z_as_relative = true
	var art := Sprite2D.new()
	art.name = "Art"
	art.texture = tex
	art.centered = false
	art.offset = (a["origin"] as Vector2) * BASKET_RASTER
	art.scale = Vector2.ONE / BASKET_RASTER
	b.add_child(art)
	var seed_spr := Sprite2D.new()
	seed_spr.name = "Seed"
	seed_spr.texture = basket_seed
	var side := maxf(1.0, float(maxi(basket_seed.get_width(), basket_seed.get_height())))
	seed_spr.scale = Vector2.ONE * (float(a["seed_px"]) / side)
	seed_spr.position = a["seed_at"]
	b.add_child(seed_spr)
	host.add_child(b)
	basket_node = b


func place_feet_in(host: Control) -> void:
	if crop_head:
		var k := box_px / HUD_CROP.size.x
		position = Vector2((128.0 - HUD_CROP.position.x) * k, (240.0 - HUD_CROP.position.y) * k)
	else:
		position = Vector2(host.size.x * 0.5, host.size.y)


func set_frame(id: String, frame: String) -> void:
	if not sprites.has(id):
		return
	var src: Dictionary = {}
	for n in _rig["views"][view]["nodes"]:
		if str(n["id"]) != id:
			continue
		if n.has("frames") and n["frames"].has(frame):
			src = n["frames"][frame]
		else:
			src = _rig.get("fx_frames", {}).get(frame, {})
		break
	if src.is_empty():
		return
	var s: Sprite2D = sprites[id]
	s.texture = sub(skin, src)
	var off: Array = src["offset"]
	s.offset = Vector2(float(off[0]), float(off[1])) * RASTER


func emit_event(event_name: String, arg: Variant) -> void:
	# Zvučni događaji iz animations.json (sfx:land, pop, sneeze, bonk, thump, cough, blow) →
	# pip_* u katalogu; samo Pip koji se vidi i živi (ne poza u Shop listi).
	if event_name.begins_with("sfx:") and not still and is_visible_in_tree() and sfx_budget != 0:
		Sfx.play("pip_" + event_name.substr(4), -1, 1.0, sfx_db)
		if sfx_budget > 0:
			sfx_budget -= 1
	pip_event.emit(event_name, arg)


static func _skin_has_nodes(key: String) -> bool:
	for v in _rig.get("views", {}):
		for n in _rig["views"][v]["nodes"]:
			if str(n.get("skin", "")) == key:
				return true
	return false


func library(v: String, rm: bool, skin_key: String = "") -> AnimationLibrary:
	var key := "%s|%s|%s" % [v, str(rm), skin_key]
	if _libs.has(key):
		return _libs[key]
	var lib := AnimationLibrary.new()
	_libs[key] = lib
	return lib


## Animacija se pretvara iz JSON-a tek kad se prvi put pusti (perf 2026-10-10): cijela
## biblioteka (75 animacija) je ~45 ms po pogledu, a plaćao ju je prvi Pip u Shopu, Ormaru i runu.
func _ensure_anim(id: String) -> void:
	if body == null or not _anims.has(id):
		return
	var lib := library(_lib_view, _lib_rm, _lib_skin)
	if not lib.has_animation(id):
		lib.add_animation(id, _to_animation(_anims[id], _lib_view, _lib_rm))


func _view_nodes(v: String) -> Dictionary:
	if _by_view.has(v):
		return _by_view[v]
	var out: Dictionary = {}
	for n in _rig["views"][v]["nodes"]:
		out[str(n["id"])] = n
	_by_view[v] = out
	return out


func _node_path(v: String, id: String) -> NodePath:
	var pkey := v + "|" + id
	if _paths.has(pkey):
		return _paths[pkey]
	var by_id := _view_nodes(v)
	var chain: PackedStringArray = PackedStringArray()
	var cur := id
	var guard := 0
	while not cur.is_empty() and guard < 16:
		chain.insert(0, cur)
		var n: Dictionary = by_id.get(cur, {})
		var p: Variant = n.get("parent", null)
		cur = "" if p == null else str(p)
		guard += 1
	_paths[pkey] = NodePath("/".join(chain))
	return _paths[pkey]


func _rest_of(n: Dictionary) -> Array:
	return [
		Vector2(float(n["pos"][0]), float(n["pos"][1])),
		float(n["rot_deg"]),
		Vector2(float(n["scale"][0]), float(n["scale"][1])),
	]


func _to_animation(a: Dictionary, v: String, rm: bool) -> Animation:
	var an := Animation.new()
	an.length = maxf(0.01, float(a.get("length", 0.01)))
	an.loop_mode = Animation.LOOP_LINEAR if bool(a.get("loop", false)) else Animation.LOOP_NONE
	var r: Dictionary = a.get("reduce_motion", {})
	var mode := str(r.get("type", "damp")) if rm else ""
	var k := float(r.get("k", 0.3))
	var keep: Array = r.get("keep", [])
	var by_id := _view_nodes(v)
	for tr in a.get("tracks", []):
		var id := str(tr["node"])
		if not by_id.has(id):
			continue
		var prop := str(tr["prop"])
		var is_fx := id.begins_with("fx_") or id.begins_with("prop") or id == "emote"
		if rm and is_fx and not bool(r.get("fx", false)):
			continue
		if mode == "expr" and prop != "frame":
			continue
		var kk := 1.0 if keep.has(id) or mode != "damp" else k
		var rest: Array = _rest_of(by_id[id])
		if prop == "frame":
			var t := an.add_track(Animation.TYPE_METHOD)
			an.track_set_path(t, NodePath("."))
			for key in tr["keys"]:
				an.track_insert_key(t, float(key[0]), {"method": "set_frame", "args": [id, str(key[1])]})
			continue
		var t2 := an.add_track(Animation.TYPE_VALUE)
		an.track_set_path(t2, NodePath(str(_node_path(v, id)) + ":" + prop))
		var discrete := prop == "visible"
		an.value_track_set_update_mode(
			t2, Animation.UPDATE_DISCRETE if discrete else Animation.UPDATE_CONTINUOUS
		)
		for key in tr["keys"]:
			_insert_key(an, t2, prop, key, rest, kk)
	if mode != "expr":
		for ev in a.get("events", []):
			var te := an.add_track(Animation.TYPE_METHOD)
			an.track_set_path(te, NodePath("."))
			an.track_insert_key(
				te, float(ev["t"]), {"method": "emit_event", "args": [str(ev["name"]), ev.get("arg", "")]}
			)
	return an


func _insert_key(an: Animation, t2: int, prop: String, key: Array, rest: Array, kk: float) -> void:
	var tt := float(key[0])
	var val: Variant
	var trans := 1.0
	match prop:
		"position":
			val = rest[0] + Vector2(float(key[1]), float(key[2])) * kk
			trans = float(key[3]) if key.size() > 3 else -2.0
		"scale":
			val = rest[2] * (Vector2.ONE + (Vector2(float(key[1]), float(key[2])) - Vector2.ONE) * kk)
			trans = float(key[3]) if key.size() > 3 else -2.0
		"rotation_degrees":
			val = rest[1] + float(key[1]) * kk
			trans = float(key[2]) if key.size() > 2 else -2.0
		"modulate:a":
			val = float(key[1])
			trans = float(key[2]) if key.size() > 2 else -2.0
		"visible":
			val = float(key[1]) > 0.5
		_:
			return
	an.track_insert_key(t2, tt, val, trans)


## Skin može zamijeniti klip svojim (Sir Pip: merge_t3 → t3_knight, finish → goal_knight).
func _react(id: String) -> String:
	var reactions: Variant = skin_def(skin).get("reactions", {})
	if reactions is Dictionary and (reactions as Dictionary).has(id):
		var alt := str(reactions[id])
		if _anims.has(alt):
			return alt
	return id


func play(id: String) -> void:
	id = _react(id)
	if not _anims.has(id) or body == null:
		return
	var a: Dictionary = _anims[id]
	var rm := reduce_motion()
	if rm and str(a.get("reduce_motion", {}).get("type", "")) == "skip":
		return
	_ensure_anim(id)
	if str(a.get("layer", "base")) == "overlay":
		overlay.stop()
		overlay.play(id)
	else:
		if bool(a.get("loop", false)):
			loop_id = id
		_base_id = id
		body.play(id)
		if rm and str(a.get("reduce_motion", {}).get("type", "")) == "end":
			body.seek(float(a["length"]), true)
		# FIX-TEL-6b: Reduce motion — petlje mirovanja (u animations.json reduce_motion „expr":
		# idle, card_idle, arena_idle, sleep…) stoje na prvoj pozi; ranije su lice i uši i dalje
		# radili u krug. Trčanje i skok (damp) i reakcije ostaju — to je igra, ne ukras.
		if rm and _is_still_loop(id):
			body.seek(0.0, true)
			body.pause()
	if still:
		body.pause()
	_sync_skin_layer()
	if _paused_hidden:
		# Klip pušten skrivenom rigu: odradi se do kraja na kraju frejma (kao da je svirao skriven).
		call_deferred("_pause_hidden")


func _on_body_started(anim_name: StringName) -> void:
	if reduce_motion() and _is_still_loop(str(anim_name)):
		# Deferred: pauza iz samog signala AnimationPlayer poslije prepiše (play još traje).
		call_deferred("_hold_still_loop")


## Settings → Reduce motion promijenjen: petlja mirovanja stane ili nastavi odmah.
func on_reduce_motion_changed() -> void:
	if body == null:
		return
	if reduce_motion():
		_hold_still_loop()
	elif not still and not body.is_playing() and _is_still_loop(str(body.assigned_animation)):
		# Pauziran AnimationPlayer vraća prazan current_animation — zato assigned_animation.
		body.play(str(body.assigned_animation))


func _hold_still_loop() -> void:
	if body == null or not reduce_motion() or not _is_still_loop(str(body.assigned_animation)):
		return
	body.seek(0.0, true)
	body.pause()


func _is_still_loop(id: String) -> bool:
	var a: Dictionary = _anims.get(id, {})
	return bool(a.get("loop", false)) and str(a.get("reduce_motion", {}).get("type", "")) == "expr"


func set_loop(id: String) -> void:
	loop_id = id
	play(id)


func pose(id: String) -> void:
	if not _anims.has(id) or body == null:
		return
	still = true
	_ensure_anim(id)
	_base_id = id
	body.play(id)
	body.seek(float(_anims[id]["length"]), true)
	body.pause()
	_sync_skin_layer()


func play_then_pose(id: String, pose_id: String) -> void:
	_after_pose = pose_id
	still = false
	play(id)


func is_playing(id: String = "") -> bool:
	if body == null:
		return false
	if id.is_empty():
		return body.is_playing() or (overlay != null and overlay.is_playing())
	return body.current_animation == id or (overlay != null and overlay.current_animation == id)


func _on_body_done(id: StringName) -> void:
	if not _after_pose.is_empty():
		var p := _after_pose
		_after_pose = ""
		pose(p)
		return
	if bool(_anims.get(str(id), {}).get("hold_last", false)):
		return
	if not loop_id.is_empty() and not still:
		_ensure_anim(loop_id)
		_base_id = loop_id
		body.play(loop_id)
		if reduce_motion() and _is_still_loop(loop_id):
			body.seek(0.0, true)
			body.pause()
		_sync_skin_layer()


func set_scroll_speed(px_s: float) -> void:
	if body != null:
		body.speed_scale = px_s / 400.0
	if skin_layer != null:
		skin_layer.speed_scale = px_s / 400.0


func look_at_point(p: Variant) -> void:
	look_target = p
	set_process(true)


func _process(delta: float) -> void:
	var want := Vector3.ZERO
	if look_target is Vector2 and nodes.has("head"):
		var d: Vector2 = nodes["head"].to_local(look_target)
		want = Vector3(clampf(d.x * 0.05, -7.0, 7.0), clampf(d.x * 0.03, -3.5, 3.5), clampf(d.y * 0.03, -3.0, 3.0))
	_look = _look.lerp(want, minf(1.0, delta * 9.0))
	if nodes.has("head"):
		nodes["head"].rotation_degrees = float(nodes["head"].get_meta("rest")[1]) + _look.x
	for e in ["eye_L", "eye_R"]:
		if nodes.has(e):
			nodes[e].position = nodes[e].get_meta("rest")[0] + Vector2(_look.y, _look.z)
	if look_target == null and _look.length() < 0.01:
		set_process(false)
