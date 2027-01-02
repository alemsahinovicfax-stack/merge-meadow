---
type: iskustvo
status: zatvoreno
milestone: M8
tags: [ui, redizajn, zvuk, sfx, shop, journal, ambijent]
povezano:
  - audio-direction
  - zvuk-izvjestaj
  - plan-zvuka
  - vizuelni-jezik
  - pokret-i-zvuk
ai_sažetak: "Zvuk UI redizajna (Shop Seasons / Looks / Boosters + Support, Journal): svaka interakcija iz 4 mockupa → postojeći zvuk igre (s mjestom u kodu) ili nov; 4 nova efekta (journal_page, journal_season, collect_all, bloom_step) i 1 opcionalni ambijent (amb_shop_seasons, za odluku vlasnika), sintetizovani istim generatorom, izmjereni uz srodne zvukove; look_try = postojeći wear; tačne putanje za mockupe, oznaka pending u katalogu, kako se kasnije uveže i zamijeni pravim zvukom. Stanje UZ (2027-01-02): 4 efekta su konačna i uvezana, bez pending; ambijent isključen (P3) i izbačen iz igre i kataloga."
---

# Novi zvukovi za redizajn Shopa i Journala

> Roditelj: [[04-experience/_index|04-experience]] · sistem zvuka: [[04-experience/audio-direction|audio-direction]] · mjerenje: [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]] · pokret i zvuk u kitu: [[pokret-i-zvuk]] (sesija ui-kit) · grana `claude/redesign-sfx-dc426e` · 2026-12-27

> **Stanje poslije koraka UZ (2027-01-02, grana `claude/redesign-uz`):** `journal_page`, `journal_season`,
> `collect_all` i `bloom_step` su **konačni** (ovi sintetizovani zvukovi, bez izmjene) i uvezani u Journal
> (U4) i Shop › Seasons (U1); `"pending"` je skinut, pa kapija (`release-check.ps1`, N-07) više ne traži
> `-AllowPendingSounds`. `amb_shop_seasons` je **izbačen**: vlasnik je isključio ambijent Shopa (P3), pa
> ga nema u katalogu ni u `game/` (`ambience_gen.py --with-off` ga i dalje napravi, s `"pending"`, za
> slušanje ili mockup `?amb=1`). Odgovori na pitanja 1–6 i mjerenja: [[04-experience/ui-redesign/ugradnja/uz-zavrsni|uz-zavrsni]].
> Tekst niže je stanje iz 2026-12-27.

## Ukratko

- Prošao sam sve interakcije iz 4 mockupa (≈150: Shop Seasons, Looks, Boosters + Support, Journal). **Skoro sve već imaju zvuk u igri.** Isti događaj u igri = isti zvuk, s mjestom u kodu (tabele niže).
- **Novi su samo 4 efekta i 1 opcionalni ambijent:**

| id | kad | sestra u igri |
|---|---|---|
| `journal_page` | okret stranice u Journalu (swipe, tab u traci sezona) | `ui_swipe` |
| `journal_season` | otvaranje poglavlja sezone u knjizi (iz Seasons / Blooms liste, skok preko više stranica) | `field_open` |
| `collect_all` | „Collect N" — sve nagrade sezone odjednom | `gift`, `loot_double` |
| `bloom_step` | bina cvijeta u pop-upu sezone: cvijet sam poraste za tier (T2, T3) | `merge` (ista porodica, tiši) |
| `amb_shop_seasons` | vrlo tih ambijent ispod liste sezona — **opcionalno, za odluku vlasnika**; u mockupima ugašen, uključuje se s `?amb=1` | — (nema u igri; vidi I2 u [[04-experience/plan-zvuka\|plan-zvuka]]) |

- **Kandidati za koje nov zvuk NE treba:**

