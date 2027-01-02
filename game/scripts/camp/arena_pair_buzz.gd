class_name ArenaPairBuzz
extends RefCounted

## Build 24 · C4 (dizajn-sljedeci-talas § 8.9): kratka vibracija kad vučena sjemenka uđe u magnetni
## krug para (GameState.ARENA_MAGNET_RADIUS, isti partner kojeg Magnet privlači). Jednom po partneru
## u jednom potezu, najviše MAX_PER_SEC u bilo kojoj sekundi (višak se preskače, ne kasni).
## Settings → Vibration isključen → ništa. Sat i vibracija dolaze spolja (kontroler Arene: zbir
## `delta` i Sfx.haptic), pa je pravilo isto u Areni i u GUT testu.

const BUZZ_MS := 12
const MAX_PER_SEC := 4
const WINDOW_SEC := 1.0

## Koliko je puta zavibriralo (testovi).
var buzz_count: int = 0

var _buzz: Callable
var _seen: Dictionary = {}
var _times: Array[float] = []


func _init(buzz: Callable) -> void:
	_buzz = buzz


## Novi potez (igrač uhvati sjemenku): svaki partner opet smije zavibrirati jednom.
func begin_drag() -> void:
	_seen.clear()


## Držana sjemenka ima partnera u magnetnom krugu (zove se svaki frejm dok traje).
## Vraća true kad je zavibriralo.
func on_partner(partner_id: int, now: float) -> bool:
	if _seen.has(partner_id):
		return false
	_seen[partner_id] = true
	if not GameState.vibration_enabled:
		return false
	while not _times.is_empty() and now - _times[0] >= WINDOW_SEC:
		_times.pop_front()
	if _times.size() >= MAX_PER_SEC:
		return false
	_times.append(now)
	buzz_count += 1
	if _buzz.is_valid():
		_buzz.call(BUZZ_MS)
	return true
