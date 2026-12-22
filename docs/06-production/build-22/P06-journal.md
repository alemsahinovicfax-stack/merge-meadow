---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-22, journal, album, nagrada, touch]
povezano: [plan-build-22a, collection-journal]
ai_sažetak: "Build 22 P6 (izmjene 8, 16): Journal pri ulasku ne skrola do novog cvijeta (lista od vrha, sezona na vrhu cijela na ekranu); ★3 cvijet u Albumu čeka tap na kristal (sjaj, iskrice, titranje, „Tap!“; Reduce motion: mirna zlatna ivica) i daje jednom 30 / 60 / 120 coina; brojač Journala broji i spremne nagrade; Journal lista skrola prstom preko dugmadi (TouchScroller)."
---

# P6 — Journal: bez skrola · ★3 claim

## Cilj

- **8:** kad se otključa novi cvijet i igrač uđe u Journal, lista ne skrola do njega. Sezona na vrhu (trenutno prikazana) mora biti cijela na ekranu.
- **16:** ★3 cvijet se claima tapom na njegovu sliku. Treba animacija (boje, čestice, titranje), mirna verzija uz Reduce motion i test pravim touch eventom.

## Stanje u kodu (prije)

- `collection_journal.gd` `_begin_visit`:
  - našao je prvi NEW red i učitao sezone do njega;
  - poslije gradnje je skrolao na `row_y − 330` (`_scroll_to_new`).