| kandidat | zvuk igre | zašto |
|---|---|---|
| pop-up sezone („livada") | `field_open` / `field_close` | To je isto polje sezone kao na Homeu |
| pop-up izgleda („bina") | `ui_open` / `ui_close` | Isti sheet kao Ormar |
| Pip na tap | `pip_pop` / `pip_thump` / `pip_bonk` | Ista mapa kao na polju |
| prst Merge Hinta | `seed_pick` | Merge Hint je u igri tih |
| `look_try` (kit) — proba izgleda na Pipu, nije obučen | **`wear`, bez pomaka** | Ormar za isti korak svira `wear` punom jačinom (`ui/wardrobe_sheet.gd:255`: tap na karticu stavi izgled na Pipa na bini, a obuče se tek pri zatvaranju). Isti izgled ponovo: `ui_tap` + skok Pipa |

- Sve je napravljeno **istim generatorom** (`scripts/audio/sfx_gen.py`) i istim gradivnim blokovima: šum papira kao „whoosh", drveni tik, harfa, zvona, el. klavir i iskre.
- Mjereno kao u [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]]: glasnoća po kategoriji, momentary LUFS, true peak i spektar uz srodne zvukove. Ništa nije pušteno na zvučnike.
- U igru zvukovi **nisu uvezani**. U katalogu imaju `"pending": "ui-redesign"`.

## Pravila izbora

1. **Zvuk igre ima prednost.** Ako igra isti trenutak već ozvučava, mockup koristi taj zvuk. Novi zvuk dobija samo trenutak koji igra nema.
2. **Radnja sa svojim zvukom → dugme je tiho.** Primjer: tap na tab sezone u Journalu svira samo okret stranice. U igri je to `tap_sfx = ""` (vidi [[04-experience/audio-direction|audio-direction]] § Kako radi).
3. **Tiho:** scroll, drag, snap bez promjene stavke, idle animacije, brojanje brojeva, tačkice učitavanja. Tiho je i sve što je ugašeno ili ignorisano („✓ Yours", „✓ Max", „Back tomorrow", tap u prvoj polovini Pip animacije). Igra ništa od toga ne ozvučava.
4. **Demo petlje su tihe.** To su pregled Merge Hinta i Auto Mergea i mini-run u Looks: igrač ih ne pokreće, a ponavljaju se svakih 2–10 s. Ozvučava se samo ono što igrač sam uradi u njima: promjena trake, tap na Pipa ili na dekor. Vidi pitanje 3.
5. **Reduce motion ne mijenja zvuk** — kao u igri ([[04-experience/plan-zvuka|plan-zvuka]] § 1.4).
6. **Tap okida na puštanje**, isto kao dugme u skrol listi igre.

## Mapa interakcija → zvuk

Oznake (`S3`, `P14`, `J7`…) su redovi iz izvoda specova: `S/P` = Seasons lista / pop-up, `L` = Looks, `B/SP` = Boosters / Support, `J` = Journal. „Kao u igri" = fajl:linija ispod `game/scripts/` na grani builda 24 (`a483b75`). Novi zvukovi su **podebljani**.

### Zajedničko (svi ekrani)

| Interakcija | Zvuk | Kao u igri |
|---|---|---|
| Tab na tendi (Seasons · Looks · Boosters · Support) | `ui_tab` | `ui/shop_tab_bar.gd:137` |
| Obično dugme, kartica, pill, chip, strelica | `ui_tap` | default `HubPressable` / `UiClickButton` |
| Zatvaranje pop-upa / sheeta: X, veo, back, povlačenje ručke | `ui_close` | `ui/popup/popup_modal.gd:139` |
| Prvi tap na cijenu (confirm stanje) | `ui_tap` | — |
| Confirm istekne poslije 3 s | tiho | spec: „tiho nazad" |
| Kupovina za coine je gotova | `coins_spend` + haptika 25 ms | `autoload/audio_manager.gd` `_on_purchase_completed` |
| Kupovina pravim novcem | `purchase_ok` / `purchase_fail` | isto (signal `IAPManager`) |
| Nema dovoljno, zaključano (shake + oblačić „Need N more…") | `ui_denied` (oblačić je tih) | `ui/shop_buy_button.gd:169` |
| Toast | `ui_toast` | `ui/popup/popup_toast.gd` |
| Coini ili komadi doleti u čip, brojač ili traku (hub: Journal claim, „Collect N", Shop) | `reward_tick` po komadu (lanac penje ton) | `meta/meta_hub_controller.gd:931` `show_harvest_from` → `visual/scatter_burst.gd:145`; provjerava `dev/journal_claim_smoke.gd:265` |
| (samo van huba) coin po komadu | `coin` (lanac) | Arena / Camp, run, Level Path (`ui/level_path_reward_popup.gd:234`); u Journalu samo rezerva kad huba nema (`ui/collection_journal_row.gd:394` → `ui/journal_claim_fx.gd:368`) |

### Shop › Seasons

| # | Interakcija | Zvuk | Kao u igri / napomena |
|---|---|---|---|
| S3 | Snap na drugu karticu | `ui_swipe` | Izbor sezone na Homeu, `ui/season_stage.gd:927` |
| S11 → P1 | Tap na karticu → pop-up „livada" se otvori | `field_open` | Polje sezone na Homeu, `ui/season_stage.gd:805` |
| P5 | Zatvaranje pop-upa | `field_close` | isto |
| P2 | Polje raste (13 mjesta, 39 „popova") | tiho | Pokriva ga `field_open`. Igra nema zvuk rasta |
| P3, P11, P15, P16 | Pip ulazi, njuši, hoda, sezonski klipovi | `pip_*` iz događaja animacije (`sfx:land` …) | `visual/ui_pip.gd` `emit_event` |
| P14 | Tap na Pipa: giggle → hop → huff → flop | `pip_pop`, `pip_pop`, `pip_thump`, `pip_bonk` | `ui/season_field.gd:87` `PIP_TAP_SFX` |
| P8, P9, P12 | Izbor cvijeta, tap na cvijet, T1 / T2 / T3 | `ui_tap` | — |
| — | Bina: tier se sam niže T1 → T2 → T3 (korak 0,45 s) kad ladica uđe ili kad se izabere cvijet | **`bloom_step`** na T2 (`step` 1) i T3 (`step` 2); T1 je tih, jer ga nosi tap (`ui_tap`) ili otvaranje | Igra nema isti korak: rast na Home polju je tih, a `merge` / `merge_t3` su spajanje igrača u Areni (`camp/merge_arena_controller.gd:1802–1808`). Zato nov, iz iste porodice i tiši — pitanje 6. Ručni tap na T1 / T2 / T3 (P12) ostaje bez `bloom_step` |
| S15, P18 | Kupovina sezone za coine | `coins_spend`, pa toast `ui_toast`; Pip `binky` svoje | Kupovina na Homeu: `ui/season_stage.gd:1161` — vidi pitanje 2 |
| S18 | Besplatno otključavanje | `unlock` + haptika 40 ms | `ui/season_stage.gd:1077` |
| S16, S17, P19 | Fale coini ili cvijeće | `ui_denied` | — |
| S19, S20 | „Open on Home" | `ui_tap` | Prelaz na Home ima svoj `ui_swipe` (`meta/meta_hub_controller.gd:336`) |
| S10 | Lista sezona miruje | tiho po defaultu; **`amb_shop_seasons`** samo uz `?amb=1` (opcionalno, Music bus) | Igra nema ambijent u Shopu — odluka vlasnika, pitanje 1 |

### Shop › Looks

| # | Interakcija | Zvuk | Kao u igri / napomena |
|---|---|---|---|
| L4, L8 | Pill sekcije, Spotlight kartica | `ui_tap` | Skrol do sekcije je tih |
| L6, L7 | Filter meni i opcija | `ui_tap` | Mali meni, nije sheet |
| L10 | Tap na karticu → pop-up „bina" (sheet gore) | `ui_open` | Ormar: `ui/wardrobe_sheet.gd:124` |
| L21 | Zatvaranje | `ui_close` | `ui/wardrobe_sheet.gd:140` |
| L22 | Strelice ‹ › (stavka klizne 36 px) | `ui_swipe` | — |
| L13, L23 | Kupovina | `coins_spend` | `ui/shop_screen.gd:550` |
| L24 | Skin kupljen u pop-upu | `coins_spend` + Pip `apply` / `sig_*` događaji | — |
| L15, L25 | Wear / Take off | `wear` | `ui/shop_screen.gd:567`, `ui/wardrobe_sheet.gd:255` |
| — | Proba izgleda na Pipu u pregledu, nije obučen (kit: `look_try`) | `wear` (bez pomaka); isti izgled ponovo `ui_tap` | Ormar, `ui/wardrobe_sheet.gd:245–258` (`pick`). Nov zvuk ne treba |
| L26, L28, L29 | Pip na bini (ulaz, tap, hop) | `pip_*` iz događaja; `tap_giggle` → `pip_pop` | kao P14 |
| L27 | Oblačić „Tap Pip!" | tiho | Pojavi se svaki put; to je hint, nije događaj |
| L30 | Stage \| In a run | `ui_tab` | Segment, kao Free / Premium na Homeu |
| L31, L36 | Igrač mijenja traku u mini-runu | `lane` (pitch lijevo niže / desno više) | `run/run_controller.gd:227` |
| L33, L34, L37 | Mini-run sam vozi: coini, trake, granice sezona | tiho | demo petlja |
| L35, L41 | Tačka sezone, tap na dekor | `ui_tap` | — |
| L38 | „Hold to compare" | `ui_toggle_off` na pritisak, `ui_toggle_on` na puštanje | Prekidač u Settingsu |

### Shop › Boosters i Support

| # | Interakcija | Zvuk | Kao u igri / napomena |
|---|---|---|---|
| B4 / B17 | Pregled (sheet) otvori / zatvori | `ui_open` / `ui_close` | Povlačenje ispod 160 px pa nazad (B18) je tiho |
| B9, B24 | Booster kupljen | `coins_spend` + toast `ui_toast` | — |
| B13 | Loot Burst: 5 cvjetova uleti u traku | `reward_tick` po cvijetu (lanac) | `visual/scatter_burst.gd:145` |
| B14 | Loot Burst otključa sezonu | `unlock` | — |
| B19 | Merge Hint demo (10 s petlja) | tiho | Merge Hint je u igri tih (`camp/merge_hint_mark.gd`). Ako se ozvuči, vidi pitanje 3 |
| B22 | Auto Merge demo | tiho | isto; u igri `auto_merge` + `merge` |
| B23 | Izbor nivoa | `ui_tap` | — |
| SP1 → SP3 | Free coins: video, pa +40 | `ui_tap`; coini u čip `reward_tick` po komadu (lanac) + toast | Shop je u hubu: let kao berba (`show_harvest_from`) |
| SP4 | „No video right now" | tiho | Tekst u redu, nije zabrana |
| SP6 | „Not available in your country yet" | `ui_denied` | — |
| SP7 | Pravi novac | `purchase_ok` / `purchase_fail` | `IAPManager` signal |
| SP8 | Restore | `purchase_ok` ako je nešto vraćeno, inače `ui_toast` | `ui/settings_screen.gd:750` |

### Journal

| # | Interakcija | Zvuk | Kao u igri / napomena |
|---|---|---|---|
| J1 | Segment Album · Seasons · Blooms | `ui_tab` | Segment, kao Free / Premium |
| J6, J7 | Swipe → okret stranice (520 ms) | **`journal_page`** | Grupa `nav`, kao `ui_swipe` |
| J4 | Tab sezone u traci → jedan okret | **`journal_page`**; tap je tih | Skok preko 2+ stranice: `journal_season` |
| J26, J29 | Red poglavlja (Seasons) / „Open ›" (Blooms) → Album na toj stranici | **`journal_season`**; `ui_tab` se ne svira | Otvaranje knjige na poglavlju |
| J8 | Swipe preko prve / zadnje stranice (odskok 14 px) | tiho | Hub svira `ui_swipe` samo kad se stranica promijeni (`meta/meta_hub_controller.gd:335`) |
| J22, J30 → J32 | Detalj cvijeta | `ui_open` | `ui/flower_detail_sheet.gd:149` |
| J36 | Zatvaranje detalja | `ui_close` | `ui/flower_detail_sheet.gd:165` |
| J23, J37 | „Not found yet" mini sheet / „Got it" | `ui_open` / `ui_close` | — |
| J34 | T1 / T2 / T3 u detalju | `ui_tap` | Iskre na T3 su tihe |
| J35 | Strelice ‹ › u detalju | `ui_swipe`; neotkriven cvijet → `ui_toast` | — |
| J24, J38 | Claim jedne nagrade („+60" / „Collect 60 coins") | `seed_pick` + `gift` + haptika 18 ms; svaki komad koji doleti u čip → `reward_tick` (lanac) | `ui/collection_journal_row.gd:374–376` (zvuk), `:390–392` (`show_harvest_from` → `visual/scatter_burst.gd:145`); provjerava `dev/journal_claim_smoke.gd:265` |
| J14 | **„Collect N"** | **`collect_all`** jednom na tap, pa `reward_tick` (lanac) za svaki komad koji doleti. Po cvijetu **bez** `seed_pick` / `gift` | N × `gift` bi bilo preglasno; let kao kod jednog claima |
| J12, J15, J16, J18, J25 | Traka sezone, „See it on Home", „See in the Shop", vijenac, „Show" | `ui_tap` | Prelaz na Home ili Shop ima svoj zvuk |
| J27 | Filter chip | `ui_tap` | — |
| J19 | Pečat „Complete" | tiho | Pokriva ga claim — pitanje 4 |
| J31 | Prazan filter (Pip + poruka) | tiho | — |

## Novi zvukovi

Svi su u `scripts/audio/sfx_gen.py` (sekcija „UI redizajn") i `scripts/audio/ambience_gen.py`, deterministički (seed).

| id | fajl (od roota repoa) | kat. | `db` | s | pitch | cooldown | max | grupa / duck | karakter |
|---|---|---|---|---|---|---|---|---|---|
| `journal_page` | `game/assets/audio/sfx/journal_page.wav` (+ `.import`) | ui | −14,8 | 0,53 | 0,94–1,06 | 150 ms | 2 | `nav` | List se podigne (svijetao šum odmah na dodir), preleti — najjači na pola okreta, kad je i pregib najtamniji — i legne uz sitan drveni tik na 0,46 s |
| `journal_season` | `game/assets/audio/sfx/journal_season.wav` (+ `.import`) | soft | −9,0 | 0,94 | — | 300 ms | — | — | Isti okret + tri note harfe G5 → D6 → G6, kao `field_open` |
| `collect_all` | `game/assets/audio/sfx/collect_all.wav` (+ `.import`) | reward | −7,7 | 1,06 | — | 600 ms | — | duck −6 dB / 1,0 s | Brza kaskada 6 trzaja (C6 … C7, po jedan za svaku nagradu) uz šuš skupljanja, pa dva zvona G6 → C7, topli akord C-dur (el. klavir) i iskre |
| `bloom_step` | `game/assets/audio/sfx/bloom_step.wav` (+ `.import`) | ui | −10,8 | 0,41 | 0,99–1,01 | 120 ms | 2 | lanac +2 polutona, 700 ms, ≤ 2 koraka | Pupoljak se otvori: mali mjehurić (pop 520 → 860 Hz, kao `merge` samo mekši), nota harfe C6, odsjaj zvona G6 i dašak lišća. Koraci zvuče C → D → E |
| `amb_shop_seasons` | `game/assets/audio/ambience/shop_seasons.ogg` (+ `.import`) | ambijent | −21,6 | 20,0 petlja | — | — | — | Music bus | Tih povjetarac, rijetko šuštanje trave i 2–3 iskre. Bez tonova (da se ne sudari s home temom nijedne sezone) i bez životinja (lista je svih sezona). **Opcionalno, za odluku vlasnika** |

- `db` = pomak do cilja kategorije, kao kod svih efekata. Za `journal_page` i `journal_season` je u `TRIM` −1 dB: traju 0,5 s, pa su u momentary prozoru bili ~1,5 LU iznad kraćih sestara.
- `collect_all` ima duck kao `field_clear` i `revive`, jer je najveći trenutak Journala. Muzika se utiša 6 dB na 1 s.
- `bloom_step` je u kategoriji `ui` (−23), ne `soft`: svira se na svaki izbor cvijeta, dva puta u 0,9 s, pa mora biti tiši od `merge` (`game`, −18) i jednak `ui_tab`. Mockup je predložio „soft, −23 dB" — −23 je cilj `ui`.
- **Kako se pušta `bloom_step`:** korak se zadaje izvana, `step = tier − 1` — u kitu `Sfx.play("bloom_step", {step: 1})` za T2 i `{step: 2}` za T3; u igri `Sfx.play("bloom_step", tier - 1)`. Automatski lanac (prozor 700 ms) bi T2 pustio na osnovnom tonu, jer je T1 tih.
- `sec` u katalogu je dužina fajla. Do 2026-12-27 generator je upisivao dužinu prije odsijecanja tišine, pa je `journal_season` imao 1,17 s za fajl od 0,94 s; ispravljeno u `render()`. Stari unosi to zadrže dok se ne generišu ponovo (razlika ≤ 0,08 s kod 6 efekata, npr. `field_open` 0,87 / fajl 0,79). WAV-ovi su isti bajt po bajt.

### Ambijent liste sezona

- **Status: opcionalno, za odluku vlasnika** (pitanje 1). Igra u Shopu nema ambijent, samo muziku. U mockupima je zato **ugašen po defaultu**; svira samo u varijanti `?amb=1`. U igru ne ide bez vlasnikovog „da".
- **Format:** OGG mono 24 kHz q3 — isto kodiranje kao muzika (`music_gen.ENCODE`).
- **Petlja:** 20 s, šav bez skoka. Kontinualni vjetar se pretapa preko šava (`loop_layer`), a filteri rade preko dvije kopije petlje. Prvi pokušaj je imao skok 0,122 na šavu (10× tipičan korak); sad je 0,018, u rasponu običnih koraka.
- **Glasnoća:** u fajlu −16,4 LUFS; `db` −21,6 → **−38,1 LUFS**. To je ~14 dB ispod home teme (−24 u fajlu). Momentary se kreće od −44,5 do −34,7, a true peak je −22,3 dBTP.
- **Katalog:** nova sekcija `"ambience"`, s poljima `bus: Music`, `loop`, `optional`, `pending`. `AudioManager` i `audio_smoke` je ne čitaju.
- **Isti format i folder** kao ambijent vrta po sezoni (I2, [[04-experience/plan-zvuka|plan-zvuka]] § 4.2). Ako I2 dođe, ovaj fajl se može ugasiti ili ostati kao „UI" ambijent.

![Ambijent: 2× petlja, crvena linija = šav](novi-zvukovi/ambijent-petlja.png)

## Mjerenja

Fajl × `db` iz kataloga (bus SFX 0 dB, Settings 100), prije Master limitera, mono. Alat: `python scripts/audio/sfx_measure.py --groups "…" --sheet …`. Kolone:
- **st150** — mjera generatora: najglasnijih 150 ms, K-ponderisano. Cilj je kategorija + `TRIM`.
- **M max** — ffmpeg ebur128, najveća momentary glasnoća (400 ms).
- **TP** — true peak.
- **Pojasevi** — udio energije u dB.

| zvuk | kat. | s | st150 / cilj | M max (LUFS) | TP (dBTP) | centroid | < 200 Hz | 1–2 kHz | 2–4 kHz | 4–8 kHz | > 8 kHz | KB |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **journal_page** | ui | 0,53 | −24,0 / −24,0 | −27,5 | −15,8 | 1 624 Hz | −26 | −3 | −7 | −15 | −28 | 45,7 |
| `ui_swipe` | ui | 0,22 | −23,0 / −23,0 | −28,1 | −12,0 | 1 338 Hz | −21 | −4 | −9 | −17 | −28 | 19,0 |
| `ui_tab` | ui | 0,26 | −23,0 / −23,0 | −28,2 | −11,5 | 1 514 Hz | −55 | −1 | −16 | −18 | −57 | 22,4 |
| `ui_open` | ui | 0,35 | −23,0 / −23,0 | −27,6 | −10,6 | 2 159 Hz | −23 | −3 | −7 | −11 | −19 | 30,6 |
| **journal_season** | soft | 0,94 | −22,0 / −22,0 | −25,0 | −10,0 | 1 792 Hz | −25 | −4 | −6 | −13 | −25 | 81,0 |
| `field_open` | soft | 0,79 | −21,0 / −21,0 | −25,0 | −10,2 | 1 697 Hz | −19 | −5 | −7 | −11 | −22 | 68,1 |
| **collect_all** | reward | 1,06 | −16,0 / −16,0 | −18,9 | −8,7 | 2 361 Hz | −48 | −7 | −2 | −9 | −27 | 91,3 |
| `gift` | reward | 0,86 | −16,0 / −16,0 | −18,6 | −9,9 | 3 795 Hz | −42 | −5 | −5 | −6 | −11 | 74,1 |
| `loot_double` | reward | 0,93 | −16,0 / −16,0 | −18,5 | −8,6 | 3 371 Hz | −69 | −5 | −5 | −6 | −18 | 79,8 |
| `purchase_ok` | reward | 1,55 | −16,0 / −16,0 | −18,0 | −8,3 | 1 043 Hz | −60 | −4 | −13 | −16 | −68 | 134,0 |
| **bloom_step** | ui | 0,41 | −23,0 / −23,0 | −28,1 | −11,8 | 1 338 Hz | −63 | −2 | −18 | −18 | −37 | 35,5 |
| `ui_tab` | ui | 0,26 | −23,0 / −23,0 | −28,2 | −11,5 | 1 514 Hz | −55 | −1 | −16 | −18 | −57 | 22,4 |
| `reward_tick` | ui | 0,11 | −23,0 / −23,0 | −28,6 | −6,2 | 2 181 Hz | −58 | −1 | −10 | −13 | −34 | 9,8 |
| `merge` | game | 0,32 | −18,0 / −18,0 | −23,3 | −8,5 | 627 Hz | −55 | −9 | −25 | −42 | −65 | 27,2 |

Šta mjere kažu:
- **Glasnoća:** svaki novi zvuk je na cilju kategorije. Momentary je unutar 1 LU od sestara: okret −27,5 uz `ui_open` −27,6, `ui_swipe` −28,1 i `ui_tab` −28,2; poglavlje −25,0 = `field_open`; Collect −18,9 uz `gift` −18,6, `loot_double` −18,5 i `purchase_ok` −18,0.
- **Vrh:** najviši true peak je −8,7 dBTP (`collect_all`). U miksu igre je vrh −0,7 dBTP, s Master limiterom na −1 dB ([[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]]). Novi zvukovi ga ne približavaju.
- **Spektar:**
  - Okret i poglavlje imaju profil pojaseva kao `ui_swipe` i `field_open`: iznad 200 Hz razlika je ≤ 3 dB po pojasu.
  - Ispod 200 Hz su 5–6 dB tiši od sestara (−25 / −26 dB), jer zvučnik telefona to ne nosi. Prva verzija je imala tup udarac lista na −8 dB ispod 200 Hz i to je bio najglasniji dio; uklonjeno.
  - Iznad 8 kHz su tihi (−25 … −28 dB), mekano kao ostatak igre. Generator ionako reže iznad 11 kHz.
  - `collect_all` je tamniji od `gift` (centroid 2,4 / 3,8 kHz), pa ne „šišti" kad ga prati lanac `reward_tick` (2,2 kHz).
- **Vrijeme:**
  - Okret ima vrh na 302 ms, na pola animacije od 520 ms. Napad je odmah na dodir (svijetli „lift" u prvih 60 ms).
  - `collect_all` ima vrh na 365 ms, gdje su zvona i akord. Kaskada ide prije toga, dok se nagrade skupljaju.
- **`bloom_step`:**
  - Na cilju `ui`; momentary −28,1 = `ui_tab` −28,2 i `reward_tick` −28,6, oko 5 LU ispod `merge`.
  - Spektar je kao `ui_tab` (energija u 0,5–2 kHz, centroid 1,3 / 1,5 kHz), svjetliji od `merge` (0,6 kHz). Ispod 200 Hz nema ničega (−63 dB).
  - **Cijeli niz na bini** (T1, T2, T3 na 0 / 0,45 / 0,9 s, lanac 0 / +2 / +4 polutona, kao da su sva tri ozvučena): rep svakog koraka je ≤ 0,4 s (−60 dB), pa se koraci ne preklapaju. Momentary max niza je −28,1, isto kao jedan korak; true peak −11,8 dBTP.

![Talas i spektrogram: novi zvukovi (crveno) uz srodne iz igre](novi-zvukovi/spektar-i-talas.png)

![bloom_step uz ui_tab, reward_tick, seed_pick, merge i wear](novi-zvukovi/bloom-step.png)

## Kako ih mockupi uvlače

Mockup grane su iz iste osnove (`a483b75`). Ovi fajlovi se tamo ne razlikuju osim mojih dodataka, pa je `git checkout` siguran:

```
git checkout claude/redesign-sfx-dc426e -- game/data/audio/sounds.json game/assets/audio/sfx/journal_page.wav game/assets/audio/sfx/journal_page.wav.import game/assets/audio/sfx/journal_season.wav game/assets/audio/sfx/journal_season.wav.import game/assets/audio/sfx/collect_all.wav game/assets/audio/sfx/collect_all.wav.import game/assets/audio/sfx/bloom_step.wav game/assets/audio/sfx/bloom_step.wav.import game/assets/audio/ambience/shop_seasons.ogg game/assets/audio/ambience/shop_seasons.ogg.import
python design/ui-redesign/kit/build_data.py --only audio
```

- Kit (`design/ui-redesign/kit/audio.js`, sesija ui-kit) čita `sfx` iz `sounds.json` preko `gen/audio_data.js`. Zato `Sfx.play("journal_page")` radi čim je katalog uvučen. Polje `pending` mu ne smeta.
- **Rezerve dok katalog nije uvučen:**

```
Sfx.plan("journal_page", {fallback: "ui_swipe"})
Sfx.plan("journal_season", {fallback: "field_open"})
Sfx.plan("collect_all", {fallback: "gift"})
// bloom_step: bez rezerve — dok fajla nema, bina je tiha (kao rast na Home polju)
```

- **`look_try` iz `PLANNED` u `audio.js` nije potreban:** mockup svira `Sfx.play("wear")` (bez −6 dB), kao Ormar. Red `look_try` u `pokret-i-zvuk.md` § 4.3 prelazi u § 4.2 („Obuci / probaj izgled → `wear`").

- **Ambijent je petlja, a `audio.js` pušta samo jednokratne efekte.** Po defaultu ugašen; samo varijanta `?amb=1`. Kitu za to treba `loop`. Ako se doda:
  - fajl `game/assets/audio/ambience/shop_seasons.ogg`;
  - glasnoća `10^((db + Music bus) / 20)`. Music bus na defaultu 80 je −3,9 dB, pa je to 10^(−25,5 / 20) ≈ **0,053**;
  - u mockupu bez muzike to je skoro nečujno — tako i treba biti ispod muzike.
  - Pusti ga tek poslije prvog dodira, pa ga ugasi kad se ode s liste.

## Katalog i test

- `game/data/audio/sounds.json`:
  - `sfx` ima 4 nova reda s `"pending": "ui-redesign"` (`bloom_step` dodat 2026-12-27, s lancem kao `merge` / `coin`);
  - nova sekcija `"ambience"`;
  - napomena `note` pominje `ambience_gen.py` i `pending`.
  - Postojećih 60 efekata i 24 teme nisu dirnuti (provjereno skriptom).
- `game/scripts/dev/audio_smoke.gd`: za id s `pending` ne traži poziv u kodu i ispiše broj takvih. Sve ostalo važi i za njih: fajl se učita, svira, `db` ≤ +0,5, ulazi u budžet.
- **Budžet:** `audio_smoke` broji 7 927 / 8 192 KB (bilo 7 673 prije redizajna; 7 891 s prva tri efekta). OGG ambijenta (103 KB) nije u `sfx` ni `music`, pa ga test ne broji. U paketu je WAV QOA (~1/5), pa paket raste ~53 KB + 103 KB.
- **`audio_smoke` prolazi** (2026-12-27) na kopiji odigranog savea (aktivna `amber_canopy`): 64 efekta, 4 `pending`, učitavanje 3,0 s.
- **Headless import** (`--headless --rendering-driver opengl3 --audio-driver Dummy --import`): `.import` novih fajlova ima iste postavke kao postojeći. WAV je `compress/mode=2` (QOA); OGG ima `loop=false` kao muzika, jer petlju uključuje kod.

## Kako se kasnije uvežu u igru

1. U `scripts/audio/sfx_gen.py` (`SOUNDS`) i u katalogu obriši `"pending"` za taj id. Tada `audio_smoke` traži poziv u kodu.
2. **Okret stranice:** `Sfx.play("journal_page")` na početku okreta. Dugme ili tab koje ga pokreće dobija `tap_sfx = ""`.
3. **Otvaranje poglavlja:** `Sfx.play("journal_season")` na dolasku iz Seasons / Blooms liste i na skoku preko 2+ stranice. Tada se `journal_page` ne svira.
4. **„Collect N":**
   - `Sfx.play("collect_all")` jednom, na tap;
   - claim svakog cvijeta ide bez `seed_pick` / `gift`;
   - komadi i dalje lete kroz `show_harvest_from` i sviraju `reward_tick` pri slijetanju, kao jedan claim (`ui/collection_journal_row.gd:390–392`, `visual/scatter_burst.gd:145`).
5. **Bina cvijeta (`season_sheet.gd` iz spec-a mock-seasons):** `Sfx.play("bloom_step", tier - 1)` kad bina sama pređe na T2 i T3, na početku rasta. T1 i ručni tap na tier bez njega. Uz Reduce motion niza nema (odmah T3), pa nema ni `bloom_step`: zvuk prati korak, a radnja igrača (`ui_tap`) zvuči isto (pravilo 5).
6. **Ambijent (ako ga vlasnik želi):** treba kod u `AudioManager`: bus, petlja, pretapanje — isto kao I2 u [[04-experience/plan-zvuka|plan-zvuka]] § 4.3. Sekcija `"ambience"` je već u katalogu.
7. **Novi `sfx:<x>` događaji u Pip animacijama** (npr. `sig_*`, `stage_idle` iz Looks) traže `pip_<x>` u katalogu — `audio_smoke` to provjerava.

## Zamjena pravim zvukom

Kao svaki efekat ([[04-experience/audio-direction|audio-direction]] § Zamjena pravim zvukom):
1. Fajl istog imena u `game/assets/audio/sfx/`: WAV mono, 44,1 kHz, **16-bit**, vrh −1 dBFS. Varijante: `journal_page_1.wav`, `_2` … i lista `files`.
2. U katalogu `"source": "real"`, uz `origin` i `license` po [[04-experience/plan-zvuka|plan-zvuka]] § 3.5. Generator ga tada ne dira.
3. `python scripts/audio/sfx_gen.py --measure` — upiše `db` do cilja kategorije.
4. Headless import, pa `audio_smoke`.

- **Okret stranice je foley.** Sinteza je tu najslabija (plan-zvuka § 2.1), pa je to prvi kandidat za pravi snimak. Freesound CC0 „page turn soft" / „book page flip", 0,4–0,6 s, bez šuštanja plastike.
- **Ambijent:** OGG istog imena u `game/assets/audio/ambience/`, `"source": "real"`, pa `python scripts/audio/ambience_gen.py --measure`.

## Otvoreno

- **Niko nije slušao.** Sve je provjereno samo mjerenjem i slikama. Za slušanje: [[04-experience/ui-redesign/slusanje/slusanje|slusanje]] — MP3 po pitanju (Z1, Z2, S2, L1, J3, B1), miks po pravilima igre.
- Pečat „Complete" (J19) i stari Merge Hint u Areni nemaju zvuk — namjerno, kao igra.
- **`audio_smoke` — riješeno (2026-12-27):**
  - **Sipanje u Areni nije bug igre, test je zavisio od savea.**
    - Test puni vreću sjemenom Country Bloom (`clover`, `daisy`, `buttercup`, `tulip`), a vrata Arene od P11-C broje samo sjeme **aktivne** sezone (`GameState.mergeable_seed_count()` → `active_season_bag()`).
    - Na čistom saveu aktivna je Country Bloom i test prolazi (tako ga vrti `release-check`). Na kopiji vlasnikovog savea aktivna je `amber_canopy`, pa je sjeme te sezone 0. `_on_bag_clicked` (`camp/merge_arena_controller.gd:972`) zato otvori modal vrata (`_show_arena_gate` → `ui_open`) umjesto sipanja.
    - Ispravka u testu: prije Arene `active_season_id = "country_bloom"`, kao što test već radi prije runa.
  - **Pozadinsko učitavanje:**
    - Umjesto fiksnih 8 s test čeka uslov: red mora biti prazan.
    - Pada ako red stoji 15 s (nijedan fajl gotov; to hvata zaglavljen fajl iz `greske-katalog` #30) ili ako sve traje duže od 120 s.
    - Preko 8 s samo ispiše napomenu „slow".
    - Provjera da je svaki fajl učitan ostaje ista.

## Pitanja za vlasnika

1. **Ambijent liste sezona — da ili ne?** (opcionalno, čeka tvoju odluku)
   - Preporuka: **ne za sada**. Igra u Shopu ima samo muziku; ambijent bi bio jedini takav ekran.
   - Ako se I2 (ambijent vrta) uradi, ambijent ide na sav hub, pa i ovdje.
   - Fajl postoji da se može probati u mockupu: ugašen po defaultu, svira uz `?amb=1`.
2. **Kupovina sezone za coine u novom Shopu:** samo `coins_spend` (kao Home danas) ili i `unlock` fanfara uz veliku proslavu (iskre, cvijeće u talasu, pečat „Yours")?
   - Mockup za kupovinu i besplatno otključavanje pokazuje istu proslavu.
   - Igra za besplatno svira `unlock`, za kupovinu samo `coins_spend`.
   - Preporuka: `coins_spend` na potvrdu + `unlock` ~0,3 s kasnije, na prasak.
3. **Demo petlje (pregled Merge Hinta i Auto Mergea): tiho ili ozvučeno?**
   - Preporuka: tiho.
   - Ako ozvučeno, samo prvi krug poslije otvaranja, −10 dB i bez ducka muzike:
     - prst = `seed_pick`;
     - spajanje = `merge`;
     - T3 = `merge` (korak 4, ne `merge_t3`);
     - led = `muncher_freeze`;
     - Auto Merge = `auto_merge` + `merge`.
   - Nov zvuk za prst ne treba.
4. **Pečat „Complete" kad se sezona završi** — tiho (claim ga pokriva) ili `discover` kao trofej livade (`ui/meadow_trophy_badge.gd:174`)? Preporuka: tiho.
5. **`journal_season` uopšte?** Ako želiš manje zvukova, svaki okret može biti `journal_page`, a `journal_season` se briše.
6. **Bina cvijeta: `bloom_step` ili tiho?** Igra rast na Home polju ne ozvučava, a mockup je predložio zvuk. Napravljen je tih (`ui`) i svira samo na T2 i T3. Preporuka: probaj ga u mockupu; ako smeta uz `ui_tap`, bina ostaje tiha.

## Povezano

- [[04-experience/_index|← 04-experience]]
- [[04-experience/audio-direction|audio-direction]] · [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]] · [[04-experience/plan-zvuka|plan-zvuka]] (grana `cloud/zvuk-plan`)
- [[vizuelni-jezik]] · [[pokret-i-zvuk]] (grana `claude/ui-kit-f5144a`)
- [[04-experience/ui-redesign/slusanje/slusanje|slusanje]]: fajlovi za slušanje odluka o zvuku (`scripts/audio/listen_mix.py`)
- Specovi mockupa: `design/ui-redesign/{shop-seasons,shop-looks,shop-boosters,journal}/spec.md` na granama `claude/mock-*`
