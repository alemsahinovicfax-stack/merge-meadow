---
type: produkcija
status: aktivan
milestone: M8
tags: [ui-redesign, shop, journal, integracija, plan]
povezano:
  - _index
  - scope-i-granice
  - CHECKPOINT
  - design-pillars
  - fps-budzet-godot
  - novi-zvukovi
  - pitanja-zvuk-pokret-fps
  - vizuelni-jezik
  - pokret-i-zvuk
ai_sažetak: "Plan ugradnje odobrenog redizajna Shopa (Seasons, Looks, Boosters + Support), Boosts sheeta na Homeu i Journala u Godot za sljedeći build: 9 paketa (U0a, U0b, U5 → U1, U2, U3a, U3b, U4 → UZ), svaki fajl ima tačno jednog vlasnika, preduslovi na integracionoj grani, redoslijed spajanja, FPS budžet po ekranu, zvuk, testovi, rizici (veličina paketa, analitika, save, Pillar 2, Reduce motion). Golden Album nije u ovom buildu."
---

# Plan ugradnje redizajna Shopa i Journala

Roditelj: [[04-experience/_index|Iskustvo]] · Scope: [[06-production/scope-i-granice|scope-i-granice]] ·
Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2)

Status: **plan, bez koda igre.** Napisan 2026-12-28 na grani `claude/redesign-port-plan-cdd1d0`
(od `claude/build24-integration`, a483b75). Vlasnik je 28. 12. 2026. odobrio mockupe Shop › Seasons,
Looks, Boosters i Journal. Sve ide u **jedan sljedeći build**, zajedno s buildom 23, buildom 24 i
optimizacijama.

**Dopuna 28. 12. (vlasnik):**
- Sheet s pregledom po šablonu Auto Mergea (pozornica u petlji, nivoi 1–4, cijena) dobijaju i Magnet,
  Twin seeds i Loot Boost, u Shop › Boosters i u Boosts sheetu na Homeu. Pop-up je isti na oba mjesta.
- Kad fali cvijet ili coini, oba mjesta vode u Camp (FIX-TEL-9d), nikad u Shop.
- Zato je U3 podijeljen na **U3a** (Shop Boosters + Support) i **U3b** (Boosts, 4 traka, § 6.6b).
- Mockup za to je krug 7 sesije Boosters.

**Dopuna 29. 12. (koordinator):**
- Talas 1 (U0a, U0b, U5) je krenuo 29. 12. u ~02:00 od integracije `6b9a851` (§ 1, § 7).
- Krug 7 Boosters mockupa je odobren za U3b (`claude/mock-shop-boosters-cf6204` @ `5424b2d`, pitanja
  15–17 zatvorena). Razlike prema ranijem tekstu su u § 6.6a i § 6.6b: mirne slike uz Reduce motion,
  sekcije „Arena helpers" i „Run boosts" (ugovor U3a / U3b izmijenjen), FPS staze iz mockupa i red
  „Uses flowers saved for …" u pregledu.
- Iz bug i security reviewa: N-17 ide u U4 (§ 6.7), N-25 u U1 (§ 6.4).

## Sažetak

- **9 paketa** u 3 talasa. Talas 1: **U0a** (Shop školjka), **U0b** (zajedničko: skrol, pritisak,
  pokret, hub, zvuk), **U5** (art: pečenje i uvoz). Talas 2: **U1** Seasons, **U2** Looks,
  **U3a** Shop Boosters + Support, **U3b** Boosts (4 traka u Shopu i na Homeu), **U4** Journal. Na kraju
  **UZ** (završni korak).
- **Svaki fajl ima tačno jednog vlasnika** (§ 5). Dva paketa nikad ne mijenjaju isti fajl, pa sesije
  rade paralelno bez sukoba. Najveći zajednički fajl, `shop_screen.gd` (1005 linija), U0a prvo podijeli
  na školjku i jednu stranicu po tabu.
- Paketi su u zadatku nazvani P0–P5. Ovdje se zovu **U** (ugradnja), da se ne miješaju s odlukama
  vlasnika P1–P16 iz [[pitanja-zvuk-pokret-fps]]. Veza: P0 = U0a + U0b, P3 = U3a + U3b, ostali P1–P5 = U1–U5.
- **Najveći rizik je veličina paketa.** Pečene slike redizajna imaju ~77 Mpx. U ASTC 4×4 to je ~77 MB,
  pa bi AAB (danas 72,8 MB) mogao biti dvostruko veći. U5 mjeri prije talasa 2 (§ 6.3, § 8.6).
- **Golden Album nije u ovom buildu**; radi se posljednji. Stranice festivala i 9. sezone u Journalu se
  pojave samo ako za njih postoje podaci (sada ih nema).

## 1. Tabela paketa

Veličina je gruba procjena: **M** ≈ 1 sesija (~400–800 linija), **L** ≈ 1–2 sesije (~1 000–1 500),
**XL** ≈ 2–3 sesije (~2 000–2 500 linija s testovima).

| Paket | Zadatak | Šta radi | Glavni fajlovi (vlasništvo, puna lista u § 5) | Zavisi od | Veličina | Talas |
|---|---|---|---|---|---|---|
| **U0a** Shop školjka | P0 | Dijeli `shop_screen.gd` na školjku i 4 stranice; zajednički tok kupovine, sheet, toast, tab traka, dugme kupovine sa svim stanjima, tokeni Shopa; sonde za mješovite smokeove | `ui/shop_screen.gd` + `.tscn`, novi `ui/shop/*` (školjka, stranice, tok, sheet, toast), `shop_tab_bar.gd`, `shop_buy_button.gd`, `shop_card.gd`, `sheet_slide.gd`, `visual/ui_coin_price.gd`, `visual/ui_shop_v2.gd` | Talas 0 | **L** | 1 |
| **U0b** Zajedničko | P0 | Skrol (i vodoravna traka), pritisak 0,08 s i radnja na puštanje, UiMotion tokeni, shader pokreta dijelova, SeasonAmbient (`max_particles`, premještanje), kuke huba za pripremu, S2 B (fanfara poslije kupovine sezone), pomoćnik za pravi dodir u testovima | `touch_scroller.gd`, `drag_scroll.gd`, `hub_pressable.gd`, `visual/ui_motion.gd`, `visual/sfx.gd`, `visual/season_ambient.gd`, `meta/meta_hub_controller.gd`, `autoload/audio_manager.gd`, novi `visual/part_motion.gd`, `shaders/redesign/part_motion.gdshader` i `sway.gdshader`, `dev/touch_drive.gd` | Talas 0 | **M** | 1 |
| **U5** Art | P5 | Alat za pečenje SVG → PNG (headless Godot), format manifesta, uvoz (`.import`), zajednički UI art, provjera ThorVG crtanja, **mjerenje veličine paketa** i prijedlog formata po grupi | novi `dev/redesign_bake.gd`, `scripts/redesign-bake.ps1`, `design/ui-redesign/bake/`, `assets/ui/redesign/common/**`, `design/ui-redesign/art/**` (u talasu 1) | Talas 0 | **M** | 1 |
| **U1** Seasons | P1 | Lista sezona (3 kartice pune tab, animira samo kartica u fokusu), kartica sa svim stanjima, pop-up sezone (polje, Pip, ladica, bina cvijeta, kupovina), „Open on Home" | novi `ui/shop/season_shop_*`, `ui/shop/season_sheet.*`, `visual/season_card_art.gd`, `visual/ui_season_shop.gd`, `data/seasons/season_card_motions.json`, `assets/ui/redesign/seasons/**`; `shop_page_seasons.gd`, `season_field*.gd`, `season_stage.gd`; briše `season_pack_card.gd` | U0a, U0b, U5 | **XL** | 2 |
| **U2** Looks | P2 | Traka sekcija, Spotlight, filter, mreža 2 kolone, kartica, pop-up izgleda (Pip bina, snimak runa, Compare, ‹ ›, Wear / Wearing / Take off), nijanse livade ×2, `pip_pop` | novi `ui/shop/look_*`, `ui/shop/looks_*`, `ui/shop/shop_look_*`, `visual/ui_shop_looks.gd`, `data/cosmetics/look_stages.json`, `assets/ui/redesign/looks/**`; `shop_page_looks.gd`, `item_preview.gd`, `cosmetics.json`; briše `shop_cosmetic_card.gd`, `shop_premium_look_card.gd` | U0a, U0b, U5 | **XL** | 2 |
| **U3a** Shop Boosters + Support | P3 | Katalog boostera, sheet Merge Hinta sa živim pregledom (Arena, Muncher), Loot Burst kartica, Support tab i bez IAP-a (O1 da), sekcije iz kataloga; kartice 4 traka uzima iz U3b po putanji | novi `economy/booster_catalog.gd`, `ui/shop/shop_booster_sheet.gd`, `ui/shop/merge_hint_stage.gd`, `ui/shop/shop_loot_card.gd`, `visual/ui_shop_boosters.gd`, `assets/ui/redesign/boosters/**`; `shop_page_boosters.gd`, `shop_page_support.gd`, `shop_booster_card.gd`, `shop_support_card.gd`, `shop_free_coins_row.gd`, `economy/boosters.gd` | U0a, U0b, U5 | **L** | 2 |
| **U3b** Boosts: 4 traka | P3 (dopuna 28. 12.) | Jedan sheet s pregledom za Auto Merge, Magnet, Twin seeds i Loot Boost (pozornica u petlji, nivoi 1–4, cijena); 4 pozornice (mini Arena za Auto Merge, mini run za ostala 3); kartice 4 traka u Shop › Boosters (Auto Merge u „Arena helpers", ostala 3 u „Run boosts"), tap na Home karticu otvara isti pregled; kad fali cvijet ili coini → Camp iz oba mjesta | novi `ui/boosts/*` (sheet, Shop kartica traka, pozornice, put u Camp), `visual/ui_boosts.gd`, `assets/ui/redesign/boosts/**`; `ui/main_menu.gd` (samo Boosts sheet), `scenes/main_menu.tscn`, `ui/field_upgrades_button.gd`, `ui/popup/upgrade_card.gd`, `ui/popup/upgrade_price_button.gd` | U0a, U0b, U5, **krug 7 Boosters mockupa spojen u integraciju** (odobren 29. 12.) | **XL** | 2 (zadnji) |
| **U4** Journal | P4 | Knjiga s 3 taba (Album, Contents, Index), stranica, kartica cvijeta, traka sezona, okret stranice (shader), Collect N, detail preko stranice, pilula nagrade, okviri (osnovni, Pressed Petals, Night Sky) | `ui/collection_journal.gd` + `.tscn`, novi `ui/journal/*`, `visual/journal_frame_style.gd`, `shaders/redesign/journal_page_turn.gdshader`, `flower_detail_sheet.gd`, `journal_claim_fx.gd`, `visual/ui_journal.gd`, `data/journal/flower_notes.json`, `assets/ui/redesign/journal/**`; briše `collection_journal_row.gd` | **U0b, U5** (ne čeka U0a) | **XL** | 2 |
| **UZ** Završni korak | — | Skida `"pending"` s 4 nova zvuka, prenosi unose u katalog grešaka i changelog, briše ostatke, pun test, FPS na pravim ekranima, slike na 6 omjera, mjeri veličinu paketa | `data/audio/sounds.json`, `scripts/audio/sfx_gen.py`, `dev/audio_smoke.gd`, mješoviti smokeovi, `greske-katalog.md`, `changelog.md`, `_index` stranice | U1, U2, U3a, U3b, U4 | **M** | 3 |

Putanje u tabeli: `ui/…`, `visual/…`, `economy/…`, `meta/…`, `autoload/…`, `dev/…` su u `game/scripts/`
(npr. `ui/shop_screen.gd` = `game/scripts/ui/shop_screen.gd`); `assets/…`, `data/…`, `shaders/…` i `scenes/…`
su u `game/`; `scripts/*.ps1`, `scripts/audio/…`, `design/…` i `docs/…` su u korijenu repoa.

Koliko sesija radi paralelno određuje koordinator po RAM-u laptopa. Redoslijed starta u talasu 2:
U4, U1, U2, U3a, pa U3b (krug 7 je odobren 29. 12.; U3b čeka da se spoji u integraciju).

**Talas 1 (U0a, U0b, U5) je krenuo 29. 12. u ~02:00 od integracije `6b9a851`.**

```
Talas 0  integraciona sesija: preduslovi (§ 4)   gotovo, 6b9a851
Talas 1  U0a ─┐  U0b ─┐  U5 ─┐                 (3 paralelno; krenuo 29. 12. ~02:00)
Talas 2        │       ├──────┴─► U4 Journal    (kreće čim su U0b i U5 spojeni)
               └───────┴──────┬─► U1 Seasons
                              ├─► U2 Looks
                              ├─► U3a Shop Boosters + Support
                              └─► U3b Boosts, 4 traka  (+ krug 7 spojen u integraciju)
Talas 3  UZ (kad su U1, U2, U3a, U3b i U4 spojeni)
```

Ako ima mjesta za više sesija, U2 i U4 se mogu podijeliti (§ 6.5, § 6.7).

## 2. Pravila za sve pakete

1. **Grana:** `claude/redesign-<paket>` (npr. `claude/redesign-u1-seasons`) od vrha
   `claude/next-build-integration-88396f` u trenutku starta, kad su u njoj sve zavisnosti paketa.
