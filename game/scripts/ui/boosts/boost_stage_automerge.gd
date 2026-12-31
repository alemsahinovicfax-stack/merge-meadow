class_name BoostStageAutoMerge
extends BoostStage

## U3b · pozornica „Auto Merge" (shop-boosters/spec.md § 2 „Auto Merge — pozornica"; mockup
## js/arena.js autoScenario / stateAuto / simulateMuncher / planLoop / loopCut): mini Arena u kojoj
## se prsten značke pored Pipa puni kroz interval nivoa, par sjemenki dobije prsten partnera (nišan
## 0,25 s), poleti jedna prema drugoj po S-luku i spoji se u T2 (pop 0,26 s + vrtlog), dva puta po
## petlji, dok Muncher na drugoj strani polja jede druge sjemenke. Početak petlje = usipanje iz
## sredine dna, kraj = usisavanje (kao kraj sesije u Areni); Muncher blijedi 0,3 s na šavu.
## Sve je ČISTA funkcija vremena (`_render(t)`): čvorovi se grade unaprijed u `prepare_step()`, a
## AnimationPlayeri Pipa i Munchera su ručni (MANUAL) — pomjera ih samo `_render`, pa stoje kad
## pozornica stoji. Tiho (B1 A): bez play_pour_in (`seed_land`), play_merge_pop / pop() / Fx.play
## (tweenovi), Pip ima `still` i `sfx_budget = 0`; ArenaAutoMergeFx ne pušta zvuk.
## Svijet je mockupov 1093 × 978 (shop.js W / H) skaliran na 984 × 880 (xMidYMax slice, ×0,9), pa
## su koordinate scenarija iste kao u arena.js. Brojevi leta / nišana / popa / Munchera se čitaju iz
## igre (ArenaAutoMerge, ArenaSeedChip, ArenaAutoMergeBadge, ArenaAutoMergeFx, GameState, UiCamp).

## Svijet mockupa (shop.js: ArenaStage W 1093, H 978) — sve koordinate scenarija su u njemu.
const WORLD := Vector2(1093, 978)
## Visina polja Arene iz koje mockup uzima gornji dio (arena.js FIELD_REAL_H): livada se crta u toj
## visini, pa su brda i ograda gdje su i u igri; vidi se gornjih 978.
const FIELD_H := 1589.0
## Sjemenke: [id, indeks u rosteru sezone, tier, centar u svijetu] (arena.js autoScenario; roster
## Country Bloom: 0 clover, 1 daisy, 2 buttercup, 3 tulip, 4 sunflower). P1 / P2 su parovi Auto
## Mergea, X stoje, L jede Muncher.
const SEEDS: Array = [
	["P1a", 0, 1, Vector2(700, 330)],
	["P1b", 0, 1, Vector2(905, 505)],
	["P2a", 3, 1, Vector2(585, 770)],
	["P2b", 3, 1, Vector2(845, 800)],
	["X1", 1, 1, Vector2(1000, 300)],
	["X2", 2, 1, Vector2(560, 560)],
	["X3", 4, 2, Vector2(1005, 690)],
	["L1", 2, 1, Vector2(330, 450)],
	["L2", 1, 1, Vector2(140, 290)],
	["L3", 0, 1, Vector2(330, 700)],
]
## Parovi (indeksi u SEEDS): prva ostaje i postane T2, druga nestane.
const PAIRS: Array = [[0, 1], [2, 3]]
const MUNCH_TARGETS: Array = [7, 8, 9]
const MUNCH_START := Vector2(110, 560)
## Kad sezona nema dovoljno vrsta (ne bi smjelo): Country Bloom.
const ROSTER_FALLBACK: Array[String] = ["clover", "daisy", "buttercup", "tulip", "sunflower"]
const PIP_SKIN := "classic"

# Šav petlje (merge_arena_controller.gd POUR_STAGGER_SEC, VACUUM_FLY_SEC / _STAGGER_SEC /
# _END_SCALE — kontroler nema class_name, a preload bi vukao cijelu Arenu; arena.js VAC_LEAD).
const POUR_STAGGER := 0.04
const VAC_SEC := 0.38
const VAC_STAGGER := 0.05
const VAC_END_SCALE := 0.34
## Usisavanje počinje ovoliko prije kraja petlje (sve sjemenke stignu u vreću na vrijeme).
const VAC_LEAD := 0.9
## Usta vreće bez vreće: sredina dna polja (merge_arena_controller._bag_mouth_local).
const MOUTH_UP := 24.0
const MUNCHER_FADE := 0.3
## Petlja = max(2 × interval + 1,4 s, drugi spoj + 0,3 s + usisavanje) (spec § 2, arena.js).
const LOOP_TAIL := 1.4
const AFTER_LAND := 0.3
## Mirne slike (Reduce motion): pola sekunde prije punog prstena, pola leta, 0,3 s poslije spoja.
const STILL_BEFORE := 0.5
const STILL_AFTER := 0.3
## Vinjeta: isječak 980 × 300 je ovoliko iznad dna pozornice (osnova: 2).
const VIGNETTE_LIFT := 22.0
## Skok vremena veći od ovoga (seek, šav) = klip lika ispočetka do t; manji = advance.
const DRIVE_JUMP := 0.25

# z: z_index je globalan u canvas sloju, pa pozornica ne ide ispod 0 ni iznad Pipa iz pregleda Shopa
# (UiPip.HOST_LIFT 4 + dijelovi do 11 = 15, shop_screen.gd). Sjemenka u letu / usisu je samo iznad
# ostalih sjemenki (u Areni z 9, ovdje se ne preklapa s likovima); značka 6 i vrtlog 8 su iz njihovog
# _ready; Muncher kao Pip (dijelovi riga −4 … 9 → 0 … 13).
const Z_TOP := 1
const Z_PIP := UiPip.HOST_LIFT
const Z_MUNCHER := UiPip.HOST_LIFT

