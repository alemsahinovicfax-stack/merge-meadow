class_name BoostSheetClose
extends HubPressable

## U3b krug 8 · „×" Home Boosts sheeta (desno u zaglavlju) — isti krug kao ShopSheet zatvaranje:
## krem disk, rub tinte 6, X 6. Čvor u sceni ostaje `%UpgradesCloseButton` (signal `clicked`).

const SIDE := 112.0
const DISC_D := 88.0


func _init() -> void:
	tap_sfx = "ui_back"


func _ready() -> void:
	super()
	custom_minimum_size = Vector2(SIDE, SIDE)


func _apply_state() -> void:
	queue_redraw()


func _draw() -> void:
	var down := 3.0 if is_pressing() else 0.0
	var c := size * 0.5 + Vector2(0.0, down)
	var r := DISC_D * 0.5
	draw_circle(c, r, UiShopV2.DISC, true, -1.0, true)
	draw_arc(c, r - 3.0, 0.0, TAU, 48, UiShopV2.INK, 6.0, true)
	var a := r * 0.36
	draw_line(c + Vector2(-a, -a), c + Vector2(a, a), UiShopV2.INK, 7.0, true)
	draw_line(c + Vector2(a, -a), c + Vector2(-a, a), UiShopV2.INK, 7.0, true)
