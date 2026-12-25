extends Control

## Build 24 · § 12.6 (I5): medaljon motiva plaćene teme kao čvor (Camp kartica, Journal zaglavlje,
## ploča naslova ekrana plijena). Ne prima dodir; crta se jednom, bez animacije.

const ThemeMotif := preload("res://scripts/visual/ui_theme_motif.gd")

var season_id: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_season_id: String, d: float) -> void:
	season_id = p_season_id
	custom_minimum_size = Vector2(d, d)
	size = Vector2(d, d)
	visible = ThemeMotif.has_motif(season_id)
	queue_redraw()


func _draw() -> void:
	ThemeMotif.draw_badge(self, Rect2(Vector2.ZERO, size), season_id)
