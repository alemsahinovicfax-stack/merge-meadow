---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, raritet, tier, ux, art]
povezano:
  - plan-fix-tel-8
  - plan-fix-tel-8e-boostovi-korpa
  - plan-fix-tel-8a-run-rasipanje
ai_sažetak: "FIX-TEL-8d: raritet striktno bojom svuda (plava 1, ljubičasta 2, zlatna 3; UiPalette jedini izvor), bez zvjezdica; tier se nikad ne boji (neutralni okvir, ilustracija pokazuje tier, tekst „T2/T3“). Popis 30+ mjesta po ekranu; dva podagenta (Camp+Arena / Home+Album+Shop+Level Path+popupi)."
---

# FIX-TEL-8d — Raritet samo bojom, bez zvjezdica

> Roditelj: [[plan-fix-tel-8|FIX-TEL-8]] · 2026-12-09

## Prijava

„Testerima je očigledno zbunjujuć tier i rarity type — zbog načina predstavljanja sjemena kroz različite okvire i boje (ne ilustracije, već okvire i pozadinske boje). Izbacimo zvjezdice; neka budu striktno boje: plava, ljubičasta i zlatna. Isto u merge runu (Arena).“

## Nalaz (audit, 2026-12-09)

Korijen zabune je dvostruk:
1. **Ista oznaka za dvije stvari.** ★ znači raritet (`★☆☆` u Campu, albumu, korpi) **i** tier (`★3` na kartici sezone, „Two ★2 make a ★3 crystal flower“ u vodiču, „★2/★3“ u Level Path popupu).
2. **Ista boja za dvije stvari.** Zlatna (`#FFD56B`) je okvir **tiera 3** (Flowers tab, kristalni slot u albumu, Season link, korpa) i istovremeno „raritet 3“ (Arena mythic, plaćene pločice); raritet 3 u albumu je krem `#FFE8B8` (= `PRICE_BG`). Plaćene pločice sezone koriste **mint** za raritet 2; run halo isto mint za r2. Arena r1 i r2 izgledaju isto (krem).

Puni popis mjesta (fajl:linija) je u izvještaju audita — sažeto po ekranima u tablici ispod.

## Pravilo (jedno, svuda)

| Šta | Kako se pokazuje |
|-----|------------------|
| **Raritet** 1 / 2 / 3 | podloga / okvir / disk iza ilustracije u boji **plava / ljubičasta / zlatna** — `UiPalette.rarity_bg_color`, `rarity_edge_color`, `rarity_deep_color`, `rarity_frame_style` (jedini izvor; vrijednosti u `ui_palette.gd`) |
| **Tier** T1 / T2 / T3 | **ilustracija** (sjeme → pupoljak → cvijet) + po potrebi tekst „T2“ / „T3“; okvir tiera je neutralan krem (`TIER_FRAME_BG / EDGE`) — tier se **nikad** ne boji zlatnom/ljubičastom/plavom |
| Zvjezdice ★☆ | **nema** — ni za raritet ni za tier (tekst „★3“ → „T3“) |
| Coin / cijena / stanje (pulse, done, max) | ne koristi rarity boje (zlatni pulse prsten u Areni → druga boja, npr. bijela/mint) |

## Po ekranima

| Ekran | Šta se mijenja | Radnik |
|-------|----------------|--------|
| Camp stash Seeds / Flowers chip | chip po raritetu (već), **bez** `RarityPips` ★; art okvir: seed i flower → disk/kvadrat **boje rariteta** (ne zlatni za flower); tab ikone neutralne | 8d-1 |
| Camp trade bar, empty state, Season link (free + paid) | art okvir po raritetu; `PAID_TILE_FRAME` (krem/mint/zlatna) → UiPalette; hero flower okvir po raritetu | 8d-1 |
| **Arena** čipovi T1/T2, vacuum ghost, bake | rim po raritetu (r1 plava, r2 ljubičasta, r3 zlatna, + postojeći dashed za r3 ako ostaje čitljivo); `arena_chip_bake.gd` varijante tier × rarity; pulse / partner / merge prsten bez zlatne; bench FPS prije/poslije | 8d-1 |
| Shop Merge Hint art (`shop_booster_card.gd`) | čipovi crtani po stvarnom raritetu (tulip = ljubičasta) | 8d-1 |
| Not enough seeds popup (`need_seed_tile.gd`, `ui_popups.need_tile`) | ilustracija na disku boje rariteta | 8d-1 |
| Arena cue / coach bubble diskovi | po raritetu prikazane vrste | 8d-1 |
| Album / Journal red | podloga po raritetu (već), **bez** ★ iza imena; tier slotovi: neutralni krem za T1/T2/T3 (kristal = ilustracija + „T3“ natpis, ne zlatni kvadrat); prazni slotovi ostaju | 8d-2 |
| Home kartice sezona (`home_v3_card_content.gd`, `season_stage._roster` → dodaj `rarity`) | 6 diskova boje rariteta (umjesto krem); need-chip „★3“ → „T3“ + crtež | 8d-2 |
| Shop season pack / Loot Burst / Starter pack portreti | disk boje rariteta | 8d-2 |
| Loot screen / failed tray / daily gift RewardChip (`reward_chip.gd`, `chip_art_disc`) | disk iza sjemena po raritetu | 8d-2 |
| Level Path reward popup + mapa | bez „★2/★3“ (→ „T2/T3“ ili samo ime), disk po raritetu | 8d-2 |
| Vodič (`guide_hub.gd` 170, 228, 270) | „★2/★3“ → „T2/T3“ | 8d-2 |
| Mrtav kod: `rarity_stars.gd`, `UiCamp.pips`, `UiJournal.rarity_stars`, `UiHomeField.rarity_pips`, `UiRun.SEED_PIP_*`, duplikati `UiCamp.rarity_bg/edge`, `UiJournal.RARITY_EDGE_*`, `PopupButton.TONE` epic/gold → preusmjeri na UiPalette ili obriši | 8d-1 (camp/arena/popup_button) · 8d-2 (journal/home/rarity_stars) |
| **Run** (halo na stazi r1 nema / r2 mint / r3 zlatni; prsten pickupa r1 mint, r2 lav, r3 gold) | r1 plava, r2 ljubičasta, r3 zlatna (tint ili prebojen atlas); novčić ostaje zlatni | **8a** (vlasnik run fajlova) |
| Basket picker, Home korpa tile, Boost dugme | po pravilu, u sklopu redizajna | **8e** |
| FloatPop seed disk | uklanja se | **8a** |

## Testovi koje treba ažurirati

`camp_smoke_util.gd:59-65` (★ pips), `home_basket_picker_smoke.gd` (`label_text` „Name ★★“ — 8e), `camp_paid_card_smoke.gd:134`, i svi koji traže stare boje (grep `RARITY_BG`, `COIN_GOLD` u testovima). Novi `rarity_colors_smoke.gd`: na svakom ekranu (Camp chip, Arena chip, album red, Home kartica, loot chip, need tile) podloga iza sjemena r1/r2/r3 = `UiPalette.rarity_bg_color(r)` i nijedan vidljiv Label ne sadrži „★“ ili „☆“.

## Gotovo kad

Slike prije / poslije svakog ekrana (`fix-tel-8-slike/8d_*`), testovi zeleni, Arena bench bez regresije, grep `★|☆` u `scripts/` (bez komentara i `dev/`) prazan.