# Priprema (fps-budzet-godot.md § 9 pravilo 12: komad ≤ ~2,5 ms).
const MEADOW_STEP_USEC := 1500
const SIM_STEP_USEC := 1500
const SEEDS_PER_STEP := 4
## Tekstura cvijeta iz pozadinskog učitavanja — najviše ovoliko poziva, pa sinhrono.
const TEX_WAIT_POLLS := 120
const MUNCHER_CLIPS: Array[String] = [
	"m_hunt_front", "m_hunt_side", "m_hunt_back", "m_eat_front", "m_eat_side", "m_doze", "m_sleep_spot",
]
const PIP_CLIPS: Array[String] = ["merge_t2", "arena_idle"]

enum Phase {
	SEASON_DATA, SHELL, MUNCHER_DATA, PIP_DATA, MEADOW, PLANS, TEXTURES, SEEDS, ICON, BADGE,
	MUNCHER_ATLAS, MUNCHER, MUNCHER_CLIPS, PIP_ATLAS, PIP, PIP_CLIPS, DONE,
}

var _phase: int = Phase.SEASON_DATA
var _world: Control
var _meadow: _Meadow
var _seeds: Array[_Seed] = []
var _st: Array[_SeedState] = []
var _badge: ArenaAutoMergeBadge
var _swirl: _Swirl
var _muncher: MuncherRig
var _pip: UiPip
## Nivo → _Plan (vremena se računaju odmah, Muncher u prepare_step).
var _plans: Dictionary = {}
var _plan: _Plan
var _tex_queue: Array = []
var _tex_polls: int = 0
var _clip_i: int = 0
var _chip_season: String = ""
var _pip_t2_len: float = 0.6
var _doze_len: float = 0.9
# Zadnje postavljeno (čvor se dira samo kad se promijeni).
var _m_clip: String = ""
var _m_flip: bool = false
var _m_lt: float = -1.0
var _m_alpha: float = -1.0
var _p_anim: String = ""
var _p_lt: float = -1.0
var _badge_scale: float = -1.0


# --- BoostStage ---


func loop_sec() -> float:
	return _current_plan().length


func still_times() -> Array[float]:
	return _current_plan().stills


## Drugi par u letu (pola leta): par leti jedan prema drugom, Pip sa značkom (pun prsten) i Muncher
## su u donjem isječku 980 × 300. Muncher je u vinjeti na svim nivoima kao na Lv 1 u tom trenutku
## (dremne na mjestu L3 — na Lv 3–4 bi tada bio gore na polju, van isječka).
func vignette_time() -> float:
	return _current_plan().vignette_t


## Isječak malo više od dna: cijeli Muncher (uši) kod L3, a Pipova stopala ostaju unutra.
func vignette_offset() -> Vector2:
	return Vector2(2.0, UiBoosts.STAGE.y - UiBoosts.VIGNETTE.y - VIGNETTE_LIFT)


func is_prepared() -> bool:
	return _phase == Phase.DONE and _season_ready()


func prepare_step() -> bool:
	match _phase:
		Phase.SEASON_DATA:
			# Kit polja sezone (UiSeasons JSON + spoj s FIELDS): hladno ~40–90 ms jednom po procesu,
			# u igri ga Home i stranica Arene već drže — svoj komad, da ljuska ostane lagana.
			UiArenaV2.field(season_id)
			_phase = Phase.SHELL
		Phase.SHELL:
			_build_shell()
			_phase = Phase.MUNCHER_DATA
		Phase.MUNCHER_DATA:
			# Hladan proces: data() je JSON riga (u igri ga hub već učita sa stranicom Arene).
			MuncherRig.request_atlas()
			_doze_len = MuncherRig.anim_length("m_doze")
			_phase = Phase.PIP_DATA
		Phase.PIP_DATA:
			UiPip.request_atlas(PIP_SKIN)
			_pip_t2_len = UiPip.anim_length("merge_t2")
			_phase = Phase.MEADOW
		Phase.MEADOW:
			if _meadow.prepare_step(MEADOW_STEP_USEC):
				_meadow.visible = true
				_phase = Phase.PLANS
		Phase.PLANS:
			if _step_plans():
				_phase = Phase.TEXTURES
		Phase.TEXTURES:
			# Pečene sjemenke (ArenaChipBake) pravi stranica Arene u hubu; pozornica ih ne pokreće
			# (prvi frejm pečenja je 83–273 ms, fps-budzet § 6.1) — bez njih ista sjemenka crta StyleBox.
			if _step_textures():
				_phase = Phase.SEEDS
		Phase.SEEDS:
			if _step_seeds():
				_phase = Phase.ICON
		Phase.ICON:
			UiAssets.get_arena_icon("icon_auto_merge")
			_phase = Phase.BADGE
		Phase.BADGE:
			_build_badge()
			_phase = Phase.MUNCHER_ATLAS
		Phase.MUNCHER_ATLAS:
			if MuncherRig.atlas_ready():
				_phase = Phase.MUNCHER
		Phase.MUNCHER:
			_build_muncher()
			_phase = Phase.MUNCHER_CLIPS
		Phase.MUNCHER_CLIPS:
			if _step_muncher_clips():
				_phase = Phase.PIP_ATLAS
		Phase.PIP_ATLAS:
			UiPip.request_atlas(PIP_SKIN)
			if UiPip.atlas_ready(PIP_SKIN):
				_phase = Phase.PIP
		Phase.PIP:
			_build_pip()
			_phase = Phase.PIP_CLIPS
		Phase.PIP_CLIPS:
			if _step_pip_clips():
				_phase = Phase.DONE
				_plan = _plan_for(level)
		_:
			_step_season()
	return _phase == Phase.DONE and _season_ready()


