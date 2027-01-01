---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, build-25, dizajn, simulacija, wip]
povezano:
  - dizajn-build-25
  - dizajn-sljedeci-talas
  - CHECKPOINT
ai_sažetak: "WIP lokalne sesije za dizajn builda 25 (grana claude/design-b25-01be43), sačuvano 2026-12-27; 2026-12-31 dodan spec formacija prepreka (build-25/formacije-prepreka). Glavni dokument je napisala sesija u oblaku (origin/cloud/design-b25). Ovdje je samo ono što tamo fali: sim s blažom krivom levela builda 24, kalibracija festivala s laticama (prelagana, sve profile završe), mapa koda za kasnije stavke (vrijeme, krtica, Bramble, tablet, prevod) i razlike u prijedlozima."
---

# WIP — lokalni dizajn builda 25 (sačuvano 2026-12-27)

Rad je zaustavljen na zahtjev vlasnika. Dizajn builda 25 je u međuvremenu napisala sesija u oblaku: grana `origin/cloud/design-b25` (f0ad5a6), fajl `docs/06-production/build-25/dizajn-build-25.md`. Ovaj fajl ga **ne zamjenjuje**. Bilježi samo ono što tamo fali ili je drugačije.

Grana `claude/design-b25-01be43` (od 467ab1d). Master nije diran. Godot nije pokretan.

## 1. Šta je na ovoj grani

