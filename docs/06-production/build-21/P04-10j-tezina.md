---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, balans, leveli, tezina, 10j]
povezano: [plan-build-21, ekonomija-brojevi, P06-10i-bez-practice]
ai_sažetak: "P4 builda 21 (10j): novi Level 1 = težina starog Levela 5 (brzina, rampa, parovi, prepreke u minuti), 2–14 linearno do nepromijenjenog Levela 15; plijen u minuti ostaje po levelu (spawn_chance + obstacle_chance računati zajedno); 16+ i Endless netaknuti."
---

# P04 — 10j: težina levela 1–15

## Cilj

Vlasnik (2026-12-21): „Želim da težina prvog levela bude kao da kreće od petog trenutno levela, mislim na brzinu i neprijatelje i prepreke, zatim prilagodi ostale levele prema tome, ne pomjeraj težinu dalje od 15 lvla.“

## Stanje u kodu (2026-12-21)

- `game/data/run_levels/levels.json` — 25 levela, isti u svakoj sezoni; globalni `obstacle_rate_mult = 3.0`; `endless` s `difficulty_offset_sec = 60`.
- Težina: `scroll_speed_mult` (× 400 px/s), `speed_ramp` (× (1 + ramp) svakih 15 s), `pair_chance`, prepreke.
- `run_controller.gd:1034` — prepreke idu svojim tokom: **redova u s = spawn_chance × obstacle_chance / spawn_interval × obstacle_rate_mult**. `_try_spawn` (l.1170): tick s vjerovatnoćom `spawn_chance`, pa pickup s vjerovatnoćom `1 − obstacle_chance` → **pickupa u minuti = 60 / spawn_interval × spawn_chance × (1 − obstacle_chance)**.
- „Neprijatelji“: u runu postoje samo prepreke (i parne prepreke); nema vrsta koje se otključavaju po levelu (provjereno u `run_controller.gd` — `_spawn_obstacle_at_lane`, `_decorate_pair`).
- Endless start (offset 60 s): brzina 1.15, prepreke 0.16, parovi 0.06 ≈ stari Level 5 → **nije lakši od novog Levela 1**, ne mijenja se.
- Testovi koji čitaju vrijednosti: `economy_balance_smoke.gd` (monotonost svih polja po levelu, Level 1 = „stari level 6“ ×1.08 / 10.8 %), `levels25_smoke.gd` (strogo teže svaki level; korak 21–25 = korak 16–20), `economy_sim.gd` (dio A — prolaz po levelu i profilu).

## Dizajn i odluke

1. **Mapiranje:** novi Level n = stari level `x = 5 + (n − 1) · 10 / 14` (1 → 5, 15 → 15). Level 16+ i Endless ostaju.
2. **Brzina, rampa, parovi:** linearna interpolacija starih vrijednosti između `floor(x)` i `floor(x) + 1`; zaokruženo na 3 decimale (rampa 4).
3. **Prepreke = prepreke u minuti** (preporuka glavnog plana; to igrač osjeti): cilj `T(n)` = interpolirani broj redova u minuti starog levela x.
4. **Odluka agenta — plijen u minuti ostaje tačno isti po levelu.** Samo dizanje `obstacle_chance` bi smanjilo pickupe (tick nosi pickup s `1 − obstacle_chance`; Level 1: −7 %). Zato se `spawn_chance` i `obstacle_chance` računaju zajedno: `P = sc · (1 − oc)` (stari pickupi po ticku), `A = T · spawn_interval / (60 · 3)` → `sc' = P + A`, `oc' = A / sc'`. `spawn_interval`, `duration_sec`, `pickup_seed_chance`, `rare*` se ne diraju.
5. **Monotonost:** testovi traže da nijedno polje ne pada od levela do levela. Gdje bi `sc'` pao za 0,001 (L3, L6, L13), uzima se prethodni `sc'` i `oc'` se preračuna iz istog `A` → prepreke u minuti ostaju tačne, pickupi +≤ 0,3 %.
6. **Testovi s brojevima:** `economy_balance_smoke` — Level 1 sad mora igrati kao stari Level 5 (×1.14, ~16 redova prepreka u minuti, parovi); provjera da 15 i 16+ nisu dirani (zapisane vrijednosti).