func _level_changed() -> void:
	_plan = _plan_for(level)
	_m_clip = ""
	_p_anim = ""


func _season_changed() -> void:
	if _meadow == null:
		return   # ljuska još nije sagrađena: uzme season_id kad se gradi
	# Livada se gradi u komadima (DONE grana prepare_step); dok nije gotova je skrivena, inače bi
	# prvi _draw sagradio cijeli keš u jednom frejmu (22–29 ms).
	_meadow.want = season_id
	_meadow.set_season(season_id)
	if not _meadow.is_prepared():
		_meadow.visible = false
	_queue_textures()


func result() -> Dictionary:
	return {"pairs": _current_plan().pairs.size(), "every": UiCamp.auto_merge_interval(level), "loop": loop_sec()}


## Sakriven pa opet prikazan: UiPip je jednokratni klip odradio do kraja (_pause_hidden) — klipovi
## likova kreću ispočetka do t pri sljedećem _render. (Osnova zove svoj _notification sama.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_m_clip = ""
		_p_anim = ""


## Pozornica pripremljena van stabla: Pip (i značka) su se sagradili tek u svom _ready.
func _ready() -> void:
	if _pip != null and _pip.body != null:
		_setup_pip_players()
	if _phase == Phase.DONE:
		_m_clip = ""
		_p_anim = ""
		_render(_t)


func _render(at: float) -> void:
	if _phase != Phase.DONE:
		return
	var p := _current_plan()
	if p.sim == null:
		return
	var t := clampf(at, 0.0, p.length)
	var rm := UiMotion.on()
	# Mirna slika (Reduce motion, vinjeta): likovi u prvoj pozi, bez hoda (arena.js renderStill).
	var calm := rm or vignette_mode
	# Muncher i ono što je pojeo: vinjeta uzme Lv 1 u trenutku vinjete (vidi vignette_time).
	var mp := p
	var mt := t
	if vignette_mode:
		mp = _plan_for(1)
		mt = mp.vignette_t
	if mp.sim == null:
		return
	_base_states(mp.sim.eats, mt)
	var pip_anim := "arena_idle"
	var pip_lt := t
	var busy := false
	var pop_x := -1.0
	var swirl_at := Vector2.ZERO
	var swirl_k := -1.0
	for pr: _Pair in p.pairs:
		# Reduce motion: let je ravna linija 0,30 s (ArenaAutoMerge._start_flight, _calm).
		var fly := ArenaAutoMerge.FLY_CALM_SEC if rm else pr.fly
		var land := pr.fly_start + fly
		var a := _st[pr.a]
		var b := _st[pr.b]
		if t >= pr.aim and t < land:
			busy = true
		if t >= pr.fly_start and t - pr.fly_start < ArenaAutoMergeBadge.POP_SEC:
			pop_x = t - pr.fly_start
		if t >= pr.aim and t < pr.fly_start:
			a.partner = true
			b.partner = true
		elif t >= pr.fly_start and t < land:
			var u := clampf((t - pr.fly_start) / fly, 0.0, 1.0)
			var k := u if rm else _cubic_in_out(u)
			var lift := sin(PI * k)
			var arc := 0.0 if rm else minf(pr.dist * ArenaAutoMerge.ARC_FRAC, ArenaAutoMerge.ARC_MAX)
			var grow := 1.0 if rm else 1.0 + ArenaAutoMerge.FLY_GROW * lift
			_fly(a, pr.from_a, pr.meet, k, lift, arc, grow)
			_fly(b, pr.from_b, pr.meet, k, lift, arc, grow)
		elif t >= land:
			b.vis = false
			a.pos = pr.meet
			a.tier = 2
			var m_pop := t - land
			if not rm and m_pop < ArenaSeedChip.MERGE_POP_SEC:
				a.scale = _merge_pop(m_pop)
			a.merge_a = clampf(1.0 - m_pop / ArenaSeedChip.MERGE_POP_SEC, 0.0, 1.0)
			if not rm and m_pop < ArenaAutoMergeFx.SEC:
				swirl_at = pr.meet
				swirl_k = m_pop / ArenaAutoMergeFx.SEC
			if m_pop < _pip_t2_len:
				pip_anim = "merge_t2"
				pip_lt = m_pop
	_seam(p, t, rm)
	_apply_seeds()
	_apply_badge(p, t, busy, pop_x, rm)
	_apply_swirl(swirl_at, swirl_k)
	_apply_muncher(mp, mt, calm)
	if calm:
		_drive_pip("arena_idle", 0.0)
	else:
		_drive_pip(pip_anim, pip_lt)


# --- scenarij ---


func _current_plan() -> _Plan:
	var lv := clampi(level, 0, UiCamp.UP_LEVELS)
	if _plan == null or _plan.lv != lv:
		_plan = _plan_for(lv)
	return _plan


