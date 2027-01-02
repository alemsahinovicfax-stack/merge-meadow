extends RefCounted

## Dev (redesign bench, 2026-12-27): zajednički alat za redesign_bench_*.gd — NE uvezuje se u igru.
## - ui-art umjetnost (design/ui-redesign/art, ili MM_ART_DIR) se rasterizuje JEDNOM (ThorVG,
##   Image.load_svg_from_string) i kešira kao PNG u user://rb_cache. Bez umjetnosti (grana ui-art
##   još nije spojena) radi rezerva: proceduralni slojevi iste veličine i isti broj čestica.
## - Kartica sezone: slojevi `back` (sky+far), `mid` (mid+near), `rim`, `fx` (mirni fx sloj).
##   Animirani elementi (fx-* i imenovani: oblaci, fenjeri, padalice, dim, mjesec…) se izrežu iz
##   slojeva i rasterizuju svaki u svoju sliku → atlas po kartici (ili zasebne teksture).
## - Pokret: tačan port `tickCardArt` iz mockupa (shop-seasons/app.js) — `anim_state()` u
##   GDScriptu i isti model u GLSL-u (`particle_shader()`), da varijante crtaju isto.

const SEASONS: Array[String] = [
	"country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen",
]
const ART_W := 1240.0
const ART_H := 720.0
const ART_X0 := -80.0
const CACHE_DIR := "user://rb_cache/"
## Krug 5 (§ 10.10): MM_VRAM=s3tc|bptc|etc2|astc|astc8 — pečene slike (slojevi kartice sezone, bina skina,
## krila pejzaža, hero Journala) idu u GPU kao uvoz „VRAM Compressed" (Image.compress, isti kompresori kao
## import). Prazno / none = RGBA8 kao do sada. Format koji GPU ne podržava (ETC2 / ASTC na laptopu, S3TC / BPTC
## na telefonu) se ne kompresuje — Godot bi ga raspakovao u RGBA8 uz grešku po teksturi; info to kaže.
const VRAM_MODES := {
	"s3tc": [Image.COMPRESS_S3TC, Image.ASTC_FORMAT_4x4],
	"bptc": [Image.COMPRESS_BPTC, Image.ASTC_FORMAT_4x4],
	"etc2": [Image.COMPRESS_ETC2, Image.ASTC_FORMAT_4x4],
	"astc": [Image.COMPRESS_ASTC, Image.ASTC_FORMAT_4x4],
	"astc8": [Image.COMPRESS_ASTC, Image.ASTC_FORMAT_8x8],
}

## Vrste pokreta (kodovi su isti u shaderu).
enum K {
	DRIFT, FLUTTER, FALL, FLOAT, RISE, TWINKLE, STREAK,
	CLOUD, LANTERN, BREATHE, FOAM, RIPPLES, POND, SMOKE, METEOR, MOON, RIME,
}

## fx-<vrsta> → parametri (mockup FX tabela).
const FX := {
	"petal": {"k": K.DRIFT, "sec": 10.0, "a": 300.0, "b": 140.0, "sway": 16.0, "rot": 220.0},
	"butterfly": {"k": K.FLUTTER, "sec": 9.0, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0},
	"flake": {"k": K.FALL, "sec": 11.0, "a": 50.0, "b": 0.0, "sway": 18.0, "rot": 160.0},
	"firefly": {"k": K.FLOAT, "sec": 5.5, "a": 24.0, "b": 14.0, "sway": 2.4, "rot": 0.0},
	"leaf": {"k": K.FALL, "sec": 10.0, "a": 90.0, "b": 0.0, "sway": 34.0, "rot": 320.0},
	"mote": {"k": K.FLOAT, "sec": 7.0, "a": 14.0, "b": 18.0, "sway": 4.0, "rot": 0.0},
	"star": {"k": K.TWINKLE, "sec": 3.4, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0},
	"twinkle": {"k": K.TWINKLE, "sec": 3.0, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0},
	"glint": {"k": K.TWINKLE, "sec": 3.6, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0},
	"spark": {"k": K.TWINKLE, "sec": 1.8, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0},
	"bubble": {"k": K.RISE, "sec": 6.0, "a": 0.0, "b": -200.0, "sway": 8.0, "rot": 0.0},
	"ember": {"k": K.RISE, "sec": 6.5, "a": 1.0, "b": -420.0, "sway": 14.0, "rot": 0.0},
	"meteor": {"k": K.STREAK, "sec": 7.5, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0},
}

## Imenovani elementi u slojevima (id regex → vrsta).
const NAMED := [
	["cloud-\\d+[^\"]*", K.CLOUD], ["lantern-\\d+[^\"]*", K.LANTERN], ["meteor-\\d+", K.METEOR],
	["smoke-band-\\d+", K.SMOKE], ["light-beams", K.BREATHE], ["dapples", K.BREATHE],
	["foam", K.FOAM], ["ripples", K.RIPPLES], ["twinkles", K.BREATHE], ["milky-way", K.BREATHE],
	["dew", K.BREATHE], ["pond-shine", K.POND],
]
## Disanje (alpha) po id-u: [srednja, amplituda, period, faza].
const BREATHE := {
	"light-beams": [0.55, 0.45, 8.0, 0.0], "dapples": [0.6, 0.4, 5.0, 1.0],
	"twinkles": [0.6, 0.4, 3.0, 0.0], "milky-way": [0.72, 0.28, 9.0, 0.0], "dew": [0.55, 0.45, 2.6, 0.0],
}