## Prijedlog (izračunato skriptom iz trenutnog `levels.json`)

| Level | ≈ stari | Brzina | Ramp | Parovi | Prepreka / min (staro → novo) | spawn_chance | obstacle_chance |
|---|---|---|---|---|---|---|---|
| 1 | 5,0 | 1.08 → 1.140 | 0.024 → 0.0270 | 0.040 → 0.106 | 9,7 → 16,0 | 0.65 → 0.695 | 0.108 → 0.166 |
| 5 | 7,9 | 1.14 → 1.187 | 0.027 → 0.0290 | 0.106 → 0.158 | 16,0 → 21,8 | 0.68 → 0.719 | 0.158 → 0.203 |
| 10 | 11,4 | 1.22 → 1.244 | 0.031 → 0.0324 | 0.200 → 0.228 | 26,5 → 30,7 | 0.71 → 0.735 | 0.226 → 0.252 |
| 15 | 15,0 | isto | isto | isto | 41,8 | 0.75 | 0.300 |

(Puna tabela 1–15 u § Rezultat poslije primjene.)

## Koraci implementacije

1. Bazni sim A (stari `levels.json`): prolaz % po levelu i profilu.
2. Skripta (scratch) računa vrijednosti, provjeri monotonost i strogo „teže“ (`levels25_smoke`), upiše brojeve u `levels.json` (isti format reda).
3. `_doc` u `levels.json`: ciklus 1c (2026-12-21).
4. `economy_balance_smoke.gd`: očekivanja za Level 1.
5. Sim A na novom fajlu → poređenje; sim B (putovanje) → dani do milestonea.
6. `ekonomija-brojevi.md` red za težinu levela.

## Save i migracija

Nema — leveli se čitaju iz JSON-a pri svakom runu.

## Testovi

- `economy_balance_smoke`, `levels25_smoke`, `levels_endless_smoke`, `run_hud_v2_smoke` (filter `level|balance|endless|run_`).
- GUT (cijeli).
- `economy_sim` dio A (prolaz % — casual na Levelu 1 mora ostati prelazan; ako padne ispod ~60 %, P6 dodaje mirni početak Levela 1) i B (tempo kroz sezone).

## Rizici

- Novi igrač dobije odmah tempo starog Levela 5 bez dva Practice runa (P6). Ublažava P6 (savjeti, mirni prvi sekundi) — odluka tamo, uz brojke iz sima.
- Brži leveli → nešto kraće putovanje do Levela 15 za vješte, sporije za casual (zid). Sim B to mjeri.

## Kriterij „gotovo“

`levels.json` 1–15 po pravilu, 16+ bajt-identično; balans smokeovi i GUT zeleni; sim A / B prije-poslije upisan.

## Rezultat

**Urađeno (2026-12-21):** `levels.json` leveli 1–14 (15 = stari 15, 16–25 i Endless netaknuti), `_doc` ciklus 1c, `economy_balance_smoke` (Level 1 = stari 5: ×1.14, 16 redova / min, parovi 10.6 %, 26.8 pickupa / min; Level 15 = stari 15). Brojevi iz skripte (staro → novo; 15 isto):

