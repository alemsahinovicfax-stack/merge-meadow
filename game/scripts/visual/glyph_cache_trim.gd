class_name GlyphCacheTrim
extends RefCounted

## Katalog #140 / #142, optimizacija-memorija-start-paket § 3.6.1: raspored teksta (shaping) u Godotu uvijek
## rasterizuje glifove u keš fonta na oversamplingu 1,0, a tekst se crta iz keša u oversamplingu ekrana
## (širina / 1080). Na telefonu koji nije širok tačno 1080 px keš na 1,0 tada samo drži slike glifova koje
## se nikad ne crtaju (CPU kopija u static memoriji). trim_if_needed() ih briše; crtanje ide iz svog keša (isti
## pikseli), a raspored keš na 1,0 napravi ponovo samo za tekst koji se ponovo rasporedi (iste mjere →
## isti raspored). Na ekranu od 1080 px je keš na 1,0 i keš za crtanje — tada se ne dira ništa.
## Cijena: tekst koji se ponovo rasporedi (npr. hub poslije runa) ponovo rasterizuje svoje glifove na 1,0 —
## ponovna gradnja huba +70–110 ms CPU (+5–8 %) na opterećenom laptopu (izvještaj § 3.6.1); za hub to vraća
## predgrijavanje na lootu (niže).
## clear_textures (mjere ostaju, slike ne) NE pomaže: raspored ponovo napravi slike, a crtanje iz takvog keša na
## 1080 px (sklopivi telefon) daje pokvaren tekst (katalog #144).
##
## Zajednički unos (Q-01, katalog #420): ključ unosa je veličina × 64 za raspored (1,0) i veličina × m za crtanje
## (m = oversampling × 64, npr. 30 na ekranu od 506 px). Kad je k × 64 = n × m, tekst od n px se crta iz unosa
## rasporeda od k px (Godot ne pravi poseban unos) — npr. „Play" od 64 px na m = 30 iz unosa teksta od 30 px.
## Brisanje tog unosa obriše teksture iz kojih je tekst već nacrtan: slova postanu puni pravougaonici boje teksta
## dok se čvor ne precrta. Takvi unosi se ne brišu (shared_with_draw); veličine n koje su bile na rasporedu se
## pamte (i kad je njihov unos obrisan, tekst je i dalje nacrtan).
##
## Predgrijavanje (katalog #195, § 3.6.2): glifovi koje je hub imao na 1,0 se pamte (pri brisanju dok je hub na
## ekranu i kad hub izlazi). Loot ekran ih ponovo rasterizuje malo po malo (PREWARM_BUDGET_MS po frejmu, poslije
## PREWARM_DELAY_S), a brisanje čeka dok je loot u stablu i HOLD_AFTER_S poslije — povratak na hub tada ne
## rasterizuje glifove na 1,0 ponovo u frejmu gradnje.

const NUNITO := preload("res://assets/fonts/nunito/Nunito-Variable.ttf")
## Koliko često se briše (Timer u SceneRouteru). Novi tekst između dva brisanja ponovo napuni dio keša.
const PERIOD_S := 10.0
## Razlika od 1,0 ispod ove = isti keš (oversampling se zaokružuje na 1/64).
const SAME_EPS := 0.01
## Stres-test (MM_GLYPH_TRIM=force u smokeovima): briše svakih FORCE_PERIOD_S i kad nije potrebno — raspored
## teksta mora ostati ispravan. Unos iz kog se crta ne briše ni force (Q-01, katalog #420; na 1,0 je to svaki unos).
const FORCE_PERIOD_S := 0.5
## Loot ekran: početak predgrijavanja poslije ulaza (modal i nagrade se animiraju), CPU po frejmu.
const PREWARM_DELAY_S := 0.5
const PREWARM_BUDGET_MS := 1.5
## Brisanje čeka još ovoliko poslije loota (stranice huba koje stižu iz niti), a najviše HOLD_MAX_S na lootu.
const HOLD_AFTER_S := 4.0
const HOLD_MAX_S := 60.0

## Viewport u kom se crta tekst (null = glavni prozor). Bench crta hub u SubViewportu.
static var target: Viewport = null
## Za A/B mjerenje (bench MM_GLYPH_TRIM=0).
static var enabled: bool = true
static var force: bool = false
## Za A/B mjerenje (bench MM_GLYPH_PREWARM=0).
static var prewarm_enabled: bool = true
## CPU po frejmu (alati: sporiji telefon = manje glifova po frejmu, hub_loot_prewarm_bench MM_SLOW).
static var prewarm_budget_ms: float = PREWARM_BUDGET_MS
## Zbir vremena pamćenja od starta procesa (bench).
static var remember_ms: float = 0.0

