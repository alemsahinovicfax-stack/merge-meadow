class_name WardrobeRules
extends RefCounted

## Ormar, redizajn 2027-01 (garderoba-plan § 3): pravila koja čitaju stanje igre — kategorije, prva
## kategorija, šta se pokazuje u mreži i koliko je u Shopu, visina bine, tekstovi sekcije i poruka.
## Odvojeno od UiWardrobe (samo konstante i crtanje, bez autoloada), da smokeovi (`-s` skripte) i dalje
## smiju statički imenovati UiWardrobe (greske-katalog #250). Smoke ovu klasu učitava s load().

## Kategorije Ormara (pilule): slotovi iz cosmetics.json redom, bez onih koje ni Looks ne pokazuje.
static func categories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sd in CosmeticCatalog.slots():
		if UiShopLooks.slot_shown(str(sd.get("id", ""))):
			out.append(sd)
	return out


## Prva kategorija pri otvaranju: tražena (link iz Shop Looksa) → prva s NEW → Pip (isto pravilo kao Looks).
static func first_category(ids: Array[String], wanted: String, new_slots: Array[String]) -> String:
	if not wanted.is_empty() and ids.has(wanted):
		return wanted
	for sid in ids:
		if new_slots.has(sid):
			return sid
	if ids.has(UiShopLooks.DEFAULT_CATEGORY):
		return UiShopLooks.DEFAULT_CATEGORY
	return ids[0] if not ids.is_empty() else ""


## Stvari slota koje se mogu pokazati / prodati (Sir Pip bez kupovina pravim novcem samo kad je tvoj ili za
## coine). Izbačene stvari (Trail v2: cosmetics.json → `retired`, povrat coina pri učitavanju) nisu u
## items_in_slot, pa ih Ormar ne vidi ni kad ih stari save još ima.
static func listed_items(slot_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in CosmeticCatalog.items_in_slot(slot_id):
		var iid := str(it.get("id", ""))
		var own := GameState.owns_cosmetic(iid)
		if CosmeticCatalog.is_iap_item(iid) and not MonetizationConfig.shows_paid_offer(own, CosmeticCatalog.get_sku(iid)):
			continue
		out.append(it)
	return out


## Ćelije mreže: "" = osnovna stvar slota (Classic Pip, Season colors, Plain Album; Trail je nema), pa tvoje
## stvari redom kataloga. Ništa zaključano: ono što nije tvoje samo se broji (shop_count).
static func owned_cells(slot: Dictionary, items: Array, owned_ids: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if bool(slot.get("allow_default", true)) and str(slot.get("id", "")) != WardrobeTrail.SLOT:
		out.append("")
	for it in items:
		var iid := str((it as Dictionary).get("id", ""))
		if bool(owned_ids.get(iid, false)):
			out.append(iid)
	return out


## Koliko stvari slota ima u Shopu, a nije tvoje. Broji i sezonske ukrase zaključane sezone: Shop › Looks
## ih pokazuje („Unlock … first.", Trail v2 N-70), a „+N more" vodi baš tamo.
static func shop_count(items: Array, owned_ids: Dictionary) -> int:
	var n := 0
	for it in items:
		if not bool(owned_ids.get(str((it as Dictionary).get("id", "")), false)):
			n += 1
	return n


## Visina bine: ~42 % sheeta, ali tako da ispod ostane ROWS_SHOWN redova mreže (STAGE_MIN_H..STAGE_MAX_H).
static func stage_height(sheet_h: float, body_h: float) -> float:
	var fixed := UiWardrobe.RAIL_TOP + UiShopLooks.RAIL_H + UiWardrobe.STAGE_TOP_GAP + UiWardrobe.STAGE_BELOW + UiWardrobe.SECTION_H
	var rows := UiWardrobe.ROWS_SHOWN * (UiWardrobe.CARD3.y + UiWardrobe.GRID3_GAP)
	var room := body_h - fixed - rows
	return clampf(minf(room, sheet_h * UiWardrobe.STAGE_SHARE), UiWardrobe.STAGE_MIN_H, UiWardrobe.STAGE_MAX_H)


static func cell3_pos(index: int) -> Vector2:
	return Vector2(float(index % UiWardrobe.GRID3_COLS) * (UiWardrobe.CARD3.x + UiWardrobe.GRID3_GAP), float(index / UiWardrobe.GRID3_COLS) * (UiWardrobe.CARD3.y + UiWardrobe.GRID3_GAP))


static func grid3_height(cells: int) -> float:
	var rows := int(ceil(float(cells) / float(UiWardrobe.GRID3_COLS)))
	return float(rows) * UiWardrobe.CARD3.y + float(maxi(0, rows - 1)) * UiWardrobe.GRID3_GAP


static func section_title(slot_id: String) -> String:
	return str(UiWardrobe.SECTION_TITLES.get(slot_id, UiShopLooks.section_title(slot_id)))


## Podnaslov sekcije; Pip: gdje se izgled vidi (applies_to iz cosmetics.json).
static func section_sub(slot: Dictionary) -> String:
	var sid := str(slot.get("id", ""))
	if UiWardrobe.SECTION_SUBS.has(sid):
		return str(UiWardrobe.SECTION_SUBS[sid])
	var where := UiWardrobe.where_text(slot.get("applies_to", []), CosmeticCatalog.surfaces())
	return "One at a time · " + where if not where.is_empty() else "One at a time"


static func count_text(slot_id: String, owned: int, total: int, on: int) -> String:
	if slot_id == WardrobeTrail.SLOT:
		return UiWardrobe.TRAIL_N_OF % [on, owned]
	return "%d / %d" % [owned, total]


static func more_title(slot_id: String, n: int) -> String:
	return "%d %s in the Shop" % [n, str(UiWardrobe.SHOP_NOUNS.get(slot_id, "looks"))]


static func trail_state_text(on: bool, season_title: String) -> String:
	if not on:
		return UiWardrobe.TRAIL_OFF
	return UiWardrobe.TRAIL_ON_SEASON % season_title if not season_title.is_empty() else UiWardrobe.TRAIL_ON


## Poruka poslije tapa (iz cosmetics.json `toast`, npr. „Pip wears Pip Sky"); osnovna stvar = default_title.
static func wear_toast(slot: Dictionary, item_id: String) -> String:
	var title := CosmeticCatalog.get_title(item_id) if not item_id.is_empty() else str(slot.get("default_title", ""))
	return str(slot.get("toast", "{title}")).replace("{title}", title)
