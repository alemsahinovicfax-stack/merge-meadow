class_name ShopFlowerPortrait
extends Control

## Shop v2 · FlowerPortrait: disk s ink rubom 4 i pravim crtežom cvijeta — isto kao
## Home kartica sezone (UiHomeV3.draw_flower → CampPlantDraw.draw_cropped_plant, tier 3;
## bez SVG-a proceduralni cvijet u boji sezone). Prečnik 148, raritet 3 172 (Loot Burst 204).
## FIX-TEL-8d: disk je u boji rariteta cvijeta (plava / ljubičasta / zlatna, UiPalette).

var type_id: String = ""
var diameter: float = UiShopV2.PORTRAIT_D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(UiPalette.RARITY_MARK_GROUP)


func setup(p_type: String, d: float) -> void:
	type_id = p_type
	diameter = d
	custom_minimum_size = Vector2(d, d)
	size = custom_minimum_size
	queue_redraw()


## Boja diska (raritet vrste; bez vrste neutralni krem disk) — crtanje i testovi.
func disc_color() -> Color:
	if type_id.is_empty():
		return UiShopV2.DISC
	return UiPalette.rarity_bg_color(SeedCatalog.rarity(type_id))


func _draw() -> void:
	var c := Vector2(diameter, diameter) * 0.5
	draw_circle(c, diameter * 0.5, UiShopV2.INK)
	draw_circle(c, diameter * 0.5 - UiShopV2.BORDER, disc_color())
	if not type_id.is_empty():
		CampPlantDraw.draw_cropped_plant(self, c, type_id, 3, diameter * UiShopV2.PORTRAIT_ART)
		# Build 24 · K10: znak rijetkosti na rubu diska, gore lijevo.
		UiPalette.draw_rarity_mark(self, UiPalette.rarity_mark_center_on_disc(Rect2(Vector2.ZERO, Vector2(diameter, diameter))), SeedCatalog.rarity(type_id), UiPalette.RARITY_MARK_SIZE)