## Zapamćeni glifovi huba: ključ keša i veličine → [FontFile, cache index, Vector2i veličina, {glif: true}].
static var _hub_glyphs: Dictionary = {}
static var _host: Node = null
static var _prewarmer: Prewarmer = null
## Stanje koje dijeli i Prewarmer: zadrška brisanja i brojači za bench (zbir od starta procesa). Prewarmer ga dobija
## kao Dictionary, ne preko imena GlyphCacheTrim: novo ime klase nije u kešu globalnih klasa dok ga editor /
## --import ne osvježi, a pad prevođenja ove skripte ruši SceneRouter i GameState (katalog #196).
static var _state: Dictionary = {"holding": false, "hold_started_ms": 0, "hold_until_ms": 0,
	"done": 0, "frames": 0, "ms": 0.0, "clear_ms": 0.0, "max_ms": 0.0, "total": 0, "finished_ms": 0,
	"seen": {}, "levels": {}, "kept": 0}


static func needed(oversampling: float) -> bool:
	return oversampling > 0.0 and absf(oversampling - 1.0) > SAME_EPS


static func current_oversampling() -> float:
	var vp := target
	if vp == null or not is_instance_valid(vp):
		var loop := Engine.get_main_loop() as SceneTree
		vp = loop.root if loop != null else null
	return vp.get_oversampling() if vp != null else 1.0


## Briše unose keša na oversamplingu 1,0 (`get_size_cache_list` vraća samo njih; keš za crtanje ostaje) — osim
## onih iz kojih se crta tekst druge veličine (Q-01, zaglavlje).
static func trim_font(font: FontFile) -> int:
	note_level(current_oversampling())
	var removed := 0
	for ci in font.get_cache_count():
		var key := Prewarmer.cache_key(font, ci)
		Prewarmer.note_sizes(_state, key, font.get_size_cache_list(ci))
		for sz in font.get_size_cache_list(ci):
			if Prewarmer.shared(_state, key, sz):
				_state["kept"] = int(_state["kept"]) + 1
				continue
			font.remove_size_cache(ci, sz)
			removed += 1
	return removed


## Nivo crtanja m = oversampling × 64 (Godot ga zaokružuje; pamte se oba susjedna cijela broja, i stari nivoi
## poslije promjene širine prozora — tekst nacrtan na starom nivou još može biti na ekranu).
static func note_level(oversampling: float) -> void:
	if oversampling <= 0.0:
		return
	var levels: Dictionary = _state["levels"]
	var x := oversampling * 64.0
	for m in [floori(x), ceili(x)]:
		if m > 0:
			levels[m] = true


## Q-01: unos rasporeda od `size_px` dijeli ključ s crtanjem teksta koji je bio na rasporedu (alati, testovi).
static func shared_with_draw(font: FontFile, cache_index: int, size_px: Vector2i) -> bool:
	return Prewarmer.shared(_state, Prewarmer.cache_key(font, cache_index), size_px)


## Koliko unosa brisanje nije diralo jer se iz njih crta (od starta procesa; bench, testovi).
static func kept_count() -> int:
	return int(_state["kept"])


## Svi fontovi igre: Nunito (sve težine su keševi istog FontFile-a) i zadani font teme, ako je FontFile.
static func fonts() -> Array[FontFile]:
	var out: Array[FontFile] = [NUNITO]
	var fb := ThemeDB.fallback_font
	while fb is FontVariation:
		fb = (fb as FontVariation).base_font
	if fb is FontFile and not out.has(fb):
		out.append(fb as FontFile)
	return out


static func active() -> bool:
	return enabled and (force or needed(current_oversampling()))


## Vraća broj obrisanih unosa (0 kad nije potrebno ili dok loot predgrijava hub).
static func trim_if_needed() -> int:
	if not active() or held():
		return 0
	if prewarm_enabled and hub_on_screen():
		remember_hub()
	var removed := 0
	for f in fonts():
		removed += trim_font(f)
	return removed


static func hub_on_screen() -> bool:
	var loop := Engine.get_main_loop() as SceneTree
	var gs := loop.root.get_node_or_null("GameState") if loop != null else null
	return gs != null and bool(gs.get("meta_hub_active"))


