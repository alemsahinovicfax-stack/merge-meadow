---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-24, pristupacnost, rijetkost, ui, settings]
povezano: [dizajn-sljedeci-talas, cd-brief-rijetkost-oblik, pristupacnost, scope-i-granice, CHECKPOINT]
ai_sažetak: "Build 24 · #10 Rijetkost oblikom (K10): uz boju rijetkosti mali znak — Common tačka, Rare romb, Epic kristal — u gornjem lijevom uglu okvira (disk: na rubu gore lijevo; Journal: ispred imena); crta ga jedna funkcija UiPalette.draw_rarity_mark (bez tekstura); Camp, Journal, Shop, popupi, korpa, Level Path, Home kartica, ne Arena i run; Settings → Gameplay „Rarity shapes“ po defaultu uključeno."
---

# Build 24 · Rijetkost i oblikom, ne samo bojom (K10)

> Pod-plan za korak **P9 / #10** iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 8.10; art brief [[06-production/build-23/cd-brief-rijetkost-oblik|cd-brief-rijetkost-oblik]].
> Vlasnik je rad tražio 2026-12-25 (glavna sesija „Plan popravki bagova igre“). Grana `claude/b24-arena-c9892b`; u master spaja glavna sesija kad vlasnik kaže.
> Roditelj: [[06-production/_index|produkcija]] · scope: [[06-production/scope-i-granice|scope-i-granice]] (red „Build 24 · Sjemenka sedmice + rijetkost oblikom“).

## 1. Zašto

Rijetkost se od FIX-TEL-8 vidi samo bojom. Plava (Common) i ljubičasta (Rare) pozadina imaju kontrast 1,04 : 1, pa su u sivoj slici ista boja, a miješaju se i kod najčešćih oblika daltonizma. Zvjezdice se ne vraćaju (odluka vlasnika); oblik je drugi kanal uz boju.

## 2. Šta igrač vidi

| Rijetkost | Znak |
|---|---|
| Common | **tačka** (krug) |
| Rare | **romb** |
| Epic | **kristal** (šesterougao sa šiljkom gore i dolje i jednom svjetlijom fasetom) |

Ispuna `RARITY_DEEP_*`, obrub 3 px krem `#FFF8F0`. Pravougaon okvir: gornji lijevi ugao, uvučeno 10 px. Okrugao disk: na rubu gore lijevo (45°). Journal red: ispred imena, na visini imena.

| Mjesto | Gdje tačno | Veličina |
|---|---|---|
| Camp čipovi Seeds i Flowers | okvir crteža u čipu (`CampArtFrame`) | 30 |
| Camp Trade bar | okvir izabrane vrste | 24 |
| Camp kartica sezone | okvir cvijeta (128) i plaćene pločice (100) | 30 / 24 |
| Journal | ispred imena u redu (otkriven red; zaključan red je siv i nema znak) | 30 |
| Shop | portret cvijeta | 30 |
| Popupi | čip nagrade (Loot, Level Path nagrada) | 30 |
| | „You need more seeds!“ pločica | 30 |
| | cijena boosta (disk 100) | 24 |
| Korpa | dugme na Home polju (okvir 84) i pločice u pickeru | 24 / 30 |
| Level Path | disk cvijeta ispod zaključanog sanduka | 24 |
| Home kartica sezone | šest diskova rostera (ne pod velom zaključane sezone) | 24 |
| **Ne:** Arena, run | do 200 sjemenki odjednom / sve leti | — |

Settings → Gameplay: **Rarity shapes**, podnaslov `Shows a shape next to each rarity color.` Po defaultu uključeno (Q9). Isključivanje djeluje odmah, bez ponovnog otvaranja ekrana.

## 3. Kod

