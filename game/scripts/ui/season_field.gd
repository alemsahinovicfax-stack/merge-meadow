class_name SeasonField
extends Control

## Home field meadow — v2: livada je CIJELA stranica (1080 x 1633), bez okvira.
## 13 mjesta iz MEADOW_SPOTS (4 dubine, crtaju se nazad → naprijed), Pip FSM u
## pojasu ispred svih cvjetova. Broj izraslih javlja se overlayu signalom.
## Home v3: dok traje prelaz (apply_reveal u < 1) livada ne crta svoje trake —
## kartica JESTE livada — a cvijece i napomena ulaze po svojim prozorima. Pip
## ceka predaju (hold_pip / release_pip): hoda tek kad je prelaz gotov.
## Season Kit (design_handoff_seasons): sezona s kitom crta recept (SeasonBackdrop)
## umjesto traka, 13 mjesta iz kita, ambijent (≤ 24 čestice, samo u = 1) i Pipove
## poze. Mjesto, cvijeće i ambijent žive u rectu livade: u prelazu je to rect kartice
## (apply_reveal(u, rect)), pa cvijeće stoji na svojoj pruzi — na u = 1 rect = stranica.
## Faza 2: njihanje cvijeća ±3° (jedna petlja ovdje, samo na u = 1; Reduce motion je gasi),
## Pip spava → ambijent 0,35; Pip njuši → čestice oblika prvog sloja ambijenta.
## Na polju su najviše 2 stalne petlje: ambijent + njihanje.

const FLOWER_SCRIPT := preload("res://scripts/ui/season_field_flower.gd")
const SOIL_DARK_FILL := Color(0.0, 0.0, 0.039, 0.28)
const SOIL_DARK_EDGE := Color(0.627, 0.659, 0.941, 0.30)
const FLOWER_SHADOW_DARK := Color(0.0, 0.0, 0.039, 0.32)
## Razmak rasta između mjesta kad ih izraste više odjednom (poslije runa).
const GROW_STAGGER := 0.08
const PIP_MIN_MOVE := 80.0
const PIP_WALK_SPEED := 95.0
const PIP_WALK_MIN := 2.2
const PIP_WALK_MAX := 5.5
const PIP_SNIFF_NEAR := 72.0
## FIX-TEL-9c: nasumično njuškanje ide do cvijeta po x i y (i u zadnji red) — duži put.
const PIP_SNIFF_SPEED := 150.0
const PIP_SNIFF_WALK_MAX := 4.5
## FIX-TEL-9c: tap na cvijet → Pip hoda do njega po x i y, kroz prolaze između redova, s
## perspektivom (manji prema nazad). Brzine su „u svijetu": na ekranu × skala dubine.
const PIP_VISIT_SPEED := 280.0
const PIP_VISIT_MIN := 0.35
const PIP_VISIT_MAX := 2.8
## Skala Pipa po dubini nikad ispod ovoga (zaštita za neobičan raspored kita).
const PIP_MIN_SCALE := 0.45
## Pip ispred svih cvjetova (pojas) — kao do sada, iznad ambijenta (z 10).
const PIP_Z_FRONT := 20
## Pola Pipovog tijela i vidljiva polovina cvijeta (dio stranice kutije) — razmak i prolazi.
const PIP_BODY_HALF := 0.24
const FLOWER_BODY_HALF := 0.40
## Stopala do cvijeta: malo ispred njegove baze (px × skala) — Pip se crta ispred tog cvijeta.
const SLOT_DY := 8.0
## Novi red kad je razmak baza mjesta veći od ovog dijela visine polja.
const ROW_SPLIT := 0.05
## Korak iz reda u prolaz ispred njega (px × skala) i zaobljenje uglova puta.
const AISLE_STEP := 34.0
const PATH_CORNER := 28.0
## Ubrzanje / kočenje na početku i kraju hoda (dio puta) — između je stalna brzina.
const WALK_RAMP := 0.15
const PIP_WEIGHT_WALK := 0.50
const PIP_WEIGHT_SNIFF := 0.25
const PIP_WEIGHT_SLEEP := 0.25
## Build 24 · § 8.5 (D2): Pip živi na polju (data/pip/behaviors.json → field). IDLE = stoji 3–7 s pa
## odigra idle varijantu; kihanje poslije njuškanja, divljenje novom cvijetu i sezonska interakcija
## dolaze samo na tačkama odluke FSM-a — nikad usred hoda, tap reakcije, sna, berbe ni vodiča.
## Reduce motion: Pip ne hoda sam, a interakcije su samo izraz lica (klipovi „expr", bez rekvizita).
const PIP_WEIGHT_IDLE := 0.25
const PIP_LIFE_DB := -6.0
const PIP_LIFE_REST := 0.25
const PIP_LIFE_LOG_MAX := 64
const PipFieldLife := preload("res://scripts/ui/pip_field_life.gd")
## Build 24 · § 12.5 (D7): poslije runa Pip drži najbolje sjeme iz plijena PIP_FIND_SEC sekundi
## (vrijeme teče samo dok je polje na ekranu) ili do tapa → oblačić „Best find: Barn Tulip ×3".
## G4 poklon ima prednost: dok Pip drži poklon, ne drži plijen.
const PIP_FIND_SEC := 20.0
const PipBestFind := preload("res://scripts/ui/pip_best_find.gd")

## Berba (FIX-TEL-7c): tap = pritisak i puštanje unutar TAP_SLOP px i TAP_MS ms.
const TAP_SLOP := 24.0
const TAP_MS := 650
## Pogodak: rect cvijeta proširen za HIT_PAD, najmanje HIT_MIN (izdanak je mali).
const HIT_PAD := 18.0
const HIT_MIN := 104.0
## Faze rasta se provjeravaju dok je polje otvoreno (sat; run ih javi odmah).
const STAGE_POLL_SEC := 15.0
const S_SOIL_HINT := "Grow %s to T3 in the Arena"
## FIX-TEL-9c: nema više „Field coins full today" — berba je bez dnevnog stropa.
const S_BAG_NOTE := "Basket full"

## TAP (build 21 · g2): Pip reaguje na tap igrača i stoji dok klip traje.
enum _PipState { NONE, WALK, SNIFF, SLEEP, TAP, IDLE, LIFE, HOLD }

## Build 21 · g2: tap na Pipa — niz iz behaviors.json (field.tap: prozor 3 s, giggle → hop →
## huff → flop, zadnji se ponavlja). Pogodak = tijelo: okvir bez PIP_HIT_SIDE sa strana i
## PIP_HIT_TOP odozgo. Poslije klipa još PIP_TAP_REST s pa FSM nastavlja.
const PIP_HIT_SIDE := 0.2
const PIP_HIT_TOP := 0.1
const PIP_TAP_REST := 0.3
const PIP_TAP_SFX := {"tap_giggle": "pip_pop", "tap_hop": "pip_pop", "tap_huff": "pip_thump", "tap_flop": "pip_bonk"}
## Build 23 (G4): Pip drži poklon (oblačić s kutijom iznad glave) — prvi tap ga preda: klip po vrsti
## poklona, rasipanje coina i sjemena iz oblačića do brojača (kao berba). Poslije toga stari niz.
## G3: poklon za povratak — Pip maše (`greet`, „Welcome back" klip), a main_menu otvori prozor.
const PIP_GIFT_ANIM := {"daily": "binky", "comeback": "greet"}

signal grown_changed(grown: int, total: int)
## Build 23 (G4 / G3): Pip je predao poklon — rezultat GameState.claim_pip_gift() (main_menu za
## povratak otvori prozor „Welcome back!").
signal pip_gift_given(got: Dictionary)
## U1 (Shop › Seasons pop-up): tap na cvijet u pregledu — izbor tog cvijeta u ladici.
signal preview_flower_tapped(type_id: String)

@onready var meadow_ground: Panel = $MeadowGround
@onready var meadow_pip: Control = $MeadowPip

var _open_season_id: String = ""
var _wander_tween: Tween = null
var _pip_state: int = _PipState.NONE
var _last_sniff_id: int = 0
## Build 24 · § 8.5: planer (sat igre, cooldown, zadnja interakcija), cvijet za divljenje, klip koji
## čeka kraj hoda, tajmer Reduce motiona (lice bez promjene stanja), dnevnik za testove i prekidač
## za A/B mjerenje (false = ponašanje prije builda 24).
var _life: PipFieldLife = PipFieldLife.new()
## Mjesto (spot_index) cvijeta koji čeka divljenje; -1 = nijedno. Po mjestu, ne po čvoru: nova
## gradnja polja (apply_season → _restart_wander) ga ne izgubi, a briše se tek kad klip krene.
var _admire_spot: int = -1
var _admire_season: String = ""
var _life_pending: String = ""
var _life_tween: Tween = null
var _life_log := PackedStringArray()
var _life_plays: int = 0
var pip_life_enabled: bool = true
## U1 (Shop › Seasons pop-up): pregled sezone. 0 = Home (berba, pokloni, rast iz savea);
## 1–3 = svako mjesto je cvijet rostera u tom tieru — bez berbe, poklona, nalaza i GameStatea.
## Polje ne crta svoju podlogu (MeadowGround): pop-up crta livadu sam (raste iz kartice).
var preview_tier: int = 0
## Build 24 · § 12.5: sjeme u šapama ({type_id, count, rarity}), koliko još sekundi na ekranu,
## prekidač za A/B i provjera G4 poklona (testovi je zamijene; nevažeća = GameState).
var _find: Dictionary = {}
var _find_left: float = 0.0
var pip_find_enabled: bool = true
var pip_gift_check: Callable = Callable()
var _spot_count: int = 0
var _grown_count: int = 0
var _laid_out_size: Vector2 = Vector2.ZERO
var _reveal_u: float = 1.0
var _pip_hold: bool = false
var _backdrop: SeasonBackdropView
var _ambient: SeasonAmbient
var _kit: bool = false
## Rect livade u prostoru polja (prelaz: rect kartice; prazno = cijelo polje).
var _meadow_rect: Rect2 = Rect2()
## Mjesta koja su igraču već pokazana kao izrasla (po sezoni, za ovu sesiju): rast
## se pušta samo za mjesto koje je prešlo prag otkad je polje zadnji put građeno.
static var _seen_grown: Dictionary = {}
## Stash rostera kakav je bio kad je polje zadnji put građeno (refresh_growth).
var _built_stash: Dictionary = {}
## FPS b24: zadnja POTPUNA gradnja cvijeća — sezona, granice i broj novih (rast) mjesta. Odgođena
## gradnja iz apply_season je preskače kad bi napravila iste cvjetove.
var _built_season: String = ""
var _built_bounds: Rect2 = Rect2()
var _built_fresh: int = 0
## Prvi sloj ambijenta sezone — oblik čestica kad Pip njuši cvijet.
var _puff_layer: Dictionary = {}
var _sway_t: float = 0.0
var _press_pos: Vector2 = Vector2.ZERO
var _press_ms: int = -1
var _bubble: NeedCoinsBubble
var _stage_acc: float = 0.0
## refresh_growth je našao promjenu rostera usred berbe — gradi kad berba završi.
var _rebuild_pending: bool = false
## FIX-TEL-9c: put trenutnog hoda (stopala, px polja) i kumulativna „svjetska" dužina.
var _walk_pts: PackedVector2Array = PackedVector2Array()
var _walk_cum: PackedFloat32Array = PackedFloat32Array()
var _walk_i: int = 0
## Model dubine (redovi + veličina cvijeća po y) — keš po sezoni i veličini livade.
var _depth: Dictionary = {}
## Build 21 · g2: zadnji korak niza tapa na Pipa i kad je bio (ms).
var _pip_tap_step: int = -1
var _pip_tap_ms: int = -1
## Build 23 (G4): oblačić s poklonom iznad Pipa (dijete hosta Pipa).
var _gift_bubble: PipGiftBubble = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(false)
	_bubble = NeedCoinsBubble.new()
	_bubble.name = "FieldBubble"
	_bubble.top_level = true
	add_child(_bubble)
	_ensure_kit_nodes()
	_hide_pip_and_stop()
	resized.connect(_on_resized)
	visibility_changed.connect(_sync_sway)
	visibility_changed.connect(_sync_harvest)