| Level | ≈ stari | Brzina | Ramp | Parovi | Prepreka/min | spawn_chance | obstacle_chance | Pickupa/min |
|---|---|---|---|---|---|---|---|---|
| 1 | 5.0 | 1.08 → 1.14 | 0.024 → 0.027 | 0.04 → 0.106 | 9.7 → 16.0 | 0.65 → 0.695 | 0.108 → 0.166 | 26.8 → 26.8 |
| 2 | 5.7 | 1.09 → 1.154 | 0.025 → 0.0277 | 0.054 → 0.119 | 11.1 → 17.2 | 0.66 → 0.703 | 0.12 → 0.174 | 27.2 → 27.2 |
| 3 | 6.4 | 1.11 → 1.164 | 0.026 → 0.0284 | 0.071 → 0.132 | 12.5 → 18.6 | 0.66 → 0.703 | 0.132 → 0.184 | 27.5 → 27.5 |
| 4 | 7.1 | 1.13 → 1.173 | 0.026 → 0.029 | 0.088 → 0.145 | 14.2 → 20.2 | 0.67 → 0.71 | 0.145 → 0.194 | 27.9 → 27.9 |
| 5 | 7.9 | 1.14 → 1.187 | 0.027 → 0.029 | 0.106 → 0.158 | 16.0 → 21.7 | 0.68 → 0.719 | 0.158 → 0.203 | 28.4 → 28.4 |
| 6 | 8.6 | 1.16 → 1.201 | 0.028 → 0.0296 | 0.124 → 0.172 | 17.7 → 23.3 | 0.68 → 0.719 | 0.171 → 0.212 | 28.7 → 28.8 |
| 7 | 9.3 | 1.17 → 1.213 | 0.029 → 0.0303 | 0.142 → 0.186 | 19.8 → 24.8 | 0.69 → 0.722 | 0.185 → 0.221 | 29.1 → 29.1 |
| 8 | 10.0 | 1.19 → 1.22 | 0.029 → 0.031 | 0.161 → 0.2 | 22.1 → 26.6 | 0.7 → 0.728 | 0.198 → 0.229 | 29.8 → 29.8 |
| 9 | 10.7 | 1.21 → 1.234 | 0.03 → 0.0317 | 0.18 → 0.214 | 24.1 → 28.6 | 0.7 → 0.728 | 0.212 → 0.242 | 29.8 → 29.8 |
| 10 | 11.4 | 1.22 → 1.244 | 0.031 → 0.0324 | 0.2 → 0.228 | 26.5 → 30.6 | 0.71 → 0.735 | 0.226 → 0.252 | 30.2 → 30.3 |
| 11 | 12.1 | 1.24 → 1.253 | 0.032 → 0.033 | 0.22 → 0.242 | 29.5 → 32.6 | 0.72 → 0.738 | 0.241 → 0.26 | 30.9 → 30.9 |
| 12 | 12.9 | 1.25 → 1.267 | 0.033 → 0.033 | 0.239 → 0.256 | 32.2 → 34.5 | 0.73 → 0.743 | 0.255 → 0.268 | 31.4 → 31.4 |
| 13 | 13.6 | 1.27 → 1.276 | 0.033 → 0.0336 | 0.259 → 0.271 | 34.8 → 36.8 | 0.73 → 0.743 | 0.27 → 0.281 | 31.3 → 31.4 |
| 14 | 14.3 | 1.28 → 1.286 | 0.034 → 0.0343 | 0.28 → 0.286 | 38.3 → 39.3 | 0.74 → 0.745 | 0.285 → 0.29 | 32.1 → 32.1 |
| 15 | 15.0 | 1.3 → 1.3 | 0.035 → 0.035 | 0.3 → 0.3 | 41.8 → 41.8 | 0.75 → 0.75 | 0.3 → 0.3 | 32.5 → 32.5 |

Sve `>=` od levela do levela (spawn_chance L3 i L6 drže vrijednost prethodnog levela — pravilo „nikad manje“), brzina / prepreke / parovi strogo rastu i preko 15 → 16.

**Simulacija (dio A, 500 runova po levelu, seed 7) — staro → novo:**

| Profil | Prolaz L1 | Prolaz L5 | Prolaz L10 | Prolaz L15 | Min do prolaza L1–15 (zbir) |
|---|---|---|---|---|---|
| casual | 89 → 80 % | 77 → 64 % | 46 → 32 % | 7 → 7 % | 60,4 → 68,7 |
| average | 96 → 89 % | 86 → 80 % | 69 → 58 % | 26 → 26 % | 36,2 → 37,8 |
| skilled | 98 → 95 % | 92 → 90 % | 78 → 76 % | 53 → 53 % | 30,1 → 30,8 |

Novi L1 (casual 80 %) ≈ stari L5 (77 %) — pravilo radi. Coina po prolazu skoro isto (pickupa u minuti isto). Leveli 16–20 i Endless isti (razlike = šum).

**Testovi:** `economy_balance_smoke`, `levels25_smoke`, `levels_endless_smoke`, `run_hud_v2_smoke` + GUT — vidi changelog (Build 21 P4).

**Commit:** vidi changelog (Build 21 P4).

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