## Doda glifove keša na 1,0 u zapamćene (unija). Povezane varijacije dijele unose: ključ su parametri keša.
static func remember_font(font: FontFile) -> int:
	var added := 0
	var done := {}
	for ci in font.get_cache_count():
		var base := "%d|%s|%s|%s|%d|" % [font.get_instance_id(), font.get_variation_coordinates(ci),
			font.get_embolden(ci), font.get_transform(ci), font.get_face_index(ci)]
		for sz in font.get_size_cache_list(ci):
			var key := base + str(sz)
			if done.has(key):
				continue
			done[key] = true
			var gl := font.get_glyph_list(ci, sz)
			if gl.is_empty():
				continue  # prazan unos (npr. zadana veličina koju napravi FontVariation) — nema šta crtati
			var e: Array = _hub_glyphs.get(key, [])
			if e.is_empty():
				e = [font, ci, sz, {}]
				_hub_glyphs[key] = e
			var seen: Dictionary = e[3]
			for g in gl:
				if not seen.has(g):
					seen[g] = true
					added += 1
	return added


## Hub izlazi (MetaHub._exit_tree) ili brisanje dok je hub na ekranu: zapamti njegove glifove na 1,0.
static func remember_hub() -> int:
	if not active() or not prewarm_enabled:
		return 0
	var t := Time.get_ticks_usec()
	var added := 0
	for f in fonts():
		added += remember_font(f)
	remember_ms += float(Time.get_ticks_usec() - t) / 1000.0
	return added


static func remembered_count() -> int:
	var n := 0
	for e in _hub_glyphs.values():
		n += (e[3] as Dictionary).size()
	return n


static func forget() -> void:
	_hub_glyphs.clear()


## Odmah rasterizuje sve zapamćene glifove (alati i testovi; igra ide kroz prewarm_for). Vraća broj.
static func prewarm_now() -> int:
	var n := 0
	for e in _hub_glyphs.values():
		var f: FontFile = e[0]
		for g in (e[3] as Dictionary):
			f.render_glyph(int(e[1]), e[2], int(g))
			n += 1
	return n


## Loot ekran (_ready): rasterizuj zapamćene glifove huba malo po malo dok je `watched` u stablu; brisanje
## čeka. Vraća broj glifova na listi (0 = ništa, npr. ekran od 1080 px).
static func prewarm_for(watched: Node, host: Node = null) -> int:
	stop_prewarm()
	if not active() or not prewarm_enabled or _hub_glyphs.is_empty() or watched == null:
		return 0
	var h := host if host != null else _host
	if h == null or not is_instance_valid(h) or not h.is_inside_tree():
		return 0
	var jobs: Array = []
	var n := 0
	for e in _hub_glyphs.values():
		var gl := PackedInt32Array((e[3] as Dictionary).keys())
		jobs.append([e[0], e[1], e[2], gl])
		n += gl.size()
	_prewarmer = Prewarmer.new(jobs, fonts(), _state, PREWARM_DELAY_S, int(prewarm_budget_ms * 1000.0),
		int(HOLD_AFTER_S * 1000.0))
	h.add_child(_prewarmer)
	_prewarmer.watch(watched)
	_state["holding"] = true
	_state["hold_started_ms"] = Time.get_ticks_msec()
	_state["total"] = n
	_state["finished_ms"] = 0
	return n


static func stop_prewarm() -> void:
	if _prewarmer != null and is_instance_valid(_prewarmer):
		_prewarmer.queue_free()
	_prewarmer = null
	_state["holding"] = false


static func prewarm_running() -> bool:
	return _prewarmer != null and is_instance_valid(_prewarmer) and _prewarmer.is_processing()


static func held() -> bool:
	var now := Time.get_ticks_msec()
	if bool(_state["holding"]) and now - int(_state["hold_started_ms"]) < int(HOLD_MAX_S * 1000.0):
		return true
	return now < int(_state["hold_until_ms"])


## Brojači predgrijavanja: done (glifova), frames, ms, clear_ms, max_ms (najduži frejm predgrijavanja); zadnji
## loot: total (glifova na listi), hold_started_ms (početak), finished_ms (kraj; 0 = nije završeno).
static func prewarm_stats() -> Dictionary:
	return _state