2. **Mijenjaš samo svoje fajlove** (§ 5). Ako ti zatreba tuđi fajl: stani i pošalji koordinatoru jedno
   pitanje. Koordinator fajl dodijeli jednom paketu i upiše ga u § 5. Novi fajlovi idu samo u tvoje
   foldere i pod tvoja imena (§ 5). `.uid` fajl pripada paketu koji je napravio skriptu.
3. **Zajednički dokumenti se ne diraju:** `greske-katalog.md`, `changelog.md`, `CHECKPOINT.md`,
   `docs/05-technical/_index.md`, `docs/04-experience/_index.md`. Svaki paket piše svoj izvještaj
   `docs/04-experience/ui-redesign/ugradnja/<paket>.md` (npr. `u1-seasons.md`) sa sekcijama
   *Urađeno*, *Testovi*, *FPS*, *Za katalog* (unosi s rezervisanim brojevima, § 2.1) i *Za UZ*.
   UZ prenosi te unose u zajedničke dokumente.
4. **Godot:** samo `--headless --audio-driver Dummy`, jedan Godot po sesiji (laptop ima 6 GB).
   **Prozori:** pravilo prati vlasnikovu zadnju riječ. Od ~14:30 28. 12. prozori su **opet dozvoljeni**,
   samo van ekrana i uz `--audio-driver Dummy`. Mogu ići FPS bench na pravim ekranima,
   `screen-matrix.ps1`, `phone-like-run.ps1` i `redesign-first-draw.ps1`. Ako vlasnik opet zabrani
   prozore, ti koraci staju, u izvještaju piše „čeka prozor", a UZ to skupi.
5. **Svjež worktree:** prije prvog `--import` kopiraj AdMob `android/bin` i `ios/bin` iz glavnog
   checkouta, inače import visi na preuzimanju. `--import` prepiše ~120 tuđih `.import` fajlova (samo
   kraj reda). Vrati ih prije commita i commitaj samo `.import` svojih novih asseta.
6. **Testovi:** `smoke-all.ps1` već daje svakom radniku svoju kopiju APPDATA, pa se pravi save ne dira.
   Pravi dodir uvijek ide kroz `InputEventScreenTouch` (pomoćnik `touch_drive.gd` iz U0b). Dugme u
   skrol listi okida na puštanje. Visina se nikad ne računa iz konstante 1633 / 1920.
