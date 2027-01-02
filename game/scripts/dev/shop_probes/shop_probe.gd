extends RefCounted

## Sonda školjke Shopa (U0a, plan-ugradnje § 5.3) za mješovite smokeove.
## Samo `call` / `get` po imenu: bez autoloada i bez UI klasa (smoke se kompajlira prije autoloada,
## `preload` ove skripte mora proći). Kad paket promijeni školjku ili karticu, mijenja SVOJU sondu
## (shop_probe → U0a, seasons_probe → U1, looks_probe → U2, boosters/support_probe → U3a,
## journal_probe → U4), nikad mješoviti smoke.

const TABS: Array[String] = ["seasons", "looks", "boosters", "support"]


## Shop iz stranice huba: Page_N je sam Shop (ili ga drži kao dijete „ShopScreen").
static func root(page: Node) -> Node:
	if page == null:
		return null
	var inner := page.get_node_or_null("ShopScreen")
	return inner if inner != null else page


## Dovrši gradnju (hub gradi Shop po komadima).
static func finish_build(shop: Node) -> void:
	if shop != null and shop.has_method("_finish_build"):
		shop.call("_finish_build")


static func refresh(shop: Node) -> void:
	shop.call("refresh_shop")


static func select_tab(shop: Node, tab_id: String, animated: bool = false) -> void:
	shop.call("select_tab", tab_id, animated)


static func active_tab(shop: Node) -> String:
	return str(shop.call("active_tab"))


static func tab_bar(shop: Node) -> Node:
	return shop.call("get_tab_bar") as Node


## Natpisi tabova u tendi, redom („Seasons", „Looks"…).
static func tab_labels(shop: Node) -> Array[String]:
	var out: Array[String] = []
	var bar := tab_bar(shop)
	if bar == null:
		return out
	for t in bar.call("get_tabs"):
		out.append(str((t as Object).get("label")))
	return out


## ScrollContainer taba (null = nema taba).
static func page(shop: Node, tab_id: String) -> ScrollContainer:
	return shop.call("page_node", tab_id) as ScrollContainer


static func need_text(shop: Node) -> String:
	return str(shop.call("get_need_text"))


static func toast_text(shop: Node) -> String:
	return str(shop.call("get_toast_text"))


static func confirm_id(shop: Node) -> String:
	return str(shop.call("get_confirm_id"))


## „Need N more coins" — tekst za iznos koji fali (broj kao u headeru: 5,800).
static func need_text_for(missing: int) -> String:
	return "Need %s more coins" % format_count(maxi(1, missing))


## Broj kao UiChrome.format_count (zarezi na hiljadama), bez UI klase.
static func format_count(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


# --- kartica (zajedničko za sve tabove) ---


## Stanje dugmeta kartice („coins.buy", „coins.confirm", „coins.short", „play", „owned"…).
static func card_state(card: Node) -> String:
	return str(card.call("get_state")) if card != null else ""


## Kontrola koja kupuje (dugme kartice).
static func buy_control(card: Node) -> Control:
	if card == null:
		return null
	if card.has_method("get_buy_button"):
		return card.call("get_buy_button") as Control
	return card.get("buy") as Control


## Cijena na dugmetu kako je igrač vidi („10,000" ili €).
static func price_text(card: Node) -> String:
	var btn := buy_control(card)
	return str(btn.get("price")) if btn != null else ""


## Tap na dugme istim putem kao prst (HubPressable.clicked).
static func tap(card: Node) -> void:
	var btn := buy_control(card)
	if btn != null:
		btn.emit_signal("clicked")


## Tap na dugme u coins.short (dugme javi `short_tapped`; Shop kaže koliko fali).
static func tap_short(card: Node) -> void:
	var btn := buy_control(card)
	if btn != null:
		btn.emit_signal("short_tapped")