## Vremena nivoa (bez Munchera): nišan kad se tajmer napuni, let 0,32 + d/2400 s (≤ 0,55), petlja.
## Lv 0 = isto polje i dužina kao Lv 1, bez spojeva i bez značke.
func _plan_for(lv: int) -> _Plan:
	lv = clampi(lv, 0, UiCamp.UP_LEVELS)
	if _plans.has(lv):
		return _plans[lv]
	var p := _Plan.new()
	p.lv = lv
	p.every = UiCamp.auto_merge_interval(lv)
	var spacing := p.every if lv > 0 else UiCamp.auto_merge_interval(1)
	var pairs: Array[_Pair] = []
	var last_land := 0.0
	for k in PAIRS.size():
		var ids: Array = PAIRS[k]
		var pr := _Pair.new()
		pr.a = int(ids[0])
		pr.b = int(ids[1])
		pr.from_a = SEEDS[pr.a][3]
		pr.from_b = SEEDS[pr.b][3]
		pr.meet = (pr.from_a + pr.from_b) * 0.5
		pr.dist = pr.from_a.distance_to(pr.from_b)
		pr.fly = clampf(ArenaAutoMerge.FLY_MIN_SEC + pr.dist / ArenaAutoMerge.FLY_PX_PER_SEC,
			ArenaAutoMerge.FLY_MIN_SEC, ArenaAutoMerge.FLY_MAX_SEC)
		pr.aim = float(k + 1) * spacing
		pr.fly_start = pr.aim + ArenaAutoMerge.AIM_SEC
		pr.land = pr.fly_start + pr.fly
		last_land = maxf(last_land, pr.land)
		pairs.append(pr)
	p.length = maxf(2.0 * spacing + LOOP_TAIL, last_land + AFTER_LAND + VAC_LEAD)
	p.vac0 = p.length - VAC_LEAD
	if lv > 0:
		p.pairs = pairs
		var first := pairs[0]
		var stills: Array[float] = [spacing - STILL_BEFORE, first.fly_start + first.fly * 0.5, first.land + STILL_AFTER]
		p.stills = stills
		var second := pairs[pairs.size() - 1]
		p.vignette_t = second.fly_start + second.fly * 0.5
	else:
		var calm_stills: Array[float] = [p.length * 0.3, p.length * 0.55, p.length * 0.8]
		p.stills = calm_stills
		p.vignette_t = p.length * 0.5
	_plans[lv] = p
	return p


## Muncher za sve nivoe (iste dužine dijele simulaciju), u komadima ≤ SIM_STEP_USEC.
func _step_plans() -> bool:
	var t0 := Time.get_ticks_usec()
	for lv in range(0, UiCamp.UP_LEVELS + 1):
		var p := _plan_for(lv)
		if p.sim == null:
			p.sim = _shared_sim(p.length)
		if p.sim == null:
			var spots: Array[Vector2] = []
			for row: Array in SEEDS:
				spots.append(row[3])
			var targets: Array[int] = []
			for i: int in MUNCH_TARGETS:
				targets.append(i)
			p.sim = _MuncherSim.new(p.length, p.length - VAC_LEAD, MUNCH_START, spots, targets)
		if not p.sim.done():
			var left := SIM_STEP_USEC - (Time.get_ticks_usec() - t0)
			if left <= 0 or not p.sim.run(left):
				return false
		if not p.vac_ready:
			p.vac = _vac_list(p)
			p.vac_ready = true
	return true


func _shared_sim(length: float) -> _MuncherSim:
	for key: int in _plans:
		var other: _Plan = _plans[key]
		if other.sim != null and is_equal_approx(other.sim.length, length):
			return other.sim
	return null


## Sjemenke koje su na polju kad krene usisavanje (redom iz SEEDS, kao arena.js planLoop).
func _vac_list(p: _Plan) -> Array[int]:
	var out: Array[int] = []
	for i in SEEDS.size():
		var gone := false
		for pr: _Pair in p.pairs:
			if i == pr.b and p.vac0 >= pr.land:
				gone = true
		if p.sim.eats.has(i) and p.vac0 >= (p.sim.eats[i] as Vector2).y:
			gone = true
		if not gone:
			out.append(i)
	return out


func _base_states(eats: Dictionary, t: float) -> void:
	for i in _st.size():
		var s := _st[i]
		s.pos = SEEDS[i][3]
		s.scale = 1.0
		s.alpha = 1.0
		s.vis = true
		s.tier = int(SEEDS[i][2])
		s.partner = false
		s.merge_a = 0.0
		s.eaten = false
		s.top = false
	# Muncher jede: 0,5 s skala → 0,62, alfa → 0,4, zagriz (ArenaSeedChip.set_being_eaten), pa nestane.
	for key: int in eats:
		var e: Vector2 = eats[key]
		var s := _st[key]
		if t >= e.y:
			s.vis = false
		elif t >= e.x:
			var f := clampf((t - e.x) / maxf(0.001, e.y - e.x), 0.0, 1.0)
			s.scale = lerpf(1.0, ArenaSeedChip.EATEN_SCALE, f)
			s.alpha = lerpf(1.0, ArenaSeedChip.EATEN_ALPHA, f)
			s.eaten = true


## S-luk ArenaAutoMerge._place: svaka sjemenka skreće na svoju lijevu stranu, raste do 1,06.
func _fly(s: _SeedState, from: Vector2, meet: Vector2, k: float, lift: float, arc: float, grow: float) -> void:
	var pos := from.lerp(meet, k)
	var span := meet - from
	if arc > 0.0 and span.length_squared() > 1.0:
		var dir := span.normalized()
		pos += Vector2(-dir.y, dir.x) * arc * lift
	s.pos = pos
	s.scale = grow
	s.partner = true
	s.top = true


## Šav petlje (arena.js loopCut): usipanje iz usta vreće 0,42 s BACK OUT (Reduce motion: CUBIC),
## razmak 0,04 s, skala 0,6 → 1; usisavanje 0,9 s prije kraja, 0,38 s CUBIC IN, razmak 0,05 s,
## skala → 0,34. Kao ArenaSeedChip.play_pour_in / ArenaVacuumFly, ali bez tweena i bez zvuka.
func _seam(p: _Plan, t: float, rm: bool) -> void:
	var mouth := Vector2(WORLD.x * 0.5, WORLD.y - MOUTH_UP)
	for i in _st.size():
		var s := _st[i]
		if not s.vis:
			continue
		var d := float(i) * POUR_STAGGER
		if t < d:
			s.vis = false
			continue
		if t < d + ArenaSeedChip.POUR_SEC:
			var u := (t - d) / ArenaSeedChip.POUR_SEC
			var k := _cubic_out(u) if rm else _back_out(u)
			s.pos = mouth + (s.pos - mouth) * k
			s.scale *= ArenaSeedChip.POUR_START_SCALE + (1.0 - ArenaSeedChip.POUR_START_SCALE) * k
	for j in p.vac.size():
		var s := _st[p.vac[j]]
		if not s.vis:
			continue
		var t0 := p.vac0 + float(j) * VAC_STAGGER
		if t < t0:
			continue
		var k := (t - t0) / VAC_SEC
		if k >= 1.0:
			s.vis = false
			continue
		var e := k * k * k
		s.pos = s.pos.lerp(mouth, e)
		s.scale = lerpf(s.scale, VAC_END_SCALE, e)
		s.top = true
		s.partner = false