## Njihanje radi samo na otvorenom polju kita s izraslim cvijećem, bez Reduce motion.
func is_swaying() -> bool:
	return is_processing()


func _sync_sway() -> void:
	var on := _kit and _reveal_u >= 1.0 and _grown_count > 0 and not _open_season_id.is_empty() \
		and is_visible_in_tree() and not GameState.reduce_motion
	if on == is_processing():
		return
	set_process(on)
	if not on:
		for f in _meadow_flowers():
			(f as SeasonFieldFlower).set_sway(0.0)
			# Reduce motion (ili polje stalo): znak „spreman" postaje mirna slika ili nestaje.
			(f as SeasonFieldFlower).settle_ready_cue()


## Jedna petlja za sve cvjetove: 3 · sin(2π (t − 0,37 i) / (3 + (i % 5) · 0,5)), pivot = baza.
## Ista petlja animira znak „spreman za berbu" (FIX-HOME-1: sjaj, iskrice, kratka igra).
func _process(delta: float) -> void:
	if GameState.reduce_motion:
		# Reduce motion uključen u Settingsu dok polje živi: petlja staje, znak postaje mirna slika.
		_sync_sway()
		return
	_sway_t += delta
	for f in _meadow_flowers():
		var flower := f as SeasonFieldFlower
		var i := int(f.get_meta("spot_index", 0))
		var period := UiSeasons.SWAY_SEC + float(i % 5) * UiSeasons.SWAY_STEP
		flower.tick_ready(_sway_t, delta, UiSeasons.SWAY_DEG * sin(TAU * (_sway_t - 0.37 * float(i)) / period))


func _physics_process(delta: float) -> void:
	_life.clock += delta
	if preview_tier > 0:
		return
	_tick_find(delta)
	_stage_acc += delta
	if _stage_acc < STAGE_POLL_SEC:
		return
	_stage_acc = 0.0
	refresh_growth()
	# Build 23 (G4): novi dan dok je polje otvoreno → Pip opet drži poklon.
	sync_pip_gift()


func _sync_harvest() -> void:
	var on := _reveal_u >= 1.0 and not _open_season_id.is_empty() \
		and (GameState.home_season_field_open or preview_tier > 0) and is_visible_in_tree()
	if on and not is_harvest_on() and preview_tier == 0:
		# FIX-TEL-8b: bazen rasipanja berbe i sadnice vrsta sezone — prije prvog tapa.
		var def: SeasonDef = GameState.get_season_def(_open_season_id)
		var types: Array = def.seed_type_ids.duplicate() if def != null else []
		get_tree().call_group("meta_hub", "prewarm_harvest_fx", types)
	mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_IGNORE
	sync_pip_gift()
	# FIX-HOME-1: znak „spreman za berbu" samo dok polje prima tapove.
	for f in _meadow_flowers():
		(f as SeasonFieldFlower).set_ready_cue_allowed(on and preview_tier == 0)
	set_physics_process(on)
	if not on:
		_press_ms = -1
		if _bubble:
			_bubble.hide_now()


func is_harvest_on() -> bool:
	return mouse_filter == Control.MOUSE_FILTER_PASS


func _gui_input(event: InputEvent) -> void:
	if not is_harvest_on():
		return
	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		pressed = mb.pressed
		released = not mb.pressed
		pos = mb.position
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pressed = st.pressed
		released = not st.pressed
		pos = st.position
	else:
		if (event is InputEventMouseMotion or event is InputEventScreenDrag) and _press_ms >= 0:
			var p: Vector2 = event.position
			if p.distance_to(_press_pos) > TAP_SLOP:
				_press_ms = -1
		return
	if pressed:
		_press_pos = pos
		_press_ms = Time.get_ticks_msec()
		return
	if released and _press_ms >= 0:
		var quick := Time.get_ticks_msec() - _press_ms <= TAP_MS
		_press_ms = -1
		if quick and pos.distance_to(_press_pos) <= TAP_SLOP:
			if tap_at(get_global_transform() * pos):
				accept_event()


## Tap na polje (globalne koordinate platna). Vraća true kad je pogođeno mjesto ili Pip.
## Build 21 · g2: cvijet spreman za berbu ima prednost (berba ne trpi), pa Pip, pa ostalo.
func tap_at(global_pos: Vector2) -> bool:
	if not is_harvest_on():
		return false
	if preview_tier > 0:
		return _preview_tap(global_pos)
	var hit := _spot_at(global_pos)
	var flower := hit as SeasonFieldFlower
	if flower != null and flower.is_ready_to_pick():
		_tap_flower(flower)
		return true
	if _pip_hit(global_pos):
		_show_find_on_tap()
		_tap_pip()
		return true
	if hit == null:
		return false
	if flower != null:
		_tap_flower(flower)
	else:
		_tap_soil(hit)
	return true


## Najgornje mjesto (cvijet ili prazna zemlja) pod tačkom, ili null.
func _spot_at(global_pos: Vector2) -> Control:
	var kids := get_children()
	for i in range(kids.size() - 1, -1, -1):
		var c := kids[i] as Control
		if c == null or not c.has_meta("spot_index") or c.is_queued_for_deletion():
			continue
		var r := c.get_global_rect().grow(HIT_PAD)
		if r.size.x < HIT_MIN:
			r = r.grow_individual((HIT_MIN - r.size.x) * 0.5, 0.0, (HIT_MIN - r.size.x) * 0.5, 0.0)
		if r.size.y < HIT_MIN:
			r = r.grow_individual(0.0, HIT_MIN - r.size.y, 0.0, 0.0)
		if r.has_point(global_pos):
			return c
	return null


## Build 21 · g2: je li tačka na tijelu Pipa (okvir 190 skaliran po dubini, bez rubova).
## Build 23 (G4): i oblačić s poklonom iznad glave je „Pip".
func _pip_hit(global_pos: Vector2) -> bool:
	if _pip_hold or meadow_pip == null or not meadow_pip.visible or _open_season_id.is_empty():
		return false
	var r := meadow_pip.get_global_rect()
	var body := r.grow_individual(-r.size.x * PIP_HIT_SIDE, -r.size.y * PIP_HIT_TOP, -r.size.x * PIP_HIT_SIDE, 0.0)
	if body.has_point(global_pos):
		return true
	return _gift_bubble != null and _gift_bubble.has_gift() and _gift_bubble.get_global_rect().has_point(global_pos)


## Build 21 · g2: Pip reaguje na tap. Spava → probudi se (ne broji se). Inače sljedeći korak
## niza ako je prethodni tap bio unutar prozora, a poslije pauze ispočetka. Stoji dok klip traje.
func _tap_pip() -> void:
	if _give_pip_gift():
		return
	var tap: Dictionary = UiPip.behaviors().get("field", {}).get("tap", {})
	var steps: Array = tap.get("steps", [])
	var window_ms := int(float(tap.get("window_s", 3.0)) * 1000.0)
	var now := Time.get_ticks_msec()
	var anim := ""
	if _pip_state == _PipState.SLEEP:
		anim = str(UiPip.behaviors().get("field", {}).get("sleep", {}).get("exit", "wake"))
		_pip_tap_step = -1
	elif not steps.is_empty():
		var in_window := _pip_tap_ms >= 0 and now - _pip_tap_ms <= window_ms
		_pip_tap_step = mini(_pip_tap_step + 1, steps.size() - 1) if in_window else 0
		anim = str(steps[_pip_tap_step])
	_pip_tap_ms = now
	if anim.is_empty():
		return
	_play_pip_reaction(anim)
	var sfx := str(PIP_TAP_SFX.get(anim, ""))
	if not sfx.is_empty():
		Sfx.play(sfx)


## Pip stoji i odigra klip (tap / poklon); poslije klipa + PIP_TAP_REST FSM nastavlja.
func _play_pip_reaction(anim: String) -> void:
	_stop_wander()
	_pip_state = _PipState.TAP
	_last_sniff_id = 0
	if _ambient:
		_ambient.set_calm(false)
	var length := 1.0
	if meadow_pip.has_method("play_reaction"):
		length = float(meadow_pip.call("play_reaction", anim))
	_wander_tween = create_tween()
	_wander_tween.tween_interval(maxf(0.2, length) + PIP_TAP_REST)
	_wander_tween.finished.connect(_on_pip_idle_finished, CONNECT_ONE_SHOT)


## Build 23 (G4): Pip drži poklon → preda ga (jedan tap, i kad spava). Vraća false kad poklona nema.
## Sljedeći tap kreće stari niz od početka (tap_giggle).
func _give_pip_gift() -> bool:
	if preview_tier > 0:
		return false
	var kind := GameState.pip_gift_kind()
	if kind.is_empty():
		return false
	var got: Dictionary = GameState.claim_pip_gift()
	if got.is_empty():
		sync_pip_gift()
		return false
	var from := _pip_gift_origin()
	if _gift_bubble != null:
		_gift_bubble.pop_away()
	_pip_tap_step = -1
	_pip_tap_ms = -1
	_play_pip_reaction(str(PIP_GIFT_ANIM.get(str(got.get("kind", kind)), "binky")))
	Sfx.play("gift")
	Sfx.haptic(25)
	var coins := int(got.get("coins", 0))
	var seeds := int(got.get("added", 0))
	if str(got.get("kind", "")) == DailyGiftDomain.KIND_DAILY:
		get_tree().call_group("meta_hub", "show_harvest_from", from, coins, str(got.get("seed_type", "")), seeds)
		_show_bubble(UiPopups.S_PIP_GIFT, meadow_pip)
	pip_gift_given.emit(got)
	return true


## Odakle se poklon raspe: sredina oblačića (ekran), inače glava Pipa.
func _pip_gift_origin() -> Vector2:
	if _gift_bubble != null and _gift_bubble.has_gift():
		return _gift_bubble.get_global_transform_with_canvas() * (_gift_bubble.size * 0.5)
	return meadow_pip.get_global_transform_with_canvas() * Vector2(meadow_pip.size.x * 0.5, meadow_pip.size.y * 0.3)


## Build 23 (G4): oblačić s poklonom prati GameState (dan, tutorijal) — zove se kad se polje
## otvori, svakih STAGE_POLL_SEC i poslije predaje.
func sync_pip_gift() -> void:
	if meadow_pip == null:
		return
	if _gift_bubble == null:
		_gift_bubble = PipGiftBubble.new()
		meadow_pip.add_child(_gift_bubble)
	# Samo dok polje prima tapove (otvoreno do kraja, na Homeu): kutija znači „tapni Pipa“.
	var kind := GameState.pip_gift_kind() if is_harvest_on() and preview_tier == 0 else ""
	if kind != _gift_bubble.kind or _gift_bubble.visible != (not kind.is_empty()):
		_gift_bubble.set_kind(kind)