static var _art_dir: String = ""
static var _art_checked: bool = false
static var _part_cache: Dictionary = {}
static var _layer_cache: Dictionary = {}


# ── Faza dizajna ─────────────────────────────────────────────────────────────

## Koju fazu mockupa bench prati (env MM_PHASE). 1 = efekti kakvi su bili do kruga 2 (faza 1
## mockupa: paralaksa, lijepljenje, latice, zrake, iskre, bljesak, njihanje…). 2 (podrazumijevano)
## = faza 2 (2026-12-27, „igra je uzor"): ukrasi koje igra nema su izbačeni, pokreti iz `UiMotion`.
## Isti case i varijanta u obje faze, pa A/B ide po procesima (MM_PHASE=1 / 2).
static func phase() -> int:
	return 1 if OS.get_environment("MM_PHASE").strip_edges() == "1" else 2


static func p2() -> bool:
	return phase() >= 2


static var _vram_cache := {}
static var _vram_stats := {"n": 0, "raw": 0, "packed": 0, "ms": 0.0, "fail": 0}


static func vram_mode() -> String:
	var m := OS.get_environment("MM_VRAM")
	return m if VRAM_MODES.has(m) else ""


static func vram_supported(mode: String) -> bool:
	var feat := {"s3tc": "s3tc", "bptc": "bptc", "etc2": "etc2", "astc": "astc", "astc8": "astc"}
	return feat.has(mode) and RenderingServer.has_os_feature(feat[mode])


## Pečena slika → tekstura; uz MM_VRAM kompresovana (keš u procesu po sadržaju, kompresija nije u mjerenju).
static func baked_tex(img: Image) -> ImageTexture:
	if img == null or img.is_empty():
		return null
	var mode := vram_mode()
	var raw := img.get_width() * img.get_height() * 4
	_vram_stats["n"] += 1
	_vram_stats["raw"] += raw
	if mode.is_empty() or not vram_supported(mode):
		_vram_stats["packed"] += raw
		return ImageTexture.create_from_image(img)
	var key := "%s_%d_%d_%d" % [mode, img.get_width(), img.get_height(), hash(img.get_data())]
	if not _vram_cache.has(key):
		var c := img.duplicate() as Image
		if c.get_format() != Image.FORMAT_RGBA8:
			c.convert(Image.FORMAT_RGBA8)
		var t0 := Time.get_ticks_usec()
		var m: Array = VRAM_MODES[mode]
		if c.compress(m[0], Image.COMPRESS_SOURCE_SRGB, m[1]) != OK or not c.is_compressed():
			_vram_stats["fail"] += 1
			c = img
		_vram_stats["ms"] += (Time.get_ticks_usec() - t0) / 1000.0
		_vram_cache[key] = c
	var packed: Image = _vram_cache[key]
	_vram_stats["packed"] += packed.get_data_size()
	return ImageTexture.create_from_image(packed)


## Za info efekta: koliko pečenih tekstura, MB prije / poslije, podrška GPU-a.
static func vram_info() -> String:
	var mode := vram_mode()
	var sup := ""
	if not mode.is_empty():
		sup = ", GPU podržava %s: %s" % [mode, "da" if vram_supported(mode) else "ne (ostalo RGBA8, nije mjereno)"]
	return "VRAM %s: pečenih tekstura u procesu do sada %d, %.1f MB RGBA8 -> %.1f MB%s%s" % [
		mode if not mode.is_empty() else "none (RGBA8)", int(_vram_stats["n"]), _vram_stats["raw"] / 1048576.0,
		_vram_stats["packed"] / 1048576.0, sup, ", kompresija nije uspjela %d" % int(_vram_stats["fail"]) if int(_vram_stats["fail"]) > 0 else ""]


# ── Umjetnost ────────────────────────────────────────────────────────────────

static func art_dir() -> String:
	if _art_checked:
		return _art_dir
	_art_checked = true
	var cands: Array[String] = []
	var env := OS.get_environment("MM_ART_DIR")
	if not env.is_empty():
		cands.append(env)
	var repo := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	cands.append(repo.path_join("design/ui-redesign/art"))
	for c in cands:
		if DirAccess.dir_exists_absolute(c.path_join("season_cards")):
			_art_dir = c
			break
	return _art_dir


static func has_art() -> bool:
	return not art_dir().is_empty()


static func read_text(abs_path: String) -> String:
	if not FileAccess.file_exists(abs_path):
		return ""
	return FileAccess.get_file_as_string(abs_path)


