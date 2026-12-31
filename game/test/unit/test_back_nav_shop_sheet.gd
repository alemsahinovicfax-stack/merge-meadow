## Katalog #242: Q-02 (BackNav) je pisan prije U0a (ShopSheet). ShopSheet na Android Back zatvori sebe, a
## BackNav (Back stiže autoloadu prvo, odluka na kraju frejma) ga nije vidio: isti Back bi sa Shopa
## prebacio i na Home, a na Homeu (Boosts sheet, U3b) upalio „Press back again to exit", pa bi drugi
## Back ugasio igru. Ekran koji iskoristi Back javlja SceneRouter.note_back_handled(); otvoren
## ShopSheet znači da stranica nije „mirna" (BackNav.page_idle).
extends GutTest

const MAIN := 2  # MetaHubPages.MAIN
const SHOP := 0  # MetaHubPages.SHOP


## Hub koliko ga BackNav pita: stranica, prelaz, zaključavanje, obavještenje.
class FakeHub:
	extends Node

	var page: int = 0
	var went: Array = []

	func current_page_index() -> int:
		return page

	func go_to_page(i: int, _animated: bool = true) -> void:
		went.append(i)
		page = i

	func is_nav_locked() -> bool:
		return false

	func is_notice_open() -> bool:
		return false


var hub: FakeHub
var nav: Node
var _field_was: bool = false


func before_each() -> void:
	hub = FakeHub.new()
	add_child_autofree(hub)
	hub.add_to_group("meta_hub")
	nav = SceneRouter.get("back_nav")
	nav.set("_exit_until_ms", 0)
	nav.set("last_action", "")
	_field_was = GameState.home_season_field_open
	GameState.home_season_field_open = false


func after_each() -> void:
	nav.set("_exit_until_ms", 0)
	GameState.home_season_field_open = _field_was


func _sheet() -> ShopSheet:
	var s := ShopSheet.new()
	s.sheet_h = 600.0
	add_child_autofree(s)
	return s


## Back kao na telefonu: autoload (BackNav) prvi, pa ekran; BackNav odlučuje na kraju frejma.
func _back(sheet: Control) -> void:
	nav.call("on_back")
	sheet.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(2)


func test_open_shop_sheet_is_not_idle() -> void:
	assert_true(bool(nav.call("page_idle")), "nothing open: the page is idle")
	var s := _sheet()
	s.open(false)
	assert_false(bool(nav.call("page_idle")), "an open ShopSheet: the page is not idle")
	s.close(false)
	assert_true(bool(nav.call("page_idle")), "closed: idle again")


func test_back_on_shop_closes_the_sheet_only() -> void:
	hub.page = SHOP
	var s := _sheet()
	s.open(false)
	await _back(s)
	assert_true(s.is_closing() or not s.is_open(), "Back closes the sheet")
	assert_eq(hub.went, [], "and stays on Shop")
	assert_eq(str(nav.get("last_action")), "screen", "BackNav sees the Back as used by the sheet")


func test_back_on_home_closes_the_sheet_without_the_exit_hint() -> void:
	hub.page = MAIN
	var s := _sheet()
	s.open(false)
	await _back(s)
	assert_true(s.is_closing() or not s.is_open(), "Back closes the Boosts sheet")
	assert_false(bool(nav.call("is_exit_armed")), "no 'Press back again to exit' after closing a sheet")
	assert_eq(str(nav.get("last_action")), "screen", "BackNav sees the Back as used by the sheet")
	assert_eq(hub.went, [], "Home stays")