## Za testove: vrsta poklona koju oblačić nad Pipom pokazuje ("" = nema).
func pip_gift_shown() -> String:
	return _gift_bubble.kind if _gift_bubble != null and _gift_bubble.has_gift() else ""


func pip_gift_bubble() -> PipGiftBubble:
	return _gift_bubble


## Za smoke testove: zadnja reakcija Pipa na tap (indeks u nizu; -1 = buđenje / nema).
func pip_tap_step() -> int:
	return _pip_tap_step


func _tap_flower(flower: SeasonFieldFlower) -> void:
	var spot := int(flower.get_meta("spot_index", -1))
	if not flower.is_ready_to_pick():
		flower.play_nudge()
		Sfx.play("ui_tap")
		var t := GameState.field_regrow_text(_open_season_id, spot)
		if not t.is_empty():
			_show_bubble(t, flower)
		return
	var got := GameState.field_pick(_open_season_id, spot, flower.type_id)
	var coins := int(got.get("coins", -1))
	if coins < 0:
		return
	flower.play_pick()
	Sfx.play("seed_pick")
	Sfx.haptic(18)
	# FIX-TEL-8b: samo faze — brojevi rostera ostaju stari, pa promjena iz Arene (nova vrsta ★3)
	# i dalje izgradi novo mjesto na sljedećem refresh_growth (ranije ju je berba sakrila).
	_built_stash["__stages"] = _stages_sig(_open_season_id)
	var head := _flower_head(flower)
	var seeds := int(got.get("seeds", 0))
	if coins > 0 or seeds > 0:
		get_tree().call_group("meta_hub", "show_harvest_from", head, coins, str(got.get("seed_type", "")), seeds)
		_bubble.hide_now()
	if bool(got.get("bag_full", false)) and GameState.field_take_bag_note():
		_show_bubble(S_BAG_NOTE, flower)
	_pip_visit(flower)


## Glava cvijeta (ekran) — odatle se raspu novčići i sjeme. Cvijet je pri dnu kutije, glava
## je otprilike na trećini visine od vrha (isto kao čestice njuškanja).
func _flower_head(flower: Control) -> Vector2:
	return flower.get_global_transform_with_canvas() * Vector2(flower.size.x * 0.5, flower.size.y * 0.35)


func _tap_soil(soil: Control) -> void:
	var def: SeasonDef = GameState.get_season_def(_open_season_id)
	if def == null or def.seed_type_ids.is_empty():
		return
	var spots := UiSeasons.spots(_open_season_id)
	var i := int(soil.get_meta("spot_index", -1))
	if i < 0 or i >= spots.size():
		return
	var roster_i := clampi(int((spots[i] as Array)[3]), 0, def.seed_type_ids.size() - 1)
	var type_id := str(def.seed_type_ids[roster_i])
	Sfx.play("ui_tap")
	_show_bubble(S_SOIL_HINT % GameState.get_seed_display_name(type_id), soil)


func _show_bubble(text: String, over: Control) -> void:
	if _bubble == null:
		return
	var r := over.get_global_rect()
	var anchor := Rect2(Vector2(r.get_center().x - 1.0, r.position.y), Vector2(2.0, r.size.y))
	_bubble.show_need(text, _centered_anchor(anchor, text), r.position.y < 420.0)


## NeedCoinsBubble poravna desni rub oblačića s desnim rubom ankera — centriramo ga
## nad cvijetom (ankerov desni rub = sredina cvijeta + pola širine oblačića).
func _centered_anchor(anchor: Rect2, text: String) -> Rect2:
	var w := ceilf(NeedCoinsBubble.PAD_X * 2.0 + UiHomeV3.text_w(900, NeedCoinsBubble.FONT, text, 0.0, true))
	var cx := anchor.get_center().x
	return Rect2(Vector2(cx - w * 0.5, anchor.position.y), Vector2(w, anchor.size.y))


func get_bubble_text() -> String:
	return _bubble.get_text() if _bubble else ""


## FIX-TEL-9c: Pip ODE do ubranog cvijeta — po x i y (i u zadnji red), kroz prolaze između redova,
## sve manji prema nazad — stane pored njega i onjuši ga. Novi tap usred hoda ga preusmjeri.
## Reduce motion: nema šetnje u mirovanju, ali tap je radnja igrača → Pip i dalje ode do cvijeta
## (hop je u animations.json prigušen), bez naklona i čestica cvijeta, i ostane tamo.
func _pip_visit(flower: SeasonFieldFlower) -> void:
	if _pip_hold or meadow_pip == null or not meadow_pip.visible or _open_season_id.is_empty():
		return
	_stop_wander()
	_pip_state = _PipState.SNIFF
	_last_sniff_id = flower.get_instance_id()
	var dest := _slot_for_flower(flower, pip_feet())
	if pip_feet().distance_to(dest) <= PIP_SNIFF_NEAR * depth_scale_at(dest.y):
		_start_sniff_idle()
		return
	_walk_to(dest, PIP_VISIT_SPEED, PIP_VISIT_MIN, PIP_VISIT_MAX, _on_pip_move_finished)


## Faze rasta poslije berbe, bez gradnje polja iznova; cvijet koji je upravo spreman izraste.
func _refresh_stages() -> void:
	if _open_season_id.is_empty():
		return
	for f in _meadow_flowers():
		var flower := f as SeasonFieldFlower
		if flower.is_picking():
			continue
		var st := GameState.field_spot_stage(_open_season_id, int(flower.get_meta("spot_index", -1)))
		var tier := 3 if st >= FieldHarvestDomain.READY else st + 1
		var grey := st == 0
		if tier == flower.plant_tier and grey == flower.grey:
			continue
		flower.set_stage(tier, grey)
		if tier >= 3 and _reveal_u >= 1.0 and is_visible_in_tree():
			flower.play_grow()
			_note_flower_grown(flower, true)


func apply_season(season_id: String) -> void:
	_open_season_id = season_id
	_apply_meadow_fill(season_id)
	_rebuild_flowers(season_id)
	call_deferred("_rebuild_flowers_deferred", season_id)


## Home stranica živi u hubu i dok je igrač u Areni: povratak na već otvoreno polje
## ponovo pročita uzgojeno ★3 i pusti rast mjesta koja su u međuvremenu prešla prag.
## Polje broji IKAD uzgojeno (GameState.star3_grown_count), ne stash: prodaja u Campu i
## otključavanje sezone ne vene cvijeće (2026-10-16).
func refresh_growth() -> void:
	if _open_season_id.is_empty() or preview_tier > 0:
		return
	var now_stash := _roster_stash(_open_season_id)
	if now_stash == _built_stash:
		return
	var a := now_stash.duplicate()
	var b := _built_stash.duplicate()
	a.erase("__stages")
	b.erase("__stages")
	if a == b:
		_built_stash = now_stash
		_refresh_stages()
		return
	# FIX-TEL-8b: nova gradnja usred berbe bi pobrisala animaciju — čeka kraj berbe
	# (pick_finished). Potpis se ne dira, pa promjena ostaje „viđena" kao nova.
	if _any_flower_picking():
		_rebuild_pending = true
		return
	_rebuild_flowers(_open_season_id)


func _any_flower_picking() -> bool:
	for f in _meadow_flowers():
		if (f as SeasonFieldFlower).is_picking():
			return true
	return false


func _on_flower_pick_finished() -> void:
	if not _rebuild_pending:
		return
	_rebuild_pending = false
	refresh_growth()


func _roster_stash(season_id: String) -> Dictionary:
	var out: Dictionary = {}
	var def: SeasonDef = GameState.get_season_def(season_id)
	if def == null:
		return out
	for type_id in def.seed_type_ids:
		out[type_id] = GameState.star3_grown_count(type_id)
	out["__stages"] = _stages_sig(season_id)
	return out


func _stages_sig(season_id: String) -> String:
	var stages := ""
	for i in UiSeasons.spots(season_id).size():
		stages += str(GameState.field_spot_stage(season_id, i))
	return stages


func get_meadow_spot_count() -> int:
	return _spot_count


func get_meadow_grown_count() -> int:
	return _grown_count


func has_kit() -> bool:
	return _kit


func get_ambient() -> SeasonAmbient:
	return _ambient


func get_ground_color() -> Color:
	if meadow_ground:
		var sb := meadow_ground.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			return sb.bg_color
	return Color.WHITE


func clear_flowers() -> void:
	for child in get_children():
		if _is_shell_child(child):
			continue
		remove_child(child)
		child.queue_free()
	_spot_count = 0
	_grown_count = 0
	_built_season = ""


func dismiss_flowers() -> void:
	_open_season_id = ""
	_laid_out_size = Vector2.ZERO
	_hide_pip_and_stop()
	clear_flowers()
	if _ambient:
		_ambient.visible = false
	_sync_sway()
	grown_changed.emit(0, UiHomeField.MEADOW_SPOTS.size())


## Napredak prelaza Homea (0 = kartica, 1 = livada). Trake livade se vide tek
## na u = 1, u istom frameu u kojem se kartica sakrije (isti pikseli).
## rect = rect livade u prostoru polja (Home: rect kartice); prazno = cijelo polje.
func apply_reveal(u: float, rect: Rect2 = Rect2()) -> void:
	var was_open := _reveal_u >= 1.0
	_reveal_u = clampf(u, 0.0, 1.0)
	_meadow_rect = rect
	if meadow_ground:
		meadow_ground.visible = _reveal_u >= 1.0 and preview_tier == 0
	if _ambient:
		var show := _kit and _reveal_u >= 1.0 and not _open_season_id.is_empty()
		if show and not _ambient.visible:
			_ambient.visible = true
			if not was_open:
				_ambient.fade_in()
		elif not show:
			_ambient.visible = false
	for child in get_children():
		if not child.has_meta("spot_index"):
			continue
		var c := child as Control
		if c == null:
			continue
		if _reveal_u >= 1.0:
			c.modulate.a = 1.0
			_layout_spot(c, 1.0)
			continue
		var start := UiHomeV3.FLOWER_START + float(c.get_meta("spot_index")) * UiHomeV3.FLOWER_STAGGER
		var a := clampf((_reveal_u - start) / UiHomeV3.FLOWER_FADE, 0.0, 1.0)
		var k := UiHomeV3.ease_out(clampf((_reveal_u - start) / UiHomeV3.FLOWER_SETTLE, 0.0, 1.0))
		c.modulate.a = a
		_layout_spot(c, lerpf(UiHomeV3.FLOWER_SCALE_FROM, 1.0, k))
	_sync_sway()
	_sync_harvest()


## Mjesto u rectu livade: baza = (x %, dno − y %), veličina × k = w / širina polja.
func _layout_spot(c: Control, entry_scale: float) -> void:
	var spec: Array = c.get_meta("spot_spec", [])
	if spec.size() < 2:
		return
	var bounds := _meadow_bounds()
	var r := _meadow_rect if _meadow_rect.size.x >= 8.0 else bounds
	var k := r.size.x / maxf(1.0, bounds.size.x)
	var base := r.position + Vector2(r.size.x * float(spec[0]) / 100.0, r.size.y * (1.0 - float(spec[1]) / 100.0))
	var pivot := Vector2(c.size.x * 0.5, c.size.y)
	c.pivot_offset = pivot
	c.position = base - pivot
	if c is SeasonFieldFlower:
		(c as SeasonFieldFlower).set_layout_scale(k * entry_scale)
	else:
		c.scale = Vector2.ONE * (k * entry_scale)


## Pip livade se sakrije i stane; Home crta putujuceg Pipa dok traje prelaz.
func hold_pip() -> void:
	_pip_hold = true
	_hide_pip_and_stop()


