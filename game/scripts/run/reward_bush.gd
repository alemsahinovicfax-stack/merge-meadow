class_name RewardBush
extends Area2D

## Run HUD v2 · nagradni grm (design_handoff_run_hud_v2): stoji na šavu između dvije staze
## (120 široko → viri 25 px u svaku), pokupi se kad Pip PREĐE šav dok je grm u njegovoj visini.
## Nije prepreka (nikad ne obara run) i nije „pickup" — magnet ga ne vuče.
## FIX-TEL-9a (plan-fix-tel-9a-grm): grm pokazuje TAČNO nagradu — N coina (1–5) ili 1 / 2 cvijeta
## te vrste (odrezani T2 crtež, isti koji poslije leti u SeedChip). Vrsta je izabrana pri spawnu
## (run_controller._spawn_bush), pa je crtež = nagrada. Izgled po sezoni (scripts/art/run_bush_gen.py,
## 3 oblika) + po grmu flip, nijansa i mali pomak nagrade iz `variant` (UiRun.bush_look).
## Čvorovi: Visual (Node2D na pivotu, idle = jedan Tween loop) → Art (JEDAN crtež: back, nagrada,
## front; naredbe se keširaju — nema crtanja ni čvorova po frejmu) + CollisionShape2D.
## Origin čvora = centar crteža 120 × 140; `visual` stoji na pivotu (60, 124).
## Build 24 (B1, docs/06-production/build-24/run.md): zlatni grm — zlatno lišće (paleta „golden",
## ista u svim sezonama) i statičan meki sjaj iza, u istom keširanom crtežu; daje sjeme + `bonus_coins`.

signal collected(bush: RewardBush)

const GROUP := "reward_bush"
const FALLBACK_SEASON := "country_bloom"
## Crtež cvijeta u grmu: T2 = pun cvijet u bojama vrste (T1 je sadnica, T3 kristal od spajanja).
const FLOWER_TIER := 2
## Paleta zlatnog grma (scripts/art/run_bush_gen.py → bush_golden_*).
const GOLDEN_LOOK := "golden"
## Sjaj iza zlatnog grma (px crteža 120 × 140): centar i veličina, jačina u sredini.
const GLOW_CENTER := Vector2(60, 78)
const GLOW_SIZE := Vector2(210, 190)
const GLOW_COLOR := Color(1.0, 0.86, 0.36, 0.62)

## 0 = šav 405 (staze 0 i 1), 1 = šav 675 (staze 1 i 2).
var seam: int = 0
var reward_kind: String = "coin"
var reward_amount: int = 3
## Vrsta sjemena (prazno za coine) — izabrana pri spawnu, ista se dodijeli pri skupljanju.
var reward_type_id: String = ""
## Izgled ovog grma (UiRun.bush_look): oblik 0–2, flip, nijansa, pomak nagrade.
var variant: int = 0
var season_id: String = ""
## B1: zlatni grm (izgled + uz sjeme i `bonus_coins` coina).
var golden: bool = false
var bonus_coins: int = 0

var visual: Node2D
var art: Node2D
var _idle: Tween
var _collected: bool = false
var _look: Dictionary = {}
var _back: Texture2D
var _front: Texture2D
## Šta se crta između back i front: {kind: "coin" | "flower" | "halo", tex, rect, xf, mod}.
var _pieces: Array[Dictionary] = []

## Teksture grma (putanja → Texture2D ili null = nema fajla) — spawn ne dira disk; `warm` na
## startu runa napuni oblike aktivne sezone i izbaci druge sezone.
static var _tex: Dictionary = {}
static var _tex_season: String = ""
## Putanje oblika koje `warm` učitava u pozadinskom threadu (BackgroundLoad) — preuzmu se pri
## prvom spawnu tog oblika (load_threaded_get; gotovo je davno prije prvog grma).
static var _pending: Dictionary = {}
## Radijalni sjaj zlatnog grma (jedna tekstura za sve, pravi se pri prvom zlatnom grmu).
static var _glow: Texture2D


func setup(p_seam: int, p_season: String, reward: Dictionary) -> RewardBush:
	seam = p_seam
	season_id = p_season
	reward_kind = str(reward.get("kind", "coin"))
	reward_amount = int(reward.get("amount", 3))
	reward_type_id = "" if reward_kind == "coin" else str(reward.get("type_id", ""))
	variant = int(reward.get("variant", 0))
	golden = bool(reward.get("golden", false))
	bonus_coins = int(reward.get("coins", 0)) if golden else 0
	return self


