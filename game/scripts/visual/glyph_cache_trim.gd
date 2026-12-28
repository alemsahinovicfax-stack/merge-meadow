class_name GlyphCacheTrim
extends RefCounted

## Katalog #140 / #142, optimizacija-memorija-start-paket § 3.6.1: raspored teksta (shaping) u Godotu uvijek
## rasterizuje glifove u keš fonta na oversamplingu 1,0, a tekst se crta iz keša u oversamplingu ekrana
## (širina / 1080). Na telefonu koji nije širok tačno 1080 px keš na 1,0 tada samo drži slike glifova koje
## se nikad ne crtaju (CPU kopija u static memoriji). trim_if_needed() ih briše; crtanje ide iz svog keša (isti
## pikseli), a raspored keš na 1,0 napravi ponovo samo za tekst koji se ponovo rasporedi (iste mjere →
## isti raspored). Na ekranu od 1080 px je keš na 1,0 i keš za crtanje — tada se ne dira ništa.
## Cijena: tekst koji se ponovo rasporedi (npr. hub poslije runa) ponovo rasterizuje svoje glifove na 1,0 —
## ponovna gradnja huba +70–110 ms CPU (+5–8 %) na opterećenom laptopu (izvještaj § 3.6.1).
## clear_textures (mjere ostaju, slike ne) NE pomaže: raspored ponovo napravi slike, a crtanje iz takvog keša na
## 1080 px (sklopivi telefon) daje pokvaren tekst (katalog #144).

const NUNITO := preload("res://assets/fonts/nunito/Nunito-Variable.ttf")
## Koliko često se briše (Timer u SceneRouteru). Novi tekst između dva brisanja ponovo napuni dio keša.
const PERIOD_S := 10.0
## Razlika od 1,0 ispod ove = isti keš (oversampling se zaokružuje na 1/64).
const SAME_EPS := 0.01
## Stres-test (MM_GLYPH_TRIM=force u smokeovima): briše svakih FORCE_PERIOD_S i kad nije potrebno (i keš iz
## kog se crta, na 1080 px) — raspored i crtanje teksta moraju ostati ispravni.
const FORCE_PERIOD_S := 0.5

## Viewport u kom se crta tekst (null = glavni prozor). Bench crta hub u SubViewportu.
static var target: Viewport = null
## Za A/B mjerenje (bench MM_GLYPH_TRIM=0).
static var enabled: bool = true
static var force: bool = false


static func needed(oversampling: float) -> bool:
	return oversampling > 0.0 and absf(oversampling - 1.0) > SAME_EPS


static func current_oversampling() -> float:
	var vp := target
	if vp == null or not is_instance_valid(vp):
		var loop := Engine.get_main_loop() as SceneTree
		vp = loop.root if loop != null else null
	return vp.get_oversampling() if vp != null else 1.0


## Briše unose keša na oversamplingu 1,0 (`get_size_cache_list` vraća samo njih; keš za crtanje ostaje).
static func trim_font(font: FontFile) -> int:
	var removed := 0
	for ci in font.get_cache_count():
		for sz in font.get_size_cache_list(ci):
			font.remove_size_cache(ci, sz)
			removed += 1
	return removed


## Svi fontovi igre: Nunito (sve težine su keševi istog FontFile-a) i zadani font teme, ako je FontFile.
static func fonts() -> Array[FontFile]:
	var out: Array[FontFile] = [NUNITO]
	var fb := ThemeDB.fallback_font
	while fb is FontVariation:
		fb = (fb as FontVariation).base_font
	if fb is FontFile and not out.has(fb):
		out.append(fb as FontFile)
	return out


## Vraća broj obrisanih unosa (0 kad nije potrebno).
static func trim_if_needed() -> int:
	if not enabled or not (force or needed(current_oversampling())):
		return 0
	var removed := 0
	for f in fonts():
		removed += trim_font(f)
	return removed


## Timer pod `host` (autoload): brisanje svakih PERIOD_S sekundi, i u pauzi.
static func start(host: Node) -> Timer:
	force = OS.get_environment("MM_GLYPH_TRIM") == "force"
	var timer := Timer.new()
	timer.name = "GlyphCacheTrim"
	timer.wait_time = FORCE_PERIOD_S if force else PERIOD_S
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.autostart = true
	timer.timeout.connect(trim_if_needed)
	host.add_child(timer)
	return timer