## Predaja na kraju otvaranja: Pip na kucnim stopalima, pa hodanje.
func release_pip() -> void:
	_pip_hold = false
	_restart_wander()


func is_pip_held() -> bool:
	return _pip_hold


## Stopala Pipa u px livade (za zatvaranje — Pip krece odatle).
func pip_feet() -> Vector2:
	if meadow_pip == null or not meadow_pip.visible:
		var page := Vector2(UiHomeField.PAGE)
		var base := Vector2(UiHomeField.PIP_DEFAULT_BASE)
		var b := _meadow_bounds().size
		return Vector2(b.x * base.x / page.x, b.y * base.y / page.y)
	return meadow_pip.position + Vector2(meadow_pip.size.x * 0.5, meadow_pip.size.y)


## FIX-TEL-9c: skala Pipa na livadi (perspektiva; 1 u pojasu ispred cvijeća) — prelazi
## livada → kartica / Level Path kreću od nje, da Pip iz zadnjeg reda ne „iskoči" na 190 px.
func pip_scale() -> float:
	if meadow_pip == null or not meadow_pip.visible:
		return 1.0
	return meadow_pip.scale.x


## FIX-TEL-9c: skala Pipa kad su mu stopala na y (px livade). Cvijeće je po dubini linearno sve
## manje (veličina = a·y + b iz rasporeda polja); Pip se smanjuje u istom omjeru, a u svom pojasu
## (vrh PIP_BASE_ZONE i niže) ostaje 1 — kao do sada.
func depth_scale_at(feet_y: float) -> float:
	var m := _depth_model()
	var a := float(m.get("a", 0.0))
	var b := float(m.get("b", 0.0))
	var ref := float(m.get("ref", 0.0))
	if a <= 0.0 or feet_y >= ref or a * ref + b <= 0.0:
		return 1.0
	return clampf((a * feet_y + b) / (a * ref + b), PIP_MIN_SCALE, 1.0)


## Veličina cvijeća (px stranice kutije, bez rijetkosti) na dubini y — za testove i sliku.
func flower_size_at(base_y: float) -> float:
	var m := _depth_model()
	return float(m.get("a", 0.0)) * base_y + float(m.get("b", 0.0))


## Redovi polja po dubini: [{y_lo, y_hi, y_mid, min_side}] nazad → naprijed (px livade).
func depth_rows() -> Array:
	return _depth_model().get("rows", [])


## Trenutni put hoda Pipa (stopala, px livade) — prazno kad ne hoda.
func pip_walk_path() -> PackedVector2Array:
	return _walk_pts if is_pip_wandering() else PackedVector2Array()


## Ormar · ApplyMoment: Pip skoči u novom skinu + prsten oko stopala.
func play_apply_moment() -> bool:
	if meadow_pip == null or not meadow_pip.visible or not meadow_pip.has_method("play_apply"):
		return false
	meadow_pip.call("play_apply")
	return true


func is_pip_wandering() -> bool:
	return _wander_tween != null and _wander_tween.is_running()


func is_pip_alive() -> bool:
	return (
		not _open_season_id.is_empty()
		and meadow_pip != null
		and meadow_pip.visible
		and _pip_state != _PipState.NONE
	)


func _on_resized() -> void:
	_place_pip_home()
	if _open_season_id.is_empty():
		return
	if size.distance_to(_laid_out_size) < 8.0:
		return
	_laid_out_size = size
	_rebuild_flowers(_open_season_id)


func _rebuild_flowers_deferred(season_id: String) -> void:
	if _open_season_id != season_id:
		return
	# FPS b24: gradnja u apply_season je već bila potpuna, s istim granicama, istim uzgojem i
	# fazama i bez novog izraslog mjesta → druga gradnja bi dala iste cvjetove (~10–20 ms u prvom
	# frejmu polja). Kad je bilo novih mjesta, ostaje staro ponašanje (gradi ponovo).
	if _built_season == season_id and _built_fresh == 0 and _meadow_bounds() == _built_bounds \
			and _roster_stash(season_id) == _built_stash:
		return
	_rebuild_flowers(season_id)


func _is_shell_child(child: Node) -> bool:
	var n := str(child.name)
	return (
		n == "MeadowGround"
		or n == "SeasonsButton"
		or n == "MeadowPip"
		or n == "MeadowNote"
		or n == "MeadowAmbient"
		or n == "FieldBubble"
	)


## SeasonBackdrop (u MeadowGround, ispod svega) i Ambient (iznad cvijeća, ispod Pipa).
func _ensure_kit_nodes() -> void:
	if meadow_ground and _backdrop == null:
		_backdrop = SeasonBackdropView.new()
		_backdrop.name = "SeasonBackdrop"
		_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		_backdrop.visible = false
		meadow_ground.add_child(_backdrop)
	if _ambient == null:
		_ambient = SeasonAmbient.new()
		_ambient.name = "MeadowAmbient"
		_ambient.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ambient.z_index = 10
		_ambient.visible = false
		add_child(_ambient)


func _apply_meadow_fill(season_id: String) -> void:
	var ground := UiHomeField.meadow_ground(season_id)
	if meadow_ground:
		# v2: bez ruba i radiusa — livada je stranica, ne prozor.
		var sb := StyleBoxFlat.new()
		sb.bg_color = ground
		meadow_ground.add_theme_stylebox_override("panel", sb)
		meadow_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Season Kit: recept (svih 8 sezona; stare tri trake su obrisane); tekst u boji kita.
	_ensure_kit_nodes()
	var scene := SeasonBackdrop.field_scene(season_id)
	_kit = not scene.is_empty()
	if _backdrop:
		_backdrop.scene = scene
		_backdrop.visible = _kit
		_backdrop.queue_redraw()
	if _ambient:
		_ambient.set_season(season_id if _kit else "")
		_ambient.set_still(GameState.reduce_motion and UiSeasons.REDUCE_MOTION_STOPS_AMBIENT)
		_ambient.visible = _kit and _reveal_u >= 1.0
	var layers := UiSeasons.ambient_layers(UiSeasons.ambient(season_id)) if _kit else []
	_puff_layer = layers[0]["layer"] if not layers.is_empty() else {}


func _rebuild_flowers(season_id: String) -> void:
	clear_flowers()
	_built_stash = _roster_stash(season_id)
	_rebuild_pending = false
	if season_id.is_empty():
		_hide_pip_and_stop()
		return
	var bounds := _meadow_bounds()
	if bounds.size.x < 8.0 or bounds.size.y < 8.0:
		_hide_pip_and_stop()
		return
	var def: SeasonDef = GameState.get_season_def(season_id)
	if def == null or def.seed_type_ids.is_empty():
		_refresh_meadow_chrome(0)
		_restart_wander()
		return
	var pool: Array[String] = def.seed_type_ids
	var spots := UiSeasons.spots(season_id)
	var dark := UiSeasons.is_dark(season_id)
	var first_build := not _seen_grown.has(season_id)
	var seen: Dictionary = _seen_grown.get(season_id, {})
	var fresh: Array[SeasonFieldFlower] = []
	_spot_count = spots.size()
	_grown_count = 0
	_depth = {}
	# FIX-TEL-9c: djeca idu strogo nazad → naprijed po bazi (y), da Pip među njima stane na
	# pravo mjesto u stablu (cvijet ispred njega ga prekriva, iza njega ne).
	for i in _spots_back_to_front(spots):
		var spec: Array = spots[i]
		var side := float(spec[2])
		var roster_i := clampi(int(spec[3]), 0, pool.size() - 1)
		var need := int(spec[4])
		var type_id := str(pool[roster_i])
		if preview_tier > 0:
			_add_preview_flower(i, spec, type_id, dark)
			continue
		var have := GameState.star3_grown_count(type_id)
		if have >= need:
			var flower: SeasonFieldFlower = FLOWER_SCRIPT.new()
			flower.name = "MeadowSpot_%d" % i
			flower.dark_kit = dark
			flower.crop_fill = _kit
			flower.puff_layer = _puff_layer
			flower.shadow_color = FLOWER_SHADOW_DARK if dark else UiHomeField.FLOWER_SHADOW
			add_child(flower)
			var st := GameState.field_spot_stage(season_id, i)
			flower.setup_spot(type_id, side, 3 if st >= FieldHarvestDomain.READY else st + 1)
			if st == 0:
				flower.set_stage(1, true)
			flower.set_meta("spot_index", i)
			flower.set_meta("spot_spec", [float(spec[0]), float(spec[1]), side])
			flower.set_ready_cue_allowed(is_harvest_on())
			flower.pick_finished.connect(_on_flower_pick_finished, CONNECT_DEFERRED)
			_grown_count += 1
			if not first_build and not seen.has(i):
				fresh.append(flower)
			seen[i] = true
		else:
			var soil := Panel.new()
			soil.name = "MeadowSoil_%d" % i
			soil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			soil.custom_minimum_size = Vector2(side * 0.68, side * 0.27)
			soil.size = soil.custom_minimum_size
			var h := int(soil.size.y)
			var sb := UiStage.box(SOIL_DARK_FILL, int(h / 2.0), 3, SOIL_DARK_EDGE) if dark else UiHomeField.soil_spot(h)
			soil.add_theme_stylebox_override("panel", sb)
			soil.set_meta("spot_index", i)
			soil.set_meta("spot_spec", [float(spec[0]), float(spec[1]), side])
			add_child(soil)
			seen.erase(i)
	# Pregled (Shop) ne dira šta je igrač vidio izraslo na Homeu.
	if preview_tier == 0:
		_seen_grown[season_id] = seen
	_built_season = season_id
	_built_bounds = bounds
	_built_fresh = fresh.size()
	_refresh_meadow_chrome(_grown_count)
	apply_reveal(_reveal_u, _meadow_rect)
	# Novo izraslo mjesto (prag pređen od zadnjeg prikaza): rast 0 → 1,12 → 1.
	for j in fresh.size():
		fresh[j].play_grow(GROW_STAGGER * j)
	if not fresh.is_empty():
		_note_flower_grown(fresh[fresh.size() - 1], false)
	elif season_id != _admire_season:
		_admire_spot = -1
	_sync_sway()
	_restart_wander()


## U1: mjesto pregleda — cvijet rostera u tieru `preview_tier` (bez sivila, bez berbe).
func _add_preview_flower(i: int, spec: Array, type_id: String, dark: bool) -> void:
	var side := float(spec[2])
	var flower: SeasonFieldFlower = FLOWER_SCRIPT.new()
	flower.name = "MeadowSpot_%d" % i
	flower.dark_kit = dark
	flower.crop_fill = _kit
	flower.puff_layer = _puff_layer
	flower.shadow_color = FLOWER_SHADOW_DARK if dark else UiHomeField.FLOWER_SHADOW
	add_child(flower)
	flower.setup_spot(type_id, side, preview_tier)
	flower.set_meta("spot_index", i)
	flower.set_meta("spot_spec", [float(spec[0]), float(spec[1]), side])
	flower.set_ready_cue_allowed(false)
	_grown_count += 1


## U1: svi cvjetovi pregleda u tier (1–3). `animate`: rast 0,42 s BACK, razmak GROW_STAGGER po
## mjestu (tiho; zvuk `bloom_step` pušta ladica pop-upa). Reduce motion: odmah, bez rasta.
func set_preview_tier(tier: int, animate: bool = true) -> void:
	preview_tier = clampi(tier, 1, 3)
	var grow := animate and UiMotion.fx() and is_visible_in_tree() and _reveal_u >= 1.0
	var j := 0
	for f in _meadow_flowers():
		var flower := f as SeasonFieldFlower
		if flower.plant_tier == preview_tier:
			continue
		flower.set_stage(preview_tier, false)
		if grow:
			flower.play_grow(GROW_STAGGER * j)
		j += 1