## Nagrada za Revive snimak / testove (isti oblik kao `setup`).
func reward_dict() -> Dictionary:
	var d := {"kind": reward_kind, "amount": reward_amount, "type_id": reward_type_id, "variant": variant}
	if golden:
		d["golden"] = true
		d["coins"] = bonus_coins
	return d


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = UiRun.BUSH_HIT
	shape.shape = rect
	add_child(shape)
	_build_visual()
	if not GameState.reduce_motion:
		_idle = UiRun.bush_idle_tween(visual)


func _build_visual() -> void:
	_look = UiRun.bush_look(variant)
	var shape := int(_look["shape"])
	var palette := GOLDEN_LOOK if golden else season_id
	_back = bush_texture(palette, "back", shape)
	_front = bush_texture(palette, "front", shape)
	_pieces = _reward_pieces()
	visual = Node2D.new()
	visual.name = "Visual"
	visual.position = UiRun.BUSH_PIVOT - UiRun.BUSH_SIZE * 0.5
	add_child(visual)
	art = Node2D.new()
	art.name = "Art"
	art.scale = Vector2.ONE * UiRun.BUSH_ART_SCALE
	art.position = -UiRun.BUSH_PIVOT * UiRun.BUSH_ART_SCALE
	art.draw.connect(_draw_art)
	visual.add_child(art)


## Jedan crtež: lišće iza (flip / nijansa), nagrada, lišće ispred. Poziva ga Godot samo kad se
## Art prvi put pojavi (njihanje mijenja transform `visual`, ne traži novo crtanje).
func _draw_art() -> void:
	var tint: Color = _look.get("tint", Color.WHITE)
	var foliage := Transform2D.IDENTITY
	if bool(_look.get("flip", false)):
		foliage = Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(UiRun.BUSH_SIZE.x, 0.0))
	# Teksture lišća su veće od crteža (svg/scale) — uvijek se crtaju u 120 × 140.
	var box := Rect2(Vector2.ZERO, UiRun.BUSH_SIZE)
	if golden:
		art.draw_texture_rect(glow_texture(), Rect2(GLOW_CENTER - GLOW_SIZE * 0.5, GLOW_SIZE), false)
	if _back != null:
		art.draw_set_transform_matrix(foliage)
		art.draw_texture_rect(_back, box, false, tint)
	for p in _pieces:
		art.draw_set_transform_matrix(p["xf"])
		if p["tex"] == null:
			var r := (p["rect"] as Rect2).size.x * 0.5
			art.draw_circle(Vector2.ZERO, r, p["mod"])
			art.draw_arc(Vector2.ZERO, r - UiRun.BUSH_HALO_RIM * 0.5, 0.0, TAU, 32, p["rim"], UiRun.BUSH_HALO_RIM, true)
		else:
			art.draw_texture_rect(p["tex"], p["rect"], false, p["mod"])
	if _front != null:
		art.draw_set_transform_matrix(foliage)
		art.draw_texture_rect(_front, box, false, tint)
	art.draw_set_transform_matrix(Transform2D.IDENTITY)


## Komadi nagrade u koordinatama crteža 120 × 140 (UiRun raspored + pomak ovog grma).
func _reward_pieces() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nudge: Vector2 = _look.get("nudge", Vector2.ZERO)
	var tilt := deg_to_rad(float(_look.get("tilt", 0.0)))
	if reward_kind == "coin":
		var coin := UiAssets.get_chrome_icon("icon_coin")
		if coin == null:
			return out
		for slot in UiRun.bush_coin_layout(reward_amount):
			var v: Vector4 = slot
			var size := Vector2(v.z, v.z)
			var xf := Transform2D(deg_to_rad(v.w) + tilt * 0.5, Vector2(v.x, v.y) + nudge)
			out.append({"kind": "coin", "tex": coin, "rect": Rect2(-size * 0.5, size), "xf": xf, "mod": Color.WHITE})
		return out
	var tex := flower_texture(reward_type_id)
	if tex == null:
		return out
	var n := clampi(reward_amount, 1, 2)
	var rarity := SeedCatalog.rarity(reward_type_id)
	for i in n:
		var place := UiRun.bush_flower_place(tex.get_size(), i, n)
		var size: Vector2 = place["size"]
		var base: Transform2D = place["xf"]
		var xf := Transform2D(base.get_rotation() + tilt, base.origin + nudge)
		if UiRun.BUSH_FLOWER_HALO:
			out.append(_halo_piece(xf, tex.get_size(), size, rarity))
		out.append({"kind": "flower", "tex": tex, "rect": Rect2(Vector2(-size.x * 0.5, -size.y), size), "xf": xf, "mod": Color.WHITE})
	return out