## SVG tekst → Image (skala k). Prazno ako SVG ne valja.
static func raster(svg: String, k: float) -> Image:
	var img := Image.new()
	if svg.is_empty() or img.load_svg_from_string(svg, k) != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func _cache_path(key: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	return ProjectSettings.globalize_path(CACHE_DIR + key + ".png")


static func cached_image(key: String, make: Callable) -> Image:
	var p := _cache_path(key)
	if FileAccess.file_exists(p):
		var img := Image.load_from_file(p)
		if img != null and not img.is_empty():
			return img
	var made: Image = make.call()
	if made != null and not made.is_empty():
		made.save_png(p)
	return made


# ── SVG: izrezivanje elemenata (fx-*, imenovani) ─────────────────────────────

## Elementi čiji id odgovara regexu: [{id, text, start, end}] (tag + balansirano zatvaranje).
static func find_elements(svg: String, id_pattern: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("id=\"(" + id_pattern + ")\"")
	var from := 0
	while true:
		var m := re.search(svg, from)
		if m == null:
			break
		var lt := svg.rfind("<", m.get_start())
		var tag_end := svg.find(">", m.get_end())
		if lt < 0 or tag_end < 0:
			break
		var name_m := svg.substr(lt + 1, 16).split(" ")[0]
		var end := tag_end + 1
		if svg[tag_end - 1] != "/":
			# Balansiraj isti tag (ugniježđeni <g>).
			var depth := 1
			var pos := tag_end + 1
			while depth > 0:
				var o := svg.find("<" + name_m, pos)
				var c := svg.find("</" + name_m + ">", pos)
				if c < 0:
					break
				if o >= 0 and o < c:
					var oe := svg.find(">", o)
					if svg[oe - 1] != "/":
						depth += 1
					pos = oe + 1
				else:
					depth -= 1
					pos = c + name_m.length() + 3
			end = pos
		out.append({"id": m.get_string(1), "text": svg.substr(lt, end - lt), "start": lt, "end": end})
		from = end
	return out


## Približan bbox elementa iz brojeva u d / points / cx cy r / x y width height (+ translate grupe).
static func element_bbox(text: String) -> Rect2:
	var xs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var num := RegEx.new()
	num.compile("-?\\d*\\.?\\d+(?:e-?\\d+)?")
	var attr := RegEx.new()
	attr.compile("\\s(d|points)=\"([^\"]*)\"")
	for m in attr.search_all(text):
		var vals: Array = []
		for n in num.search_all(m.get_string(2)):
			vals.append(float(n.get_string()))
		var i := 0
		while i + 1 < vals.size():
			xs.append(vals[i])
			ys.append(vals[i + 1])
			i += 2
	var circ := RegEx.new()
	circ.compile("<(?:circle|ellipse)[^>]*?\\scx=\"([-\\d.]+)\"[^>]*?\\scy=\"([-\\d.]+)\"[^>]*?\\sr[x]?=\"([-\\d.]+)\"(?:[^>]*?\\sry=\"([-\\d.]+)\")?")
	for m in circ.search_all(text):
		var cx := float(m.get_string(1))
		var cy := float(m.get_string(2))
		var rx := float(m.get_string(3))
		var ry := float(m.get_string(4)) if not m.get_string(4).is_empty() else rx
		xs.append_array([cx - rx, cx + rx])
		ys.append_array([cy - ry, cy + ry])
	var rect := RegEx.new()
	rect.compile("<rect[^>]*?\\sx=\"([-\\d.]+)\"[^>]*?\\sy=\"([-\\d.]+)\"[^>]*?\\swidth=\"([-\\d.]+)\"[^>]*?\\sheight=\"([-\\d.]+)\"")
	for m in rect.search_all(text):
		var x := float(m.get_string(1))
		var y := float(m.get_string(2))
		xs.append_array([x, x + float(m.get_string(3))])
		ys.append_array([y, y + float(m.get_string(4))])
	if xs.is_empty():
		return Rect2()
	var x0 := xs[0]
	var x1 := xs[0]
	var y0 := ys[0]
	var y1 := ys[0]
	for i in xs.size():
		x0 = minf(x0, xs[i])
		x1 = maxf(x1, xs[i])
		y0 = minf(y0, ys[i])
		y1 = maxf(y1, ys[i])
	var tr := RegEx.new()
	tr.compile("^<g[^>]*transform=\"translate\\(([-\\d.]+)[ ,]+([-\\d.]+)\\)")
	var tm := tr.search(text)
	var off := Vector2.ZERO
	if tm != null:
		off = Vector2(float(tm.get_string(1)), float(tm.get_string(2)))
	return Rect2(Vector2(x0, y0) + off, Vector2(maxf(2.0, x1 - x0), maxf(2.0, y1 - y0))).grow(3.0)


## Jedan element kao zaseban SVG (viewBox = bbox) → Image u skali k.
static func element_image(text: String, bbox: Rect2, k: float) -> Image:
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%.1f\" height=\"%.1f\" viewBox=\"%.2f %.2f %.2f %.2f\">%s</svg>" % [
		bbox.size.x, bbox.size.y, bbox.position.x, bbox.position.y, bbox.size.x, bbox.size.y, text]
	return raster(svg, k)


# ── Kartica sezone ───────────────────────────────────────────────────────────

## Slojevi kartice u skali k (piksela po jedinici umjetnosti), keširano.
## mode "full" = sve iz umjetnosti (mirna kartica); "cut" = bez animiranih elemenata.
static func card_layers(season_id: String, k: float, mode: String) -> Dictionary:
	var key := "%s_%s_%d" % [season_id, mode, int(round(k * 1000.0))]
	if _layer_cache.has(key):
		return _layer_cache[key]
	var out := {}
	var groups := {"back": ["sky", "far"], "mid": ["mid", "near"], "rim": ["rim"], "fx": ["fx"]}
	for g in groups:
		if mode == "cut" and g == "fx":
			continue
		var img := cached_image("%s_%s_%s_%d" % [season_id, g, mode, int(round(k * 1000.0))], func() -> Image:
			return _compose_layers(season_id, groups[g], k, mode))
		if img != null:
			out[g] = baked_tex(img)
	_layer_cache[key] = out
	return out


static func _compose_layers(season_id: String, names: Array, k: float, mode: String) -> Image:
	var base: Image = null
	for n in names:
		var img: Image = null
		if has_art():
			var svg := read_text(art_dir().path_join("season_cards/%s/layers/%s.svg" % [season_id, n]))
			if mode == "cut":
				svg = cut_named(svg)
			img = raster(svg, k)
		if img == null:
			img = fallback_layer(season_id, str(n), k)
		if base == null:
			base = img
		else:
			base.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	return base


## Izbaci imenovane animirane elemente iz sloja (oni se crtaju kao sprite-ovi).
static func cut_named(svg: String) -> String:
	for pair in NAMED:
		var els := find_elements(svg, str(pair[0]))
		els.reverse()
		for e in els:
			svg = svg.substr(0, int(e["start"])) + svg.substr(int(e["end"]))
	# mjesec (zamjenjuju ga faze)
	for e in find_elements(svg, "moon"):
		svg = svg.substr(0, int(e["start"])) + svg.substr(int(e["end"]))
		break
	return svg


## Animirani dijelovi kartice: [{kind, id, sec, a, b, sway, rot, cx, cy, w, h, ph, i, img}]
## u jedinicama umjetnosti (x od −80). Slike su u skali k.
static func card_parts(season_id: String, k: float) -> Array:
	var key := "%s_%d" % [season_id, int(round(k * 1000.0))]
	if _part_cache.has(key):
		return _part_cache[key]
	var parts: Array = []
	if has_art():
		var base := art_dir().path_join("season_cards/%s/" % season_id)
		var fx_svg := read_text(base + "layers/fx.svg")
		var fi := 0
		for e in find_elements(fx_svg, "fx-[a-z]+-\\d+"):
			var kind := str(e["id"]).split("-")[1]
			if not FX.has(kind):
				continue
			var bb := element_bbox(str(e["text"]))
			parts.append(_part(FX[kind], str(e["id"]), bb, fi, element_image(str(e["text"]), bb, k)))
			fi += 1
		var ni := 0
		for layer in ["sky", "far", "mid", "near", "rim"]:
			var svg := read_text(base + "layers/%s.svg" % layer)
			for pair in NAMED:
				for e in find_elements(svg, str(pair[0])):
					var bb := element_bbox(str(e["text"]))
					var p := _part({"k": int(pair[1]), "sec": 1.0, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0}, str(e["id"]), bb, ni, element_image(str(e["text"]), bb, k))
					parts.append(p)
					ni += 1
			if season_id == "moonlit_warren":
				for e in find_elements(svg, "moon"):
					var bb := element_bbox(str(e["text"]))
					var names := ["moon_phase_0_new", "moon_phase_1_waxing_crescent", "moon_phase_2_first_quarter",
						"moon_phase_3_waxing_gibbous", "moon_phase_4_full", "moon_phase_5_waning_gibbous",
						"moon_phase_6_last_quarter", "moon_phase_7_waning_crescent"]
					var mk := bb.size.x / 104.0
					for pi in names.size():
						var msvg := read_text(base + "motifs/%s.svg" % names[pi])
						var box := Rect2(bb.get_center() - Vector2(60, 60) * mk, Vector2(120, 120) * mk)
						var p := _part({"k": K.MOON, "sec": 2.4, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0}, "moon-%d" % pi, box, pi, raster(msvg, k * mk))
						parts.append(p)
					break
		if season_id == "frost_orchard":
			for ri in 5:
				var x: float = [110.0, 300.0, 520.0, 760.0, 960.0][ri]
				var box := Rect2(Vector2(x - 26.0, 52.0 + float(ri % 2) * 22.0 - 26.0), Vector2(52, 52))
				parts.append(_part({"k": K.RIME, "sec": 2.8, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0}, "rime-%d" % ri, box, ri, sparkle_image(int(52.0 * k))))
	if parts.is_empty():
		parts = fallback_parts(season_id, k)
	_part_cache[key] = parts
	return parts


static func _part(fx: Dictionary, id: String, bb: Rect2, i: int, img: Image) -> Dictionary:
	var cy := bb.get_center().y
	return {
		"kind": int(fx["k"]), "id": id, "sec": float(fx["sec"]), "a": float(fx["a"]), "b": float(fx["b"]),
		"sway": float(fx["sway"]), "rot": float(fx["rot"]), "cx": bb.get_center().x, "cy": cy,
		"w": bb.size.x, "h": bb.size.y, "ph": fposmod(float(i) * 0.618 + cy / 720.0, 1.0), "i": i,
		"n": int(id.get_slice("-", 1)) if id.begins_with("cloud-") else i,
		"img": img,
	}


static func sparkle_image(px: int) -> Image:
	px = maxi(8, px)
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c := Vector2(px, px) * 0.5
	for y in px:
		for x in px:
			var d := Vector2(x + 0.5, y + 0.5) - c
			var r := absf(d.x) * absf(d.y) / (c.x * c.x) * 9.0 + d.length() / c.x
			var a := clampf(1.2 - r * 1.6, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


# ── Rezerva bez umjetnosti ───────────────────────────────────────────────────

static func fallback_layer(season_id: String, layer: String, k: float) -> Image:
	var w := int(ART_W * k)
	var h := int(ART_H * k)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hue := float(SEASONS.find(season_id)) / 8.0
	match layer:
		"sky":
			for y in h:
				img.fill_rect(Rect2i(0, y, w, 1), Color.from_hsv(hue, 0.25, 0.95 - 0.2 * float(y) / h))
		"far", "mid", "near", "rim":
			var depth := ["far", "mid", "near", "rim"].find(layer)
			var top := int(h * (0.45 + 0.13 * depth))
			for x in range(0, w, 4):
				var yy := top + int(sin(float(x) * 0.01 + depth) * 30.0 * k)
				if layer == "rim" and x > w * 0.12 and x < w * 0.88:
					continue
				img.fill_rect(Rect2i(x, yy, 4, h - yy), Color.from_hsv(hue + 0.05 * depth, 0.45, 0.7 - 0.1 * depth))
		_:
			pass
	return img


static func fallback_parts(season_id: String, k: float) -> Array:
	var out: Array = []
	var kinds := ["petal", "flake", "firefly", "leaf", "mote", "bubble", "ember", "star"]
	var kind: String = kinds[maxi(0, SEASONS.find(season_id)) % kinds.size()]
	for i in 26:
		var p := Vector2(fposmod(float(i) * 0.754877666 * ART_W, ART_W) + ART_X0, fposmod(float(i) * 0.569840291 * 600.0, 600.0) + 40.0)
		var bb := Rect2(p - Vector2(12, 12), Vector2(24, 24))
		out.append(_part(FX[kind], "fx-%s-%d" % [kind, i], bb, i, sparkle_image(int(24.0 * k))))
	return out


# ── Atlas ────────────────────────────────────────────────────────────────────

## Polica-pakovanje slika dijelova u jedan atlas. Vraća {"tex": ImageTexture, "regions": [Rect2]}.
static func pack_atlas(parts: Array, max_w: int = 2048) -> Dictionary:
	var order: Array = range(parts.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return _img_h(parts[a]) > _img_h(parts[b]))
	var regions: Array = []
	regions.resize(parts.size())
	var x := 1
	var y := 1
	var row_h := 0
	var w_used := 1
	for idx in order:
		var img: Image = parts[idx]["img"]
		var sz := img.get_size() if img != null else Vector2i(2, 2)
		if x + sz.x + 1 > max_w:
			x = 1
			y += row_h + 1
			row_h = 0
		regions[idx] = Rect2(x, y, sz.x, sz.y)
		x += sz.x + 1
		w_used = maxi(w_used, x)
		row_h = maxi(row_h, sz.y)
	var atlas := Image.create(maxi(4, w_used), maxi(4, y + row_h + 1), false, Image.FORMAT_RGBA8)
	for i in parts.size():
		var img: Image = parts[i]["img"]
		if img != null:
			atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(regions[i].position))
	return {"tex": ImageTexture.create_from_image(atlas), "regions": regions, "size": atlas.get_size()}


static func _img_h(p: Dictionary) -> int:
	var img: Image = p["img"]
	return img.get_height() if img != null else 2


# ── Pokret (port mockupa) ────────────────────────────────────────────────────

## [dx, dy, rot_deg, sx, sy, alpha, pivot_dy] u jedinicama umjetnosti. still = Reduce motion.
static func anim_state(p: Dictionary, t: float, still: bool) -> PackedFloat32Array:
	var kind := int(p["kind"])
	var i := float(int(p["i"]))
	var ph := float(p["ph"])
	var dx := 0.0
	var dy := 0.0
	var r := 0.0
	var sx := 1.0
	var sy := 1.0
	var al := 1.0
	var pivot := 0.0
	if still:
		if kind == K.MOON:
			al = 1.0 if int(p["i"]) == 4 else 0.0
		elif kind == K.RIME:
			sx = 0.6 + 0.5 * 0.7
			sy = sx
			al = 0.2 + 0.8 * 0.7
		return PackedFloat32Array([0.0, 0.0, 0.0, sx, sy, al, 0.0])
	var sec := float(p["sec"])
	var u := fposmod(t / sec + ph, 1.0)
	match kind:
		K.DRIFT:
			dx = float(p["a"]) * (u - 0.5)
			dy = float(p["b"]) * (u - 0.5) + float(p["sway"]) * sin(TAU * 2.0 * u + i)
			r = float(p["rot"]) * u
			al = minf(1.0, minf(u / 0.14, (1.0 - u) / 0.14))
		K.FALL:
			var cy := float(p["cy"])
			var y := fposmod(cy + 760.0 * u, 800.0) - 40.0
			dy = y - cy
			dx = float(p["a"]) * (u - 0.5) + float(p["sway"]) * sin(TAU * 1.5 * u + i)
			r = float(p["rot"]) * u
			al = clampf((y + 30.0) / 70.0, 0.0, 1.0) * clampf((750.0 - y) / 60.0, 0.0, 1.0)
		K.RISE:
			dy = float(p["b"]) * (u - 0.35)
			dx = float(p["sway"]) * sin(TAU * 1.4 * u + i)
			al = minf(1.0, minf(u / 0.18, (1.0 - u) / 0.2))
			if float(p["a"]) > 0.5:
				al *= 0.65 + 0.35 * sin(TAU * t * 3.0 + i)
		K.FLOAT:
			dx = float(p["a"]) * sin(TAU * (t / sec + ph))
			dy = float(p["b"]) * 0.5 * sin(2.0 * TAU * (t / sec + ph))
			al = 0.35 + 0.65 * (0.5 + 0.5 * sin(TAU * (t / float(p["sway"]) + ph * 3.0)))
		K.TWINKLE:
			var w := 0.5 + 0.5 * sin(TAU * (t / sec + ph))
			al = 0.25 + 0.75 * w
			sx = 0.8 + 0.3 * w
			sy = sx
		K.STREAK:
			var v := fposmod(t / sec + 0.4, 1.0)
			if v > 0.18:
				al = 0.0
			else:
				var q := v / 0.18
				dx = -60.0 + 260.0 * q
				dy = -30.0 + 140.0 * q
				al = sin(PI * q)
		K.FLUTTER:
			dx = 110.0 * sin(TAU * t / 9.0 + i * 2.0)
			dy = 36.0 * sin(TAU * t / 4.5 + i)
			sx = 0.35 + 0.65 * absf(cos(TAU * t * 2.6 + i))
		K.CLOUD:
			dx = 26.0 * sin(TAU * t / 40.0 + float(int(p["n"])) * 1.7)
		K.LANTERN:
			r = 4.0 * sin(TAU * (t / 3.4 + i * 0.17))
			al = 0.86 + 0.14 * sin(TAU * t / 2.1 + i)
			pivot = -float(p["h"]) * 0.5
		K.BREATHE:
			var b: Array = BREATHE.get(str(p["id"]), [0.6, 0.4, 3.0, 0.0])
			al = float(b[0]) + float(b[1]) * sin(TAU * t / float(b[2]) + float(b[3]))
		K.FOAM:
			dx = 14.0 * sin(TAU * t / 5.0)
			dy = 4.0 * sin(TAU * t / 5.0 + 1.2)
		K.RIPPLES:
			dx = 22.0 * sin(TAU * t / 7.0 + 0.6)
			al = 0.7 + 0.3 * sin(TAU * t / 3.5)
		K.POND:
			al = 0.55 + 0.45 * sin(TAU * t / 4.0)
			dx = 6.0 * sin(TAU * t / 6.0)
		K.SMOKE:
			dx = 40.0 * sin(TAU * t / 18.0 + i * 2.0)
			al = 0.7 + 0.3 * sin(TAU * t / 9.0 + i)
		K.METEOR:
			var mu := fposmod((t + i * 2.7) / 5.5, 1.0)
			if mu > 0.24:
				al = 0.0
			else:
				var q := mu / 0.24
				dx = -70.0 + 300.0 * q
				dy = -40.0 + 170.0 * q
				al = sin(PI * q)
		K.MOON:
			var f := 4.0 + t / 2.4
			var k0 := int(floor(f)) % 8
			var k1 := (k0 + 1) % 8
			var bl := clampf((fposmod(f, 1.0) - 0.75) / 0.25, 0.0, 1.0)
			var me := int(p["i"])
			al = (1.0 - bl) if me == k0 else (bl if me == k1 else 0.0)
		K.RIME:
			var w2 := 0.5 + 0.5 * sin(TAU * (t / 2.8 + i * 0.37))
			sx = 0.6 + 0.5 * w2
			sy = sx
			al = 0.2 + 0.8 * w2
	return PackedFloat32Array([dx, dy, r, sx, sy, clampf(al, 0.0, 1.0), pivot])


## Isti model u GLSL-u (canvas_item, jedna mreža četvorouglova po kartici). Po vrhu: VERTEX = centar
## dijela u pikselima, UV = (indeks dijela, ugao 0..3). Parametri su u float teksturi (4 texela po
## dijelu): [sec, a, b, sway] · [rot, i, n, cy] · [uv0.x, uv0.y, uv1.x, uv1.y] · [w, h, ph, vrsta].
## CPU po frejmu: ništa (samo TIME); jedan draw poziv.
## Jedan Shader za cijeli bench (u igri: jedan .gdshader resurs). Krug 1 je pravio novi pri svakom
## pozivu, pa je gradnja stranice / detalja Journala uključivala i kompajliranje (~10 ms).
static var _particle_shader_cache: Shader


static func particle_shader() -> Shader:
	if _particle_shader_cache != null:
		return _particle_shader_cache
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode blend_mix;
uniform sampler2D params : filter_nearest;
uniform float k = 1.0;
uniform float still = 0.0;
varying float v_alpha;

void vertex() {
	int pid = int(UV.x + 0.25);
	int corner = int(UV.y + 0.25);
	vec4 p0 = texelFetch(params, ivec2(0, pid), 0);
	vec4 p1 = texelFetch(params, ivec2(1, pid), 0);
	vec4 p2 = texelFetch(params, ivec2(2, pid), 0);
	vec4 p3 = texelFetch(params, ivec2(3, pid), 0);
	float sec = p0.x; float A = p0.y; float B = p0.z; float sw = p0.w;
	float rt = p1.x; float fi = p1.y; float n = p1.z; float cy = p1.w;
	float w = p3.x; float h = p3.y; float ph = p3.z; int kind = int(p3.w + 0.25);
	float t = TIME;
	float dx = 0.0; float dy = 0.0; float r = 0.0; float sx = 1.0; float sy = 1.0; float al = 1.0; float piv = 0.0;
	float u = fract(t / sec + ph);
	if (still > 0.5) {
		if (kind == 15) { al = (int(fi + 0.25) == 4) ? 1.0 : 0.0; }
		else if (kind == 16) { sx = 0.95; sy = 0.95; al = 0.76; }
	} else if (kind == 0) {
		dx = A * (u - 0.5); dy = B * (u - 0.5) + sw * sin(TAU * 2.0 * u + fi); r = rt * u;
		al = min(1.0, min(u / 0.14, (1.0 - u) / 0.14));
	} else if (kind == 2) {
		float y = mod(cy + 760.0 * u, 800.0) - 40.0; dy = y - cy;
		dx = A * (u - 0.5) + sw * sin(TAU * 1.5 * u + fi); r = rt * u;
		al = clamp((y + 30.0) / 70.0, 0.0, 1.0) * clamp((750.0 - y) / 60.0, 0.0, 1.0);
	} else if (kind == 4) {
		dy = B * (u - 0.35); dx = sw * sin(TAU * 1.4 * u + fi);
		al = min(1.0, min(u / 0.18, (1.0 - u) / 0.2));
		if (A > 0.5) { al *= 0.65 + 0.35 * sin(TAU * t * 3.0 + fi); }
	} else if (kind == 3) {
		dx = A * sin(TAU * (t / sec + ph)); dy = B * 0.5 * sin(2.0 * TAU * (t / sec + ph));
		al = 0.35 + 0.65 * (0.5 + 0.5 * sin(TAU * (t / sw + ph * 3.0)));
	} else if (kind == 5) {
		float ww = 0.5 + 0.5 * sin(TAU * (t / sec + ph)); al = 0.25 + 0.75 * ww; sx = 0.8 + 0.3 * ww; sy = sx;
	} else if (kind == 6) {
		float v = fract(t / sec + 0.4);
		if (v > 0.18) { al = 0.0; } else { float q = v / 0.18; dx = -60.0 + 260.0 * q; dy = -30.0 + 140.0 * q; al = sin(PI * q); }
	} else if (kind == 1) {
		dx = 110.0 * sin(TAU * t / 9.0 + fi * 2.0); dy = 36.0 * sin(TAU * t / 4.5 + fi);
		sx = 0.35 + 0.65 * abs(cos(TAU * t * 2.6 + fi));
	} else if (kind == 7) {
		dx = 26.0 * sin(TAU * t / 40.0 + n * 1.7);
	} else if (kind == 8) {
		r = 4.0 * sin(TAU * (t / 3.4 + fi * 0.17)); al = 0.86 + 0.14 * sin(TAU * t / 2.1 + fi); piv = -h * 0.5;
	} else if (kind == 9) {
		al = A + B * sin(TAU * t / sw + rt);
	} else if (kind == 10) {
		dx = 14.0 * sin(TAU * t / 5.0); dy = 4.0 * sin(TAU * t / 5.0 + 1.2);
	} else if (kind == 11) {
		dx = 22.0 * sin(TAU * t / 7.0 + 0.6); al = 0.7 + 0.3 * sin(TAU * t / 3.5);
	} else if (kind == 12) {
		al = 0.55 + 0.45 * sin(TAU * t / 4.0); dx = 6.0 * sin(TAU * t / 6.0);
	} else if (kind == 13) {
		dx = 40.0 * sin(TAU * t / 18.0 + fi * 2.0); al = 0.7 + 0.3 * sin(TAU * t / 9.0 + fi);
	} else if (kind == 14) {
		float mu = fract((t + fi * 2.7) / 5.5);
		if (mu > 0.24) { al = 0.0; } else { float q = mu / 0.24; dx = -70.0 + 300.0 * q; dy = -40.0 + 170.0 * q; al = sin(PI * q); }
	} else if (kind == 15) {
		float f = 4.0 + t / 2.4; int k0 = int(floor(f)) % 8; int k1 = (k0 + 1) % 8;
		float bl = clamp((fract(f) - 0.75) / 0.25, 0.0, 1.0); int me = int(fi + 0.25);
		al = (me == k0) ? (1.0 - bl) : ((me == k1) ? bl : 0.0);
	} else if (kind == 16) {
		float w2 = 0.5 + 0.5 * sin(TAU * (t / 2.8 + fi * 0.37)); sx = 0.6 + 0.5 * w2; sy = sx; al = 0.2 + 0.8 * w2;
	}
	float ox = (corner == 1 || corner == 2) ? 0.5 : -0.5;
	float oy = (corner >= 2) ? 0.5 : -0.5;
	vec2 local = vec2(ox * w, oy * h - piv) * vec2(sx, sy);
	float ra = radians(r);
	local = vec2(local.x * cos(ra) - local.y * sin(ra), local.x * sin(ra) + local.y * cos(ra)) + vec2(0.0, piv);
	VERTEX = VERTEX + (local + vec2(dx, dy)) * k;
	UV = vec2((ox > 0.0) ? p2.z : p2.x, (oy > 0.0) ? p2.w : p2.y);
	v_alpha = clamp(al, 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb, c.a * v_alpha);
}
"""
	_particle_shader_cache = sh
	return sh


## Mreža četvorouglova za shader (vidi particle_shader). origin = položaj x = −80 umjetnosti u pikselima.
## Vraća {"mesh": ArrayMesh, "params": ImageTexture}.
static func particle_mesh(parts: Array, regions: Array, atlas_size: Vector2i, k: float, origin: Vector2) -> Dictionary:
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var prm := Image.create(4, maxi(1, parts.size()), false, Image.FORMAT_RGBAF)
	for pi in parts.size():
		var p: Dictionary = parts[pi]
		var rg: Rect2 = regions[pi]
		var c := origin + Vector2(float(p["cx"]) - ART_X0, float(p["cy"])) * k
		var base := verts.size()
		var kind := int(p["kind"])
		for corner in 4:
			verts.append(c)
			uvs.append(Vector2(float(pi), float(corner)))
			cols.append(Color.WHITE)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		var a := float(p["a"])
		var b := float(p["b"])
		var sw := float(p["sway"])
		var rt := float(p["rot"])
		if kind == K.BREATHE:
			var br: Array = BREATHE.get(str(p["id"]), [0.6, 0.4, 3.0, 0.0])
			a = float(br[0])
			b = float(br[1])
			sw = float(br[2])
			rt = float(br[3])
		var uv0 := rg.position / Vector2(atlas_size)
		var uv1 := rg.end / Vector2(atlas_size)
		prm.set_pixel(0, pi, Color(float(p["sec"]), a, b, sw))
		prm.set_pixel(1, pi, Color(rt, float(int(p["i"])), float(int(p["n"])), float(p["cy"])))
		prm.set_pixel(2, pi, Color(uv0.x, uv0.y, uv1.x, uv1.y))
		prm.set_pixel(3, pi, Color(float(p["w"]), float(p["h"]), float(p["ph"]), float(kind)))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# Mreža je u mirovanju tačka po dijelu; granice za odsijecanje proširi na cijelu karticu.
	mesh.custom_aabb = AABB(Vector3(-4000, -4000, -1), Vector3(8000, 8000, 2))
	return {"mesh": mesh, "params": ImageTexture.create_from_image(prm)}


## Njihanje cvijeća u shaderu: faza iz MODEL_MATRIX (samo x — vertikalni skrol ne mijenja fazu),
## pivot = dno-sredina teksture (TEXTURE_PIXEL_SIZE). Sprite2D mora biti centered = false.
## Napomena: u igri bi dva cvijeta na istom x imala istu fazu — faza po instanci tada ide kroz
## instance uniform ili boju (modulate.a skriven u COLOR.a nije dobar jer mijenja izgled).
## Jedan Shader za cijeli bench (u igri: jedan .gdshader resurs). Krug 1 je pravio novi pri svakom
## pozivu, pa je gradnja stranice / detalja Journala uključivala i kompajliranje (~10 ms).
static var _sway_shader_cache: Shader


static func sway_shader() -> Shader:
	if _sway_shader_cache != null:
		return _sway_shader_cache
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float deg = 3.0;
uniform float still = 0.0;
void vertex() {
	float ox = MODEL_MATRIX[3].x;
	float ph = fract(ox * 0.0137);
	float period = 3.0 + floor(ph * 5.0) * 0.4;
	float a = still > 0.5 ? 0.0 : radians(deg) * sin(TAU * (TIME / period + ph));
	vec2 tex_size = vec2(1.0) / TEXTURE_PIXEL_SIZE;
	vec2 piv = vec2(tex_size.x * 0.5, tex_size.y);
	vec2 v = VERTEX - piv;
	VERTEX = piv + vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}
"""
	_sway_shader_cache = sh
	return sh


# ── Ostalo ───────────────────────────────────────────────────────────────────

static func roster(season_id: String) -> Array[String]:
	var def: SeasonDef = SeasonCatalog.get_def(season_id)
	var out: Array[String] = []
	if def != null:
		out.assign(def.seed_type_ids)
	return out


static func flower_tex(type_id: String, tier: int = 3) -> Texture2D:
	return FlowerAssets.get_texture(type_id, tier)


static func box(fill: Color, radius: int, border: int = 0, edge: Color = Color("2d3436"), shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 10
	sb.anti_aliasing = true
	if border > 0:
		sb.set_border_width_all(border)
		sb.border_color = edge
	if shadow > 0:
		sb.shadow_color = Color(0.102, 0.102, 0.078, 0.22)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0, shadow)
	return sb


static func label(text: String, px: int, weight: int = 800, col: Color = Color("2d3436")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiStage.font(weight, px))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(sb: StyleBox, rect: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", sb)
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


## CUBIC IN (Tween.TRANS_CUBIC + EASE_IN).
static func ease_in(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x


## CUBIC IN-OUT (Tween.TRANS_CUBIC + EASE_IN_OUT).
static func ease_in_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


## BACK OUT (Tween.TRANS_BACK + EASE_OUT, Godotova konstanta 1,70158).
static func back_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