## U1: cvjetovi pregleda jedne vrste (prsten izbora u pop-upu).
func preview_flowers_of(type_id: String) -> Array[Control]:
	var out: Array[Control] = []
	for f in _meadow_flowers():
		if (f as SeasonFieldFlower).type_id == type_id:
			out.append(f)
	return out


## U1: tap u pregledu — Pip (reakcija), cvijet (izbor + klimanje + Pip ode do njega) ili tlo
## (Pip hopka do te tačke). Uvijek true: pregled ne propušta tap ispod sebe.
func _preview_tap(global_pos: Vector2) -> bool:
	if _pip_hit(global_pos):
		_tap_pip()
		return true
	var flower := _spot_at(global_pos) as SeasonFieldFlower
	if flower != null:
		flower.play_nudge()
		Sfx.play("ui_tap")
		preview_flower_tapped.emit(flower.type_id)
		_pip_visit(flower)
		return true
	Sfx.play("ui_tap")
	preview_walk_to(get_global_transform().affine_inverse() * global_pos)
	return true


## U1: Pip hopka do tačke (stopala, px polja), stegnuto u njegov pojas livade.
func preview_walk_to(feet: Vector2) -> void:
	if _pip_hold or meadow_pip == null or not meadow_pip.visible or _open_season_id.is_empty():
		return
	var pb := _pip_bounds()
	var sz := _pip_size()
	var lo := pb.position + Vector2(sz.x * 0.5, sz.y)
	var dest := feet.clamp(lo, lo + pb.size)
	_stop_wander()
	_pip_state = _PipState.WALK
	_last_sniff_id = 0
	_walk_to(dest, PIP_VISIT_SPEED, PIP_VISIT_MIN, PIP_VISIT_MAX, _on_pip_move_finished)


## U1: Pip odigra klip (pop-up: `greet` na otvaranje, `binky` pa `greet` poslije kupovine).
func play_pip_moment(anim: String) -> void:
	if _pip_hold or meadow_pip == null or not meadow_pip.visible or anim.is_empty():
		return
	_play_pip_reaction(anim)


func is_any_flower_growing() -> bool:
	for f in _meadow_flowers():
		if (f as SeasonFieldFlower).is_fx_playing():
			return true
	return false


## Prazno polje nema rečenicu (playtest 2026-10-08) — brojač „0 / 13 grown" je dovoljan.
func _refresh_meadow_chrome(grown: int) -> void:
	grown_changed.emit(grown, UiHomeField.MEADOW_SPOTS.size())


func _meadow_bounds() -> Rect2:
	var bounds := size
	if bounds.x < 8.0 and meadow_ground:
		bounds = meadow_ground.size
	return Rect2(Vector2.ZERO, bounds)


func _hide_pip_and_stop() -> void:
	_stop_wander()
	_pip_state = _PipState.NONE
	_last_sniff_id = 0
	_set_pip_pose("walk")
	if meadow_pip:
		meadow_pip.visible = false
		meadow_pip.scale = Vector2.ONE
		meadow_pip.z_index = PIP_Z_FRONT


func _stop_wander() -> void:
	if _wander_tween:
		_wander_tween.kill()
		_wander_tween = null
	_kill_life_tween()
	_life_pending = ""
	if meadow_pip != null and meadow_pip.has_method("drop_seed"):
		meadow_pip.call("drop_seed", false)
	_walk_pts = PackedVector2Array()
	_walk_cum = PackedFloat32Array()
	_walk_i = 0


func _place_pip_home() -> void:
	if meadow_pip == null or _open_season_id.is_empty():
		return
	meadow_pip.custom_minimum_size = Vector2(UiHomeField.PIP_SIZE, UiHomeField.PIP_SIZE)
	meadow_pip.size = meadow_pip.custom_minimum_size
	var bounds := _meadow_bounds()
	var page := Vector2(UiHomeField.PAGE)
	var base := Vector2(UiHomeField.PIP_DEFAULT_BASE)
	var home := Vector2(
		bounds.size.x * (base.x / page.x) - _pip_size().x * 0.5,
		bounds.size.y * (base.y / page.y) - _pip_size().y
	)
	_set_pip_feet(_clamp_pip_pos(home) + _pip_pivot())


# --- FIX-TEL-9c: Pip po x i y, perspektiva, put kroz prolaze, dubina crtanja ---

## Stopala Pipa = pivot čvora (sredina dna kutije 190): skala ne pomjera stopala.
func _pip_pivot() -> Vector2:
	var sz := _pip_size()
	return Vector2(sz.x * 0.5, sz.y)


## Postavi stopala (px livade) → položaj, skala po dubini i mjesto u stablu među cvijećem.
func _set_pip_feet(feet: Vector2) -> void:
	if meadow_pip == null:
		return
	var pivot := _pip_pivot()
	meadow_pip.pivot_offset = pivot
	meadow_pip.position = feet - pivot
	var s := depth_scale_at(feet.y)
	if meadow_pip.scale.x != s:
		meadow_pip.scale = Vector2(s, s)
	_sync_pip_order(feet.y)


## Pip među cvijećem: z 0 i u stablu tačno prije prvog mjesta čija je baza bliža od njegovih
## stopala (djeca mjesta su sortirana nazad → naprijed) — cvijet ispred njega ga prekriva, onaj iza
## ne. Ispred svih (pojas): z PIP_Z_FRONT kao do sada (iznad ambijenta). Pomjera samo kad treba.
func _sync_pip_order(feet_y: float) -> void:
	var before: Control = null
	for child in get_children():
		if child == meadow_pip or not child.has_meta("spot_index") or child.is_queued_for_deletion():
			continue
		var c := child as Control
		if c != null and _spot_base(c).y > feet_y:
			before = c
			break
	if before == null:
		meadow_pip.z_index = PIP_Z_FRONT
		return
	meadow_pip.z_index = 0
	var to := before.get_index()
	var at := meadow_pip.get_index()
	if at < to:
		to -= 1
	if at != to:
		move_child(meadow_pip, to)


## Baza mjesta (sredina dna, px livade) — _layout_spot: position = baza − pivot.
func _spot_base(c: Control) -> Vector2:
	return c.position + c.pivot_offset


## Rect livade u kojem stoje mjesta (isto kao _layout_spot).
func _spot_rect() -> Rect2:
	var bounds := _meadow_bounds()
	return _meadow_rect if _meadow_rect.size.x >= 8.0 else bounds


## Skala rasporeda (rect livade / polje; 1 na otvorenom polju).
func _layout_k() -> float:
	return _spot_rect().size.x / maxf(1.0, _meadow_bounds().size.x)


## Indeksi mjesta po dubini: zadnji red prvi (veći y % od dna = dalje), pa indeks.
static func _spots_back_to_front(spots: Array) -> Array[int]:
	var order: Array[int] = []
	for i in spots.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var ya := float((spots[a] as Array)[1])
		var yb := float((spots[b] as Array)[1])
		return ya > yb if not is_equal_approx(ya, yb) else a < b)
	return order


## Model dubine iz rasporeda polja (ne iz konstanti — visoki / niski telefoni): baze mjesta se
## grupišu u redove (razmak > ROW_SPLIT visine = novi red), a veličina cvijeća po y baze je
## najmanji kvadrati kroz mjesta s najmanjom veličinom svog reda (rijetki „heroj" je veći zbog
## rijetkosti, ne dubine). ref = vrh Pipovog pojasa (tu je skala 1).
func _depth_model() -> Dictionary:
	var r := _spot_rect()
	var bounds := _meadow_bounds()
	var key := "%s|%d|%d|%d|%d" % [_open_season_id, roundi(r.position.y), roundi(r.size.x), roundi(r.size.y), roundi(bounds.size.y)]
	if str(_depth.get("key", "")) == key:
		return _depth
	var spots: Array = UiSeasons.spots(_open_season_id) if not _open_season_id.is_empty() else UiHomeField.MEADOW_SPOTS
	var k := _layout_k()
	var pts: Array[Vector2] = []
	for spec in spots:
		pts.append(Vector2(r.position.y + r.size.y * (1.0 - float(spec[1]) / 100.0), float(spec[2]) * k))
	pts.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var rows: Array = []
	var cur: Array[Vector2] = []
	for p in pts:
		if not cur.is_empty() and p.x - cur[cur.size() - 1].x > r.size.y * ROW_SPLIT:
			rows.append(_depth_row(cur))
			cur = []
		cur.append(p)
	if not cur.is_empty():
		rows.append(_depth_row(cur))
	var n := 0.0
	var sy := 0.0
	var ss := 0.0
	var syy := 0.0
	var sys := 0.0
	for row in rows:
		for p in (row["pts"] as Array):
			var v := p as Vector2
			if v.y > float(row["min_side"]) + 0.5:
				continue
			n += 1.0
			sy += v.x
			ss += v.y
			syy += v.x * v.x
			sys += v.x * v.y
	var a := 0.0
	var b := 0.0
	var den := n * syy - sy * sy
	if n >= 2.0 and absf(den) > 0.001:
		a = (n * sys - sy * ss) / den
		b = (ss - a * sy) / n
	var page := Vector2(UiHomeField.PAGE)
	var ref := bounds.size.y * float(UiHomeField.PIP_BASE_ZONE.position.y) / page.y
	_depth = {"key": key, "a": maxf(0.0, a), "b": b, "ref": ref, "rows": rows}
	return _depth


static func _depth_row(pts: Array[Vector2]) -> Dictionary:
	var lo := pts[0].x
	var hi := pts[pts.size() - 1].x
	var sum := 0.0
	var min_side := INF
	for p in pts:
		sum += p.x
		min_side = minf(min_side, p.y)
	return {"y_lo": lo, "y_hi": hi, "y_mid": sum / float(pts.size()), "min_side": min_side, "pts": pts.duplicate()}


## Red u kojem stoje stopala (baze reda ± malo; mjesto pored cvijeta je baza + SLOT_DY), ili -1.
func _row_index_at(feet_y: float) -> int:
	var rows := depth_rows()
	for i in rows.size():
		var row: Dictionary = rows[i]
		if feet_y >= float(row["y_lo"]) - 14.0 and feet_y <= float(row["y_hi"]) + 22.0:
			return i
	return -1


## Prolaz ispred reda i: korak naprijed od najbliže baze reda (najviše pola razmaka do sljedećeg
## reda, a za prednji red do vrha Pipovog pojasa).
func _aisle_y(i: int) -> float:
	var rows := depth_rows()
	var row: Dictionary = rows[i]
	var hi := float(row["y_hi"])
	var next_y := float(rows[i + 1]["y_lo"]) if i + 1 < rows.size() else float(_depth_model().get("ref", hi + 80.0))
	return hi + minf(AISLE_STEP * depth_scale_at(hi), maxf(8.0, (next_y - hi) * 0.45))


## Prolaz iza reda i (korak nazad od najdalje baze reda; najviše pola razmaka do reda iza).
func _aisle_back_y(i: int) -> float:
	var rows := depth_rows()
	var lo := float(rows[i]["y_lo"])
	var step := AISLE_STEP * depth_scale_at(lo)
	if i > 0:
		step = minf(step, maxf(8.0, (lo - float(rows[i - 1]["y_hi"])) * 0.45))
	return lo - step