## FIX-TEL-8d jezik rariteta (samo boja): mali disk iza glave cvijeta u UiPalette.rarity_bg_color
## s tankim rubom rarity_edge_color (plava / ljubičasta / zlatna, bez zvjezdica). Nazubljeni halo iz
## atlasa staze je proban i odbačen — iza glave je izgledao kao dodatne latice.
func _halo_piece(flower_xf: Transform2D, crop: Vector2, size: Vector2, rarity: int) -> Dictionary:
	var mod := UiPalette.rarity_bg_color(rarity)
	mod.a = UiRun.BUSH_HALO_ALPHA
	var rim := UiPalette.rarity_edge_color(rarity)
	var d := maxf(size.x, size.y * 0.45) * UiRun.BUSH_HALO_SCALE
	var head := UiRun.bush_flower_head(crop, size)
	return {"kind": "halo", "tex": null, "rect": Rect2(Vector2(-d, -d) * 0.5, Vector2(d, d)),
		"xf": flower_xf * Transform2D(0.0, head), "mod": mod, "rim": rim}


## Pip je prešao šav preko grma (player.gd → area_entered).
func collect() -> void:
	if _collected:
		return
	_collected = true
	set_deferred("monitorable", false)
	if _idle != null and _idle.is_valid():
		_idle.kill()
	visible = false
	collected.emit(self)
	queue_free()


func is_collected() -> bool:
	return _collected


## Šta grm crta kao nagradu (testovi): kopije {kind, tex, rect, xf, mod}; `with_halo` i oreole.
func drawn_pieces(with_halo: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in _pieces:
		if with_halo or str(p["kind"]) != "halo":
			out.append(p.duplicate())
	return out


## Izgled ovog grma (UiRun.bush_look) + teksture lišća koje crta.
func look() -> Dictionary:
	var out := _look.duplicate()
	out["back"] = _back
	out["front"] = _front
	return out


## Cvijet koji viri iz grma i leti u SeedChip: T2 te vrste, odrezan (PickupArt.plant — isti
## AtlasTexture kao pickupi, bez get_image). Bez crteža → sadnica / ikona sjemena.
static func flower_texture(type_id: String) -> Texture2D:
	var tex := PickupArt.plant(type_id, FLOWER_TIER) if not type_id.is_empty() else null
	return tex if tex != null else PickupFx.seed_piece(type_id)


## Meki zlatni sjaj (radijalni gradijent, jednom za sve zlatne grmove).
static func glow_texture() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, GLOW_COLOR)
		g.set_color(1, Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, 0.0))
		g.add_point(0.55, Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, GLOW_COLOR.a * 0.45))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_glow = t
	return _glow


## `shape` 0–2 (UiRun.BUSH_SHAPES); nema oblika → oblik 0 → Country Bloom.
static func bush_texture(p_season: String, part: String, shape: int = 0) -> Texture2D:
	var paths := [UiRun.bush_texture_path(p_season, part, shape), UiRun.bush_texture_path(p_season, part),
		UiRun.bush_texture_path(FALLBACK_SEASON, part)]
	for path in paths:
		if not _tex.has(path):
			_tex[path] = _load(path)
		if _tex[path] != null:
			return _tex[path]
	return null


static func _load(path: String) -> Texture2D:
	if _pending.has(path):
		_pending.erase(path)
		return ResourceLoader.load_threaded_get(path) as Texture2D
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Na startu runa (RunBushFx.prepare): oblici sezone se učitavaju u pozadinskom threadu, list
## odmah (prsten ga koristi); druga sezona ispadne iz keša (živi grmovi drže svoje teksture).
## Cvjetovi (T2) sezone: `warm_flowers`.
static func warm(p_season: String) -> void:
	if _tex_season != p_season:
		_tex.clear()
		_tex_season = p_season
	for palette in [p_season, GOLDEN_LOOK]:
		for shape in UiRun.BUSH_SHAPES:
			for part in ["back", "front"]:
				var path := UiRun.bush_texture_path(palette, part, shape)
				if _tex.has(path) or _pending.has(path) or not ResourceLoader.exists(path):
					continue
				if BackgroundLoad.request(path):
					_pending[path] = true
	bush_texture(p_season, "leaf")


## T2 cvjetovi koji mogu izaći iz grma — u pozadinskom threadu (FlowerAssets.prefetch); isječak
## (PickupArt.plant) se napravi pri prvom spawnu te vrste iz tabele (FlowerCropTable, bez diska).
static func warm_flowers(type_ids: Array) -> void:
	FlowerAssets.prefetch(type_ids, FLOWER_TIER)