7. **Commit:** poruke na engleskom, fajlovi po imenu, zadnji red
   `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Bez pusha i bez mastera. Spajanje u
   integracionu granu radi integraciona sesija (§ 7).
8. **Prije „gotovo":** cijeli GUT, `smoke-all.ps1 -CleanSave` (svoje + mješoviti smokeovi), A/B FPS
   svog ekrana (ili „čeka prozor"), provjera Reduce motiona i izvještaj.

### 2.1 Rezervisani brojevi u katalogu grešaka

Integracija je 28. 12. na **#234**, a grane koje čekaju spajanje koriste do #216. Da se brojevi ne
sudare: U0a **#300–309**, U0b **#310–319**, U5 **#320–329**, U1 **#330–339**, U2 **#340–349**,
U3a **#350–359**, U4 **#360–369**, UZ **#370–379**, U3b **#380–389**.

## 3. Odluke vlasnika koje plan primjenjuje

Gdje vlasnik nije rekao drugačije, važe preporuke iz [[pitanja-zvuk-pokret-fps]] i O1–O7 iz
`design/ui-redesign/_konzistentnost.md`.

| Područje | Odluke | Paket |
|---|---|---|
| Zvuk | **Z1** novi zvukovi odobreni · **Z2 A** `bloom_step` ostaje · **Z3 A** fanfara se ne prekida rafalom · **Z4 C** svaki dodatni coin 2 dB tiši (Z3 i Z4 = spajanje `claude/audio-z3-z4`) | talas 0, U1 |
| Seasons | **S1 A** pravi prelaz na Home · **S2 B** kupovina = `coins_spend`, pa `unlock` 0,3 s kasnije (i na Home kartici) · **S3 A** Pip skoči od radosti poslije kupovine · **P1** traka potvrde 3 s ostaje · **P2** slobodan skrol bez snapa · **P3** ambijent Shopa isključen · **P4** bez praska čestica na kupovini · **P12** CUBIC kriva sheeta · **P14** RM: pop-up odmah pokaže T3, tiho · pitanja 1–5 iz mockupa: stalni redoslijed, besplatne sezone u Shopu, kupovina s kartice i iz pop-upa, Coming soon kartica bez datuma, Pip u pop-upu nosi tvoj skin | U0b (S2 B), U1 |
| Looks | **L1 A** `pip_pop` na tap Pipa, i u igri · **L2 A** ukras staze svakih ~1,6 s · **L3 A** pejzaž je jedna pečena slika (1 iza + 1 ispred po krilu) · **P6** bez paralakse · **P7** bez swisha · **P8** tap na ukras = `ui_tap` · **P9** `wear` punom jačinom · **O6** jedan zvuk (`wear`) na ‹ › · pitanja 1–3: nijanse ×2, Wear iz Shopa + Take off, poslije kupovine „Wear" · pitanje 4: Sir Pip ostaje za coine · 5–6: Spotlight i filter kao u mockupu · 10–11: da · 8 (`look_view`): **ne** (odgovor 2026-12-28) | U2 |
| Boosters + Support | **B1 A** pregled je tih (i O3) · **B2 A** Muncher izblijedi na šavu petlje · **B3 B** dugme na Home kad je cilj Loot Bursta dostignut · **P5** u pregledu bez iskri, bljeska, opruge, leta cvijeta i vela · **P10** Loot Burst bez leta · **P11** Merge Hint kupljen bez toasta · **P13** kupljen nivo Auto Mergea pušta `upgrade` · **O1 da**: Support tab (4 taba) i bez IAP-a, „Not available" + napomena, Restore sakriven · pitanja 1–5: Auto Merge u Shopu, Starter Pack bez prozora od 7 dana, Support vidljiv, primjer boostera iz zalihe ostaje vani, Loot Burst nestane kad su sve besplatne sezone otvorene · **Dopuna 28. 12.:** šablon Auto Mergea (pozornica u petlji, nivoi 1–4, cijena) dobijaju i Magnet, Twin seeds i Loot Boost, u Shopu i u Boosts sheetu na Homeu (isti pop-up); P13 (`upgrade`) važi za sva 4 traka; kad fali cvijet ili coini, oba mjesta vode u Camp (FIX-TEL-9d), nikad u Shop | U3a (O1 kroz stranicu Support, § 6.6a), U3b (4 traka, § 6.6b) |
| Journal | **J1 A** 16 čestica u velikoj slici detalja · **J2 A** pečat „Complete" tih · **J3 A** i `journal_page` i `journal_season` · **P15** nagrade trepere svaka u svojoj fazi (`hash(type_id) % 997 / 997 · 1,9`) · **P16** coini Journala sviraju `reward_tick` · **O5** najviše 2 toasta · pitanja 1–4: tri taba, Collect N, samo „See in the Shop" (bez cijene), swipe u knjizi lista stranice (ne tabove huba) | U4 |
| Kit (svi) | **K2** jedan TouchScroller · **K3** sheet: povlačenje > 160 px i Esc · **K4** položaj toasta · **K5** token pritiska 0,08 s · **K6** tab skalira samo natpis · **K7** RM tabSwitch bez pomaka 48 px · **O2** radnja na puštanje · **O4** prag swipea kao `swipe_pager.gd` (18 % / 320 px/s, os 1,15) · **O7** pritisak kartice 0,08 s kao u Ormaru | U0a, U0b |
| FPS | § 8 pojednostavljenja i § 9 pravila iz `fps-budzet-godot.md` (sažetak u § 6 po paketu) | svi |

**Izvan ovih paketa** (pominju se samo gdje se dodiruju): R1–R7 (RM u ostatku igre), F1 (telefon za
mjerenje), F2–F3 (save u pozadini; F3 je grana `claude/fps-f3-wardrobe-save`), M1–M5 (memorija i
paket; M1 je u `claude/opt-mem-decisions`).

## 4. Preduslovi na integracionoj grani (talas 0)

Integraciona sesija priprema `claude/next-build-integration-88396f`. **29. 12.: talas 0 je gotov, talas 1 je
krenuo od `6b9a851`** (§ 7). Stanje 28. 12. bilo je 879e586: build 24 (a483b75),
master 627b2d3, `claude/b23-review-fixes`, `claude/opt-mem-decisions` (u njoj je i
`opt-mem-start-pkg`). **Talas 1 kreće tek kad su spojene sve grane ispod i kad su GUT i
`smoke-all -CleanSave` zeleni.**

| Red | Grana (vrh 28. 12.) | Zašto je potrebna redizajnu |
|---|---|---|
| 1 | `claude/b23-test-hardening` (ba86eb2) | testovi builda 23 |
| 2 | `claude/b24-run` (3b69cb5) | `scatter_burst.gd`, `ui_pip.gd`; dira i `upgrade_price_button.gd` i `upgrade_sheet_v2_smoke.gd` (U3b) |
| 3 | `claude/b24-arena-c9892b` (b2445df) | Arena: pregledi u U3a (Merge Hint) i U3b (Auto Merge) koriste prave čvorove Arene |
| 4 | `claude/b24-journal-season-a60a0c` (f21b450) | `season_field*.gd`: U1 ih koristi u pop-upu |
| 5 | `claude/b24-cosmetics-3` (d1ff52e) | Trail ukrasi, paket 3: Looks mockup ga podrazumijeva |
| 6 | `claude/b24-rewarded` (5be36bb) | `shop_free_coins_row.gd` (U3a), `shop_screen.gd` +123 (U0a dijeli tu verziju) |
| 7 | `claude/game-fps-opt-b656cb` (dc47aac), pa `claude/fps-f3-wardrobe-save` (f3ec60e) | postepeni API-ji: `LaneBackground.begin_theme/step_theme/finish_theme`, `ArenaMeadowBg.prepare_step/is_prepared`, polje sezone |
| 8 | `claude/reduce-motion-gaps-4ee6ea` (0c1d8a0) | RM rupe u Shopu, toastu i Ormaru: dira `shop_screen.gd`, `shop_buy_button.gd`, `shop_tab_bar.gd` |
| 9 | `claude/audio-z3-z4` (cce8efa) | Z3 A, Z4 C |
| 10 | `claude/redesign-sfx-dc426e` (0a903cf) | 4 nova zvuka + ambijent u `sounds.json` s `"pending"`, WAV-ovi, `audio_smoke` razumije `pending` |
| 11 | `claude/ui-kit-f5144a` (f381960) | kit, `vizuelni-jezik.md`, `pokret-i-zvuk.md`, `pitanja-zvuk-pokret-fps.md` |
| 12 | 4 mockupa: `claude/mock-shop-seasons-d6f2bf` (c42613d), `claude/mock-shop-looks-5266e5` (d69e746), `claude/mock-shop-boosters-cf6204` (krug 7 odobren 29. 12. na 5424b2d; još nije u integraciji, spaja se prije U3b), `claude/mock-journal-b1da3d` (9aff0d4) | specovi (`design/ui-redesign/*/spec.md`), `_konzistentnost.md` (samo na seasons grani) |
| 13 | `claude/ui-art-0421fe` (8d7027e), pa `claude/ui-capture-b98683` (49bb679) | SVG art (kartice sezona, bine skinova, pozadine cvijeća, nijanse livade, Journal, boosteri, UI ukrasi, fx) |
| 14 | `claude/redesign-godot-perf-15636b` (6180ac9) | bench (`redesign_bench_*.gd`, `redesign-bench.ps1`), telefon (`phone-perf-run.ps1`, preset „Android Phone Perf"), `fps-budzet-godot.md` |

**Probno spajanje na suho** (`git merge-tree`, 28. 12., svaka grana sama na trenutni vrh integracije,
pa stvarni sukobi mogu biti malo drugačiji):

- Čisto: `b23-test-hardening`, `ui-art`, `ui-capture`. Dizajn grane 10–14 su međusobno čiste
  (redom sfx → kit → 4 mockupa → ui-art → ui-capture). Perf grana ima sukob samo u katalogu.
- **Kod:**
  - `b24-run`: `upgrade_price_button.gd`, `upgrade_sheet_v2_smoke.gd`;
  - `b24-cosmetics-3`: `item_preview.gd`;
  - `b24-rewarded`: `shop_screen.gd`, `game_state.gd`, `analytics.gd`, `analytics_events.gd`,
    `level_path_reward_popup.gd`, `test_retention_forecast.py`;
  - `game-fps-opt` / `fps-f3`: smokeovi `arena_redesign`, `arena_tab_news`, `daily_gift`, `ember_fen`,
    `field_pip_tap` (lista je možda duža);
  - `reduce-motion-gaps`: `reduce_motion_smoke.gd`;
  - sfx, kit i mockupi: `audio_smoke.gd`. Zadrži logiku `pending` iz `redesign-sfx` i izmjene
    integracije.
- **Dokumenti:** `changelog.md`, `greske-katalog.md` (prenumerisati), `docs/05-technical/_index.md`,
  `scope-i-granice.md`.

## 5. Mapa vlasništva fajlova

Putanje su od `game/`; prefiks **repo:** znači od korijena repoa. Fajl koji nije u ovoj tabeli niko ne
mijenja bez dodjele koordinatora. Folder u koloni „Novo" pripada
samo tom paketu. Svaki paket smije dodati novi smoke `game/scripts/dev/<ime>_smoke.gd` i GUT test
`game/test/unit/test_<ime>.gd` s imenom iz svoje kolone.

### 5.1 Postojeći fajlovi

| Fajl | Vlasnik | Napomena |
|---|---|---|
| `scripts/ui/shop_screen.gd`, `scenes/ui/shop_screen.tscn` | U0a | poslije U0a samo školjka |
| `scripts/ui/shop_tab_bar.gd`, `shop_buy_button.gd`, `shop_card.gd`, `sheet_slide.gd` | U0a | |
| `scripts/visual/ui_coin_price.gd`, `ui_shop_v2.gd` | U0a | zajednički tokeni Shopa |
| `scripts/ui/touch_scroller.gd`, `drag_scroll.gd`, `hub_pressable.gd` | U0b | |
| `scripts/visual/ui_motion.gd`, `sfx.gd`, `season_ambient.gd` | U0b | |
| `scripts/meta/meta_hub_controller.gd` | U0b | samo kuke (§ 6.2) |
| `scripts/autoload/audio_manager.gd` | U0b | samo S2 B |
| repo: `scripts/screen-matrix.ps1`, `scripts/redesign-bench.ps1` | U0b | samo parametar `-Script`, ako ga nemaju |
| `scripts/ui/season_pack_card.gd` | U1 | briše se |
| `scripts/ui/season_stage.gd`, `scripts/camp/season_link_card.gd` | U1 | samo ako treba (S2 B je u U0b) |
| `scripts/ui/season_field.gd`, `season_field_flower.gd`, `season_field_pip.gd`, `scripts/visual/season_backdrop.gd`, `season_backdrop_view.gd`, `scripts/economy/seasons.gd` | U1 | spec kaže bez izmjena; ako pop-up traži ugradivo polje, mijenja samo U1 |
| `scripts/ui/shop_cosmetic_card.gd`, `shop_premium_look_card.gd` | U2 | brišu se |
| `scripts/ui/item_preview.gd` | U2 | L1 A „i u igri" |
| `data/cosmetics/cosmetics.json`, `trail_decor.json` | U2 | nijanse ×2 |
| `scripts/visual/lane_background.gd`, `run_trail_decor.gd`, `trail_decor_art.gd` | U2 | samo ako snimak runa traži izmjenu |
| `scripts/ui/shop_booster_card.gd`, `shop_support_card.gd`, `shop_free_coins_row.gd` | U3a | `shop_free_coins_row.gd` dolazi s `b24-rewarded` |
| `scripts/economy/boosters.gd` | U3a | |
| `scripts/ui/main_menu.gd`, `scenes/main_menu.tscn` | U3b | **samo** Boosts sheet (dio Home stranice); ostatak Homea se ne mijenja |
| `scripts/ui/field_upgrades_button.gd`, `scripts/ui/popup/upgrade_card.gd`, `upgrade_price_button.gd` | U3b | Home kartica dobija samo signal za pregled; cijena i pločica ostaju bez izmjena (spec § 6) |
| `scripts/monetization/monetization_config.gd`, repo: `docs/06-production/play-console-sutra.md` | U1 | **samo** opisi 4 plaćene teme (N-25, § 6.4) |
| `scripts/ui/collection_journal.gd`, `scenes/ui/collection_journal.tscn`, `collection_journal_row.gd` (briše se), `flower_detail_sheet.gd`, `journal_claim_fx.gd` | U4 | |
| `scripts/visual/ui_journal.gd`, `data/journal/flower_notes.json` | U4 | |
| `scripts/autoload/game_state.gd` | U4 | **samo** jedna nova funkcija za Collect N s jednim saveom; ostali paketi ga ne diraju |
| `data/audio/sounds.json`, `scripts/dev/audio_smoke.gd`, repo: `scripts/audio/sfx_gen.py` | UZ | skidanje `"pending"` |
| repo: `design/ui-redesign/art/**` | U5 u talasu 1; poslije: `season_cards/`, `flower_bg/` → U1 · `skin_stages/`, `meadow_tint/` → U2 · `boosters/` → U3a · novi art 4 traka iz kruga 7 → U3b · `journal/` → U4 · ostalo → U5 | |
| repo: `docs/05-technical/godot/greske-katalog.md`, `docs/07-meta/changelog.md`, `docs/05-technical/_index.md`, `docs/04-experience/_index.md` | UZ | paketi pišu u svoj izvještaj |

**Niko ne dira** (svi čitaju): `ui_pip.gd`, `ui_seasons.gd`, `scatter_burst.gd`, `album_ornaments.gd`,
`flower_assets.gd`, `swipe_pager.gd`, `popup_toast.gd`, `shop_flower_portrait.gd` (koriste ga U1 i U3a),
`wardrobe_sheet.gd`, `ui_wardrobe.gd`, `item_card.gd`, `economy/cosmetics.gd`, `arena_seed_chip.gd`,
`merge_hint_mark.gd`, `muncher_rig.gd`, `arena_meadow_bg.gd`, `arena_auto_merge_badge.gd`,
skripte runa (`scripts/run/*`; U3b ih samo čita za mini run), `monetization/iap_manager.gd`, `analytics*.gd`,
`project.godot`, `export_presets.cfg`, `redesign_bench_*.gd` (prototipovi; paketi prave svoje benche
na istom `redesign_bench_runner.gd`).

### 5.2 Novi fajlovi

| Paket | Novo (folderi i imena) |
|---|---|
| U0a | `scripts/ui/shop/shop_page.gd`, `shop_page_seasons.gd`*, `shop_page_looks.gd`*, `shop_page_boosters.gd`*, `shop_page_support.gd`*, `shop_purchase_flow.gd`, `shop_sheet.gd`, `shop_toast.gd`; `scripts/dev/shop_probes/*.gd`*; smoke `shop_shell_smoke`; GUT `test_shop_purchase_flow` |
| U0b | `scripts/visual/part_motion.gd`; `shaders/redesign/part_motion.gdshader`, `sway.gdshader`; `scripts/dev/touch_drive.gd`; smokeovi `touch_rail_smoke`, `hub_prewarm_smoke`; GUT `test_ui_motion_tokens`, `test_season_unlock_sound` |
| U5 | `scripts/dev/redesign_bake.gd`, `assets/ui/redesign/common/**`; repo: `scripts/redesign-bake.ps1`, `design/ui-redesign/bake/README.md` + `common.json` |
| U1 | `scripts/ui/shop/season_shop_list.gd`, `season_shop_card.gd`, `season_sheet.gd`; `scenes/ui/shop/season_shop_card.tscn`, `season_sheet.tscn`; `scripts/visual/season_card_art.gd`, `ui_season_shop.gd`; `data/seasons/season_card_motions.json`; `assets/ui/redesign/seasons/**`; repo: `design/ui-redesign/bake/seasons.json`; smokeovi `season_shop_*`, `season_sheet_*`, `touch_scroll_seasons_smoke`; dev `redesign_real_seasons_bench.gd`, `seasons_matrix_capture.gd` |
| U2 | `scripts/ui/shop/shop_look_card.gd`, `shop_look_window.gd`, `look_sheet.gd`, `look_stage_pip.gd`, `look_stage_run.gd`, `looks_rail.gd`, `looks_filter_menu.gd`; `scripts/visual/ui_shop_looks.gd`; `data/cosmetics/look_stages.json`; `assets/ui/redesign/looks/**`; repo: `design/ui-redesign/bake/looks.json`; smokeovi `shop_looks_v3_smoke`, `look_sheet_*`; dev `redesign_real_looks_bench.gd`, `looks_matrix_capture.gd` |
| U3a | `scripts/economy/booster_catalog.gd`; `scripts/ui/shop/shop_booster_sheet.gd`, `merge_hint_stage.gd`, `shop_loot_card.gd`; `scripts/visual/ui_shop_boosters.gd`; `assets/ui/redesign/boosters/**`; repo: `design/ui-redesign/bake/boosters.json`; smokeovi `shop_booster_sheet_*`, `shop_support_*`, `touch_scroll_boosters_smoke`; dev `redesign_real_boosters_bench.gd`, `boosters_matrix_capture.gd` |
| U3b | `scripts/ui/boosts/boost_track_sheet.gd`, `boost_track_card.gd`, `boost_missing_route.gd`, `boost_stage_automerge.gd`, `boost_stage_run.gd`, `boost_stage_magnet.gd`, `boost_stage_twin.gd`, `boost_stage_loot.gd`; `scripts/visual/ui_boosts.gd`; `assets/ui/redesign/boosts/**`; repo: `design/ui-redesign/bake/boosts.json`; smokeovi `boost_track_sheet_*`, `boost_same_level_*`, `touch_scroll_boosts_smoke`; GUT `test_boost_tracks`; dev `redesign_real_boosts_bench.gd`, `boosts_matrix_capture.gd` |
| U4 | `scripts/ui/journal/journal_album.gd`, `journal_page.gd`, `journal_flower_card.gd`, `journal_season_rail.gd`, `journal_contents.gd`, `journal_index.gd`; `scripts/visual/journal_frame_style.gd`; `shaders/redesign/journal_page_turn.gdshader`; `assets/ui/redesign/journal/**`; repo: `design/ui-redesign/bake/journal.json`; smokeovi `journal_book_*`, `journal_collect_*`, `touch_scroll_journal_smoke`; dev `redesign_real_journal_bench.gd`, `journal_matrix_capture.gd` |

\* U0a pravi ove fajlove. Poslije spajanja U0a vlasništvo prelazi: `shop_page_seasons.gd` i
`shop_probes/seasons_probe.gd` → U1; `shop_page_looks.gd` i `looks_probe.gd` → U2;
`shop_page_boosters.gd`, `shop_page_support.gd`, `boosters_probe.gd` i `support_probe.gd` → U3a;
`journal_probe.gd` → U4.

### 5.3 Postojeći testovi

| Vlasnik | Smokeovi i GUT |
|---|---|
| U0a | `shop_smoke`, `shop_open_smoke`, `shop_nav_smoke` |
| U0b | `reduce_motion_smoke`, `meta_hub_smoke`, GUT `test_touch_emulated_click` |
| U1 | `season_iap_smoke`, `ads_only_design_smoke`, `plant_frame_fit_smoke`, `rarity_colors_home_smoke`, `rarity_marks_smoke` (zadnja tri koriste `SeasonPackCard`) |
| U2 | `touch_scroll_smoke` (dio Shopa je Looks), `shop_looks_v2_smoke`, `shop_cosmetic_buy_smoke`, `premium_pip_smoke`, `wardrobe_smoke`, `cosmetics_2_bench.gd`, `cosmetics_2_capture.gd`, GUT `test_cosmetics_catalog` |
| U3a | `shop_booster_guard_smoke` |
| U3b | `boost_missing_to_camp_smoke`, `upgrade_sheet_v2_smoke`, `boost_price_smoke`, `upgrades_per_season_smoke`, `loot_boost_twin_smoke`, `home_field_overlay_smoke`, `season_meadow_smoke`, `fix_tel8e_capture.gd`, `fix_tel9d_capture.gd` |
| U4 | `collection_journal_smoke`, `journal_claim_smoke`, `journal_detail_smoke`, `journal_new_snapshot_smoke`, `journal_run_seed_smoke`, `fix_tel5_smoke`, `meta_hub_flow_smoke`, `journal_claim_capture.gd`, `journal_season_capture.gd`, GUT `test_flower_notes` |
| UZ (U0a ih u talasu 1 prebaci na sonde) | mješoviti: `coin_offers_smoke` (Seasons, Looks, Boosters), `iap_off_smoke` (Seasons, Support, Boosters), `ember_fen_smoke` (Seasons, Journal), `fixes_1016_smoke` (Boosters, Support), `text_clip_audit_smoke` (svi), `audio_smoke`, `screen_matrix_capture.gd` |

**Sonde za mješovite smokeove (U0a).** Mješoviti smoke danas poziva metode kartica direktno:
`get_state`, `get_need_text`, `get_paid_button_state`, `press_part`, `get_season_id`, `get_coin_price`,
`is_buying`, `has_savings`, `savings_text`, `refresh`, polja `buy` / `confirm`, i naziv čvora
`SeasonCard_<id>`. U0a ih prebaci na sonde `scripts/dev/shop_probes/<tab>_probe.gd` (statičke
funkcije: stanje kartice, pritisak na kupovinu, iznos koji fali kao broj, očekivana vidljivost taba…).
Kad paket promijeni karticu ili namjerno promijeni ponašanje (npr. U3a: Support vidljiv i bez IAP-a),
mijenja **samo svoju sondu**, nikad mješoviti smoke. `text_clip_audit_smoke` se ne mijenja: ako pukne,
tekst se stvarno siječe i paket popravlja svoj kod.

**Ugovor Home Boosts sheeta (U3b).** Tuđi testovi (`rarity_marks_smoke` U1, `fixes_1016_smoke` i
`text_clip_audit_smoke` UZ, više `*_capture.gd`) otvaraju Boosts sheet direktno. Zato ostaju:
`main_menu._open_upgrades_sheet()`, `get_upgrade_card(kind)` (s `.title` i `.button`), čvorovi
`UpgradesButton`, `UpgradesPanel` i jedinstvena imena `%MagnetButton`, `%MagnetTitle`,
`%LootBoostButton`, `%LootBoostTitle`, `%TwinButton`, `%AutoMergeButton`.

**`touch_scroll_smoke` ostaje U2-ov** (dio Shopa u njemu je Looks). Boosteri dobijaju svoje smokeove po
istom obrascu, da ne dijele fajl s U2: `touch_scroll_boosters_smoke` (U3a) i `touch_scroll_boosts_smoke`
(U3b: kartice traka u Shopu i Boosts sheet na Homeu).

## 6. Paketi

Svaki paket čita svoj spec (`git show` sa grane mockupa ili iz integracije poslije talasa 0),
`design/ui-redesign/_konzistentnost.md`, `docs/04-experience/ui-redesign/vizuelni-jezik.md` (§ 6–10),
`pokret-i-zvuk.md`, `novi-zvukovi.md` i `docs/04-experience/ui-redesign/fps-budzet-godot.md` (§ 8, § 9, § 12–14).

**§ 9 pravila za sve ekrane** (puni tekst u `fps-budzet-godot.md`; brojevi se koriste niže):
(1) pokret dijelova arta = statični mesh + vertex shader iz `TIME` (jedan `MeshInstance2D`, RGBAF
tekstura parametara, uniform `still` za RM); GDScript po dijelu samo za ≤ ~10 dijelova ·
(2) njihanje cvijeta je shader na `Sprite2D` · (3) čestice se ne peku u sloj cijele kartice ·
(4) bez `clip_children` (+4 ms GPU), uglovi su maske · (5) ekran ispod pop-upa / sheeta / detalja ima
`visible = false` · (6) ništa se ne gradi u frejmu tapa, zastoj ≤ 6 ms na laptopu ·
(7) teksture pečene u 1–2 sloja u veličini prikaza, učitane samo dok je ekran otvoren, najviše trenutna i
sljedeća sezona, `VRAM Compressed + High Quality` (ASTC 4×4), stranice višekratnik 4 ·
(8) bez SubViewporta za okvire i okret stranice · (9) praskovi iz poola (ScatterBurst) · (10) RM stvarno
zaustavi petlje · (11) cilj GPU ≤ 5,5 ms i main + render CPU ≤ 6 ms na laptopu, bench `MM_ONLY=<efekat>`,
telefon `phone-perf-run.ps1` · (12) priprema u komadima ≤ ~2,5 ms po frejmu (najviše 4,5), API
`begin_/step_() -> bool`, bez threada · (13) shader je resurs, nikad `Shader.new()` po čvoru ·
(14) prvo crtanje se plati unaprijed, ispod neprozirnog pokrivača, jedan dio po frejmu · (15) sheet
Merge Hinta se gradi i prvi put crta na ulasku u Shop · (16) unaprijed nacrtaj stanje prvog trenutka,
T3 prsten i kristal u 2 frejma, T3 tekstura unaprijed (`FlowerAssets.prefetch`) · (17) prvi debeli
`draw_line` košta 45–50 ms (skriti pod splash) · (18) ponovo pokazan sheet može imati jedan frejm od
20–30 ms; mjeriti na telefonu, pokriti tek ako je > 33 ms. Uz to (vizuelni jezik § 9): ≤ 24 ambijentalne
čestice, ≤ 2 petlje po ekranu, 1 animirani Pip po ekranu, bez `GPUParticles2D`, tvrde sjene, bez SVG-a
u igri (sve je pečeno).

### 6.1 U0a · Shop školjka

**Cilj:** P1–P3 dobiju svaki svoj fajl stranice i gotove zajedničke dijelove. Ponašanje igre se ne
mijenja: U0a je **čisto premještanje** plus novi dijelovi koje stare stranice još ne koriste.

**Mijenja / pravi:**
- `shop_screen.gd` → školjka: zaglavlje, tab traka, domaćin stranica, delegati za testove
  (`select_tab`, `page_node`, `get_tab_bar`, `get_season_card`, `get_cosmetic_card`, `get_booster_card`,
  `get_support_card`, `get_confirm_id`, `get_toast_text`, `refresh_shop`). Kod svakog `_queue_*` ide
  1:1 u svoju `shop_page_<tab>.gd`.
- `shop/shop_page.gd`, bazna klasa. Prijedlog interfejsa (U0a ga potvrdi u izvještaju): `tab_id()`,
  `is_tab_visible() -> bool`, `build()` (gradi se van frejma tapa), `refresh()`,
  `prewarm_step() -> bool` (≤ 2,5 ms po pozivu), `on_shown()`, `on_hidden()`, `get_card(id)`.
  Školjka pita stranicu da li je njen tab vidljiv. Zato O1 (Support i bez IAP-a) kasnije mijenja samo
  `shop_page_support.gd` (U3a), ne školjku ni tab traku.
- `shop/shop_purchase_flow.gd`: tok potvrde (`_request_confirm`, `_cancel_confirm`, traka 3 s, P1),
  „Need N more coins" s tačnim iznosom, `hub.show_coin_spend_pop`, IAP signali, kupovina za coine
  (`IAPManager.buy_with_coins` i `GameState.buy_cosmetic_with_coins`, isti putevi kao danas, zbog
  analitike § 8.1).
- `shop/shop_toast.gd` (iz `_Toast`): tih, alfa 0,2 / 1,6 / 0,25 s, jedan po jedan, mint disk ✓,
  položaj po K4.
- `shop/shop_sheet.gd`, generički sheet za U2, U3a i U3b (U3b ga otvara i iz Boosts sheeta na Homeu): veo 0,198, ulaz 0,32 s, izlaz 0,28 s, CUBIC (P12),
  zatvaranje povlačenjem > 160 px (K3), Esc / Back (samo zvuk zatvaranja), X (`ui_back` na pritisak +
  `ui_close`), ekran ispod dobije `visible = false` (pravilo 5), sadržaj se gradi unaprijed (pravilo 6),
  `SheetSlide` topli frejmovi, RM kroz UiMotion.
- `shop_tab_bar.gd`: 3 ili 4 taba po stranicama, K6 (skalira se samo natpis), tačka NEW na Looks
  (`looks_seen`) ostaje.
- `shop_buy_button.gd` + `ui_coin_price.gd`: **sva stanja iz 4 speca** — buy, confirm (traka 3 s),
  buying, short (tačan iznos), owned, „Open on Home", Wear, Wearing, Take off, „Not available"
  (#EFE7DC), cijena coini + ★3 cvijeće, tačke napretka (besplatni coini), done; veličina cijene L.
  `tap_sfx = ""` za dugmad čija radnja pušta svoj zvuk.
- `shop_card.gd`: pritisak 0,08 s (O7, K5), skala 0,97 kao kartica Ormara.
- `ui_shop_v2.gd`: zajednički tokeni (NA #EFE7DC, MONEY_SOFT #EAD2FF, radijusi, tvrde sjene). Tokeni
  jednog ekrana idu u fajl tog paketa (`ui_season_shop.gd`, `ui_shop_looks.gd`, `ui_shop_boosters.gd`).
- Sonde `shop_probes/*.gd` i prebacivanje 5 mješovitih smokeova na njih (§ 5.3).

**Ne dira:** stare kartice (`season_pack_card.gd`, `shop_cosmetic_card.gd`, `shop_premium_look_card.gd`,
`shop_booster_card.gd`, `shop_support_card.gd`, `shop_free_coins_row.gd`), sve iz U0b, Journal.

**Zavisnosti:** talas 0 (posebno `b24-rewarded` i `reduce-motion-gaps`, jer obje mijenjaju
`shop_screen.gd`). Ne čeka U0b: kuke huba su imenovane u § 6.2, pa školjka implementira
`hub_page_entered()`, `hub_page_left()` i `hub_prewarm_step()` i prije nego što ih hub zove.

**Asseti / zvuk:** nema novih asseta. Zvuk: tab `ui_tab` (grupa `nav`), sheet kao gore, toast tih,
kupovina kao danas (`coins_spend` iz `AudioManager` na `purchase_completed`).

**FPS:** školjka ne smije ništa koštati: A/B otvaranje Shopa i promjena taba prije / poslije
≤ +0,3 ms GPU i CPU, zastoj prvog otvaranja ne raste.

**Testovi:** **svi** postojeći Shop smokeovi zeleni (u mješovitim se mijenja samo način pristupa, ne
provjere), novi `shop_shell_smoke` (tabovi 3 / 4, sheet: povlačenje, Esc, X sa zvukovima, toast jedan
po jedan, RM), GUT `test_shop_purchase_flow`.

**Gotovo je kad:** testovi zeleni, A/B u šumu, izvještaj `ugradnja/u0a-shop-skoljka.md` s interfejsom
(`ShopPage`, `ShopPurchaseFlow`, `ShopSheet`, `ShopToast`, stanja dugmeta) za U1, U2, U3a i U3b.
**Veličina: L.**

### 6.2 U0b · Zajedničko: skrol, pritisak, pokret, hub, zvuk

**Mijenja / pravi:**
- `touch_scroller.gd` (K2, jedan za sve): dodaje vodoravni način `TouchScroller.attach_rail(scroll)`
  za traku sekcija u Looksu i traku sezona u Journalu. Na krajevima trake gesta ne prelazi u swipe huba.
  `drag_scroll.gd` (TAP_SLOP 12 ostaje).
- `hub_pressable.gd`: opcija `action_on_release` (O2: radnja na puštanje). Zvuk izvan liste ide na
  pritisak, u skrol listi na puštanje. **Podrazumijevano ostaje staro ponašanje**, pa se ostatak huba ne
  mijenja; novi ekrani uključuju opciju.
- `ui_motion.gd`: tokeni pritisak 0,08 s (K5), sheet 0,32 / 0,28 s, pop-up sezone 0,56 / 0,44 s
  CUBIC IN-OUT, toast 0,2 / 1,6 / 0,25 s, tabSwitch bez pomaka 48 px uz RM (K7). RM: trajanje × 0,55
  (min 0,06 s), vrhovi skale 1, BACK → CUBIC, trešnja 0, `fx()` isključen, petlje stanu, nagrade lete
  kao 1 komad.
- `sfx.gd`: provjera da `Sfx.play(id, step)` diže ton po koraku (za `bloom_step` korak = tier − 1).
- `visual/part_motion.gd` + `shaders/redesign/part_motion.gdshader` i `sway.gdshader` (pravila 1, 2,
  13). Prototip je u `redesign_bench_kit.gd` (grana perf). Shader je resurs, a `set_still(true)` je
  RM.
- `season_ambient.gd`: `max_particles` (≤ 24 na kartici u fokusu, 16 u slici detalja Journala) i
  premještanje na drugog roditelja (kartica u fokusu u U1). RM stvarno zaustavi čestice (pravilo 10).
- `meta_hub_controller.gd`, kuke (imena su fiksna, U0a i U4 ih implementiraju):
  `page.hub_page_entered()` / `page.hub_page_left()` kad stranica huba postane trenutna / prestane to
  biti, i `page.hub_prewarm_step() -> bool` jednom po frejmu dok je hub miran, s budžetom ≤ 2,5 ms
  (pravila 12, 14, 15). `_prewarm_journal` ide kroz istu kuku. `set_swipe_enabled` ostaje.
- `audio_manager.gd`: **S2 B.** Kad je sezona kupljena (coini ili IAP), poslije `coins_spend` slijedi
  `unlock` 0,3 s kasnije, na jednom mjestu za Shop, Home i Camp. Provjeri da besplatno otključavanje i
  Camp kartica ne puste `unlock` dvaput.
- `scripts/dev/touch_drive.gd`: tap, povlačenje i bacanje pravim `InputEventScreenTouch` /
  `InputEventScreenDrag` (iz `touch_scroll_smoke`).
- `screen-matrix.ps1`, `redesign-bench.ps1`: parametar `-Script <dev skripta>`, da svaki paket ima svoj
  snimak / bench bez izmjene zajedničkih skripti.

**Ne dira:** Shop (U0a), Journal (U4), `sounds.json` (UZ).

**Zavisnosti:** talas 0 (`game-fps-opt` i `opt-mem` mijenjaju `meta_hub_controller.gd` i
`season_ambient.gd`, a `audio-z3-z4` mijenja `audio_manager.gd`).

**FPS:** kuka pripreme mjeri svoj korak i nikad ne prelazi 2,5 ms po frejmu. A/B na Homeu (hub miran) u
šumu.

**Testovi:** `touch_rail_smoke` (vodoravna traka pravim dodirom, swipe huba ne krade gestu),
`hub_prewarm_smoke` (koraci ≤ budžet, priprema se završi), GUT `test_ui_motion_tokens` (i RM
vrijednosti), `test_season_unlock_sound` (S2 B: redoslijed i 0,3 s, bez duplog `unlock`),
`reduce_motion_smoke` i `meta_hub_smoke` zeleni.

**Gotovo je kad:** testovi zeleni, izvještaj `ugradnja/u0b-zajednicko.md` s API-jem (`attach_rail`,
`action_on_release`, tokeni, `PartMotion`, kuke huba, `touch_drive`). **Veličina: M.**

### 6.3 U5 · Art: pečenje i uvoz

**Cilj:** alat kojim svaki paket peče svoju grupu, zajednički UI art i **odluka o formatu i veličini
prije talasa 2**.

**Pravi:**
- `scripts/dev/redesign_bake.gd` (headless): `Image.load_svg_from_string` (ThorVG, isto kao bench),
  CSS px × 2,667, stranice višekratnik 4, spajanje slojeva po manifestu (npr. L3 A: 1 iza + 1 ispred po
  krilu; bina Blossom u 2 sloja).
- `scripts/redesign-bake.ps1`: peče manifest, pokrene `godot-import.ps1` (headless), upiše parametre
  uvoza po grupi u `.import` (VRAM Compressed + High Quality, bez mipmapa, ili Lossless) i ponovi uvoz.
- `design/ui-redesign/bake/README.md` (format manifesta) i `common.json`.
- `assets/ui/redesign/common/**`: trake, okviri, uglovi, bedževi, pozadine kartica, fx (iz
  `design/ui-redesign/art/ui/` i `fx/`), s `.import`.

**Provjere (izvještaj `ugradnja/u5-art.md`):**
1. **ThorVG:** po jedan uzorak iz svake grupe (`season_cards`, `skin_stages`, `flower_bg`,
   `meadow_tint`, `journal`, `boosters`, `ui`, `fx`) uporedi s PNG-om iz pretraživača (mockup /
   capture). Art pravila (bez rastera, filtera, `<text>` i `<use>`) bi trebala proći. SVG-ovi do sada
   nisu probani u Godotu. Ako nešto ne valja, ispravi SVG ili `_tools` (u talasu 1 je cijeli
   `design/ui-redesign/art/**` U5-ov).
2. **Veličina paketa:** probno ispeci **sve** grupe u privremeni folder (ne commita se), napravi
   `--export-pack` Android pck prije / poslije i daj tabelu MB po grupi. Gruba procjena: ~77 Mpx
   (kartice sezona ~14, `flower_bg` ~15, bine skinova ~18, pejzaži runa ~23, Journal ~7).
3. **Prijedlog formata po grupi.**
   - Velike površine koje su uvijek otvorene: ASTC 4×4 (pravilo 7).
   - Pejzaži i nebo: provjeri da li Godot 4.7 može ASTC 8×8 po teksturi (bench: pejzaži OK, ×16
     manje). Ako ne može, smanji veličinu pečenja.
   - Male, lijeno učitane grupe (`flower_bg` 320 px, 144 komada, ~40 KB po PNG-u): Lossless je manji
     na disku, a u RAM-u je samo trenutna sezona.
   - Grupa ide u talas 2 kad je zbir u budžetu. **Budžet: AAB najviše +25 MB** (odluka 2026-12-28,
     § 8.9). Ako mjerenje pokaže više, budžet se ponovo gleda prije talasa 2.
4. **VRAM** otvorenog ekrana (`Performance.TEXTURE_MEM`) za trenutnu + sljedeću sezonu.

**Ne dira:** ništa u `game/scripts/` osim svog dev alata, foldere asseta drugih paketa.
`sync-svg-src.ps1` nije potreban (ne diraju se `assets/pip`, `assets/muncher` ni `pip_*`).

**Gotovo je kad:** alat radi (jedan manifest od početka do kraja, headless), zajednički art uvezen i
učitljiv (`ResourceLoader.exists`), tabela veličine i formata u izvještaju, odluka o budžetu donesena.
**Veličina: M.**

### 6.4 U1 · Seasons

**Izvor:** `design/ui-redesign/shop-seasons/spec.md` § 9, `docs/04-experience/ui-redesign/shop-seasons.md`.

**Pravi:** fajlovi iz § 5.2.
- `season_shop_list.gd`: ScrollContainer + TouchScroller, visina kartice iz `size.y` (3 pune tab),
  crta samo vidljive ±1, slobodan skrol (P2).
- `season_shop_card.gd` / `.tscn`: stanja buy, confirm, buying, short, owned („Open on Home"),
  active, free progress, free ready, free chain, coming soon (bez datuma). Ime čvora
  `SeasonCard_<id>` ostaje (sonde).
- `season_card_art.gd`: 3 pečene teksture po kartici. Dijelovi se miču kroz `PartMotion` po
  `season_card_motions.json` i **animira samo kartica u fokusu** (≤ 24 dijela). Jedan `SeasonAmbient`
  se premješta na karticu u fokusu.
- `season_sheet.gd` / `.tscn`: raste iz pravougaonika kartice kao `season_stage._run_field_tween`.
  Sadrži SeasonBackdropView + logiku SeasonFielda, SeasonAmbient, `season_field_flower.gd` T1 → T3, UiPip
  s hodom iz `season_field_pip.gd` (nosi tvoj skin) i ladicu (čipovi, bina, tierovi, `UiCoinPrice` L).
  Kupuje se s kartice i iz pop-upa. Poslije kupovine Pip skoči (S3 A), bez praska (P4). „Open on Home"
  = pravi prelaz (S1 A, postoji `_on_open_on_home`).
- Assets `assets/ui/redesign/seasons/cards/<id>/`, `motifs/`, `flower_bg/<sezona>/<cvijet>_t<n>.png`
  (lijeno, po sezoni) i bina Blossom u 2 sloja.

**Mijenja:** `shop_page_seasons.gd`, po potrebi `season_field*.gd` / `season_backdrop*.gd` (samo
ugradivost, bez promjene Home polja), `seasons_probe.gd`, svoje smokeove iz § 5.3.
**Briše:** `season_pack_card.gd` (+ `.uid`, `.tscn` ako postoji) i stari kod u `shop_page_seasons.gd`.

**Tekst plaćenih tema (N-25, bug review faza 1c):**
- `monetization_config.gd:166-196`: opis sve 4 plaćene teme (Moonlit Warren, Coral Tide Garden,
  Starfall Glade, Ember Fen) danas kaže „Unlock the … theme. Cosmetic only — no extra loot or magnet
  power.". To nije tačno: tema je puna sezona sa svojim sjemenjem, putem levela i nagradama (oko
  5 780 C jednokratno, review § 2c).
- **Novi tekst**, isti obrazac za sve 4:
  `Unlock <ime>: a full season with its own seeds, level path and rewards. No extra power in runs.`
  - Primjer: „Unlock Moonlit Warren: a full season with its own seeds, level path and rewards. No
    extra power in runs."
  - „Theme" postaje „season", kao oznaka „Premium season" u pop-upu. Druga rečenica čuva tačno
    obećanje iz Pillara 2: paket sam ne daje snagu u runu.
- Igra taj opis danas nigdje ne crta (`get_product_description` nema poziva). Kartica i pop-up u
  redizajnu pokazuju tagline iz `seasons.json` i ne smiju početi koristiti stari tekst. Ispravka
  ipak ide, jer je to opis proizvoda kad se IAP vrati. Isti tekst ide u redove tema u
  `docs/06-production/play-console-sutra.md`, a u Play Console ga upisuje vlasnik.
- Ako vlasnik želi da tema bude samo izgled (bez nagrada puta), to je druga promjena, van ovog plana.

**Zvuk:** `field_open` / `field_close` na pop-upu, `bloom_step` na T2 i T3
(`Sfx.play("bloom_step", tier - 1)`; T1, ručni tap na tier i RM su tihi), tap kartice `ui_tap` na
puštanje, kupovina iz U0b (S2 B), ambijent isključen (P3). Ostalo po `novi-zvukovi.md` § Seasons.

**FPS (laptop):** lista ≤ 4,92 ms GPU / 0,68 ms main; pop-up u mirovanju 3,64 / 1,69; bina
2,96 GPU; cilj ≤ 5,5 / 6.
- Pop-up se instancira unaprijed kroz `prewarm_step` (gradnja košta 30–90 ms). Gradi se u komadima
  ≤ 2,5 ms (pravilo 12), a prvo crtanje se plati ispod pokrivača (pravilo 14).
- SeasonField je spreman prije tapa (§ 8). Lista ispod pop-upa je sakrivena (pravilo 5).
- Bez `clip_children` (pravilo 4). Teksture samo trenutne + sljedeće sezone (pravilo 7).
- Bench `MM_ONLY=seasons_list`, `season_popup`, `blossom`.

**Testovi:**
- `season_shop_list_smoke`: 1080 × 1920 / 2340 / 2400, 3 kartice pune tab na svakoj visini.
- `season_sheet_smoke`: otvori / zatvori; kupovina s kartice i iz pop-upa; „Open on Home" otvori Home s
  poljem; sva stanja; `bloom_step` pozivi; RM: T3 odmah i tiho (P14), petlje stoje.
- `touch_scroll_seasons_smoke`: tap na puštanje otvara pop-up, povlačenje ga ne otvara, nema snapa.
- GUT `test_season_shop_states` (stanje iz savea; nijedan opis `SKU_SEASON_*` ne sadrži „Cosmetic only", N-25).
  Sonda i mješoviti smokeovi zeleni.
- Slike na 6 omjera (`seasons_matrix_capture.gd`, kad su prozori dozvoljeni).

**Gotovo je kad:** sve gore zeleno, FPS u budžetu, stara kartica obrisana bez preostalih referenci,
izvještaj `ugradnja/u1-seasons.md`. **Veličina: XL.**

### 6.5 U2 · Looks

**Izvor:** `design/ui-redesign/shop-looks/spec.md` § 11 (d69e746), `docs/04-experience/ui-redesign/shop-looks.md`.

**Pravi:** fajlovi iz § 5.2.
- `looks_rail.gd` (traka Pip / Meadow / Trail; skok odmah i naslov svijetli 1,2 s; vodoravno kroz
  `attach_rail`), `looks_filter_menu.gd` (All / Not yours yet / Yours), Spotlight.
- Mreža `GridContainer` s 2 kolone u `shop_page_looks.gd`; `shop_look_card.gd` zamjenjuje
  ShopCosmeticCard i ShopPremiumLookCard. Kartica pokazuje mirnu verziju, a svaka kartica je u drugoj
  sezoni (pitanje 11).
- `shop_look_window.gd`: peče binu i Pipa / stazu jednom, lijeno (atlas tek kad je kartica blizu
  vidljivog dijela, kao b24 #126).
- `look_sheet.gd` na `ShopSheet`: ‹ › (jedan `wear`, O6), Wear / Wearing / Take off
  (`GameState.equip_cosmetic` / `unequip_cosmetic`), poslije kupovine „Wear". Sir Pip ostaje za coine.
- `look_stage_pip.gd`: slojevi bine + UiPip; tap = potpis kao ItemPreview + `pip_pop` (L1 A); hod kao
  `SeasonField._walk_to` (vlastiti kod); ≤ 24 živa dijela.
- `look_stage_run.gd`: krila pejzaža (L3 A), okvir s `clip_contents` (ne `clip_children`),
  LaneBackground, RunTrailDecor (ukras svakih ~1,6 s, L2 A), UiPip na vrhu, kamera `LANE_TWEEN` 0,12,
  `SWAP_SEC` 0,22, Compare, tap na trake; bez paralakse (P6). Kadar kao ekran kamere (pitanje 10).
- `look_stages.json`, assets `assets/ui/redesign/looks/stages/<skin>/` i `looks/run/<sezona>/`.

**Mijenja:**
- `shop_page_looks.gd`, `looks_probe.gd`.
- `cosmetics.json`: nijanse ×2. Mijenja izgled runa, ne snagu.
- `item_preview.gd`: `pip_pop` na tap i u Ormaru („i u igri").
- Po potrebi `lane_background.gd`, `run_trail_decor.gd`, `trail_decor_art.gd` (samo da se ugrade u
  pregled).
- Svoje testove iz § 5.3.

**Briše:** `shop_cosmetic_card.gd`, `shop_premium_look_card.gd` (+ `.uid`). Prije toga provjeri reference
u `item_card.gd`, `ui_wardrobe.gd` i u smokeovima.

**Ostaje:** tačka NEW i `looks_seen`, put kupovine (`look_buy`, § 8.1), Ormar bez izmjena.
Sekcija **Album je sakrivena** (Golden Album kasnije). Sekcija Trail postoji ako je `b24-cosmetics-3`
spojen (podaci).

**Zvuk:** `wear` punom jačinom (P9; `look_try` = `wear`), `pip_pop` (L1 A), tap na ukras `ui_tap`
(P8), bez swisha (P7), otvaranje kartice `ui_open`. Ostalo po `novi-zvukovi.md` § Looks.

**FPS:** snimak runa 4,75 ms GPU / 1,59 ms main.
- Promjena sezone u pregledu kroz `LaneBackground.begin_theme/step_theme/finish_theme` (pravilo 12).
- Pejzaž: 1 tekstura iza + 1 ispred po krilu, samo trenutna + sljedeća sezona (pravilo 7).
- 1 animirani Pip po ekranu (mreža je mirna). Ekran ispod sheeta je sakriven (pravilo 5).
- Otvaranje sheeta: zastoj ≤ 6 ms. Bench `MM_ONLY=looks_run`, `look_stage`.

**Testovi:**
- `shop_looks_v3_smoke`: pravim dodirom kroz traku, filter, Spotlight i mrežu; kupovina u dva tapa;
  Wear / Wearing / Take off; poslije kupovine „Wear".
- `look_sheet_smoke`: ‹ ›, Compare, tap na trake, zvuk ukrasa, `pip_pop`, RM (trajanje sheeta, bez
  petlji).
- `touch_scroll_smoke` prilagođen mreži. GUT `test_look_stages` (svaki skin iz `cosmetics.json` ima
  binu) i `test_cosmetics_catalog` (nijanse ×2).
- `wardrobe_smoke` i `premium_pip_smoke` zeleni. Slike na 6 omjera.

**Gotovo je kad:** sve zeleno, FPS u budžetu, stare kartice obrisane, izvještaj `ugradnja/u2-looks.md`.
**Veličina: XL.**
**Može se podijeliti:** **U2-a** (traka, filter, mreža, kartica, sheet, Pip bina) i **U2-b** (snimak
runa: `look_stage_run.gd`, `assets/ui/redesign/looks/run/**`, `lane_background.gd`,
`run_trail_decor.gd`, `trail_decor_art.gd`). U2-b kreće kad U2-a objavi mjesto za binu u
`look_sheet.gd`.

### 6.6a U3a · Shop Boosters + Support

**Izvor:** `design/ui-redesign/shop-boosters/spec.md` § 1–6 (5424b2d, krug 7 odobren 29. 12.), `docs/04-experience/ui-redesign/shop-boosters.md`.

**Pravi:** fajlovi iz § 5.2.
- `booster_catalog.gd`: sekcije i redoslijed iz mockupa: „Arena helpers" (Merge Hint, Auto Merge) →
  „Run boosts" (Magnet, Loot Boost, Twin Seeds) → „Season boosts" (Loot Burst). Sekcija bez kartica se
  ne crta. Redovi 4 traka imaju `kind: levels` i `track` (`automerge`, `magnet`, `loot`, `twin`). Loot
  Burst nestane kad su sve besplatne sezone otvorene. Primjer boostera iz zalihe ostaje vani.
- `shop_booster_sheet.gd` na `ShopSheet`, samo za Merge Hint.
- `merge_hint_stage.gd` sa pravim `ArenaSeedChip`, `MergeHintMark`, `MuncherRig` i UiPip. `_process`
  radi samo dok je sheet otvoren. Muncher izblijedi na šavu petlje (B2 A). Bez iskri, bljeska, opruge,
  leta cvijeta i vela (P5). Pozornica Auto Mergea je U3b-ova.
  - RM: 3 mirne slike (drži / označeno / spojeno), smjena svake 2,4 s, bez pretapanja i bez zvuka.
    `Timer` 2,4 s, `_process` isključen, jedno crtanje po smjeni (pravilo 10). Isto rade 4 pozornice
    u U3b.
- `shop_loot_card.gd`: Loot Burst bez leta (P10). Kad je cilj dostignut, dugme vodi na Home (B3 B).
- Tokeni `ui_shop_boosters.gd`, assets `assets/ui/redesign/boosters/**`.

**Mijenja:**
- `shop_page_boosters.gd`, `boosters_probe.gd`.
- **Kartice 4 traka iz U3b: ugovor po putanji (izmijenjen 29. 12.).** Krug 7 nema jednu sekciju
  „Boosts": Auto Merge stoji u „Arena helpers" uz Merge Hint, a Magnet, Loot Boost i Twin Seeds u
  „Run boosts". Zato U3b više ne daje cijelu sekciju (bilo je `boost_track_section.gd` i
  `setup("shop")`), nego jednu karticu po traku:
  - putanja `res://scripts/ui/boosts/boost_track_card.gd`, statička funkcija
    `make_shop_card(track: String) -> Control` (`track` iz `GameState.UPGRADE_TRACKS`);
  - `shop_page_boosters.gd` za svaki red kataloga s `kind: levels` provjeri `ResourceLoader.exists`,
    pa zove `load(path).make_shop_card(row.track)` i karticu stavi u sekciju tog reda. Bez fajla red
    se preskoči, a prazna „Run boosts" se ne crta;
  - stranica pamti karticu pod id-om reda (`auto_merge`, `magnet`, `loot_boost`, `twin_seeds`), pa
    `get_card(id)` i `get_booster_card(id)` rade i za nju (testovi U3b);
  - `refresh()` stranice zove `refresh()` kartice (ako ga ima), da Shop pokaže nivo kupljen na Homeu;
  - naslove sekcija, redoslijed i razmake crta samo U3a; izgled, tap, kupovinu i put u Camp kartice
    traka radi samo U3b.

  Spec § 6b kaže da U3b daje i sekciju „Run boosts". Po planu naslove crta U3a, jer je katalog jedini
  izvor sekcija; izgled je isti. **U0a se ne mijenja:** sekcije su unutar stranice Boosters, a školjka
  zna samo za `ShopPage`. Zato U3a i U3b i dalje ne čekaju jedan drugog i ne dijele fajl. Ako U3b
  promijeni putanju ili ime funkcije, javlja U3a prije spajanja.
- `shop_page_support.gd`: `is_tab_visible()` vraća `true` i bez IAP-a (O1).
- `support_probe.gd`: očekivana vidljivost se mijenja, pa `iap_off_smoke` ostaje netaknut.
- `shop_booster_card.gd`: vinjeta se peče jednom.
- `shop_support_card.gd`, redoslijed: Free coins → napomena o Storeu → Remove Ads / Starter Pack (bez
  odbrojavanja 6 / 7 dana; bez IAP-a „Not available" + napomena) → Restore (sakriven bez IAP-a).
- `shop_free_coins_row.gd`: tačke; „done" bez odbrojavanja.
- `boosters.gd` samo ako katalog traži.
- Merge Hint se kupuje bez toasta (P11).

**Zvuk:** pregled je tih (B1 A). Ostalo po `novi-zvukovi.md` § Boosters / Support.

**FPS:** petlja Merge Hinta 3,63 ms GPU / 0,61 ms main; tap je izmjeren na ~10 ms, a cilj je ≤ 6 ms
(pravilo 6).
- Sheet se gradi i prvi put crta na ulasku u Shop ili pri prvom pogledu na tab Boosters, kroz
  `prewarm_step` (pravilo 15), ne na startu huba i ne na tap.
- T3 prsten i kristal idu u 2 frejma, T3 tekstura se dohvati unaprijed (`FlowerAssets.prefetch`,
  pravilo 16). `ArenaMeadowBg.prepare_step/is_prepared` (§ 8).
- Praskovi iz poola (pravilo 9). Pravilo 18 se mjeri na telefonu (UZ).
- Bench `MM_ONLY=merge_hint`.

**Testovi:**
- `shop_booster_sheet_smoke`: otvori / zatvori, petlja stane kad se sheet zatvori; RM: mirne slike
  svake 2,4 s, `_process` isključen.
- `shop_support_smoke`: IAP isključen i uključen, redoslijed, Restore.
- `touch_scroll_boosters_smoke`. `shop_booster_guard_smoke`, `iap_off_smoke` i `fixes_1016_smoke`
  zeleni. Redoslijed sekcija kao u mockupu. Tab Boosters radi i bez U3b: nema kartice Auto Mergea, a
  „Run boosts" se ne crta. Slike na 6 omjera.

**Gotovo je kad:** sve zeleno, tap Merge Hinta izmjeren (≤ 10 ms, cilj 6 ms), izvještaj
`ugradnja/u3a-boosters-support.md`. **Veličina: L.**

### 6.6b U3b · Boosts: 4 traka u Shopu i na Homeu

**Izvor:**
- Krug 7 Boosters mockupa, **odobren 29. 12.** (`claude/mock-shop-boosters-cf6204` @ `5424b2d`):
  `spec.md` § 1, § 2 (Staza, Tekstovi), § 2b, § 2c, § 4, § 6b i § 7; odluke 15–17 u
  `docs/04-experience/ui-redesign/shop-boosters.md`. Šablon sheeta Auto Merge (pozornica u petlji,
  nivoi 1–4, cijena) važi za sva 4 traka.
- Današnji Boosts sheet na Homeu:
  - `main_menu.gd`: `UPGRADE_KINDS` = magnet, loot, twin, automerge; `_build_upgrade_cards`,
    `_on_upgrade_buy`, `_flash_upgrade`, `_deny_upgrade`, `_route_missing_to_camp`;
  - `upgrade_card.gd`, `upgrade_price_button.gd`, `field_upgrades_button.gd` (dugme u ćošku polja).
- Prelaz u Camp FIX-TEL-9d (`boost_missing_to_camp_smoke.gd`).

**Pravi:** fajlovi iz § 5.2.
- `boost_track_sheet.gd` na `ShopSheet` (U0a): **jedan** sheet za sva 4 traka. Ima zaglavlje,
  pozornicu u petlji, nivoe 1–4 (trenutni i sljedeći), cijenu (★3 cvijeće + coini) i kupovinu. Isti
  sheet se otvara iz Shop › Boosters i iz Boosts sheeta na Homeu. Naslov pokazuje sezonu čiji se trak
  kupuje.
  - Dugme je `ShopBuyButton` u **dva tapa**, odakle god je pregled otvoren (odluka 15). Kupovina
    pokaže „−N" ispod coin chipa. Cijena na Home kartici i dalje kupuje jednim tapom, kao danas.
  - Pregled jednog boosta drži ostale boostove trke na Lv 0, bez obzira na nivoe igrača (odluka 16).
  - **Red ispod dugmeta** (sitni tekst, `autowrap`, mjesto za 2 reda):
    - otvoren iz Shopa: „Same price as in Boosts on Home."; s Homea: „Same price as in the Shop.";
    - **„Uses flowers saved for <sezona>."** umjesto toga, kad se kupovina može platiti, a troši ★3
      cvijeće ispod onoga što čuva sljedeća sezona (odluka 17);
    - na max nivou: „Top level. Each season has its own <boost> level."
  - **Zašto red „Uses flowers saved for …":** danas ga pokazuje samo Boosts sheet na Homeu
    (`main_menu.gd:669-682`). Kupovina iz pregleda taj sheet zaobilazi: u Shopu ga nema, a na Homeu ga
    pregled potpuno pokriva (`visible = false`). Bez reda u pregledu igrač bi potrošio cvijeće
    sljedeće sezone bez upozorenja (Pillar 2: igrač zna šta troši).
  - Uslov je isti kao `GameState.upgrade_uses_kept_flowers`, samo za jedan trak: cvijet nivoa je ★3,
    `upgrade_flower_reserve(type) > 0`, stanje je „može" i
    `stash[type] − UiCamp.upgrade_flower_cost(level) < rezerva`. Tekst je
    `UiHomeField.S_UPGRADE_USES_KEPT` s imenom sezone `GameState.next_locked_free_id()`, kao na Homeu.
    Računa se iz javnih funkcija; `game_state.gd` se ne dira.
- Pozornice. Za sve vrijedi: `_process` radi samo dok je sheet otvoren, pregled je tih (B1 A), bez
  efekata iz P5. Sadržaj, scenariji i brojevi su u `spec.md` § 2. Brojevi se čitaju iz funkcija igre,
  ne prepisuju se.
  - `boost_stage_automerge.gd`: mini Arena (pravi `ArenaSeedChip`, `ArenaAutoMergeBadge`, UiPip).
  - `boost_stage_run.gd`: zajednička staza za Magnet, Twin i Loot. Statični dio `LaneBackground` se
    jednom peče u teksturu, a skroluje se pomakom. Ima UiPip „top" rig, pickupe kao `coin_visual.gd` /
    `seed_visual.gd` bez fizike i HUD s 2 chipa. `lane_background.gd` (U2) i skripte runa samo čita.
  - `boost_stage_magnet.gd` (petlja 8,6 s): coini koje Pip ostavi iza sebe dolaze sami u dometu nivoa
    (`GameState.get_magnet_radius_for_level`).
  - `boost_stage_twin.gd` (11,5 s): od 25 sjemenki parova je round(šansa × 25) (`UiCamp.twin_chance`).
  - `boost_stage_loot.gd` (10,6 s): kraj trke, ladica `reward_tray.gd` s pilulom iz `loot_screen.gd`
    (`GameState.get_loot_multiplier_for_level`, `scale_loot_coins` / `scale_loot_seeds`).
- `boost_track_card.gd`: Shop kartica jednog traka, po šablonu ostalih kartica Boostersa (Shop v2):
  - mirna vinjeta (jedan frejm pozornice), „▶ Preview", oznaka „Lv 1 · reach 95" / „Off", crtice
    nivoa, `ShopBuyButton` s cvijećem + coinima;
  - tap van dugmeta otvara `BoostTrackSheet`;
  - U3a je učita po putanji, jednu karticu po redu kataloga (ugovor u § 6.6a). Auto Merge stoji u
    „Arena helpers", a Magnet, Loot Boost i Twin Seeds u „Run boosts". Na Homeu su sve 4 kartice u
    Boosts sheetu, redom `UPGRADE_KINDS`.
- `boost_missing_route.gd`: logika FIX-TEL-9d iz `main_menu._route_missing_to_camp`, premještena u
  jedan pomoćnik.
  - Redoslijed: `ui_denied`, shake dugmeta, pa
    `hub.show_missing_resources(GameState.upgrade_shortfall(kind))` → Camp s istaknutim onim što fali.
  - Zovu ga Shop kartica traka, sheet s pregledom (iz Shopa i s Homea) i Home Boosts sheet.
  - Odredište je uvijek Camp, **nikad Shop**. Ni oblačić „Need N more coins" iz Shopa se za ova 4
    traka ne koristi.
- Tokeni `ui_boosts.gd`, assets `assets/ui/redesign/boosts/**` (manifest `boosts.json`).

**Mijenja:**
- `upgrade_card.gd`: Home kartica zadržava izgled (spec § 2b). Dobija signal `preview_requested` na tap
  van dugmeta cijene; pritisak kartice ne smije uzeti tap dugmeta. Ugovor iz § 5.3 ostaje.
  `upgrade_price_button.gd` i `field_upgrades_button.gd` ostaju bez izmjena (spec § 6). U3b ih drži
  samo zato da ih u ovom talasu niko drugi ne mijenja.
- `main_menu.gd`, **samo** Boosts sheet:
  - tap na karticu otvara `BoostTrackSheet` (otvoren s Homea);
  - `_route_missing_to_camp` ide u `BoostMissingRoute`;
  - Boosts sheet ispod pop-upa je sakriven (pravilo 5); zatvaranje pregleda ga vraća.

  Ostatak Homea se ne dira.
- `scenes/main_menu.tscn` samo ako zatreba za pregled.
- **Kupovina** iz oba mjesta zove **iste** funkcije: `GameState.try_upgrade_magnet`,
  `try_upgrade_multiplier` (Loot Boost), `try_upgrade_twin` i `try_upgrade_automerge`. Nivo je zato
  isti, a `boost_up` i ponor `upgrade` idu kao danas.
  - Sezona dolazi iz `upgrade_sheet_season_id()`: na Homeu je to otvoreno polje, a u Shopu aktivna
    sezona. Provjeri da naslov sheeta pokazuje tu sezonu.
  - `game_state.gd` se ne dira. Ako zatreba izmjena, javi koordinatoru.

**Zvuk:**
- Kupljen nivo: `upgrade` + haptika 25, kao `_flash_upgrade` danas (P13, za sva 4 traka).
- Kad fali: `ui_denied` + shake, pa `ui_swipe` (prelaz u Camp).
- Tap na karticu: `ui_tap` + `ui_open`. Tap na čip nivoa: `ui_tap`.
- Pregled je tih (B1 A).
- Ostalo po `novi-zvukovi.md` § Boosters.

**FPS:**
- **Staza je izmjerena u mockupu** (krug 7, `spec.md` § 7, `bench/k7.*`): sheet sa stazom je 53–59 fps
  na laptopu (najteži je Magnet Lv 4, 19,0 ms po frejmu), Auto Merge 60 fps. Staza je ~25–40 % skuplja
  od mini Arene, jer se cijela površina skroluje svaki frejm.
- U Godotu još nije mjereno. Staza je isti `LaneBackground` kao u pravoj trci, samo 984 × 880, a trka
  je već u budžetu. Cilj je kao svugdje: GPU ≤ 5,5 ms, main + render ≤ 6 ms. Referenca su i snimak
  runa u Looksu (4,75 / 1,59) i petlja Auto Mergea.
- Statični dio staze je jedna pečena tekstura. Skroluje se pomakom (shader ili `region`), ne
  pomjeranjem čvorova. Pip je jedan animiran rig. Vinjete na Shop karticama su mirne (jedan frejm).
- Okvir sheeta i pozornice se pripremaju unaprijed, u komadima ≤ 2,5 ms po frejmu (pravila 6, 12,
  14), dok je otvoren tab Boosters u Shopu ili Boosts sheet na Homeu. Tap samo pokaže pripremljeno.
- Sprite-ovi su pečeni (pravilo 7), dijelovi se miču kroz `PartMotion` (pravilo 1), praskovi iz poola
  (pravilo 9).
- **RM:** mirne slike umjesto petlje, smjena svake 2,4 s, bez pretapanja i bez zvuka: Magnet 4, Twin 4,
  Loot 3, Auto Merge 3. `Timer` 2,4 s, `_process` isključen, jedno crtanje po smjeni (pravilo 10).
  - Isto radi Merge Hint u U3a, pa je ponašanje jedno za svih 5 pozornica.
  - Ranije je ovdje pisalo „petlja stoji i pokazuje krajnje stanje nivoa". Krug 7 to mijenja, jer
    igrač s RM i dalje vidi kako boost radi. U mockupu RM staze košta 0,19 ms JS po frejmu, kao
    prazna stranica.
  - Na Homeu crvena tačka na pločici Boosts miruje. U Campu prsten stoji, bez tresa, čekanje je 0,3 s.
- Bench `MM_ONLY=auto_merge`, `boost_magnet`, `boost_twin`, `boost_loot` (`redesign_real_boosts_bench.gd`).

**Testovi:**
- `boost_missing_to_camp_smoke`, proširen. Ulazi: Shop kartica traka, sheet s pregledom (otvoren iz
  Shopa i s Homea) i Home Boosts sheet. Tri slučaja Campa (cvijet postoji / nema ga / fale samo
  coini), dupli tap = jedan prelaz, otkazivanje kao danas. Uvijek Camp, nikad Shop.
- `upgrade_sheet_v2_smoke`: Home kartica ista, tap van cijene otvara pregled, cijena kupuje jednim tapom
  (imena ostaju).
- `boost_track_sheet_smoke`:
  - sva 4 traka, nivoi 1–4, kupovina u dva tapa, zatvaranje (povlačenje, Esc, X);
  - ostali boostovi trke na Lv 0; pregled tih (0 zvukova za cijelu petlju);
  - brojevi iz funkcija igre: Magnet Lv 1–4 = 5 / 6 / 7 / 14 coina, Twin 2 / 4 / 6 / 8 parova od 25,
    Loot 15 / 18 / 21 / 24 od 12;
  - red ispod dugmeta: „Same price …" iz Shopa i s Homea, „Uses flowers saved for …" kad kupovina
    zadire u rezervu, tekst za max nivo;
  - RM: mirne slike svake 2,4 s, `_process` isključen.
- **„Kupovina iz Shopa i s Home daje isti nivo"** (`boost_same_level_smoke` + GUT `test_boost_tracks`):
  - kupi u Shopu, pa Home kartica pokazuje novi nivo, i obrnuto;
  - ista sezona na oba mjesta;
  - `boost_up` jednom po kupovini.
- `touch_scroll_boosts_smoke` pravim dodirom: tap na karticu dok se lista skrola ne otvara sheet.
- Zeleni: `boost_price_smoke`, `upgrades_per_season_smoke`, `loot_boost_twin_smoke`,
  `home_field_overlay_smoke` i `season_meadow_smoke`. Tuđi `rarity_marks_smoke`, `fixes_1016_smoke` i
  `text_clip_audit_smoke` ostaju zeleni bez izmjena (ugovor).
- Slike na 6 omjera: kartice traka u Shopu, Home Boosts sheet, sheet s pregledom za sva 4 traka (red
  „Uses flowers saved for …" u dva reda, `png/magnet-kept.png`).

**Zavisnosti:**
- U0a (`ShopSheet`, `ShopBuyButton`), U0b, U5.
- Preduslov `b24-run`, jer dira `upgrade_price_button.gd` i `upgrade_sheet_v2_smoke.gd`.
- **Krug 7 Boosters mockupa spojen u integraciju** (spec i art pozornica). Odobren je 29. 12.
  (`5424b2d`), ali 29. 12. još nije u integraciji.
- Ne čeka U3a.

**Gotovo je kad:** sve zeleno, FPS 4 pozornice izmjeren i u budžetu (prozor van ekrana), izvještaj
`ugradnja/u3b-boosts.md`. **Veličina: XL.**

### 6.7 U4 · Journal

**Izvor:** `design/ui-redesign/journal/spec.md` § 9 (9aff0d4), `docs/04-experience/ui-redesign/journal.md`.

**Pravi:** fajlovi iz § 5.2.
- `collection_journal.gd` postaje školjka: zaglavlje, segment s 3 taba, `JournalFrameStyle` (okviri:
  osnovni, Pressed Petals, Night Sky; Golden ne).
- Album: `journal_album.gd` (knjiga, swipe lista stranice; dok je knjiga otvorena
  `hub.set_swipe_enabled(false)`; prag kao `swipe_pager.gd`, O4) i `journal_page.gd`.
- Kartice i navigacija: `journal_flower_card.gd`, `journal_season_rail.gd` (vodoravno kroz
  `attach_rail`), `journal_contents.gd`, `journal_index.gd`.
- Okret stranice: `journal_page_turn.gdshader`, bez SubViewporta (pravilo 8).
- Traka i zaglavlje su pravi čvorovi iznad ScrollContainera.
- Collect N; „See in the Shop" bez cijene.
- Popravke iz b24 pregleda: #2 (tap kroz zalijepljeno zaglavlje), #6 („This week" ne skraćuje ime),
  #7 (zaglavlje prati papir okvira), #11b (T2 tekstura unaprijed), #13 (detalj ne klizi preko tabova).
- **N-17 (bug review faza 1b):** bedž „This week" (i NEW) ne smije se crtati preko zalijepljenog
  zaglavlja sezone.
  - Danas je bedž dijete reda sa `z_index = 2` (`collection_journal_row.gd:183`), a redovi su u
    `ListScroll` (z 1). Apsolutni z bedža je zato 3, a zaglavlja (`collection_journal.gd:692`) 2, pa
    žuta pilula prekrije „x / 6 kept".
  - U novom Journalu zaglavlje i traka sezona su iznad svih bedževa kartica i redova: bedževi bez
    vlastitog `z_index`, ili zaglavlje s većim z.
  - Stari red se briše, pa se posebno ne popravlja.

**Mijenja:**
- `flower_detail_sheet.gd`: detalj pokriva samo stranicu Journala, chrome huba radi (#13). Stranica
  ispod je sakrivena (pravilo 5). U velikoj slici je 16 čestica (J1 A).
- `journal_claim_fx.gd`: pilula; nagrade trepere u svojoj fazi (P15).
- `ui_journal.gd`, `flower_notes.json`, kuke huba u školjci (`hub_prewarm_step` gradi sljedeću
  stranicu u komadima), `journal_probe.gd`, svoje testove iz § 5.3.
- `game_state.gd`: **samo** funkcija koja preuzme N nagrada (`claim_journal_t3` za svaku) uz jedan save.

**Briše:** `collection_journal_row.gd` (+ `.uid`) i stare dijelove kostura, na kraju, kad su testovi
zeleni.

**Zvuk:**
- `journal_page`: okret stranice (grupa `nav`).
- `journal_season`: skok na poglavlje (J3 A).
- `collect_all`: Collect N, utiša ostalo −6 dB na 1 s.
- Coini idu kroz `hub.show_harvest_from` → `reward_tick` (P16).
- Pečat „Complete" je tih (J2 A).
- Toastovi kroz PopupToast (`ui_toast`), najviše 2 (O5).
- Otvaranje i zatvaranje detalja kao danas.

**FPS:** stranica 4,50 ms GPU / 0,16 ms main; okret 5,06–5,20; claim / Collect N 4,30 / 4,38; detalj
4,79 / 4,06.
- Njihanje je shader na `Sprite2D` (pravilo 2). Hero je pečen u 1 sloj.
- Sljedeća stranica se gradi u komadima (pravilo 12).
- Bench claima A / B / C (`journal_claim_capture.gd`): B − A ≤ 1,5 ms.
- Bench `MM_ONLY=journal_page`, `page_turn`, `claim`, `detail`.

**Testovi:**
- `journal_book_smoke`: 3 taba, listanje swipeom i tapom, skok na sezonu, tap kroz traku i zaglavlje ne
  prolazi (#2).
- `journal_collect_smoke`: Collect N, jedan save, coini u brojač.
- `touch_scroll_journal_smoke` pravim dodirom.
- `journal_detail_smoke` korak 7 (N-17): red ili kartica sedmice pod zalijepljenim zaglavljem;
  apsolutni z bedža ≤ z zaglavlja.
- Postojeći Journal smokeovi prilagođeni. `ember_fen_smoke` zelen preko sonde.
- RM: okret stranice bez pokreta, čestice stoje. Slike na 6 omjera.

**Gotovo je kad:** sve zeleno, FPS u budžetu, `collection_journal_row.gd` obrisan, izvještaj
`ugradnja/u4-journal.md`. **Veličina: XL.**
**Može se podijeliti:** **U4-b** (detalj i nagrade: `flower_detail_sheet.gd`, `journal_claim_fx.gd`,
Collect N i funkcija u `game_state.gd`) i **U4-a** (sve ostalo). U4-b kreće kad U4-a objavi API
stranice (`journal_page.gd`).

### 6.8 UZ · Završni korak

1. **Zvuk:** u `sounds.json` i `scripts/audio/sfx_gen.py` (`SOUNDS`) obriši `"pending"` za
   `journal_page`, `journal_season`, `collect_all` i `bloom_step`. Tada `audio_smoke` traži poziv u
   kodu (U1, U4). `amb_shop_seasons` ostaje opcionalan i isključen (P3). Budžet zvuka je danas
   7927 / 8192 KB.
2. **Dokumenti:** unosi *Za katalog* iz izvještaja paketa → `greske-katalog.md` (#300–379); unos u
   `changelog.md`; linkovi u `docs/05-technical/_index.md` i `docs/04-experience/_index.md`; status
   ovog plana → `zatvoreno`.
3. **Ostaci:** stari fajlovi su obrisani i nema referenci (`grep` za `SeasonPackCard`,
   `ShopCosmeticCard`, `ShopPremiumLookCard`, `CollectionJournalRow` i `preload` putanje). Nema
   osamljenih `.uid` / `.import`.
4. **Pun test:** cijeli GUT; `smoke-all.ps1 -CleanSave -Workers 1` (pod opterećenjem neki smokeovi
   trepere); mješoviti smokeovi i `text_clip_audit_smoke`.
5. **Prozori** (van ekrana; dozvoljeni od ~14:30 28. 12.): FPS na pravim ekranima (`redesign-bench.ps1 -Script ...` po
   paketu); slike na 6 omjera (`screen-matrix.ps1` + skripte paketa); `phone-like-run.ps1`. Telefon
   (`phone-perf-run.ps1`) kad se zna model; do tada vlasnik sam proba build na svom telefonu (F1).
6. **Veličina paketa:** `--export-pack` prema mjerenju iz U5; mora biti u dogovorenom budžetu.
   `release-check.ps1` (kapija za AAB) pokreće onaj ko pravi build, poslije UZ.

**Stanje (2027-01-02, grana `claude/redesign-uz` od `d370cae`):**
- t. 1 je urađena: 4 efekta bez `"pending"`, ambijent izbačen iz igre i kataloga (P3), kapija javlja 0 pending.
- t. 3 je urađena: stari fajlovi i reference su provjereni, obrisane su 4 mrtve dev skripte.
- Testovi: GUT 930/930 i 28 smokeova zvuka i UI-ja.
- Ostaju t. 2, t. 4 (pun `smoke-all`), t. 5 i t. 6.
- Izvještaj: [[04-experience/ui-redesign/ugradnja/uz-zavrsni|uz-zavrsni]].

**Veličina: M.**

## 7. Redoslijed spajanja na `claude/next-build-integration-88396f`

1. **Talas 0:** preduslovi iz § 4 redom 1–14. Poslije toga GUT + `smoke-all -CleanSave` zeleni.
   Gotovo 29. 12. na `6b9a851`.
2. **Talas 1**, bilo kojim redom jer ne dijele fajlove. Preporuka je **U0b → U5 → U0a**: U4 čeka samo
   U0b i U5, pa Journal kreće najranije. Poslije svakog spajanja ide GUT + smoke-all.
   **Krenuo 29. 12. u ~02:00 od `6b9a851`**, sva tri paketa paralelno.
3. **Talas 2**, kako koji završi (ne dijele fajlove). Prije spajanja paket napravi `merge` integracije u
   svoju granu i pusti svoje testove + mješovite. Integraciona sesija poslije spajanja pusti pun
   smoke-all.
   - U3a i U3b se spajaju bilo kojim redom (kartice traka se uključe po putanji, § 6.6a).
   - U3b kreće kad je krug 7 (odobren 29. 12., `5424b2d`) spojen u integraciju. Ako kasni, ostatak
     talasa 2 ide bez njega, a UZ čeka U3b.
4. **Talas 3:** UZ na integraciji (ili na svojoj grani od vrha integracije, pa spajanje).

## 8. Rizici i pitanja

### 8.1 Analitika

- Novih događaja nema. Analitički fajlovi su u „niko ne dira" (§ 5.1).
- `look_view` (Looks pitanje 8): **ne** (odgovor 2026-12-28). U ovom buildu nema novog događaja.
- Kupovine moraju ići **istim putem kao danas**, inače se izgubi analitika:
  - izgled: `GameState.buy_cosmetic_with_coins` → `look_buy {it, c, d}` i ponor `look`;
  - sezona: `IAPManager.buy_with_coins` → `season_unlock` i ponor `season`;
  - booster: ponor `shop`;
  - 4 traka (Auto Merge, Magnet, Twin, Loot Boost): `try_upgrade_*` → `boost_up` i ponor `upgrade`, isto iz Shopa i s Homea;
  - Journal: `claim_journal_t3`, isti izvor coina.
- U0a test toka kupovine provjerava da se analitika i dalje zove (GUT `test_shop_purchase_flow`).

### 8.2 Save

- Nijedan paket ne dira `SAVE_VERSION`.
- Wear / Take off iz Shopa ide kroz postojeće `equip_cosmetic` / `unequip_cosmetic` (save Ormara ide u
  pozadini kad se spoji F3).
- „Open on Home" = postojeći `GameState.open_home_season_field()`.
- Collect N: jedan save za N nagrada (U4), ne N saveova.
- `looks_seen`, `season_ready_seen` i `weekly_seed` ostaju kako jesu.
- Ako paket treba novi ključ (npr. zadnja stranica Journala), ključ je opcionalan, bez promjene verzije
  (obrazac `looks_seen`), i upisuje se u izvještaj.

### 8.3 Pillar 2 (Fair F2P)

U redu kako je odobreno, uz ove uslove:
- Traka od 3 s je prozor za drugi tap, ne tajmer prodaje (P1).
- Bez popusta, tajmera i „limited". Starter Pack nema prozor od 7 dana i nema odbrojavanja.
- Bez IAP-a Support pokazuje „Not available" + napomenu, nikad lažno dugme.
- „See in the Shop" u Journalu je bez cijene.
- Coming soon kartica je bez datuma.
- Loot Burst nestane kad više ne pomaže.
- Nijanse ×2 i bine su samo izgled, ne snaga.
- Free coins (rewarded) je opcionalan i bez odbrojavanja.
- Kad za trak boosta fali cvijet ili coini, igra vodi u Camp, gdje se to zarađuje igranjem, i to iz
  Shopa i s Homea (FIX-TEL-9d). Nikad u Shop.
- Pregled boosta pokazuje „Uses flowers saved for …" kad kupovina troši cvijeće koje čuva sljedeća
  sezona, isto kao Boosts sheet na Homeu (odluka 17, § 6.6b).
- Opis plaćenih tema ne kaže „Cosmetic only", jer tema donosi punu sezonu s nagradama (N-25, § 6.4).
- Cijene i ekonomija se ne mijenjaju.

### 8.4 Stari ekrani koji se brišu

| Fajl | Briše | Ko još koristi (provjeriti prije brisanja) |
|---|---|---|
| `season_pack_card.gd` | U1 | `plant_frame_fit_smoke`, `rarity_colors_home_smoke`, `rarity_marks_smoke` (U1 ih prilagodi) |
| `shop_cosmetic_card.gd`, `shop_premium_look_card.gd` | U2 | `premium_pip_smoke`, `coin_offers_smoke` (sonda) |
| `collection_journal_row.gd` | U4 | Journal smokeovi |
| stari kod `_queue_*` | U1, U2, U3a u svojim stranicama | — |
| `main_menu._route_missing_to_camp` | U3b (premješta u `boost_missing_route.gd`) | `boost_missing_to_camp_smoke` |

`shop_flower_portrait.gd` ostaje (koristi ga kartica boostera). UZ provjerava da ništa nije ostalo
(§ 6.8).

### 8.5 Reduce motion

- Svaki novi pokret ide kroz UiMotion (tokeni iz U0b) i nijedan ekran nema svoju RM logiku.
- RM petlje stvarno stoje (pravilo 10): shader `still = 1`, `_process` isključen, ambijent bez čestica.
- Pop-up sezone uz RM odmah pokaže T3 i tih je (P14).
- Pozornice pregleda boostera (Merge Hint, Auto Merge, Magnet, Twin, Loot) uz RM pokazuju mirne
  slike koje se smjenjuju svake 2,4 s, ne jednu stajaću sliku (krug 7).
- tabSwitch je bez pomaka (K7). Okret stranice postaje pretapanje.
- Nagrade lete kao 1 komad.
- Svaki paket provjerava RM u svom smokeu. Rupe iz `pokret-i-zvuk.md` § 3 zatvara paket kojem ekran
  pripada.

### 8.6 Veličina paketa i memorija

- **Veličina AAB-a je najveći otvoreni rizik**: niko je nije mjerio. ~77 Mpx pečenih slika u ASTC 4×4 je
  ~77 MB uz današnjih 72,8 MB. U5 mjeri i predlaže format po grupi (§ 6.3). **Budžet je
  +25 MB AAB-a** (§ 8.9) i ponovo se gleda poslije mjerenja U5.
- Memorija: teksture samo dok je ekran otvoren, najviše trenutna + sljedeća sezona (pravilo 7). Pip
  atlasi lijeno (b24 #126). „Mali RAM" način (M1, D4) se poštuje.
- Laptop ima 6 GB: broj sesija određuje koordinator po RAM-u, po jedan Godot u svakoj.

### 8.7 FPS na telefonu

- Sva mjerenja su s laptopa. Procjena za telefon je 2–3× GPU, pa su ekrani blizu 5 ms GPU (lista
  sezona, okret stranice, detalj) najrizičniji.
- Vlasnik sam proba build na svom telefonu; model još nije poznat. Mjerenje (F1,
  `phone-perf-run.ps1`, komplet je spreman) čeka model.
- Prvo crtanje (`redesign-first-draw.ps1`) i cijena VRAM crtanja sada mogu ići (prozori van ekrana).
- Pozornice staze u U3b (Magnet, Twin, Loot) izmjerene su samo u mockupu: 53–59 fps na laptopu,
  ~25–40 % skuplje od mini Arene. U Godotu ih mjeri U3b.

### 8.8 Ostalo

- **ThorVG:** SVG art još nije crtan u Godotu. Prva provjera je u U5, prije talasa 2.
- **Sukobi preduslova:** u kodu `shop_screen.gd` (b24-rewarded), `item_preview.gd`,
  `upgrade_price_button.gd`, `audio_smoke.gd`, `reduce_motion_smoke.gd`, plus katalog i changelog
  (§ 4). Rješava ih integraciona sesija prije talasa 1.
- **Interfejs U0a / U0b:** imena kuka huba su fiksna u ovom planu (§ 6.2). Ako ih U0b promijeni,
  javlja U0a i U4 prije spajanja.
- **Nijanse ×2** mijenjaju i izgled runa kod igrača koji već imaju nijansu. To je namjera (pitanje 1),
  ali vlasnik to vidi u buildu.
- **Coming soon** kartica (Ember Fen) obećava sadržaj, pa je bez datuma.
- **Krug 7 Boosters mockupa** je odobren 29. 12. (`5424b2d`), ali još nije u integraciji. Spaja ga
  integraciona sesija prije starta U3b; ako kasni, ostali paketi idu bez njega.
- **Ugovor U3a / U3b** (§ 6.6a) je izmijenjen 29. 12.: umjesto jedne sekcije, kartice traka po
  putanji `boost_track_card.gd`. Promjenu putanje ili imena funkcije U3b javlja U3a.
- **Sezona boostova:** na Homeu se kupuje za otvoreno polje, a u Shopu za aktivnu sezonu
  (`upgrade_sheet_season_id()`). Ako igrač gleda polje druge sezone, Shop i Home pokazuju različite
  nivoe, pa naslov sheeta mora jasno reći o kojoj je sezoni riječ.
- **`text_clip_audit_smoke`** hvata isječen tekst na novim ekranima. To je stvarna greška paketa, ne
  testa.

### 8.9 Pitanja za vlasnika i odgovori (2026-12-28, preko koordinatora)

1. **Budžet veličine paketa** za art redizajna: **najviše +25 MB AAB-a.** Koordinator je odlučio na
   osnovu vlasnikove dozvole („ako se odlučiš na nešto bitno, radi"). Budžet se ponovo gleda poslije
   mjerenja U5, prije talasa 2.
2. **`look_view`** (Looks pitanje 8): **ne.**
3. **Prozori:** od ~14:30 28. 12. **opet dozvoljeni**, van ekrana i uz `--audio-driver Dummy`. FPS na
   pravim ekranima, slike na 6 omjera i `phone-like-run` sada mogu ići (§ 2, tačka 4).
4. **Telefon (F1):** vlasnik sam proba build na svom telefonu. Model još nije poznat, pa
   `phone-perf-run.ps1` čeka.

## 9. Šta nije u ovom buildu

- **Golden Album** (okvir i Looks sekcija Album): radi se posljednji. Sekcija je sakrivena.
- Stranice festivala i 9. sezone u Journalu: pojave se samo ako postoje podaci (sada ne).
- Ambijent Shopa `amb_shop_seasons` (P3) i paralaksa u Looksu (P6).
- Novi analitički događaji (`look_view`: ne).
- R1–R7, F2, M2–M5: odvojene odluke, nisu dio ovih paketa.

## Povezano

- [[06-production/scope-i-granice|scope-i-granice]] · [[06-production/CHECKPOINT|CHECKPOINT]] ·
  [[01-vision/design-pillars|design-pillars]]
- [[pitanja-zvuk-pokret-fps]] · [[vizuelni-jezik]] · [[pokret-i-zvuk]] · [[novi-zvukovi]]
- [[fps-budzet-godot]] · [[greske-katalog]]
- Mockupi: `shop-seasons.md`, `shop-looks.md`, `shop-boosters.md`, `journal.md` (u
  `docs/04-experience/ui-redesign/` poslije talasa 0)