## Uspravna kolona na x kroz red i između y_top i y_bottom je slobodna (nijedan cvijet reda s bazom
## u tom pojasu nije bliže od pola cvijeta + pola Pipa).
func _column_free(i: int, x: float, y_top: float, y_bottom: float) -> bool:
	var row: Dictionary = depth_rows()[i]
	var pw := float(UiHomeField.PIP_SIZE) * depth_scale_at(float(row["y_mid"])) * PIP_BODY_HALF
	for f in _meadow_flowers():
		if f.is_queued_for_deletion():
			continue
		var b := _spot_base(f)
		if b.y < y_top or b.y > y_bottom:
			continue
		if absf(b.x - x) < _flower_half(f) + pw:
			return false
	return true


## Vidljiva polovina cvijeta (★3, bez animacije) — prepreka za put i razmak do Pipa.
func _flower_half(f: Control) -> float:
	return f.size.x * _layout_k() * FLOWER_BODY_HALF


## Gdje Pip stane da onjuši cvijet: bočno, na dubini cvijeta (malo ispred baze), na strani bližoj
## `from`; ako je ta strana van livade / pod chromeom / udara susjedni cvijet → druga strana; ako su
## obje zauzete → malo ispred cvijeta.
func _slot_for_flower(flower: Control, from: Vector2) -> Vector2:
	var base := _spot_base(flower)
	var s := depth_scale_at(base.y)
	var fw := _flower_half(flower)
	var pw := float(UiHomeField.PIP_SIZE) * s * PIP_BODY_HALF
	var off := fw + pw + 6.0 * s
	var y := base.y + SLOT_DY * s
	var first := -1.0 if from.x < base.x else 1.0
	for dir in [first, -first]:
		var p := Vector2(base.x + float(dir) * off, y)
		if _slot_free(p, flower, s):
			return p
	var w := _meadow_bounds().size.x
	var half_box := float(UiHomeField.PIP_SIZE) * s * 0.5
	return Vector2(clampf(base.x + first * fw * 0.5, half_box, w - half_box), base.y + (SLOT_DY + 30.0) * s)


## Mjesto za Pipa: kutija unutar livade, ne pod chromeom (KEEPOUT, skaliran kao pojas), ne u
## drugom cvijetu iste dubine.
func _slot_free(feet: Vector2, target: Control, s: float) -> bool:
	var bounds := _meadow_bounds()
	var box := float(UiHomeField.PIP_SIZE) * s
	if feet.x - box * 0.5 < 0.0 or feet.x + box * 0.5 > bounds.size.x:
		return false
	var rect := Rect2(feet - Vector2(box * 0.5, box), Vector2(box, box))
	var page := Vector2(UiHomeField.PAGE)
	var kx := bounds.size.x / page.x
	var ky := bounds.size.y / page.y
	for zone in UiHomeField.KEEPOUT:
		var z := Rect2(zone)
		if rect.intersects(Rect2(z.position * Vector2(kx, ky), z.size * Vector2(kx, ky))):
			return false
	var pw := float(UiHomeField.PIP_SIZE) * s * PIP_BODY_HALF
	for f in _meadow_flowers():
		if f == target or f.is_queued_for_deletion():
			continue
		var b := _spot_base(f)
		if absf(b.y - feet.y) < 40.0 * s and absf(b.x - feet.x) < _flower_half(f) + pw:
			return false
	return true


## x na kojem Pip prelazi red i: slobodan razmak (cvijeće reda prošireno za pola Pipa na toj
## dubini), tačka najbliža idealnoj liniji.
func _free_x(i: int, ideal: float) -> float:
	var row: Dictionary = depth_rows()[i]
	var s := depth_scale_at(float(row["y_mid"]))
	var pw := float(UiHomeField.PIP_SIZE) * s * PIP_BODY_HALF + 4.0
	var lo := float(UiHomeField.PIP_SIZE) * s * 0.5
	var hi := _meadow_bounds().size.x - lo
	var blocks: Array[Vector2] = []
	for f in _meadow_flowers():
		if f.is_queued_for_deletion():
			continue
		var b := _spot_base(f)
		if b.y < float(row["y_lo"]) - 1.0 or b.y > float(row["y_hi"]) + 1.0:
			continue
		var fw := _flower_half(f)
		blocks.append(Vector2(b.x - fw - pw, b.x + fw + pw))
	blocks.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var free: Array[Vector2] = []
	var cursor := lo
	for blk in blocks:
		if blk.x > cursor:
			free.append(Vector2(cursor, minf(blk.x, hi)))
		cursor = maxf(cursor, blk.y)
	if cursor < hi:
		free.append(Vector2(cursor, hi))
	var best := clampf(ideal, lo, hi)
	var best_d := INF
	for iv in free:
		if iv.y < iv.x:
			continue
		var c := clampf(ideal, iv.x, iv.y)
		if absf(c - ideal) < best_d:
			best_d = absf(c - ideal)
			best = c
	return best


## Put stopala od `from` do `to` (px livade): iz reda se izađe u prolaz prema cilju (nazad samo kad je
## ta kolona slobodna, inače naprijed), u red se ulazi iz prolaza na strani odakle Pip dolazi (isto
## pravilo), svaki red između se prelazi kroz slobodan razmak; iz pojasa se u polje (i nazad) ide
## uspravno do prolaza ispred prednjeg reda (pojas je sužen da Pip ne uđe pod Looks). Isti red →
## korak naprijed, prolazom, pa unutra. Uglovi zaobljeni. Oba kraja u pojasu → prava linija.
func _plan_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var rows := depth_rows()
	var pts: Array[Vector2] = [from]
	var tail: Array[Vector2] = []
	var a := from
	var b := to
	if not rows.is_empty():
		var front_y := _aisle_y(rows.size() - 1)
		var ra := _row_index_at(from.y)
		var rb := _row_index_at(to.y)
		if ra >= 0 and rb == ra:
			a = Vector2(from.x, _aisle_y(ra))
			b = Vector2(to.x, _aisle_y(ra))
			pts.append(a)
			tail.append(b)
		else:
			if ra >= 0:
				var ya := _aisle_y(ra)
				if to.y < from.y and _column_free(ra, from.x, _aisle_back_y(ra), from.y - 0.5):
					ya = _aisle_back_y(ra)
				a = Vector2(from.x, ya)
				pts.append(a)
			elif from.y > front_y and to.y < front_y:
				a = Vector2(from.x, front_y)
				pts.append(a)
			if rb >= 0:
				var yb := _aisle_y(rb)
				if from.y < to.y and _column_free(rb, to.x, _aisle_back_y(rb), to.y - 0.5):
					yb = _aisle_back_y(rb)
				b = Vector2(to.x, yb)
				tail.append(b)
			elif to.y > front_y and from.y < front_y:
				b = Vector2(to.x, front_y)
				tail.append(b)
		var lo := minf(a.y, b.y)
		var hi := maxf(a.y, b.y)
		var between: Array[int] = []
		for i in rows.size():
			if float(rows[i]["y_lo"]) > lo and float(rows[i]["y_hi"]) < hi:
				between.append(i)
		var back := a.y > b.y
		if back:
			between.reverse()
		for i in between:
			var row: Dictionary = rows[i]
			var f := clampf((float(row["y_mid"]) - a.y) / (b.y - a.y), 0.0, 1.0) if not is_equal_approx(a.y, b.y) else 0.5
			var x := _free_x(i, lerpf(a.x, b.x, f))
			var y_front := float(row["y_hi"]) + 10.0
			var y_back := float(row["y_lo"]) - 10.0
			pts.append(Vector2(x, y_front if back else y_back))
			pts.append(Vector2(x, y_back if back else y_front))
	pts.append_array(tail)
	pts.append(to)
	return _round_path(pts)


## Bez duplikata, uglovi zaobljeni kvadratnim Bézierom (PATH_CORNER, najviše pola kraćeg kraka).
static func _round_path(raw: Array[Vector2]) -> PackedVector2Array:
	var p: Array[Vector2] = []
	for v in raw:
		if p.is_empty() or p[p.size() - 1].distance_to(v) > 0.5:
			p.append(v)
	var out := PackedVector2Array()
	if p.is_empty():
		return out
	out.append(p[0])
	for i in range(1, p.size() - 1):
		var prev := p[i - 1]
		var c := p[i]
		var nxt := p[i + 1]
		var r := minf(PATH_CORNER, minf(prev.distance_to(c), c.distance_to(nxt)) * 0.5)
		if r < 2.0:
			out.append(c)
			continue
		var p0 := c + (prev - c).normalized() * r
		var p2 := c + (nxt - c).normalized() * r
		for k in 5:
			var t := float(k) / 4.0
			out.append(p0.lerp(c, t).lerp(c.lerp(p2, t), t))
	if p.size() > 1:
		out.append(p[p.size() - 1])
	return out


## Hod do stopala `dest` po planiranom putu; stalna „svjetska" brzina (na ekranu × skala dubine),
## kratko ubrzanje / kočenje (WALK_RAMP), trajanje u [dmin, dmax].
func _walk_to(dest: Vector2, speed: float, dmin: float, dmax: float, on_done: Callable) -> void:
	if meadow_pip == null:
		_pip_state = _PipState.NONE
		return
	var from := pip_feet()
	var pts := _plan_path(from, dest)
	_stop_wander()
	_walk_pts = pts
	_walk_cum = PackedFloat32Array([0.0])
	var total := 0.0
	for i in range(1, pts.size()):
		var mid := (pts[i - 1].y + pts[i].y) * 0.5
		total += pts[i - 1].distance_to(pts[i]) / depth_scale_at(mid)
		_walk_cum.append(total)
	_walk_i = 0
	var dir := 1.0
	for p in pts:
		if absf(p.x - from.x) > 2.0:
			dir = signf(p.x - from.x)
			break
	_set_pip_pose("walk", true, dir)
	var duration := clampf(total / maxf(1.0, speed), dmin, dmax)
	_wander_tween = create_tween()
	_wander_tween.tween_method(_set_walk_u, 0.0, 1.0, duration)
	_wander_tween.finished.connect(on_done, CONNECT_ONE_SHOT)


