class_name UiActivity
extends RefCounted

## FIX-TEL-6c (2026-12-08): „da li igrač upravo nešto radi prstom". Pozadinska gradnja huba
## (stranice, Settings, Journal, Shop kartice) ne smije pasti u frejmove dok igrač skrola ili
## vuče: na laptopu je to bilo 30–80 novih čvorova i 5–11 MB tekstura po frejmu, usred skrola
## Campa poslije runa (camp_return_bench). Hub hvata svaki dodir (_input) i javlja ovamo; posao
## koji može čekati pita busy() i preskoči frejm.
##
## Mirno = nema dodira ni povlačenja QUIET_MS. Kinetički skrol poslije puštanja traje još ~0,5 s,
## pa je prozor duži od samog dodira.

const QUIET_MS := 650

static var _last_ms: int = -100000
static var _down: bool = false


## Hub (meta_hub_controller._input) šalje svaki event; zanimaju nas samo pokazivači.
static func note(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_down = (event as InputEventScreenTouch).pressed
		_last_ms = Time.get_ticks_msec()
	elif event is InputEventScreenDrag:
		_last_ms = Time.get_ticks_msec()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_WHEEL_UP \
				or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_down = mb.pressed
			_last_ms = Time.get_ticks_msec()
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			_last_ms = Time.get_ticks_msec()


## Prst je dolje, ili je od zadnjeg pokreta prošlo manje od quiet_ms.
static func busy(quiet_ms: int = QUIET_MS) -> bool:
	return _down or Time.get_ticks_msec() - _last_ms < quiet_ms


## Testovi i bench: kao da je igrač upravo dirnuo ekran (ili pustio, s down=false).
static func poke(down: bool = false) -> void:
	_down = down
	_last_ms = Time.get_ticks_msec()


static func reset() -> void:
	_down = false
	_last_ms = -100000
