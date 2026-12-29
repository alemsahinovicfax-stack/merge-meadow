extends Node2D

## Build 24 · § 12.5 (D7): sjeme u Pipovim šapama (dijete čvora `body` riga, jedinice riga).
## Crta isto sjeme kao čip plijena (CampPlantDraw, tier 1); statično — miče se samo s tijelom.

## Veličina kutije sjemena u jedinicama riga (šapa je 24): ~45 px na polju (Pip 190).
const BOX := 60.0
const T_OUT := 0.15

var type_id: String = ""
## true dok Pip drži sjeme (false čim ga sprema, i dok se crtež još smanjuje).
var held: bool = false
var _tw: Tween = null


func setup(p_type: String) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	type_id = p_type
	held = true
	scale = Vector2.ONE
	visible = true
	queue_redraw()


func _draw() -> void:
	if type_id.is_empty():
		return
	CampPlantDraw.draw_cropped_plant(self, Vector2.ZERO, type_id, 1, BOX)


## Pip spremi sjeme: kratko se smanji (bez Reduce motiona), pa se sakrije.
## `held` (vidljivo sjeme) postaje false odmah; crtež se još 0,15 s smanjuje.
func put_away(animated: bool) -> void:
	held = false
	if not animated or not UiMotion.fx() or not is_inside_tree():
		_hide()
		return
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2.ONE * 0.2, T_OUT).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_hide)


func _hide() -> void:
	if held:
		return
	visible = false
	type_id = ""