# --- primjena na čvorove (samo promjene) ---


func _apply_seeds() -> void:
	for i in _seeds.size():
		var s := _st[i]
		var c := _seeds[i]
		c.put(s.pos, s.scale, s.alpha, s.vis, Z_TOP if s.top else 0)
		if s.vis:
			c.show_tier(s.tier)
			c.show_ring(s.partner, s.merge_a)
			c.show_eaten(s.eaten)


## Prsten značke = napredak tajmera u intervalu (pun dok par nišani / leti); pop 1,12 kad let krene
## (ArenaAutoMergeBadge.pop: CUBIC OUT 40 %, CUBIC IN 60 % od 0,18 s; Reduce motion bez popa).
func _apply_badge(p: _Plan, t: float, busy: bool, pop_x: float, rm: bool) -> void:
	var show := p.every > 0.0
	var prog := 0.0
	if show:
		prog = 1.0 if busy else fposmod(t, p.every) / p.every
	_badge.set_state(show, prog, false)
	var s := 1.0
	if show and not rm and pop_x >= 0.0:
		s = _badge_pop(pop_x)
	if s != _badge_scale:
		_badge_scale = s
		_badge.scale = Vector2(s, s)


func _apply_swirl(at: Vector2, k: float) -> void:
	if k < 0.0:
		_swirl.hide_now()
	else:
		_swirl.show_at(at, _cubic_out(k))


func _apply_muncher(p: _Plan, t: float, calm: bool) -> void:
	var sim := p.sim
	var a := clampf(minf(t / MUNCHER_FADE, (p.length - t) / MUNCHER_FADE), 0.0, 1.0)
	if not sim.done():
		a = 0.0
	var on := a > 0.001
	if _muncher.visible != on:
		_muncher.visible = on
	if not on:
		return
	if a != _m_alpha:
		_m_alpha = a
		_muncher.modulate.a = a
	var i := sim.index(t)
	var at := sim.pos[i]
	if _muncher.position != at:
		_muncher.position = at
	var dir := int(sim.dirs[i])
	var state := int(sim.states[i])
	var side := dir == _MuncherSim.LEFT or dir == _MuncherSim.RIGHT
	var flip := side and dir == _MuncherSim.LEFT
	var hunt := "m_hunt_side" if side else ("m_hunt_back" if dir == _MuncherSim.UP else "m_hunt_front")
	if calm:
		_drive_muncher(hunt, flip, 0.0)
	elif state == _MuncherSim.EAT:
		_drive_muncher("m_eat_side" if side else "m_eat_front", flip, t - sim.starts[i])
	elif state == _MuncherSim.DOZE:
		var lt := t - sim.starts[i]
		if lt < _doze_len:
			_drive_muncher("m_doze", false, lt)
		else:
			_drive_muncher("m_sleep_spot", false, lt - _doze_len)
	else:
		_drive_muncher(hunt, flip, t)


## Klip Munchera na trenutak `lt`: isti klip i mali korak naprijed → advance (okine ključeve
## frejmova u rasponu); inače klip ispočetka pa advance do `lt`. Player je MANUAL.
func _drive_muncher(clip: String, flip: bool, lt: float) -> void:
	var body := _muncher.body
	if body == null:
		return
	if clip != _m_clip or flip != _m_flip or lt < _m_lt - 0.0001 or lt - _m_lt > DRIVE_JUMP:
		_muncher.play(clip, flip)
		body.seek(0.0, true)
		var eff := _clip_time(body, clip, lt)
		if eff > 0.0:
			body.advance(eff)
	elif lt > _m_lt:
		body.advance(lt - _m_lt)
	_m_clip = clip
	_m_flip = flip
	_m_lt = lt


func _drive_pip(anim: String, lt: float) -> void:
	if _pip == null or _pip.body == null:
		return
	var body := _pip.body
	if anim != _p_anim or lt < _p_lt - 0.0001 or lt - _p_lt > DRIVE_JUMP:
		if not body.has_animation(anim):
			_pip.pose(anim)   # rezerva — inače je klip u biblioteci iz prepare_step
		body.play(anim)
		body.seek(0.0, true)
		var eff := _clip_time(body, anim, lt)
		if eff > 0.0:
			body.advance(eff)
	elif lt > _p_lt:
		body.advance(lt - _p_lt)
	_p_anim = anim
	_p_lt = lt


static func _clip_time(body: AnimationPlayer, clip: String, lt: float) -> float:
	var anim: Animation = null
	if body.has_animation(clip):
		anim = body.get_animation(clip)
	if anim == null or anim.length <= 0.0:
		return lt
	if anim.loop_mode != Animation.LOOP_NONE:
		return fposmod(lt, anim.length)
	return minf(lt, anim.length)


# --- gradnja (prepare_step) ---


func _build_shell() -> void:
	_world = Control.new()
	_world.name = "ArenaWorld"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.size = WORLD
	var k := maxf(UiBoosts.STAGE.x / WORLD.x, UiBoosts.STAGE.y / WORLD.y)
	_world.scale = Vector2(k, k)
	_world.position = Vector2((UiBoosts.STAGE.x - WORLD.x * k) * 0.5, UiBoosts.STAGE.y - WORLD.y * k)
	content.add_child(_world)
	_meadow = _Meadow.new()
	_meadow.name = "Meadow"
	_meadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meadow.want = season_id
	_meadow.size = Vector2(WORLD.x, FIELD_H)
	_meadow.visible = false
	_meadow.set_season(season_id)
	_world.add_child(_meadow)
	_st.clear()
	for i in SEEDS.size():
		_st.append(_SeedState.new())
	_queue_textures()