## Stalna brzina s mekim kretanjem / kočenjem u prvih i zadnjih WALK_RAMP vremena: brzina raste po
## (1 − cos) (bez trzaja na startu, kao stari SINE in-out), pa je put u rampi isti kao kod linearne
## (v·r/2) i srednji dio ide stalnom brzinom v.
static func _walk_ease(t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	if t > 0.5:
		return 1.0 - _walk_ease(1.0 - t)
	var r := WALK_RAMP
	var v := 1.0 / (1.0 - r)
	if t < r:
		return v * (t - r / PI * sin(PI * t / r)) * 0.5
	return v * (r * 0.5 + (t - r))


func _set_walk_u(u: float) -> void:
	if meadow_pip == null or _walk_pts.is_empty():
		return
	if _walk_pts.size() == 1:
		_set_pip_feet(_walk_pts[0])
		return
	var total := _walk_cum[_walk_cum.size() - 1]
	var target := _walk_ease(u) * total
	if _walk_i >= _walk_cum.size() - 1 or _walk_cum[_walk_i] > target:
		_walk_i = 0
	while _walk_i < _walk_cum.size() - 2 and _walk_cum[_walk_i + 1] < target:
		_walk_i += 1
	var seg := _walk_cum[_walk_i + 1] - _walk_cum[_walk_i]
	var t := 0.0 if seg <= 0.0 else clampf((target - _walk_cum[_walk_i]) / seg, 0.0, 1.0)
	_set_pip_feet(_walk_pts[_walk_i].lerp(_walk_pts[_walk_i + 1], t))


## Pojas u kojem Pip smije stajati — PIP_BASE_ZONE su koordinate NOGU, pa se
## pretvaraju u prostor gornjeg lijevog ugla i skaliraju s livadom.
func _pip_bounds() -> Rect2:
	var bounds := _meadow_bounds()
	var page := Vector2(UiHomeField.PAGE)
	var zone := Rect2(UiHomeField.PIP_BASE_ZONE)
	var sz := _pip_size()
	var left := bounds.size.x * (zone.position.x / page.x) - sz.x * 0.5
	var top := bounds.size.y * (zone.position.y / page.y) - sz.y
	var w := bounds.size.x * (zone.size.x / page.x)
	var h := bounds.size.y * (zone.size.y / page.y)
	return Rect2(Vector2(left, top), Vector2(maxf(w, 1.0), maxf(h, 1.0)))


func _restart_wander() -> void:
	_stop_wander()
	_last_sniff_id = 0
	if meadow_pip == null:
		_pip_state = _PipState.NONE
		return
	if _pip_hold:
		_pip_state = _PipState.NONE
		meadow_pip.visible = false
		return
	meadow_pip.visible = true
	meadow_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meadow_pip.z_index = PIP_Z_FRONT
	_place_pip_home()
	if _find_try():
		return
	# FIX-TEL-6b: Reduce motion — Pip stoji kod kuće (ne šeta ni ne njuši cvijeće).
	if not UiMotion.idle_loops():
		_pip_state = _PipState.NONE
		if meadow_pip.has_method("set_pose"):
			meadow_pip.call("set_pose", "idle", false)
		_life_still_schedule(_life.idle_gap())
		return
	if _admire_spot >= 0 and _life_allowed() and _start_admire():
		return
	_enter_pip_state(_PipState.WALK)


func _pip_size() -> Vector2:
	if meadow_pip and meadow_pip.size.x >= 8.0:
		return meadow_pip.size
	return Vector2(UiHomeField.PIP_SIZE, UiHomeField.PIP_SIZE)


func _clamp_pip_pos(pos: Vector2) -> Vector2:
	var safe := _pip_bounds()
	return Vector2(
		clampf(pos.x, safe.position.x, maxf(safe.position.x, safe.end.x)),
		clampf(pos.y, safe.position.y, maxf(safe.position.y, safe.end.y))
	)


func _meadow_flowers() -> Array[Control]:
	var out: Array[Control] = []
	for child in get_children():
		if child.is_in_group("meadow_flower") and child is Control:
			out.append(child as Control)
	return out


func _random_safe_pip_pos() -> Vector2:
	var safe := _pip_bounds()
	return Vector2(
		randf_range(safe.position.x, maxf(safe.position.x, safe.end.x)),
		randf_range(safe.position.y, maxf(safe.position.y, safe.end.y))
	)


## Gornji lijevi ugao Pipa (position) kad stoji pored cvijeta (FIX-TEL-9c: po x i y, ne više samo
## x stegnut u pojas). Testovi ga koriste da postave Pipa tačno uz cvijet.
func _pip_pos_for_flower(flower: Control) -> Vector2:
	return _slot_for_flower(flower, pip_feet()) - _pip_pivot()


## Šetnja ostaje u pojasu: tačka pojasa ispod cvijeta (kao prije 9c — „pogleda" cvijet odozdo).
func _band_pos_below(flower: Control) -> Vector2:
	var dest := flower.position + (flower.size - _pip_size()) * 0.5
	return _clamp_pip_pos(dest)


func _enter_pip_state(state: int) -> void:
	_stop_wander()
	_pip_state = state
	match state:
		_PipState.WALK:
			_start_walk()
		_PipState.SNIFF:
			_start_sniff()
		_PipState.SLEEP:
			_start_sleep()
		_PipState.IDLE:
			_start_idle()
		_:
			_pip_state = _PipState.NONE


func _pick_next_pip_state() -> void:
	if _open_season_id.is_empty() or meadow_pip == null or not meadow_pip.visible:
		_hide_pip_and_stop()
		return
	if _find_try():
		return
	# FIX-TEL-9c: Reduce motion — poslije posjete cvijetu Pip ostane gdje je (bez šetnje u mirovanju).
	# Build 24 · § 8.5: i dalje stoji (NONE), a tajmer mu povremeno promijeni samo izraz lica.
	if not UiMotion.idle_loops():
		var prev := _pip_state
		_stop_wander()
		_pip_state = _PipState.NONE
		_set_pip_pose("idle")
		var gap := _life.idle_gap()
		if prev == _PipState.SNIFF and _life_allowed() and _life.sneeze_roll():
			gap += _play_life_still(PipFieldLife.sneeze_anim(), "")
		_life_still_schedule(gap)
		return
	if _life_try(_pip_state):
		return
	_enter_pip_state(_weighted_next_state(_pip_state))


func _weighted_next_state(current: int) -> int:
	var options: Array[int] = []
	var weights: Array[float] = []
	if current != _PipState.WALK:
		options.append(_PipState.WALK)
		weights.append(PIP_WEIGHT_WALK)
	if current != _PipState.SNIFF:
		options.append(_PipState.SNIFF)
		weights.append(PIP_WEIGHT_SNIFF)
	if current != _PipState.SLEEP:
		options.append(_PipState.SLEEP)
		weights.append(PIP_WEIGHT_SLEEP)
	if current != _PipState.IDLE and pip_life_enabled:
		options.append(_PipState.IDLE)
		weights.append(PIP_WEIGHT_IDLE)
	if options.is_empty():
		return _PipState.WALK
	var total := 0.0
	for w in weights:
		total += w
	var roll := randf() * total
	var acc := 0.0
	for i in options.size():
		acc += weights[i]
		if roll <= acc:
			return options[i]
	return options[options.size() - 1]


## Odredište šetnje (gornji lijevi ugao) — uvijek u pojasu ispred cvijeća; ako je Pip u polju
## (poslije njuškanja), put ga vrati kroz prolaze.
func _pick_walk_dest() -> Vector2:
	var current := meadow_pip.position
	var dest: Vector2
	if randf() < 0.5:
		dest = _random_safe_pip_pos()
	else:
		var flowers := _meadow_flowers()
		if flowers.is_empty():
			dest = _random_safe_pip_pos()
		else:
			var flower: Control = flowers[randi() % flowers.size()]
			dest = _band_pos_below(flower)
	if dest.distance_to(current) >= PIP_MIN_MOVE:
		return dest
	for _i in 6:
		var alt := _random_safe_pip_pos()
		if alt.distance_to(current) >= PIP_MIN_MOVE:
			return alt
	return dest


## Stari ulaz (gornji lijevi ugao + trajanje) — sada isti hod po putu (FIX-TEL-9c).
func _tween_pip_to(dest: Vector2, duration: float, on_done: Callable) -> void:
	_walk_to(dest + _pip_pivot(), 1.0, duration, duration, on_done)


func _start_walk() -> void:
	if meadow_pip == null:
		_pip_state = _PipState.NONE
		return
	var dest := _pick_walk_dest() + _pip_pivot()
	_walk_to(dest, PIP_WALK_SPEED, PIP_WALK_MIN, PIP_WALK_MAX, _on_pip_move_finished)


func _pick_sniff_flower() -> Control:
	var flowers := _meadow_flowers()
	if flowers.is_empty():
		return null
	# FIX-TEL-8b: cvijet koji se upravo bere se ne njuši (njuškanje ne smije dirati berbu).
	var free: Array[Control] = []
	for flower in flowers:
		if not (flower as SeasonFieldFlower).is_picking():
			free.append(flower)
	if free.is_empty():
		return null
	var others: Array[Control] = []
	for flower in free:
		if flower.get_instance_id() != _last_sniff_id:
			others.append(flower)
	var pool: Array[Control] = others if not others.is_empty() else free
	return pool[randi() % pool.size()]


func _start_sniff() -> void:
	if meadow_pip == null:
		_pip_state = _PipState.NONE
		return
	var flower := _pick_sniff_flower()
	if flower == null:
		_start_sniff_idle()
		return
	_last_sniff_id = flower.get_instance_id()
	# FIX-TEL-9c: do samog cvijeta (po x i y, i u zadnji red), ne više samo ispod njega u pojasu.
	var dest := _slot_for_flower(flower, pip_feet())
	if pip_feet().distance_to(dest) <= PIP_SNIFF_NEAR * depth_scale_at(dest.y):
		_start_sniff_idle()
		return
	_walk_to(dest, PIP_SNIFF_SPEED, 0.8, PIP_SNIFF_WALK_MAX, _on_pip_move_finished)


## Pip stoji gdje je stao (FIX-TEL-9c: i u polju — ranije ga je stezanje vraćalo u pojas).
func _start_sniff_idle() -> void:
	_stop_wander()
	_pip_state = _PipState.SNIFF
	# Season Kit: Pip njuši (poza + nagib prema cvijetu), cvijet se nakloni i pusti polen
	# (ukras — ne s Reduce motion).
	var flower := instance_from_id(_last_sniff_id) as SeasonFieldFlower if _last_sniff_id != 0 else null
	var dir := 1.0
	if flower != null and is_instance_valid(flower) and meadow_pip:
		dir = 1.0 if _spot_base(flower).x >= pip_feet().x else -1.0
		if _kit and UiMotion.fx():
			flower.play_sniff()
	_set_pip_pose("sniff", false, dir)
	_wander_tween = create_tween()
	_wander_tween.tween_interval(randf_range(0.7, 1.4))
	_wander_tween.finished.connect(_on_pip_idle_finished, CONNECT_ONE_SHOT)


func _start_sleep() -> void:
	_stop_wander()
	_set_pip_pose("sleep")
	_wander_tween = create_tween()
	_wander_tween.tween_interval(randf_range(2.0, 5.0))
	_wander_tween.finished.connect(_on_pip_idle_finished, CONNECT_ONE_SHOT)


## Poza Pipa po FSM stanju (Season Kit). Sezone bez kita: samo hod (bez poza).
func _set_pip_pose(pose: String, walking: bool = false, tilt_dir: float = 1.0) -> void:
	# Pip spava → ambijent se smiri (0,35 za 1,2 s); budi se → nazad.
	if _ambient:
		_ambient.set_calm(_kit and pose == "sleep")
	if meadow_pip == null or not meadow_pip.has_method("set_pose"):
		return
	meadow_pip.call("set_pose", pose if _kit else "walk", walking and _kit, tilt_dir)


func _on_pip_move_finished() -> void:
	_wander_tween = null
	if _open_season_id.is_empty() or meadow_pip == null or not meadow_pip.visible:
		_hide_pip_and_stop()
		return
	if _pip_state == _PipState.SNIFF:
		_start_sniff_idle()
		return
	if _pip_state == _PipState.LIFE and not _life_pending.is_empty():
		var anim := _life_pending
		_life_pending = ""
		if anim == PipFieldLife.admire_anim():
			_admire_spot = -1
		_play_life(anim, "")
		return
	_pick_next_pip_state()


func _on_pip_idle_finished() -> void:
	_wander_tween = null
	_pick_next_pip_state()


# --- Build 24 · § 8.5 (D2): Pip živi na polju ---

## Interakcije samo na otvorenom polju kita koje prima tapove, s Pipom kao aktivnim ljubimcem
## (Mochi je crtež, ne rig), bez vodiča i dok se nijedan cvijet ne bere.
func _life_allowed() -> bool:
	if not pip_life_enabled or _pip_hold or not _kit or meadow_pip == null or not meadow_pip.visible:
		return false
	if _open_season_id.is_empty() or not is_harvest_on() or not meadow_pip.has_method("play_life"):
		return false
	if GameState.get_active_companion_id() != GameState.COMPANION_PIP:
		return false
	return not Guide.is_running() and not _any_flower_picking()


## Sezona za sezonsku interakciju ("" = ne sada): Ember Fen tek kad izađe (E1). Dok Pip drži
## poklon (G4, grana daily-streak), rekvizit bi se preklopio s oblačićem iznad glave.
func _season_life_id() -> String:
	if GameState.is_test_locked_season(_open_season_id):
		return ""
	if _pip_gift_pending():
		return ""
	return _open_season_id


## G4: Pip drži poklon (oblačić iznad glave) — GameState.pip_gift_kind. pip_gift_check zamjenjuje
## provjeru u testovima.
func _pip_gift_pending() -> bool:
	if pip_gift_check.is_valid():
		return bool(pip_gift_check.call())
	return GameState.has_method("pip_gift_kind") and not str(GameState.call("pip_gift_kind")).is_empty()


## Tačka odluke (kraj hoda / njuškanja / sna / klipa): divljenje → kihanje poslije njuškanja →
## sezonska kad je na redu. true = nešto je krenulo.
func _life_try(prev: int) -> bool:
	if not _life_allowed():
		return false
	if _admire_spot >= 0 and _start_admire():
		return true
	if prev == _PipState.SNIFF and _life.sneeze_roll():
		_play_life(PipFieldLife.sneeze_anim(), "")
		return true
	var sid := _season_life_id()
	if sid.is_empty():
		return false
	var anim := _life.pick_season(sid, false)
	if anim.is_empty():
		return false
	_play_life(anim, PipFieldLife.KIND_SEASON)
	return true


## Pip stoji (idle petlja) 3–7 s, pa odigra idle varijantu (težine, cooldown, nikad ista zaredom).
func _start_idle() -> void:
	_stop_wander()
	_pip_state = _PipState.IDLE
	_set_pip_pose("idle")
	_wander_tween = create_tween()
	_wander_tween.tween_interval(_life.idle_gap())
	_wander_tween.finished.connect(_on_pip_idle_gap_done, CONNECT_ONE_SHOT)


func _on_pip_idle_gap_done() -> void:
	_wander_tween = null
	if _life_allowed():
		var anim := _life.pick_idle(false)
		if not anim.is_empty():
			_play_life(anim, PipFieldLife.KIND_IDLE)
			return
	_pick_next_pip_state()


## Pip stoji i odigra klip života; poslije klipa + PIP_LIFE_REST FSM nastavlja.
func _play_life(anim: String, kind: String) -> void:
	_stop_wander()
	_pip_state = _PipState.LIFE
	if _ambient:
		_ambient.set_calm(false)
	var length := _play_life_clip(anim, kind)
	_wander_tween = create_tween()
	_wander_tween.tween_interval(maxf(0.2, length) + PIP_LIFE_REST)
	_wander_tween.finished.connect(_on_pip_idle_finished, CONNECT_ONE_SHOT)


## Reduce motion: isti klip bez promjene stanja (UiPip ga svede na izraz lica). Vraća dužinu.
func _play_life_still(anim: String, kind: String) -> float:
	return _play_life_clip(anim, kind)


func _play_life_clip(anim: String, kind: String) -> float:
	if not kind.is_empty():
		_life.mark_played(anim, kind)
	_life_plays += 1
	_life_log.append("%s|%s|%s" % [anim, kind, "rm" if UiPip.reduce_motion() else ""])
	if _life_log.size() > PIP_LIFE_LOG_MAX:
		_life_log.remove_at(0)
	return float(meadow_pip.call("play_life", anim, PIP_LIFE_DB))


## Cvijet je izrastao na otvorenom polju → Pip ode do njega i divi mu se. now: odmah ako Pip
## samo stoji ili spava (sleep.wake_on: flower_grown); inače na sljedećoj tački odluke.
func _note_flower_grown(flower: SeasonFieldFlower, now: bool) -> void:
	if flower == null or _reveal_u < 1.0 or not is_visible_in_tree():
		return
	_admire_spot = int(flower.get_meta("spot_index", -1))
	_admire_season = _open_season_id
	if not now:
		return
	if not UiMotion.idle_loops():
		if _pip_state == _PipState.NONE and _life_allowed():
			_on_life_still_tick()
		return
	if (_pip_state == _PipState.IDLE or _pip_state == _PipState.SLEEP) and _life_allowed():
		_start_admire()


## Cvijet na mjestu koje čeka divljenje (i dalje izrastao, ne bere se), ili null.
func _admire_flower() -> SeasonFieldFlower:
	if _admire_spot < 0 or _admire_season != _open_season_id:
		return null
	for f in _meadow_flowers():
		var flower := f as SeasonFieldFlower
		if int(flower.get_meta("spot_index", -1)) == _admire_spot and not flower.is_queued_for_deletion() \
				and not flower.is_picking() and not flower.grey:
			return flower
	return null


## Hod do cvijeta (behaviors flower.admire.walk_to) pa admire; blizu → odmah. false = cvijeta nema.
func _start_admire() -> bool:
	var flower := _admire_flower()
	if flower == null:
		_admire_spot = -1
		return false
	var anim := PipFieldLife.admire_anim()
	var dest := _slot_for_flower(flower, pip_feet())
	if not PipFieldLife.admire_walks() or pip_feet().distance_to(dest) <= PIP_SNIFF_NEAR * depth_scale_at(dest.y):
		_admire_spot = -1
		_play_life(anim, "")
		return true
	_last_sniff_id = 0
	_pip_state = _PipState.LIFE
	_walk_to(dest, PIP_SNIFF_SPEED, 0.8, PIP_SNIFF_WALK_MAX, _on_pip_move_finished)
	_life_pending = anim
	return true


func _kill_life_tween() -> void:
	if _life_tween:
		_life_tween.kill()
		_life_tween = null


## Reduce motion: tajmer lica dok Pip stoji (stanje NONE). Tap ga prekine (_stop_wander).
func _life_still_schedule(gap: float) -> void:
	_kill_life_tween()
	if meadow_pip == null or _open_season_id.is_empty():
		return
	_life_tween = create_tween()
	_life_tween.tween_interval(maxf(0.2, gap))
	_life_tween.finished.connect(_on_life_still_tick, CONNECT_ONE_SHOT)


func _on_life_still_tick() -> void:
	_kill_life_tween()
	if _pip_state != _PipState.NONE or meadow_pip == null or not meadow_pip.visible:
		return
	if UiMotion.idle_loops():
		# Reduce motion isključen dok Pip stoji: vrati ga u rutinu.
		if _life_allowed():
			_pick_next_pip_state()
		return
	var length := 0.0
	if _life_allowed():
		var anim := ""
		var kind := ""
		if _admire_flower() != null:
			anim = PipFieldLife.admire_anim()
		_admire_spot = -1
		if anim.is_empty():
			var sid := _season_life_id()
			if not sid.is_empty():
				anim = _life.pick_season(sid, true)
				kind = PipFieldLife.KIND_SEASON
		if anim.is_empty():
			anim = _life.pick_idle(true)
			kind = PipFieldLife.KIND_IDLE
		if not anim.is_empty():
			length = _play_life_still(anim, kind)
	_life_still_schedule(length + _life.idle_gap())


## Za testove: planer, dnevnik klipova („anim|vrsta|rm") i trenutni klip na Pipu.
func pip_life() -> PipFieldLife:
	return _life


func pip_life_log() -> PackedStringArray:
	return _life_log


func pip_life_plays() -> int:
	return _life_plays


func pip_life_clip() -> String:
	if meadow_pip == null or not meadow_pip.has_method("current_clip"):
		return ""
	return str(meadow_pip.call("current_clip"))


# --- Build 24 · § 12.5 (D7): Pip drži najbolji plijen ---

## Pip smije držati sjeme: otvoreno polje kita koje prima tapove i vidi se na ekranu, Pip je
## aktivni ljubimac, nema vodiča ni G4 poklona. Pregled sezone (pop-up u Shopu, preview_tier > 0)
## nikad: nalaz poslije runa pripada Homeu (review N-61).
func _find_allowed() -> bool:
	if not pip_find_enabled or _pip_hold or not _kit or meadow_pip == null or not meadow_pip.visible:
		return false
	if preview_tier > 0:
		return false
	if _open_season_id.is_empty() or not is_harvest_on() or not meadow_pip.has_method("hold_seed"):
		return false
	if GameState.get_active_companion_id() != GameState.COMPANION_PIP:
		return false
	return not Guide.is_running() and not _pip_gift_pending() and _field_on_screen()


## Polje je na ekranu (stranica Home u pageru, ne susjedna van ekrana).
func _field_on_screen() -> bool:
	if not is_visible_in_tree():
		return false
	return get_viewport_rect().has_point(get_global_transform_with_canvas() * (size * 0.5))


## Novi nalaz iz GameStatea (poslije runa) ili ostatak prekinutog držanja → Pip drži sjeme.
func _find_try() -> bool:
	if not _find_allowed():
		return false
	var pending: Dictionary = GameState.pip_best_find
	if not pending.is_empty():
		_find = pending.duplicate()
		_find_left = PIP_FIND_SEC
		GameState.pip_best_find = {}
	if _find.is_empty() or _find_left <= 0.0:
		_find = {}
		return false
	_stop_wander()
	_pip_state = _PipState.HOLD
	_last_sniff_id = 0
	_set_pip_pose("idle")
	meadow_pip.call("hold_seed", str(_find.get("type_id", "")))
	return true


## Svaki fizički frejm (polje otvoreno): držanje odbrojava samo na ekranu. Novi nalaz se pokaže
## odmah kad Pip stoji ili luta (ne usred njuškanja, sna, tapa, klipa ni divljenja).
func _tick_find(delta: float) -> void:
	if _pip_state == _PipState.HOLD:
		if not _field_on_screen():
			return
		_find_left -= delta
		if _find_left <= 0.0 or not _find_allowed():
			_end_find(false)
			_pick_next_pip_state()
		return
	if GameState.pip_best_find.is_empty():
		return
	if _pip_state == _PipState.NONE or _pip_state == _PipState.IDLE or _pip_state == _PipState.WALK:
		_find_try()


## Kraj držanja: Pip spremi sjeme; na tap i oblačić s nalazom.
func _end_find(show_bubble: bool) -> void:
	if meadow_pip != null and meadow_pip.has_method("drop_seed"):
		meadow_pip.call("drop_seed", true)
	if show_bubble and not _find.is_empty():
		_show_bubble(PipBestFind.bubble_text(_find, GameState.get_seed_display_name), meadow_pip)
	_find = {}
	_find_left = 0.0
	if _pip_state == _PipState.HOLD:
		_pip_state = _PipState.NONE


## Tap na Pipa dok drži sjeme: oblačić „Best find: …", pa uobičajena tap reakcija (_tap_pip).
func _show_find_on_tap() -> void:
	if _pip_state == _PipState.HOLD and not _find.is_empty():
		_end_find(true)


## Za testove: šta Pip drži ({} = ništa) i koliko još sekundi.
func pip_find() -> Dictionary:
	return _find.duplicate() if _pip_state == _PipState.HOLD else {}


func pip_find_left() -> float:
	return _find_left