## Timer pod `host` (autoload): brisanje svakih PERIOD_S sekundi, i u pauzi.
static func start(host: Node) -> Timer:
	force = OS.get_environment("MM_GLYPH_TRIM") == "force"
	_host = host
	var timer := Timer.new()
	timer.name = "GlyphCacheTrim"
	timer.wait_time = FORCE_PERIOD_S if force else PERIOD_S
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.autostart = true
	timer.timeout.connect(trim_if_needed)
	host.add_child(timer)
	return timer


## Rasterizuje zapamćene glifove na 1,0 najviše `budget_us` po frejmu; kad `watched` (loot) izađe iz stabla,
## pusti brisanje (još `tail_ms`) i nestane — ostatak tada napravi gradnja huba, kao bez ovoga. Prvi radni frejm
## prvo obriše keš na 1,0 (ostaci runa i loota) — inače bi ih prvo brisanje na hubu zapamtilo kao glifove huba.
class Prewarmer extends Node:
	var jobs: Array = []
	var _fonts: Array[FontFile] = []
	var _state: Dictionary
	var _cleared: bool = false
	var _wait: float = 0.0
	var _budget_us: int = 0
	var _tail_ms: int = 0
	var _job: int = 0
	var _glyph: int = 0

	func _init(p_jobs: Array, p_fonts: Array[FontFile], state: Dictionary, delay: float, budget_us: int,
			tail_ms: int) -> void:
		jobs = p_jobs
		_fonts = p_fonts
		_state = state
		_wait = delay
		_budget_us = budget_us
		_tail_ms = tail_ms
		name = "GlyphPrewarm"
		process_mode = Node.PROCESS_MODE_ALWAYS

	func watch(node: Node) -> void:
		node.tree_exiting.connect(_on_watched_exiting, CONNECT_ONE_SHOT)

	## Ključ keša za pamćenje veličina: font i parametri keša (povezane varijacije dijele unose).
	static func cache_key(font: FontFile, ci: int) -> String:
		return "%d|%s|%s|%s|%d" % [font.get_instance_id(), font.get_variation_coordinates(ci),
			font.get_embolden(ci), font.get_transform(ci), font.get_face_index(ci)]

	## Veličine na rasporedu (px) po ključu keša — ostaju zapamćene i kad je njihov unos obrisan.
	static func note_sizes(state: Dictionary, key: String, sizes: Array) -> void:
		var seen: Dictionary = state["seen"]
		var s: Dictionary = seen.get(key, {})
		if s.is_empty():
			seen[key] = s
		for sz: Vector2i in sizes:
			s[sz.x] = true

	## Q-01: unos rasporeda k (ključ k × 64) je isti kao unos crtanja teksta od n px na nivou m kad je
	## k × 64 = n × m, a n je bio na rasporedu u istom kešu.
	static func shared(state: Dictionary, key: String, size_px: Vector2i) -> bool:
		var s: Dictionary = (state["seen"] as Dictionary).get(key, {})
		var k64 := size_px.x * 64
		for m: int in state["levels"]:
			@warning_ignore("integer_division")
			if k64 % m == 0 and s.has(k64 / m):
				return true
		return false

	func _on_watched_exiting() -> void:
		_state["holding"] = false
		_state["hold_until_ms"] = Time.get_ticks_msec() + _tail_ms
		queue_free()

	func _process(delta: float) -> void:
		if _wait > 0.0:
			_wait -= delta
			return
		var t0 := Time.get_ticks_usec()
		var done := 0
		if not _cleared:
			_cleared = true
			for f in _fonts:
				for ci in f.get_cache_count():
					var key := cache_key(f, ci)
					note_sizes(_state, key, f.get_size_cache_list(ci))
					for sz in f.get_size_cache_list(ci):
						if not shared(_state, key, sz):
							f.remove_size_cache(ci, sz)
			_state["clear_ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
		while _job < jobs.size():
			var j: Array = jobs[_job]
			var gl: PackedInt32Array = j[3]
			if _glyph >= gl.size():
				_job += 1
				_glyph = 0
				continue
			(j[0] as FontFile).render_glyph(int(j[1]), j[2], gl[_glyph])
			_glyph += 1
			done += 1
			if Time.get_ticks_usec() - t0 >= _budget_us:
				break
		_state["done"] = int(_state["done"]) + done
		_state["frames"] = int(_state["frames"]) + 1
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		_state["ms"] = float(_state["ms"]) + ms
		_state["max_ms"] = maxf(float(_state["max_ms"]), ms)
		if _job >= jobs.size():
			_state["finished_ms"] = Time.get_ticks_msec()
			set_process(false)