- `UiPalette.draw_rarity_mark(ci, center, rarity, size)` — jedina funkcija koja crta znak: **jedan mesh s bojama vrhova** (`rarity_mark_mesh`, keširan po rijetkosti i veličini; ispuna → 1,2 px prelaz → krem obrub → 1,2 px u providno, faseta za Epic) kroz `RenderingServer.canvas_item_add_triangle_array`. Bez tekstura i shadera. `rarity_mark_points(r)` (normalizovan obris), `rarity_mark_center_in_rect` / `_on_disc`.
- Prekidač je `UiPalette.rarity_shapes` (statična varijabla, ne `GameState`): `UiPalette` koriste i `-s` skripte bez autoloada (greske-katalog #108). Postavlja ga `UiSettings.apply`, ključ `rarity_shapes` u `settings.cfg`.
- Svaki čvor koji crta znak je u grupi `UiPalette.RARITY_MARK_GROUP`; promjena prekidača zove `queue_redraw` na grupi.
- `RarityMark` (`scripts/ui/rarity_mark.gd`) — znak kao čvor za okvire koji su StyleBox: `RarityMark.attach(host, rarity, size)` (ugao hosta, kao `NotifyDot.attach`; korpa na polju) i `RarityMark.inline(rarity, size, gap)` (dijete Containera; Journal: ispred imena). Inline znak zauzima mjesto samo dok je prekidač uključen, pa isključen prekidač vrati imenu cijelu širinu.
- Smoke / testovi: `UiPalette.rarity_mark_probe` upisuje svaki nacrtan znak u `rarity_marks_drawn` (id čvora → rijetkost).

## 4. Testovi

| Test | Šta provjerava |
|---|---|
| GUT `test_rarity_mark` (6) | tri različita poligona (krug / 4 / 6 tačaka, nijedan nema 5 krakova); mesh: jedna boja po vrhu, centar + 4 prstena (+ faseta), svi indeksi u opsegu, vanjski prsten providan, znak ne izlazi iz svog kvadrata, keš; veličine 30 / 24; ugao uvučen 10 i disk na 45°; čvor crta znak, isključen prekidač → ništa; `UiSettings`: default uključen, tekstovi, `apply` odmah precrta grupu |
| Smoke `rarity_marks_smoke` (pravi hub) | znak na svakom mjestu iz tabele, s tačnom rijetkošću (Camp Seeds / Flowers / Trade bar / kartica sezone, Journal, Shop, čip nagrade, „need seeds“ pločica, cijene u Boosts, korpa na polju i u pickeru, Level Path, Home kartica); Journal: znak ispred imena, na visini imena, ne preko slova, zaključan red bez znaka; ikone tabova i coin čip bez znaka; Arena i pickup u runu bez znaka; Settings kroz zupčanik, dodir prstom isključi → nigdje se ništa ne crta i Journal vrati mjesto imenu, ponovo uključi → znakovi su tu |
| Povezani smokeovi (45 / 45, `-Workers 1`) | Camp (15), Journal (4), Shop (5), Loot (5), Level Path (2), korpa (2), Boosts (3), `rarity_colors_camp` / `_home`, `settings_screen`, `settings_slider_touch`, `plant_frame_fit`, `notify_dots`, `text_clip_audit`, `home_layout`, `season_home`, `weekly_seed` |

## 5. FPS (A/B, `perf_suite_bench`, `MM_RARITY_SHAPES=0/1`)

Pravi hub 1080 × 1920 (SubViewport, vsync isključen), scenariji `hub`, `home`, `camp`, `journal`; po dva prolaza uključeno / isključeno, naizmjence, jedan proces u isto vrijeme. Prosjek frejma u ms, draw pozivi po frejmu.

| Scenarij | Prva verzija (5 komandi po znaku): ms uklj. / isklj. · draw | Konačna (1 mesh po znaku): ms uklj. / isklj. · draw |
|---|---|---|
| Home kartica sezone (`hub_home_idle`) | 8,30 / 7,70 · **137 / 88** | 7,62 / 7,37 · **94 / 88** |
| Camp Seeds (`hub_camp_idle`) | 6,03 / 5,75 · **193 / 136** | 5,65 / 5,39 · **143 / 136** |
| Camp Flowers skrol | 7,64 / 6,75 · **242 / 158** | 6,40 / 6,55 · **168 / 158** |
| Journal (`hub_journal_idle`) | 5,13 / 4,43 · **128 / 88** | 4,42 / 4,31 · **93 / 88** |
| Home polje (korpa, Boosts) | 5,76 / 5,53 · **132 / 83** | 5,51 / 5,61 · **89 / 83** |
| Arena (znak se ne crta) | 5,28 / 4,71 · 88 / 88 | 5,12 / 4,90 · 88 / 88 |
| **Prosjek 22 scenarija** | **+0,30 ms** | **+0,09 ms** (šum; 7 scenarija brže uključeno) |

- Prva verzija je crtala svaki znak s 5 komandi (2 poligona, 2 AA linije, faseta). Nijedna se nije spajala s drugim crtanjem, pa je to bilo **+49 do +84 draw poziva** po ekranu (Camp skrol +84).
- Konačna verzija crta jedan mesh s bojama vrhova po znaku. To je **+1 draw poziv po znaku na ekranu** (Home kartica +6, Camp +7, Journal +5), a izgled je isti (slike `k10_*`).
- Mjerenje: `MM_RARITY_SHAPES=0/1 MM_ONLY=hub,home,camp,journal` + `perf_suite_bench.gd`, van ekrana, bez zvuka.

## 6. Odluke za vlasnika (uzete preporuke, rad nije čekao)

- **Uključeno po defaultu** (Q9).
- **Art crtan kodom u stilu igre** (oblici iz briefa, boje `RARITY_DEEP_*`, krem obrub) dok ne stigne CD paket `design_handoff_rarity_marks`; tada se mijenjaju samo tačke poligona u `rarity_mark_points`.
- **Znak je na okviru crteža u Camp čipu**, ne na uglu cijelog čipa: isto mjesto kao u Trade baru i na kartici sezone, a ugao čipa je 10 px dalje od crteža.
- **Journal: znak ispred imena, ne u uglu reda.** Ime počinje 31 px od lijeve i 27 px od gornje ivice reda, pa bi znak u uglu (10–40 px) pokrio prvo slovo (smoke je to uhvatio). Ispred imena ostaje gore lijevo i čita se kao legenda: „◆ Barn Tulip“.
- **Čip nagrade: 30, ne 40.** Disk čipa je 92 px; znak 40 je na slici pokrivao četvrtinu crteža. Konstanta 40 obrisana (nigdje drugo nije trebala).
- **Disk dobija znak na rubu gore lijevo** (krug nema ugao); pravougaonik u uglu, uvučeno 10.
- **Coin čip, ikone tabova, zaključani redovi i sezone pod velom nemaju znak** (nemaju rijetkost ili je ne otkrivaju).
- **Popup „You need more seeds!“ je popup, ne Arena** (brief § 3.2), pa ima znak.
- **Jedan mesh po znaku, ne poligoni + AA linije:** prva verzija je dodavala do 84 draw poziva po ekranu, konačna 5–10 (§ 5).
- **Starter pack kartica u Shopu** (pet malih diskova sjemena) nema znak: nije na listi iz briefa, a Starter pack se u v1 ne prodaje.

## 7. Status

| Korak | Commit | Status |
|---|---|---|
| K10 kod, GUT, smoke, FPS A/B | vidi `git log` grane | gotovo |

Slike (ne commitaju se): `docs/06-production/build-24/arena-slike/k10_*.png` (u boji i kroz sivi filter) — `game/scripts/dev/rarity_marks_capture.gd`.
