---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, run, hud, dizajn]
povezano: [plan-build-22a, P08-hud]
ai_sažetak: "Build 22 P1 (izmjena 14): četiri smjera za redizajn Run HUD-a (header + bočna traka napretka) kao slike na pravom kadru runa — A Livadska traka, B Naljepnice i loza, C Kamenčići, D = B + C; vlasnik bira, implementacija u P8."
---

# P1 — Run HUD: smjerovi za izbor

## Cilj

- Vlasnik: „baš se fokusiraj, preloše izgleda“; „putanja je preduga, slika je statična, nije interesantna, ono gore bijelo, dosadno“.
- Ostaju isti elementi s istom funkcijom:
  - level s trakom težine;
  - coini i sjeme;
  - pauza;
  - napredak (start, sredina, cilj, Pip);
  - u Endlessu sat, Pace i Best.
- Mijenja se samo izgled.

## Stanje u kodu

- **Header:** `ui_run.gd` (`LEVEL_CHIP_RECT`, `COIN_CHIP_RECT`, `SEED_CHIP_RECT`, `PAUSE_RECT`) i `run_scene.tscn` `HUD/TopHud`. Četiri krem kartice s rubom (`UiRun.chip_style`).
- **Traka napretka:** `RunProgressRail` (`run_progress_rail.gd`). Bijela cijev od 1400 px uz lijevu ivicu (`RAIL_TRACK`), a Pipova glava klizi od 1700 do 300 px.
- **Endless:** `RunEndlessChip`; traka je skrivena.
- **Slike** se prave van ekrana: `scripts/dev/run_hud_dirs_capture.gd`, a prototipi su u `scripts/dev/run_hud_dirs.gd`. Prototipi su samo za slike. Igra ih ne koristi, a u AAB ne ulaze (dev skripte su van paketa).

## Smjerovi (slike u `P01-slike/`)

Kontakt-listovi:
- `sheet_poredjenje.png`: sada / A / B / C / D, sredina levela i Endless;
- `sheet_before.png`, `sheet_a.png` … `sheet_d.png`: po 5 stanja (početak, sredina, kraj, pred kraj, Endless) × 2 omjera (16:9 i 20:9).

| Smjer | Gore (header) | Napredak | Šta se kreće (živo, a jeftino) |
|---|---|---|---|
| **A — Livadska traka** | Jedna tamna providna traka preko cijele širine: mint krug „LEVEL 12“, traka težine, coini i sjeme kao svijetli brojevi bez kutija, mint dugme pauze. Nema bijelog. | Vodoravna loza odmah ispod trake (~830 px): mint loza s listovima, Pipova glava, zastavica na disku na kraju. Pred kraj loza postaje breskvasta i oko cilja je prsten. | Listovi se otvaraju jedan po jedan dok loza raste; Pipova glava se lagano njiše; cilj pulsira pred kraj. |
| **B — Naljepnice i loza** | Obojene naljepnice s debelim tamnim rubom, kao pločice na Homeu: level mint, coini zlatni, sjeme zelenkasto, pauza roza. | Kratak drveni kolac (~610 px umjesto 1400): loza se penje s Pipom. Na vrhu je pupoljak koji se u zadnjoj četvrtini otvara u cvijet. | Loza se blago njiše; pupoljak se otvara; listovi iskaču. |
| **C — Kamenčići** | Bez kutija: level na mint traci sezone (vrpca), coini i sjeme kao veliki krem brojevi s tamnim obrubom, providno okruglo dugme pauze. | 9 kamenčića (~720 px), isti jezik kao Level Path na Homeu. Pređeni su mint, sljedeći providni, zadnji zlatni sa zastavicom. Pip stoji na kamenčiću. | Pip **skoči** s kamena na kamen (luk 0,25 s, samo kad pređe kamen); pređen kamen kratko bljesne. Između skokova se ništa ne crta. |
| **D — B + C** | Naljepnice iz B | Kamenčići iz C | Kao B gore i C lijevo |

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | **Preporuka agenta: D.** | Naljepnice su najčitljivije, jer je svaki broj na svojoj podlozi bez obzira šta je ispod. Nema bijelog, a stil je isti kao pločice na Homeu. Kamenčići daju najkraću putanju (~720 px) i najviše života (skok), a vežu run za Level Path. C bez kutija se slabije čita kad je ispod broja grm ili coin (vidi `c_1920_mid`). |
| 2 | Animacije se crtaju samo kad se nešto desi (skok, novi list, bump broja) ili u shaderu. Statični dio se ne crta ponovo svaki frejm. | Cilj FPS: najviše +0,3 ms prema sadašnjem HUD-u (`run_hud_perf_bench`). |
| 3 | Reduce motion: bez skoka i njihanja. Pip se premjesti na kamen, a cvijet se otvori bez animacije. | Pravilo za cijelu igru. |
| 4 | Visoki ekrani: header prati safe area kao sada. Napredak počinje ispod headera, a kraj mu je fiksan (ne do dna). | Na 20:9 put ostaje kratak, a Pip dolje ima mjesta. |

## Šta treba od vlasnika

- **Izbor: A, B, C ili D** (ili kombinacija, npr. „A gore, kamenčići lijevo“).
- Ako nešto smeta na izabranom (boja, veličina, gdje stoji), napiši odmah. U P8 se pravi u igri, pa ide kontakt-list za odobrenje.

## Rezultat

- 2026-12-22: 50 slika (sada + 4 smjera × 5 stanja × 2 omjera) i 6 kontakt-listova. Prozor igre nije bio na ekranu (64×64, van ekrana).
- 2026-12-22: vlasnik izabrao **D** — naljepnice odobrene; traku napretka doraditi („Ne sviđa mi se portret.“) → [[P08-hud]].

## Povezano

- [[plan-build-22a]] · [[_index|← Produkcija]]
