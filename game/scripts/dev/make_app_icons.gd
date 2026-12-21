extends SceneTree

## Ikone i splash iz 3D mastera (Pip s kristalnim božurom, scripts/art/pip_icon_3d.py) — headless:
##   godot --headless --path game --script res://scripts/dev/make_app_icons.gd
## Izvor: marketing/store/design/source/icon3d/ (512 + adaptivni fg/bg/mono 432 + značka 1024, GPU render 2026-12-11/17).
## Stari 2D master (CD round 3) ostaje u source/icon/ — za povratak promijeni SRC_DIR.
## Piše u res://assets/branding/ (launcher, adaptivni slojevi, splash) i
## marketing/store/app-icon-512.png (Play store ikona) i game/android_res/ (oštar Android splash).
## Poslije: scripts/godot-import.ps1.

const SRC_DIR := "../marketing/store/design/source/icon3d"
const OUT_DIR := "res://assets/branding"
const STORE_ICON := "../marketing/store/app-icon-512.png"

## Obrub splash značke: bijeli prsten (3D Pip nema crnu konturu) s tankom toplom ivicom prema kremastoj pozadini splasha.
const OUTLINE := Color("#FFFFFF")
const OUTLINE_EDGE := Color("#E4C7B3")
## Debljina prstena i tople ivice kao dio prečnika značke (12 i 3 px na 480).
const RING_FRAC := 0.025
const EDGE_FRAC := 0.00625

## Androidov sistemski splash je JEDINI ekran pri pokretanju (Godot boot splash je na Androidu isključen,
## export opcija splash_screen/disable_godot_boot_splash). Ikona je 288 dp, sistem je reže na krug od
## 192 dp — značka je 184 dp da prsten ne bude odrezan.
const SPLASH_ICON_DP := 288.0
const SPLASH_BADGE_DP := 184.0
## Godot iz splash_screen/icon piše drawable/splash_icon.webp (432 px = mdpi, na telefonu mutno), pa
## oštra kopija (4 px/dp) ide u drawable-xxxhdpi; scripts/android-export.ps1 je kopira u Gradle template.
const ANDROID_SPLASH_XXXHDPI := "res://android_res/drawable-xxxhdpi/splash_icon.png"


func _initialize() -> void:
	var icon := _load("icon_512.png")
	var fg := _load("icon_adaptive_fg_432.png")
	var bg := _load("icon_adaptive_bg_432.png")
	var mono := _load("icon_mono_432.png")
	var badge_master := _load("icon_badge_1024.png")
	if icon == null or fg == null or bg == null or mono == null or badge_master == null:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	# Adaptivni slojevi i store ikona idu 1:1 — render ih je već kadrirao (lice + cvijet u 66 % krugu).
	_save(fg, OUT_DIR + "/icon_adaptive_fg_432.png")
	_save(bg, OUT_DIR + "/icon_adaptive_bg_432.png")
	_save(mono, OUT_DIR + "/icon_mono_432.png")
	_save(icon, OUT_DIR + "/icon_512.png")
	_save(icon, ProjectSettings.globalize_path("res://").path_join(STORE_ICON))

	# Stari launcheri (192): smanjena store ikona sa zaobljenim uglovima.
	var legacy := icon.duplicate() as Image
	legacy.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	_round_corners(legacy, 34)
	_save(legacy, OUT_DIR + "/icon_192.png")

	# Splash: okrugla značka (adaptivna ikona kao jedna slika: zlatna pozadina + Pip) s bijelim prstenom.
	# Godot boot splash (desktop; na Androidu isključen).
	_save(_badge_on_canvas(badge_master, 560, 480.0), OUT_DIR + "/splash_pip.png")
	# Android sistemski splash: 432 px platno = 288 dp (mdpi), plus oštra xxxhdpi kopija (1152 px).
	var px_per_dp := 432.0 / SPLASH_ICON_DP
	_save(_badge_on_canvas(badge_master, 432, SPLASH_BADGE_DP * px_per_dp), OUT_DIR + "/splash_android_432.png")
	var xxxhdpi_path := ProjectSettings.globalize_path(ANDROID_SPLASH_XXXHDPI)
	DirAccess.make_dir_recursive_absolute(xxxhdpi_path.get_base_dir())
	_save(_badge_on_canvas(badge_master, int(SPLASH_ICON_DP * 4.0), SPLASH_BADGE_DP * 4.0), xxxhdpi_path)

	print("make_app_icons OK")
	quit(0)


func _load(file: String) -> Image:
	var path := ProjectSettings.globalize_path("res://").path_join(SRC_DIR).path_join(file)
	var img := Image.load_from_file(path)
	if img == null:
		push_error("make_app_icons: %s missing" % path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _canvas(size: int) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## Okrugla značka prečnika diameter na sredini providnog kvadratnog platna canvas_px.
func _badge_on_canvas(master: Image, canvas_px: int, diameter: float) -> Image:
	var d := int(round(diameter))
	var badge := master.duplicate() as Image
	badge.resize(d, d, Image.INTERPOLATE_LANCZOS)
	_circle_mask(badge, d * 0.5, d * RING_FRAC, maxf(1.5, d * EDGE_FRAC))
	var canvas := _canvas(canvas_px)
	_stamp(canvas, badge, Vector2(canvas_px, canvas_px) * 0.5)
	return canvas


func _stamp(dst: Image, src: Image, center: Vector2) -> void:
	var at := Vector2i(int(round(center.x - src.get_width() * 0.5)), int(round(center.y - src.get_height() * 0.5)))
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)


## Krug s obrubom (ring_px, OUTLINE + tanka OUTLINE_EDGE ivica edge_px); van kruga providno, ivica antialias.
func _circle_mask(img: Image, radius: float, ring_px: float, edge_px: float) -> void:
	var c := Vector2(img.get_width(), img.get_height()) * 0.5
	for y in img.get_height():
		for x in img.get_width():
			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(c)
			var px := img.get_pixel(x, y)
			if d > radius - ring_px:
				px = OUTLINE
			if d > radius - edge_px:
				px = OUTLINE_EDGE
			px.a *= clampf(radius - d, 0.0, 1.0)
			img.set_pixel(x, y, px)


func _round_corners(img: Image, radius: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var r := float(radius)
	for y in h:
		for x in w:
			var cx := clampf(float(x), r, float(w - 1) - r)
			var cy := clampf(float(y), r, float(h - 1) - r)
			var d := Vector2(float(x) - cx, float(y) - cy).length()
			if d > r:
				var c := img.get_pixel(x, y)
				c.a *= clampf(1.0 - (d - r), 0.0, 1.0)
				img.set_pixel(x, y, c)


func _save(img: Image, path: String) -> void:
	var err := img.save_png(path)
	if err != OK:
		push_error("make_app_icons: save %s failed %d" % [path, err])
