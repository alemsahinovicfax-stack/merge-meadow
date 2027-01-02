extends RefCounted

## Build 23 (F4): broj coina u headeru se odbroji naviše umjesto da skoči
## (docs/06-production/build-23/male-stavke.md § F4). CD prijedlog (design_handoff_hub_chrome):
## „0,25 s tween + ikona 1,0 → 1,08 → 1,0". Ovdje su samo čiste funkcije (GUT); hub
## (`meta_hub_controller._show_coins`) vodi tween, potrošnja i Reduce motion skoče.
## Bez class_name (preload): nova globalna klasa traži osvježen keš klasa prije prvog pokretanja.

const BASE_SEC := 0.25
## +0,1 s po desetici razlike (+5 → 0,32 s, +100 → 0,45 s, +2000 → 0,58 s).
const PER_DECADE_SEC := 0.1
const MAX_SEC := 0.6
## Ikona coina jednom poskoči na početku brojanja.
const ICON_PEAK := 1.08
const ICON_UP_SEC := 0.08
const ICON_DOWN_SEC := 0.12


## Trajanje brojanja za razliku `delta` (0 ako nema rasta).
static func duration(delta: int) -> float:
	if delta <= 0:
		return 0.0
	return minf(MAX_SEC, BASE_SEC + PER_DECADE_SEC * log(float(delta)) / log(10.0))


## Broj koji se vidi u trenutku k (0…1) brojanja od `from` do `to`: ease-out (brzo pa uspori),
## naniže zaokružen — nikad ne preskoči cilj; k = 1 je tačno `to`.
static func value_at(from: int, to: int, k: float) -> int:
	if to <= from or k >= 1.0:
		return to
	var kk := clampf(k, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - kk, 3.0)
	return mini(to, from + int(floor(float(to - from) * eased)))
