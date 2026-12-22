class_name CampTabNotify
extends NotifyDot

## Build 21 (P10 / 10b): crvena tačka + svjetlucanje na tabu Flowers.
## Build 22 P7: postala je zajednička tačka cijele igre — sav crtež je u NotifyDot; ovdje ostaje
## samo API taba (fit_tab / dot_rect), da camp_stash_tab i testovi ostanu isti.


## Roditelj (tab) zove na svaki raspored: čvor pokrije tab + MARGIN sa svih strana.
func fit_tab(tab_size: Vector2) -> void:
	fit(Rect2(Vector2.ZERO, tab_size), float(UiPalette.CORNER_RADIUS_PANEL), true)


## Pravougaonik tačke u koordinatama taba (testovi: viri van taba, ne preklapa brojač).
func dot_rect(tab_size: Vector2) -> Rect2:
	return NotifyDot.dot_rect_for(tab_size)
