extends RefCounted

## Build 24 · § 12.6 (I5): mali stalni motiv plaćene teme — medaljon (ink obrub, plava traka
## „Special", noćno plava sredina) s jednim statičnim crtežom teme: Moonlit Warren polumjesec,
## Coral Tide školjka, Starfall Glade zvijezda padalica, Ember Fen žar (tek kad tema izađe — dok je
## test-zaključana, motiva nema). Besplatne sezone nemaju motiv.
## Mjesta: gornji desni ugao Home kartice sezone, iza imena na Camp kartici (ona reže sve van okvira,
## a ugao drži cijena), Journal zaglavlje sezone, naslov ekrana plijena kad je run bio u toj temi. Crtež se rasterizuje iz SVG teksta (SvgSource — u exportu nema
## sirovog .svg) jednom po veličini i ostaje u kešu; poslije toga je medaljon 3 kruga + 1 tekstura.

const MOTIFS := {
	"moonlit_warren": "res://assets/pip/fx/moon.svg",
	"coral_tide": "res://assets/pip/fx/shell.svg",
	"starfall_glade": "res://assets/pip/fx/meteor.svg",
	"ember_fen": "res://assets/pip/fx/ember.svg",
}

const INK := Color("#2D3436")
## Ista plava kao rub „Special" plaćene kartice i SpecialTag.
const RING := Color("#C2E2FA")
const CORE := Color("#323B57")
const BORDER := 3.0
## Plava traka kao dio prečnika (najmanje 3 px).
const RING_K := 0.07
## Crtež zauzima ovoliko unutrašnjeg kruga.
const ICON_K := 0.74

## Veličine medaljona po mjestu.
const HOME_D := 84.0
const CAMP_D := 56.0
const JOURNAL_D := 48.0
const LOOT_D := 72.0

## Samo za A/B bench (premium_motif_bench): false = nijedna tema nema motiv.
static var enabled: bool = true
static var _tex: Dictionary = {}


## Ima li sezona motiv: plaćena tema s crtežom koja nije test-zaključana.
static func has_motif(season_id: String) -> bool:
	if not enabled or not MOTIFS.has(season_id):
		return false
	var def := SeasonCatalog.get_def(season_id)
	if def == null or not def.is_paid():
		return false
	var gs := _game_state()
	return gs == null or not bool(gs.call("is_test_locked_season", season_id))


static func motif_path(season_id: String) -> String:
	return str(MOTIFS.get(season_id, "")) if has_motif(season_id) else ""


## Crtež motiva čija veća stranica ima `px` piksela (keš po putanji i veličini); null kad nema.
static func texture(season_id: String, px: int) -> Texture2D:
	var path := motif_path(season_id)
	if path.is_empty() or px < 4:
		return null
	var key := "%s@%d" % [path, px]
	if _tex.has(key):
		return _tex[key]
	var tex: Texture2D = null
	var svg := SvgSource.read(path)
	var base := _svg_size(svg)
	if base.x > 0.0 and base.y > 0.0:
		var img := Image.new()
		if img.load_svg_from_string(svg, float(px) / maxf(base.x, base.y)) == OK and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_tex[key] = tex
	return tex


## Medaljon u `rect` (krug upisan u kvadrat po kraćoj stranici). Bez motiva ne crta ništa.
static func draw_badge(ci: CanvasItem, rect: Rect2, season_id: String) -> void:
	if not has_motif(season_id):
		return
	var c := rect.get_center()
	var r := minf(rect.size.x, rect.size.y) * 0.5
	var ring := maxf(3.0, r * 2.0 * RING_K)
	ci.draw_circle(c, r, INK, true, -1.0, true)
	ci.draw_circle(c, r - BORDER, RING, true, -1.0, true)
	var core_r := r - BORDER - ring
	ci.draw_circle(c, core_r, CORE, true, -1.0, true)
	var tex := texture(season_id, int(roundf(core_r * 2.0 * ICON_K)))
	if tex == null:
		return
	var ts := Vector2(tex.get_size())
	ci.draw_texture_rect(tex, Rect2(c - ts * 0.5, ts), false)


## Unutrašnji krug (sredina) medaljona — za testove.
static func core_radius(d: float) -> float:
	return d * 0.5 - BORDER - maxf(3.0, d * RING_K)


static func _svg_size(svg: String) -> Vector2:
	if svg.is_empty():
		return Vector2.ZERO
	var re := RegEx.create_from_string("<svg[^>]*?\\swidth=\"([0-9.]+)\"[^>]*?\\sheight=\"([0-9.]+)\"")
	var m := re.search(svg)
	if m == null:
		return Vector2.ZERO
	return Vector2(float(m.get_string(1)), float(m.get_string(2)))


static func _game_state() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null("GameState")