## Teksture cvijeća sezone (T1 i T2) u pozadinskom threadu; uzimaju se jedna po komadu.
func _queue_textures() -> void:
	var types := _season_types()
	FlowerAssets.prefetch(types, 1)
	FlowerAssets.prefetch(types, 2)
	_tex_queue.clear()
	_tex_polls = 0
	for tier in [1, 2]:
		for type_id in types:
			_tex_queue.append([type_id, tier])


func _step_textures() -> bool:
	if _tex_queue.is_empty():
		return true
	var item: Array = _tex_queue[0]
	var path := "%s%s_t%d.svg" % [FlowerAssets.DIR, str(item[0]), int(item[1])]
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS \
			and _tex_polls < TEX_WAIT_POLLS:
		_tex_polls += 1
		return false
	_tex_polls = 0
	FlowerAssets.get_texture(str(item[0]), int(item[1]))
	_tex_queue.pop_front()
	return _tex_queue.is_empty()


## Vrste po indeksu rostera (Country Bloom: clover, daisy, buttercup, tulip, sunflower).
func _season_types() -> Array[String]:
	var roster := SeedCatalog.types_for_season(season_id)
	var src: Array[String] = roster if roster.size() >= ROSTER_FALLBACK.size() else ROSTER_FALLBACK
	var out: Array[String] = []
	for i in ROSTER_FALLBACK.size():
		out.append(src[i])
	return out


func _step_seeds() -> bool:
	var types := _season_types()
	var made := 0
	while _seeds.size() < SEEDS.size() and made < SEEDS_PER_STEP:
		var i := _seeds.size()
		var row: Array = SEEDS[i]
		var chip := _Seed.new()
		chip.name = "Seed_%s" % str(row[0])
		chip.setup(i, types[int(row[1])], row[3], int(row[2]))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.add_child(chip)
		_seeds.append(chip)
		made += 1
	if _seeds.size() < SEEDS.size():
		return false
	# Prsten (partner / spoj) parova unaprijed — inače bi ga _render napravio pri prvom nišanu.
	for ids: Array in PAIRS:
		_seeds[int(ids[0])].prebuild_ring()
		_seeds[int(ids[1])].prebuild_ring()
	_chip_season = season_id
	return true


func _build_badge() -> void:
	var pip_pos := UiArena.pip_position(WORLD, false)
	_badge = ArenaAutoMergeBadge.new()
	_badge.name = "AutoMergeBadge"
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.size = Vector2(ArenaAutoMergeBadge.SIDE, ArenaAutoMergeBadge.SIDE)
	_badge.pivot_offset = _badge.size * 0.5
	_world.add_child(_badge)
	_badge.place_by_pip(Rect2(pip_pos, Vector2(UiArena.PIP_SIZE, UiArena.PIP_SIZE)), false)
	_swirl = _Swirl.new()
	_swirl.name = "AutoMergeSwirl"
	_swirl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swirl.size = Vector2(ArenaAutoMergeFx.R_TO, ArenaAutoMergeFx.R_TO) * 2.2
	_swirl.pivot_offset = _swirl.size * 0.5
	_world.add_child(_swirl)
	_swirl.hide_now()


func _build_muncher() -> void:
	_muncher = MuncherRig.new()
	_muncher.name = "Muncher"
	_muncher.build()
	_muncher.z_index = Z_MUNCHER
	_muncher.position = MUNCH_START
	_world.add_child(_muncher)
	_pin(_muncher.body)
	_pin(_muncher.overlay)


## Klipovi Munchera u biblioteku (JSON → Animation), jedan po komadu.
func _step_muncher_clips() -> bool:
	if _clip_i < MUNCHER_CLIPS.size():
		_muncher.play(MUNCHER_CLIPS[_clip_i])
		_clip_i += 1
		return false
	_muncher.play("m_hunt_front")
	_muncher.body.seek(0.0, true)
	_m_clip = ""
	_clip_i = 0
	return true


func _build_pip() -> void:
	_pip = UiPip.new()
	_pip.name = "Pip"
	_pip.view = "front"
	_pip.skin = PIP_SKIN
	_pip.follow_equipped = false
	# Tih: `still` gasi zvuk iz klipa i povratak u petlju poslije reakcije; sfx_budget 0 isto.
	_pip.still = true
	_pip.sfx_budget = 0
	_pip.box_px = UiArena.PIP_SIZE
	_pip.z_index = Z_PIP
	var pip_pos := UiArena.pip_position(WORLD, false)
	_pip.position = pip_pos + Vector2(UiArena.PIP_SIZE * 0.5, UiArena.PIP_SIZE)
	_world.add_child(_pip)


func _step_pip_clips() -> bool:
	if _pip.body == null:
		return true   # van stabla: Pip se gradi u svom _ready, a klipove sredi naš _ready
	if _clip_i < PIP_CLIPS.size():
		_pip.pose(PIP_CLIPS[_clip_i])
		_clip_i += 1
		return false
	_setup_pip_players()
	_clip_i = 0
	return true


func _setup_pip_players() -> void:
	for id in PIP_CLIPS:
		if not _pip.body.has_animation(id):
			_pip.pose(id)
	_pin(_pip.body)
	_pin(_pip.overlay)
	_pin(_pip.skin_layer)
	_p_anim = ""


static func _pin(player: AnimationPlayer) -> void:
	if player != null:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


