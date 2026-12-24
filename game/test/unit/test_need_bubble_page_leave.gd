## Build 22 P14 — oblačić s polja („Blooms after 1 cleared level · or 1h 10m") je prelazio na
## sljedeću stranicu i ostajao (vlasnik 2026-12-24). Hub pauzira napuštenu stranicu
## (PROCESS_MODE_DISABLED): tajmer oblačića je stao, a top_level oblačić je ostao na ekranu.
## NeedCoinsBubble se sad gasi čim mu se stranica pauzira (katalog #107).
extends GutTest

const TEXT := "Blooms after 1 cleared level · or 1h 10m"


func _bubble_on_page(top_level: bool) -> Array:
	var page := Control.new()
	page.size = Vector2(1080, 1920)
	add_child_autofree(page)
	var bubble := NeedCoinsBubble.new()
	bubble.top_level = top_level
	page.add_child(bubble)
	bubble.show_need(TEXT, Rect2(500, 900, 2, 120))
	return [page, bubble]


func test_top_level_bubble_hides_when_its_page_is_paused() -> void:
	var pair := _bubble_on_page(true)
	var page := pair[0] as Control
	var bubble := pair[1] as NeedCoinsBubble
	assert_true(bubble.visible, "shown on the field")
	assert_eq(bubble.get_text(), TEXT)
	page.process_mode = Node.PROCESS_MODE_DISABLED
	assert_false(bubble.visible, "the hub paused the page → the bubble must go with it")
	assert_eq(bubble.get_text(), "", "nothing left for the next page")


func test_plain_bubble_hides_too() -> void:
	var pair := _bubble_on_page(false)
	(pair[0] as Control).process_mode = Node.PROCESS_MODE_DISABLED
	assert_false((pair[1] as NeedCoinsBubble).visible, "Shop / season stage bubble: same rule")


func test_back_on_the_page_the_bubble_works_again() -> void:
	var pair := _bubble_on_page(true)
	var page := pair[0] as Control
	var bubble := pair[1] as NeedCoinsBubble
	page.process_mode = Node.PROCESS_MODE_DISABLED
	page.process_mode = Node.PROCESS_MODE_INHERIT
	assert_false(bubble.visible, "it does not come back by itself")
	bubble.show_need(TEXT, Rect2(500, 900, 2, 120))
	assert_true(bubble.visible, "a new tap shows it again")


func test_a_running_page_keeps_the_bubble() -> void:
	var pair := _bubble_on_page(true)
	await wait_frames(3)
	assert_true((pair[1] as NeedCoinsBubble).visible, "it still lives its 1,6 s while the page is open")
