---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-22, run, pickupi, revive]
povezano: [plan-build-22a, P09b-revive-10k]
ai_sažetak: "Build 22 P5 (izmjene 13, 15): pickup u letu i u trenutku skupljanja crta se preko cijelog Pipa (PickupFx z 40, nijedan sloj ispod); Revive vraća gornji dio staze (prepreke s izgledom, coin, sjeme, grm) na isto mjesto, a donji je prazan, uz granicu koja čuva ≥ 1 s do Pipa."
---

# P5 — Pickupi preko Pipa · Revive čuva gornju polovicu

## Cilj

- **13:** coin se crtao ispod Pipove glave, a sjeme ispod cijelog Pipa. Treba ujednačiti i odluku zapisati.
- **15:** poslije Revive nestaje samo donja polovica prepreka i nagrada; gornja ostaje. Mora biti fer uz ubrzanje (40 % → 100 % za 2,5 s).

## Stanje u kodu (prije)

- **PickupFx** (`pickup_fx.gd`):
  - slojevi Z0–Z1 su bili u `PickupFxUnder` (ispod Pipa), a Z2–Z5 u čvoru s `z_index 11`;
  - Pipova glava je na z 12+ (oči 14, čuperak 15), pa je glava pokrivala coin;
  - sjeme u letu (zemlja + sadnica) je išlo ispod cijelog Pipa.
- **Revive:** nova run scena + `_reset_common` → `_clear_world_entities()`, pa je cijela staza bila prazna. Pozicije predmeta se nigdje nisu pamtile.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | Dodir pickupa (let do Pipa + događaj) se crta **preko cijelog Pipa**: `PickupFx.Z_ABOVE_PIP = 40`, `UNDER_Z = []`. Redoslijed među slojevima Z0–Z5 ostaje. Na stazi, prije dodira, coin i sjeme su i dalje ispod Pipa. | Skupljanje je nagrada i treba se vidjeti. Ispod tijela bi coin nestao iza Pipa. Najviši dio Pipa (sa skinom) je oko z 22, pa 40 ima rezervu. Test to provjerava na stvarnom Pipu. |
| 2 | U trenutku pada (`_end_run`, failed) se pamti sve iznad granice: prepreka (vrsta, par, pomak, zrcaljenje), coin, sjeme (vrsta, rijetkost), grm (šav, nagrada, izgled). Ne pamte se pokupljeni predmeti, cilj levela (pravi se iznova) ni ono ispod granice. | Vlasnikov zahtjev: gornja polovica ostaje kakva je bila. |
| 3 | **Granica** = pola ekrana. Ide **više** ako bi predmet s pola ekrana stigao do Pipa za **< 1 s** od kraja odbrojavanja (brzina pri padu × ubrzanje k = 0,4^(1 − t/2,5)) + 120 px rezerve (sudarne zone i nalet vjetra). | Nijedna prepreka ne udari Pipa prije nego igrač stigne reagovati. Prst je do kraja odbrojavanja isključen, pa se 1 s računa od tada. |
| 4 | Snapshot je samo u memoriji (`GameState.revive_world`), kao `resume_pending`; briše se na `begin_fresh_run` i poslije vraćanja. **Save ključ ne treba** (plan je predviđao `revive_world` u saveu). | Revive ide odmah poslije pada. Ni ostatak nastavka (`resume_pending`) nije u saveu. |
| 5 | Vraćeni predmeti nisu „novi spawn“: telemetrija ih ne broji ponovo, a sigurna zona (bez novih prepreka dok traje ubrzanje) ostaje. | Ponašanje iz builda 21 (10k) se ne mijenja. |

### Kad granica ide gore (16:9 / 20:9)

- Pip je na 1574 px (16:9) ili ~1968 px (20:9), a pola ekrana je 960 / 1200.
- Za 1 s uz ubrzanje staza pređe ≈ 0,48 × brzina.
- Granica ide gore tek iznad ~1020 px/s (16:9) ili ~1340 px/s (20:9).
- Igra danas ide najviše ~810 px/s (level 20) i ~900 px/s (Endless), pa je granica **u praksi uvijek pola ekrana**. Zaštita je tu za buduće brže levele.

## Testovi

- `run_pickups_smoke`: `PickupFx.z_index` je iznad **svakog** dijela Pipa (stvarni z kroz stablo), a ispod Pipa nema nijednog sloja. Ostalo (bazen, budžet, let, rasipanje) prolazi kao ranije.
- `run_revive_resume_smoke`:
  - prije pada na stazi stoje poznati predmeti iznad i ispod granice (par prepreka „wide/hidden“, panj, coin, grm, sjeme 20 px iznad granice);
  - poslije Revive su gornji na istom mjestu i istog izgleda, a donjih nema;
  - od granice do Pipa ≥ 1 s;
  - na 2200 px/s granica ide gore (y 391);
  - nove prepreke se ne stvaraju dok traje ubrzanje (vraćene se ne broje).
- Run, Revive, Loot, leveli, pickupi, grm, Endless, tutorijal i vodič: **23/23** (smoke-all `-CleanSave`).

## Slike

- `P05-slike/sheet_touch.png` (lokalno): coin, sjeme ★1 i sjeme ★3 u 80 / 200 / 280 / 380 / 480 ms od dodira. Sve je preko Pipa. Snimljeno van ekrana (`run_pickups_capture.gd`, prozor sada van ekrana).
- FPS: nema nove animacije (promjena z i jedan prolaz kroz svijet pri padu).

## Rezultat

- ✅ 2026-12-22.

## Povezano

- [[plan-build-22a]] · [[_index|← Produkcija]]