## Poslije nove sezone: livada u komadima, teksture, pa nove vrste na sjemenkama.
func _step_season() -> void:
	if not _meadow.is_prepared():
		if _meadow.prepare_step(MEADOW_STEP_USEC):
			_meadow.visible = true
		return
	if not _meadow.visible:
		_meadow.visible = true
	if not _step_textures():
		return
	if _chip_season != season_id:
		var types := _season_types()
		for i in _seeds.size():
			_seeds[i].retype(types[int(SEEDS[i][1])])
		_chip_season = season_id


func _season_ready() -> bool:
	return _meadow != null and _meadow.is_prepared() and _tex_queue.is_empty() and _chip_season == season_id


# --- testovi ---


## Ime faze pripreme (testovi: koji komad je koliko trajao).
func prepare_phase() -> String:
	return str(Phase.keys()[_phase])


## Stanje poslije zadnjeg _render, u koordinatama pozornice (testovi, alati).
func debug_state() -> Dictionary:
	var seeds := {}
	for i in _seeds.size():
		var c := _seeds[i]
		seeds[str(SEEDS[i][0])] = {
			"pos": _to_stage(c.get_center()), "scale": c.scale.x, "alpha": c.modulate.a, "visible": c.visible,
			"tier": c.tier, "ring": c.ring_kind(), "eaten": c.is_being_eaten(), "z": c.z_index,
		}
	var out := {"seeds": seeds, "built": _phase == Phase.DONE}
	if _muncher != null:
		out["muncher"] = {"pos": _to_stage(_muncher.position), "alpha": _muncher.modulate.a,
			"visible": _muncher.visible, "clip": _muncher.clip, "view": _muncher.view}
	if _badge != null:
		out["badge"] = {"visible": _badge.visible, "progress": _badge.get_progress(), "scale": _badge.scale.x,
			"pos": _to_stage(_badge.position + _badge.size * 0.5)}
	if _swirl != null:
		out["swirl"] = {"visible": _swirl.visible}
	if _pip != null:
		out["pip"] = {"anim": _p_anim, "pos": _to_stage(_pip.position)}
	return out


func _to_stage(world_pos: Vector2) -> Vector2:
	if _world == null:
		return world_pos
	return content.position + _world.position + world_pos * _world.scale.x


# --- krivulje (iste kao Tween / arena.js E) ---


static func _cubic_in_out(x: float) -> float:
	if x < 0.5:
		return 4.0 * x * x * x
	var f := -2.0 * x + 2.0
	return 1.0 - f * f * f * 0.5


static func _cubic_out(x: float) -> float:
	var f := 1.0 - x
	return 1.0 - f * f * f


static func _back_out(x: float) -> float:
	var s := 1.70158
	var f := x - 1.0
	return 1.0 + (s + 1.0) * f * f * f + s * f * f


## ArenaSeedChip.play_merge_pop: 1 → 1,3 CUBIC OUT (40 % od 0,26 s), pa → 1 BACK OUT (60 %).
static func _merge_pop(mp: float) -> float:
	var up := ArenaSeedChip.MERGE_POP_SEC * 0.4
	if mp < up:
		return lerpf(1.0, ArenaSeedChip.MERGE_POP_SCALE, _cubic_out(mp / up))
	var k := clampf((mp - up) / (ArenaSeedChip.MERGE_POP_SEC * 0.6), 0.0, 1.0)
	return lerpf(ArenaSeedChip.MERGE_POP_SCALE, 1.0, _back_out(k))


static func _badge_pop(x: float) -> float:
	var up := ArenaAutoMergeBadge.POP_SEC * 0.4
	if x < up:
		return lerpf(1.0, ArenaAutoMergeBadge.POP_PEAK, _cubic_out(x / up))
	var k := clampf((x - up) / (ArenaAutoMergeBadge.POP_SEC * 0.6), 0.0, 1.0)
	return lerpf(ArenaAutoMergeBadge.POP_PEAK, 1.0, k * k * k)


# --- pomoćne klase ---


class _Pair:
	extends RefCounted

	var a: int = 0
	var b: int = 0
	var from_a := Vector2.ZERO
	var from_b := Vector2.ZERO
	var meet := Vector2.ZERO
	var dist: float = 0.0
	var aim: float = 0.0
	var fly_start: float = 0.0
	var fly: float = 0.0
	var land: float = 0.0


class _Plan:
	extends RefCounted

	var lv: int = 0
	var every: float = 0.0
	var length: float = 10.0
	var pairs: Array[_Pair] = []
	var stills: Array[float] = []
	var vignette_t: float = 0.0
	var vac0: float = 0.0
	var vac: Array[int] = []
	var vac_ready: bool = false
	var sim: _MuncherSim = null


## Stanje jedne sjemenke na trenutak t (prije primjene na čvor).
class _SeedState:
	extends RefCounted

	var pos := Vector2.ZERO
	var scale: float = 1.0
	var alpha: float = 1.0
	var vis: bool = true
	var tier: int = 1
	var partner: bool = false
	var merge_a: float = 0.0
	var eaten: bool = false
	var top: bool = false


## Prava sjemenka Arene; stanje se postavlja direktno (bez tweenova set_being_eaten / play_merge_pop
## i bez dodira), i samo kad se promijeni.
class _Seed:
	extends ArenaSeedChip

	var _shown_center := Vector2(INF, INF)
	var _shown_scale: float = -1.0
	var _shown_alpha: float = -1.0

	func put(c: Vector2, s: float, a: float, on: bool, z: int) -> void:
		if visible != on:
			visible = on
		if not on:
			return
		if c != _shown_center:
			_shown_center = c
			set_center(c)
		if s != _shown_scale:
			_shown_scale = s
			scale = Vector2(s, s)
		if a != _shown_alpha:
			_shown_alpha = a
			modulate.a = a
		if z_index != z:
			z_index = z

	func show_tier(t: int) -> void:
		if tier != t:
			set_tier(t)

	## Prsten partnera (nišan / let — isti mint jezik) i prsten spoja (alfa 1 → 0 za 0,26 s).
	func show_ring(partner: bool, merge_a: float) -> void:
		var m := maxf(merge_a, 0.0)
		if partner == _auto_aimed and m == _merge_ring:
			return
		_auto_aimed = partner
		_merge_ring = m
		_update_ring()

	func show_eaten(on: bool) -> void:
		if _being_eaten != on:
			_being_eaten = on
			_redraw()

	func prebuild_ring() -> void:
		_ensure_ring()

	func retype(id: String) -> void:
		if id == type_id:
			return
		type_id = id
		_rarity = GameState.get_seed_rarity(id)
		_redraw()

	func ring_kind() -> int:
		return _ring.kind if _ring != null and _ring.visible else ArenaChipDraw.Ring.NONE


