class_name SafeAreaHelper
extends RefCounted

## Safe area: izrez kamere (notch / punch-hole), status bar, home indicator.
## Vidi docs/05-technical/godot/ios-export.md
##
## FIX-TEL-6d (2026-12-08): ranije se čitalo `Window.get_window_safe_area()` — ta funkcija u
## Godotu 4.7 NE postoji (has_method == false), pa je get_insets() od početka vraćao nulu i
## gornja traka se nikad nije pomjerila ispod kamere (prijava: kamera u sredini prekriva brojač
## sjemena; greske-katalog #79). Sada: DisplayServer.get_display_safe_area() (Android ga računa iz
## izreza ekrana) i DisplayServer.get_display_cutouts(), preračunato u piksele viewporta.
## Samo na mobilnom: na laptopu je „safe area" radna površina Windowsa i ne smije pomjerati
## raspored ni testove. Za testove i slike: debug_override ili env MM_SAFE_INSETS="t,r,b,l".

## x < 0 = bez simulacije. Inače top, right, bottom, left u pikselima viewporta.
static var debug_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)
static var _env_read: bool = false
static var _env_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)


## True when the window is taller than the 16:9 design (19.5:9, 20:9).
## A 16:9 window and a wider one (desktop, square headless) stay on keep,
## so the viewport remains 1080x1920 and existing layout does not shift.
static func wants_expand(window_size: Vector2i, design: Vector2i) -> bool:
	if window_size.x < 2 or window_size.y < 2 or design.x < 2 or design.y < 2:
		return false
	var design_aspect := float(design.x) / float(design.y)
	var window_aspect := float(window_size.x) / float(window_size.y)
	return window_aspect < design_aspect - 0.01


static func _override() -> Vector4:
	if debug_override.x >= 0.0:
		return debug_override
	if not _env_read:
		_env_read = true
		var raw := OS.get_environment("MM_SAFE_INSETS")
		var parts := raw.split(",")
		if parts.size() == 4:
			_env_override = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	return _env_override


static func _is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS"


## top, right, bottom, left — viewport px.
static func get_insets(viewport: Viewport) -> Vector4:
	var ov := _override()
	if ov.x >= 0.0:
		return ov
	if not _is_mobile() or viewport == null:
		return Vector4.ZERO
	var raw := window_insets_px()
	if raw == Vector4.ZERO:
		return Vector4.ZERO
	# canvas_items skalira viewport na prozor: 1440 px širok telefon s viewportom 1080 ne smije
	# dobiti sirov pomak prozora, nego pomak u pikselima viewporta.
	var win := DisplayServer.window_get_size()
	var view := viewport.get_visible_rect().size
	if view.x < 1.0 or view.y < 1.0 or win.x <= 0 or win.y <= 0:
		return Vector4.ZERO
	var sx := view.x / float(win.x)
	var sy := view.y / float(win.y)
	return Vector4(raw.x * sy, raw.y * sx, raw.z * sy, raw.w * sx)


## Pomaci u pikselima prozora (top, right, bottom, left) iz safe area i izreza ekrana.
static func window_insets_px() -> Vector4:
	var win_pos := Vector2(DisplayServer.window_get_position())
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return Vector4.ZERO
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	var left := 0.0
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x > 0 and safe.size.y > 0:
		var s := Rect2(Vector2(safe.position) - win_pos, Vector2(safe.size))
		top = s.position.y
		left = s.position.x
		right = win.x - s.end.x
		bottom = win.y - s.end.y
	# Izrez koji dira vrh ekrana (kamera u sredini ili u uglu): gornji pomak bar do njegovog dna.
	for c in DisplayServer.get_display_cutouts():
		var r := Rect2(c)
		r.position -= win_pos
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		if r.position.y <= 2.0 and r.end.y < win.y * 0.25:
			top = maxf(top, r.end.y)
		elif r.end.y >= win.y - 2.0 and r.position.y > win.y * 0.75:
			bottom = maxf(bottom, win.y - r.position.y)
	return Vector4(
		clampf(top, 0.0, win.y * 0.25),
		clampf(right, 0.0, win.x * 0.25),
		clampf(bottom, 0.0, win.y * 0.25),
		clampf(left, 0.0, win.x * 0.25)
	)


static func apply_top_margin(control: Control, extra: float = 0.0) -> void:
	var top := get_insets(control.get_viewport()).x + extra
	control.offset_top += top
	control.offset_bottom += top


static func apply_bottom_margin(control: Control, extra: float = 0.0) -> void:
	var bottom := get_insets(control.get_viewport()).z + extra
	control.offset_top -= bottom
	control.offset_bottom -= bottom


static func apply_horizontal_margins(control: Control) -> void:
	var insets := get_insets(control.get_viewport())
	control.offset_left += insets.w
	control.offset_right -= insets.y