| Fajl | Šta |
|---|---|
| `scripts/analytics/b24_economy_sim.py` | proširen sim (vidi § 2) |
| `scripts/analytics/b25_sim_report.py` | izvještaj: dani do sezona, coini po danu, festival, kasna igra, vrijeme |
| `docs/06-production/build-25/formacije-prepreka.md` | **2026-12-31:** spec B6 formacija prepreka (12 × 3 težine, ritam, Second wind #411, fer pravila, analitika, JSON, kod, FPS, effort, 3 primjera za vlasnika) |
| `scripts/analytics/b25_formations_draft.json` | nacrt podataka formacija (budući `game/data/run/formations.json`) |
| `scripts/analytics/b25_formations_check.py` | provjera fer pravila (sve 36 prolaze), crteži (`--draw`), mjerenje nasumičnog toka (`--random N`) |
| ovaj fajl | bilješka |

**Pažnja pri spajanju:** grana iz oblaka mijenja **iste** fajlove (`b24_economy_sim.py` +207 linija, novi `b25_sim_report.py`), ali na drugi način. Ne spajati obje. Za build 25 vrijedi verzija iz oblaka. Iz ove grane prenijeti samo blažu krivu levela (§ 2.1), ako zatreba.

**Provjera:** stara osnova daje iste brojke kao prije izmjene (prosječan igrač, 25 min, 40 putovanja, seed0 2000): Frost / Lantern / Amber = 16,2 / 30,6 / 44,6 dana, isto kao u [[dizajn-sljedeci-talas]] § 11.

## 2. Šta lokalni sim ima, a sim iz oblaka nema

### 2.1 Blaža kriva levela builda 24 (najvažnije)

Sim iz oblaka nema pomoć za levele iz builda 24 (`claude/b24-level-difficulty`: blaža kriva + Second wind, u `levels.json` „assist“, sada isključeno). Lokalni sim je ima:

- `ASSIST_GENTLE` (level → (faktor gustine, tavan para)): 15: 0,87 · 16: 0,81 / 0,31 · 17: 0,74 / 0,32 · 18: 0,66 / 0,33 · 19: 0,58 / 0,34 · 20: 0,53 / 0,35 · 21: 0,48 / 0,36 · 22: 0,46 / 0,37 · 23: 0,43 / 0,38 · 24: 0,42 / 0,39 · 25: 0,40 / 0,40.
- `with_assist(data)` množi `obstacle_chance` i ograniči `pair_chance`, isto kao `b24_level_calib.apply_assist`. `D_BASE` i `D_ASSIST` se biraju po varijanti.
- Varijante: `b2324_assist`, `b25_all_assist`.
- **Zašto je važno:** odluka BAL-01 (uključiti blažu krivu) mijenja tempo sezona za casual i average igrače, jer oni stoje na zidu 15–25. Tempo builda 25 nije potpun bez nje. Brojke **nisu izračunate** (izvještaj nije pokrenut).

### 2.2 Festival s laticama (drugi model, odbačen)

Lokalni model: latice iz pickupa (10 % po pickupu), grm +1, zlatni grm +5; vijenac s 5 koraka (40 / 100 / 180 / 280 / 400 latica). Nagrade: 50 C, 6 rijetkih sjemenki, 100 C, 3 epske, 150 C. Festival traje 14 dana, svakih 91 dan.

Kalibracija (200 dana, 10 seedova po profilu, `fest_diag.py` u scratchpadu):

| Profil · min | latica po runu | vijenac gotov | dan završetka (medijan) |
|---|---|---|---|
| casual · 15 | 3,0 | 20 / 20 | 8,6 |
| casual · 25 | 2,5 | 20 / 20 | 5,3 |
| average · 15 | 3,9 | 20 / 20 | 6,7 |
| average · 25 | 3,6 | 20 / 20 | 4,0 |
| skilled · 15 | 11,0 | 20 / 20 | 4,4 |
| skilled · 25 | 13,1 | 20 / 20 | 2,6 |

**Zaključak:** prelagano. Svi završe svaki festival, vješt za 2–4 dana. Pored toga, model daje coine (300 C po festivalu), pa nije ekonomski neutralan. Model iz oblaka (6 festivalskih cvjetova, nagrade samo izgled, blaga sreća × 0,25) je bolji. **Ne prenositi.**

### 2.3 Ostalo u lokalnom simu

- Korpa s 2 pregrade (druga s Frostom, +15 % svaka; druga vrsta = rijetka koja najviše fali). Oblak je testirao 3 pregrade i +15 / +20 % → pokriveno.
- Vrijeme: sunce / kiša / vjetar po 15 % runova; sunce coini × 1,10, kiša rijetke × 1,15, vjetar razmak grmova × 0,8. Oblak ima isto (po 1/3) → pokriveno.
- Bramble kao predmet od 6000 C poslije paketa 3 (`extra_items`, varijanta `b25_all`). Oblak nema cijenu za H1.
- Poseban generator `xrng = Random(seed * 7919 + 17)` za dodatke builda 25, da osnovni run ima iste brojke.
- Izvještaj daje **coine po danu po fazama** (dani 1–14, 15–45, 46+ i festival po danu). Oblak ima samo dane do sezona i „coini isti ±2 %“.

## 3. Mapa koda koju oblak nema

Linije su s **467ab1d (kod builda 22)**, ne s builda 24 kao u oblaku. Prije kodiranja provjeriti na `claude/build24-integration`.

| Za | Šta | Gdje |
|---|---|---|
| B6 formacije (provjera prolaznosti) | 3 staze x 270 / 540 / 810; prelaz staze 0,12 s; najmanji razmak redova 366 px / 0,35 s | `player.gd:36-37` (`LANE_TWEEN`, `LANE_COUNT`); `run_controller.gd:26-27` (`MIN_ROW_GAP_PX`, `MIN_ROW_GAP_SEC`) |
| B3 vrijeme | udar vjetra: trzaj 50 px × jačina, svakih 15 s (Endless 10 s) | `run_gust_fx.gd`; konstante `ui_levels.gd:51-67` |
| B3 vrijeme | ambijentne čestice (najviše 24) | `lane_background.gd:302-317`, `season_ambient.gd` |
| B4 krtica | Nibbs ima klip `m_wake_nest` (izlazi iz rupe), nema klip za povratak u rupu; Moonlit kit već ima prepreku `burrow_mound` | `data/muncher/animations.json`, `rig.json`; `data/seasons/seasons_kit.json` |
| H1 Bramble | Od 2026-12-31 Pip je jedini ljubimac: Ormar nema birača „ko trči“, nema otključavanja; domena `Companions` ostaje (samo Pip, save ključ `active_companion_id`) | `economy/companions.gd`; `game_state.gd` (fasade `get_active_companion_id` …) |
| I3 tablet | omjer i rastezanje; „visok ekran“ | `project.godot:41-46`; `game_state.gd:1126-1138` (`_apply_tall_screen`) |
| K6 prevod | 0 poziva `tr(`; 134 konstante `S_*` (52 u `ui_popups.gd`); ~270 tekstova direktno u kodu; font Nunito-Variable nema ★ ni ✓ | `scripts/visual/ui_*.gd` |
| G9 dijeljenje | gotov obrazac za crtanje u `SubViewport` | `arena_chip_bake.gd:49-76` |
| G9 dijeljenje | provjera pluginova u kapiji (tu dodati provjeru `FileProvider`) | `scripts/release-check.ps1:178-197` |
| G7 / P1 | prvi T3 vrste nema signal | `game_state.gd:2867-2872` |
| K11 / B14 prekidači | podešavanja igre | `settings_screen.gd` `_build_gameplay` 579-585; `ui_settings.gd` `DEFAULTS` 145-148 |

## 4. Prijedlozi koji se razlikuju od oblaka

Oblak je donio odluke za sve ove stavke. Ovo su samo drugačiji lokalni prijedlozi, za vlasnika kao drugo mišljenje:

| Stavka | Lokalno | Oblak |
|---|---|---|
| E5 trajanje | 14 dana (18. – 31. 3.) | 21 dan (18. 3. – 7. 4.) — bolje za igrače koji dolaze rjeđe |
| G9 plugin | novi `MeadowShare` | metoda u `MeadowNotify` — bolje (jedan AAR manje) |
| G7 | plugin u buildu 25, ~20 dostignuća | brojači u buildu 25, 22 dostignuća u buildu 26 |
| B3 vrijeme | u top 10 (samo pozitivno) | kasnije (FPS kiše, previše novog u istom runu) |
| N1 + B14 | Endless zastavica rekorda + Brisk u top 10 | B14 u rezervi |
| H1 Bramble | u top 10, 6000 C, crtan kodom | kasnije, CD brief u buildu 26 |
| Lite mode, I3 tablet | samo podaci, kasnije | I3 bez promjene |

Oblak ima i stavke kojih lokalno nije bilo: D7 Pip drži plijen, I5 motivi tema, P1 sedmični dnevnik, P2 posjetilac, P4 Meadow stats, rok i kalendar do Play kartice.

## 5. Ako se nastavi

1. Pokrenuti `b25_sim_report.py` s varijantama `b2324`, `b2324_assist`, `b25_all`, `b25_all_assist` (40 putovanja, 2 workera, ~10 min po profilu) i upisati u dizajn iz oblaka § 7 dio „s blažom krivom“.
2. Ili prenijeti samo `ASSIST_GENTLE` + `with_assist` u sim iz oblaka (mala izmjena), pa tamo pokrenuti.
3. Ostalo s ove grane ne treba.

Komanda (Windows, treba `PYTHONIOENCODING=utf-8`):

```
python scripts/analytics/b24_economy_sim.py --reps=40 --seed0=2000 --day-min=25 --profiles=casual,average,skilled --variants=b2324,b2324_assist,b25_all,b25_all_assist --stop-at="amber_canopy otključan" --workers=2 --out=b25_local.json
python scripts/analytics/b25_sim_report.py b25_local.json
```

[[06-production/_index|← Produkcija]] · [[CHECKPOINT]]