## Livada Arene za sezonu pozornice: _ready livade bi inače postavio aktivnu sezonu igrača.
class _Meadow:
	extends ArenaMeadowBg

	var want: String = ""

	func set_season(id: String) -> void:
		super.set_season(want if not want.is_empty() else id)


## Vrtlog auto spoja (ArenaAutoMergeFx) vođen vremenom pozornice umjesto tweena.
class _Swirl:
	extends ArenaAutoMergeFx

	func show_at(at: Vector2, k: float) -> void:
		var p := at - size * 0.5
		if position != p:
			position = p
		if not visible:
			visible = true
		if k != _t:
			_t = k
			queue_redraw()

	func hide_now() -> void:
		if visible:
			visible = false
		_t = 1.0


## Muncher kroz cijelu petlju, unaprijed (arena.js simulateMuncher): 120 uzoraka u sekundi —
## položaj usta, smjer, stanje i početak stanja. Jede mete redom (36 × 0,35 px od sjemenke =
## zagriz), 0,5 s po zalogaju; zalogaj koji ne bi završio prije usisavanja ne počinje (dremne).
## Računa se u komadima (run), pa je _render samo čitanje uzorka.
class _MuncherSim:
	extends RefCounted

	const DT := 1.0 / 120.0
	const BITE_FRAC := 0.35
	const HUNT := 0
	const EAT := 1
	const DOZE := 2
	const LEFT := 0
	const RIGHT := 1
	const DOWN := 2
	const UP := 3

	var length: float = 0.0
	var until: float = 0.0
	var pos := PackedVector2Array()
	var dirs := PackedByteArray()
	var states := PackedByteArray()
	var starts := PackedFloat32Array()
	## Indeks sjemenke → Vector2(početak, kraj zalogaja).
	var eats: Dictionary = {}

	var _spots: Array[Vector2] = []
	var _targets: Array[int] = []
	var _n: int = 0
	var _k: int = 0
	var _x := Vector2.ZERO
	var _dir: int = RIGHT
	var _state: int = HUNT
	var _state_t0: float = 0.0
	var _ti: int = 0
	var _eat_t0: float = 0.0
	var _turn_t: float = -1.0
	var _speed: float = 0.0
	var _bite: float = 0.0
	var _eat_sec: float = 0.0
	var _side_ratio: float = 0.8
	var _turn_min: float = 0.2

	func _init(p_length: float, p_until: float, start: Vector2, spots: Array[Vector2], targets: Array[int]) -> void:
		length = p_length
		until = p_until
		_x = start
		_spots = spots
		_targets = targets
		_speed = GameState.ARENA_PEST_SPEED
		_bite = GameState.ARENA_PEST_EAT_RADIUS * BITE_FRAC
		_eat_sec = GameState.ARENA_PEST_EAT_DURATION
		_side_ratio = ArenaPest.SIDE_RATIO
		_turn_min = ArenaPest.VIEW_MIN_SEC
		_n = int(floorf(p_length / DT + 0.000001)) + 1
		pos.resize(_n)
		dirs.resize(_n)
		states.resize(_n)
		starts.resize(_n)

	func done() -> bool:
		return _k >= _n

	func index(t: float) -> int:
		return clampi(roundi(t / DT), 0, _n - 1)

	## Računa dok ne prođe `budget_usec`; true kad je gotovo.
	func run(budget_usec: int) -> bool:
		var t0 := Time.get_ticks_usec()
		while _k < _n:
			_step()
			if (_k & 63) == 0 and Time.get_ticks_usec() - t0 >= budget_usec:
				break
		return _k >= _n

	func _step() -> void:
		var t := float(_k) * DT
		if _state == HUNT and t + _eat_sec > until:
			_state = DOZE
			_state_t0 = t
		if _state == HUNT:
			if _ti >= _targets.size():
				_state = DOZE
				_state_t0 = t
			else:
				var id := _targets[_ti]
				var d := _spots[id] - _x
				var dist := d.length()
				if dist <= _bite:
					_state = EAT
					_state_t0 = t
					_eat_t0 = t
					eats[id] = Vector2(t, t + _eat_sec)
				else:
					var nd := _dir_of(d)
					if nd != _dir and t - _turn_t > _turn_min:
						_dir = nd
						_turn_t = t
					_x += d / dist * minf(dist, _speed * DT)
		elif _state == EAT:
			if t - _eat_t0 >= _eat_sec:
				_ti += 1
				_state = HUNT if _ti < _targets.size() else DOZE
				_state_t0 = t
		pos[_k] = _x
		dirs[_k] = _dir
		states[_k] = _state
		starts[_k] = _state_t0
		_k += 1

	## Pogled lova kao ArenaPest._update_hunt_view (bočno kad |dx| ≥ 0,8 |dy|).
	func _dir_of(d: Vector2) -> int:
		if absf(d.x) >= _side_ratio * absf(d.y):
			return LEFT if d.x < 0.0 else RIGHT
		return DOWN if d.y > 0.0 else UP
