---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, home, ux, boostovi, korpa, raritet]
povezano:
  - plan-fix-tel-8
  - plan-fix-tel-8d-raritet-boje
ai_sažetak: "FIX-TEL-8e: puni redizajn sheeta s boostovima (Magnet, Loot Boost, Twin Seeds) i sheeta „Basket seed“ — jasna hijerarhija, efekat sada → poslije, cijena čitljiva, raritet samo bojom (UiPalette), bez zvjezdica."
---

# FIX-TEL-8e — Redizajn: lista boostova i Basket seed

> Roditelj: [[plan-fix-tel-8|FIX-TEL-8]] · boje: [[plan-fix-tel-8d-raritet-boje|8d]] · 2026-12-09

## Stanje prije (slike vlasnika)

**Boostovi** (`main_menu.gd` `_refresh_field_upgrades` / `_apply_upgrade_card`, scena `main_menu.tscn` UpgradesPanel): pilula s imenom sezone; tri bijele kartice „Magnet / Loot Boost / Twin Seeds“, ispod 4 sive segment-trake (nivo), tekst efekta „Pull 95 → 150 px“; desno ljubičasto/zlatno dugme s portretom cvijeta, „×10“ i coin cijenom. Problemi: nema ikone boosta (šta je Magnet?), segmenti izgledaju kao prazni inputi, dugme je **obojeno po tieru cvijeta** (`tone = gold / epic` po `upgrade_flower_slot`) — to je baš miješanje tier ↔ raritet; Twin kartica je kopija Loot kartice napravljena u kodu.

**Basket seed** (`_rebuild_picker_list` → `ui/popup/seed_tile.gd` SeedTile): mreža 3 kolone, tamnozelena pločica sa zlatnim okvirom za svaku vrstu, ime + ★☆☆, kvačica za izabrano. Problemi: zlatni okvir na svakoj vrsti (zlatna = raritet 3), zvjezdice, ne kaže šta korpa radi.

## Cilj

1. **Boostovi** — kartica po boostu, jasna i bez ručnog dupliranja čvorova:
   - lijevo **ikona boosta** (magnet, vreća s ×, dvije sjemenke — nacrtane u kodu ili SVG u `assets/ui/`), ime 52, kratki opis jednim redom;
   - **nivo** kao 4 tačke/listića s jasnim punim/praznim stanjem + „Lv 2 / 4“;
   - efekat **sada → poslije** istaknuto (strelica, nova vrijednost u boji);
   - dugme cijene: cvijet se crta **u disku boje njegovog rariteta** (UiPalette), „×N“, coin cijena; dugme samo dostupno / nedostupno (peach / sivo), **ne** zlatno/ljubičasto po tieru; kratko „treba još N“ kad fali;
   - „Max“ stanje vidljivo drugačije;
   - KeptNote (napomena o ★3 za sljedeću sezonu) ostaje i čita se.
   - Kartice se grade iz koda (jedna funkcija `_build_upgrade_card(kind)`), scena drži samo kontejner; postojeći signali / GameState pozivi (`try_upgrade_*`, `upgrade_button_state`) i testovi (`get_upgrade_kept_note`, imena dugmadi koje testovi traže) moraju raditi ili se testovi ažuriraju.
2. **Basket seed** — sheet koji objašnjava sam sebe:
   - podnaslov: „Pick a seed — it shows up more in your next run“ (provjeri stvarno pravilo u kodu loadouta i napiši tačno);
   - kartica po vrsti: ilustracija cvijeta na **podlozi boje rariteta** (bez zlatnog okvira i bez zvjezdica), ime, broj sjemena u korpi;
   - izabrano: debeli ink rub + kvačica (ne zlatna boja);
   - Clear / Close ostaju; prazno stanje ostaje.
3. Ikone na polju koje otvaraju ove sheetove (`field_upgrades_button.gd`, `home_basket_picker_icon.gd`, „Choose“ dugme) — uskladiti s novim izgledom (bez zlatnog po tieru).
4. Raritet samo kroz `UiPalette.rarity_bg_color / rarity_edge_color / rarity_deep_color`.

## Fajlovi (samo ovi)

`ui/main_menu.gd` (upgrades + basket picker dijelovi; NE `_refresh_chest_card`/gift osim ako 8c javi), `scenes/main_menu.tscn`, `ui/popup/seed_tile.gd`, `ui/home_basket_picker_icon.gd`, `ui/field_upgrades_button.gd`, `visual/ui_popups.gd` (samo stilovi kartice nadogradnje / segmenata / stringovi korpe), novi asseti u `assets/ui/` (+ `godot-import`), testovi koji gledaju ove sheetove.

## Gotovo kad

- Slike prije / poslije (20:9 i 16:9) u `fix-tel-8-slike/8e_*`.
- Testovi koji diraju upgrades / korpu zeleni (grep `upgrades_`, `picker_`, `SeedTile`, `get_upgrade_kept_note`), plus novi `upgrade_sheet_v2_smoke` (stanja: može, fali cvijet, fali coin, max; dodir kupuje) i `basket_picker_v2_smoke` (izbor, clear, prazno).
- Dodir prstom: dugmad u sheetu okidaju na puštanje (`touch_scroll_smoke` pravilo).