- ★3 se samo bilježio (`collection_kept_tiers` = 3) i dobijao kristal-okvir. Nagrade i claima nije bilo.
- Journal lista nije imala `TouchScroller`; redovi nisu imali dugmad.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | Ulazak uvijek postavi `scroll_vertical = 0` i učita samo prve tri sezone (kao bez NEW). NEW oznaka, tekst i zvuk „discover“ ostaju. | Vlasnikov zahtjev. Sezona ima 6 redova (1396 px), a lista je visoka 1482 px na 16:9 (sa zlatnim okvirom 1438) i više na višim telefonima. Zato je sezona na vrhu uvijek cijela na ekranu (test i slike). |
| 2 | ★3 nagrada: **30 / 60 / 120 coina** po rijetkosti, jednom po vrsti (`GameState.claim_journal_t3`). Save ključ `journal_t3_claimed`. Stari save bez ključa: svaki ★3 je odmah spreman. | Odluka 16 iz plana (6× prodajna vrijednost kristala). |
| 3 | Brojač Journala (tab u footeru, Camp) = NEW + spremne nagrade. Vrsta koja je i NEW i spremna se broji jednom. Otvaranje Journala briše NEW, a nagrade ostaju u brojaču dok se ne pokupe. | Odluka 16: „brojač broji i claimove“. Inače igrač ne bi znao da ga nešto čeka. |
| 4 | Tap zona = treći krug (kristal) i oznaka „Tap!“ ispod njega, preko `HubPressable` (u listi okida na puštanje; povlačenje > 12 px ne okida). Tekst reda: „Tap the crystal for N coins!“. | Vlasnik: „tapom na njegovu sliku“. Tekst s iznosom kaže šta tap daje. |
| 5 | Journal lista dobija `TouchScroller` (isti kao Shop i Settings). | `HubPressable` pojede emulirani miš, pa bez njega potez koji počne na kristalu ne bi skrolao listu (bag koji je Shop imao u FIX-TEL 2026-11). |
| 6 | Animacija dok čeka (`JournalClaimFx`): zlatni sjaj koji diše (1,2 s), 4 iskrice na uglovima (1,6 s), oznaka „Tap!“ ispod kruga, a crtež cvijeta svakih 2,4 s zatitra (±5°, 0,5 s). Redovi nisu u istom taktu (faza po vrsti). Tap: krug skoči (1 → 1,18 → 1), prsten se širi, 8 iskri leti van (0,45 s), 5 coina leti do brojača coina u headeru, a brojač raste po dolasku. | Vlasnik: „animacija, boje, čestice, titranje“. Let coina do headera kao kod nagrade Level Patha. |
| 7 | **Reduce motion:** mirna zlatna ivica i mirna oznaka „Tap!“, bez petlje i bez titranja. Tap → jedan coin, kraći let, bez prstena i iskri. Uključivanje usred posjete odmah gasi animaciju. | Pravila `UiMotion` (FIX-TEL-6b). |
| 8 | Sjaj, prsten i iskrice su **jedan `canvas_item` shader** s `TIME` po redu (nula GDScripta po frejmu). Titranje je `Tween` koji piše `rotation` samo 0,5 s od 2,4 s i samo dok je red na ekranu. Prsten poslije tapa (0,45 s) su `Node2D` dijelovi nacrtani jednom. | Bench (niže): verzija koja crta svaki frejm i verzija s `Control` dijelovima kojima se svaki frejm mijenja skala koštale su +4 do +11 ms po frejmu za 6 redova (`greske-katalog` #96). Isto pravilo kao #92: stalna animacija ide u shader. |

## FPS (laptop, AMD iGPU, OpenGL, 1080×1920, bez vsynca)

`journal_claim_capture.gd` sa `MM_BENCH=1`: A / B / C naizmjenično po 2 s (medijan frejma). Laptop je dijelio CPU s drugom sesijom, pa se osnova (A) mijenja od mjerenja do mjerenja. Zato se gleda razlika B − A u istom mjerenju.

| Slučaj | 1. crta svaki frejm | 2. `Control` dijelovi + titranje u `_process` | 3. `Node2D` dijelovi | **Konačna: shader + tween** (10 krugova) |
|---|---|---|---|---|
| A — nijedan ★3 ne čeka | 3,2–3,8 ms | 3,8–4,0 ms | 3,34 ms | **3,58 ms** |
| B — 6 ★3 na ekranu, animirano | 7,6–10,8 ms | 14,1–16,0 ms | 5,77 ms | **4,28 ms** |
| C — 6 ★3, Reduce motion | 3,7–5,5 ms | 4,1–4,6 ms | 4,02 ms | **3,97 ms** |
| B − A | +4 do +7 ms | **+10 do +12 ms** | +2,4 ms | **+0,7 ms** |

- Konačna: +0,7 ms za **šest** redova koji čekaju odjednom (stari save s mnogo ★3). Od toga je ~0,3 ms animacija (B − C), a ostatak je mirni prikaz (prsten, „Tap!“, tekst), koji postoji i uz Reduce motion. Jedan red ≈ 0,1 ms.
- Igra ne koristi `low_processor_usage_mode` i crta svaki frejm, pa shader s `TIME` ne dodaje nova crtanja.
- Uzrok skupih verzija 1 i 2: `greske-katalog` #96.

## Testovi

- Novi `journal_claim_smoke` (pravi `InputEventScreenTouch` / `ScreenDrag`):
  - brojač: NEW + nagrade, vrsta jednom;
  - ulazak s NEW u četvrtoj sezoni: `scroll = 0`, a sezona na vrhu je cijela u listi;
  - ★3 red čeka (tekst s iznosom, efekat radi, krug zatitra); T2 red ne čeka;
  - potez koji počne na kristalu skrola listu i ne daje nagradu;
  - tap daje +30 / 60 / 120 jednom, 5 coina leti, a brojač u headeru stigne do novčanika;
  - drugi tap ne daje ništa; izlazak i povratak ne vraćaju „Tap!“;
  - save (`journal_t3_claimed`); stari save bez ključa daje odmah spreman ★3;
  - Reduce motion: mirno, bez titranja, jedan coin, bez prstena.
- Postojeći: `collection_journal`, `journal_new_snapshot`, `journal_run_seed`, `fix_tel5`, `meta_hub`, `meta_hub_flow`, `touch_scroll`, `camp_sell_sections`, `daily_*` **10/10**.

## Slike

- `P06-slike/sheet_journal.png` (lokalno): ulazak, ★3 čeka, titranje, prsten, coini lete, poslije, Reduce motion; 16:9 i 20:9.
- `P06-slike/sheet_journal_zoom.png`: krupno.

## Rezultat

- ✅ 2026-12-22.

## Povezano

- [[plan-build-22a]] · [[_index|← Produkcija]]
