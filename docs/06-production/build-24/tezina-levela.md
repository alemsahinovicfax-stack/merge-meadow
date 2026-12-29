---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, balans, leveli, bal-01, second-wind, build-24]
povezano:
  - dizajn-sljedeci-talas
  - analitika-v2
  - scope-i-granice
  - ekonomija-brojevi
  - design-pillars
ai_sažetak: "Build 24 (BAL-01, Q14): blaža kriva za levele 15–25 i „Second wind“ (manje prepreka poslije 3 / 6 / 9 padova zaredom) — u kodu. Review N-28 (2026-12-29): Second wind UKLJUČEN prije javnog izdanja; blaža kriva ostaje ISKLJUČENA dok je analitika v2 ne zatraži. Kalibrisano modelom: prosječan igrač L20 5 % → 30 % po pokušaju, casual uz Second wind L20 za ~8 pokušaja umjesto ~330. Uputstvo za uključivanje po pragu „padova po prelazu“ iz `retention_forecast.py aptabase`."
---

# Težina levela 15–25: blaža kriva i Second wind (build 24)

> **Zahtjev (2026-12-25, glavna sesija, vlasnik traži neprekidan rad):** simulacija dizajna je našla zid na levelima 15–25 ([[../build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 11.2, § 12.1, stavka 11). Preporuka za **Q14**: pripremiti sada, uključiti kad stignu podaci. Mjerenje daje [[../build-23/analitika-v2|analitika-v2]] (`f<L>` / `p<L>` u `summary`).
>
> **Review N-28 (2026-12-29, odluka koordinatora po vlasnikovoj dozvoli):** `second_wind` je **uključen** u `levels.json`. Model faze 1c ([[../sljedeci-build/review-popravke|review-popravke]] § N-28) kaže da lagan igrač bez pomoći nikad ne pređe L20. Second wind dotiče samo igrača koji padne 3 puta zaredom, besplatan je i ne traži reklamu. Blaža kriva ostaje isključena (Q14, § 6).
>
> Roditelj: [[../_index|06-production]] · Povezano: [[../scope-i-granice|scope-i-granice]], [[../../01-vision/design-pillars|design-pillars]] (Pillar 2), [[../../02-design/ekonomija-brojevi|ekonomija-brojevi]].

## 0. Ukratko

- **Blaža kriva** (`gentle_curve`) i **Second wind** (`second_wind`) su u kodu, s prekidačima u `game/data/run_levels/levels.json` → `"assist"`. **Od review N-28 (2026-12-29) Second wind je uključen**, a blaža kriva isključena. Isključeno = igra ista kao prije; to provjeravaju GUT i smoke.
- **Kalibracija (model):** prosječan igrač prelazi L15 u 37 % pokušaja (bilo 29 %), L20 u 30 % (bilo 5 %) i L25 u 16 % (bilo 0 %). Cilj iz zadatka je bio 25–35 % na L20. Casual igrač s krivom i Second windom pređe L20 u prosjeku za ~8 pokušaja (bez pomoći ~330).
- **Second wind:** poslije 3 / 6 / 9 padova zaredom na kamenu na kojem Pip stoji, sljedeći pokušaj ima 10 / 20 / 30 % manje prepreka. Uvod levela tada piše `Second wind · fewer obstacles`. Prolaz briše niz.
- **Uključuje se po podacima** (§ 6): `retention_forecast.py aptabase` sam ispiše presudu (`none`, `second_wind`, `both` ili `data`).

## 1. Nalaz

Model je `scripts/analytics/b24_economy_sim.py` iz dizajn grane (isti igrači kao `economy_sim.gd`). Ovdje je ponovljen sa 1000 runova po ćeliji, bez Revivea. Prolaz po pokušaju:

| Level | casual | average | skilled |
|---|---|---|---|
| 14 | 11 % | 34 % | 58 % |
| 15 | 9 % | 29 % | 54 % |
| 16 | 4 % | 22 % | 45 % |
| 18 | 1 % | 12 % | 35 % |
| 20 | 0 % | 5 % | 18 % |
| 22 | 0 % | 2 % | 12 % |
| 25 | 0 % | 0 % | 4 % |

- Do L14 prolaz pada ~5 poena po levelu. Od L15 pada ~25–30 % relativno po levelu: zid.
- Model je pretpostavka (rizik po prepreci raste s kvadratom brzine; nije kalibrisan stvarnim igračima). Zato se ništa ne uključuje bez podataka (Q14).

## 2. Kako radi u kodu

| Dio | Gdje |
|---|---|
| Prekidači, kriva i brojevi Second winda | `game/data/run_levels/levels.json` → `"assist"` (`gentle_curve`, `gentle`, `second_wind`, `second_wind_after_fails`, `second_wind_cut_per_step`, `second_wind_max_cut`) |
| Učitavanje; `get_level` (s krivom), `base_level` (tabela), `second_wind_step` / `second_wind_cut`, `with_second_wind`, `set_assist` / `reload_assist` (testovi) | `RunLevelLibrary` (`scripts/run/run_level_library.gd`) |
| `obstacle_scale`: množi **samo tok prepreka** (redova u sekundi); pickupi na ticku i plijen ostaju isti | `RunLevelConfig`, `run_controller.obstacle_rows_per_sec()` |
| Niz padova po sezoni, u saveu: `season_fail_streak` {id: {level, fails}} | `LevelPathDomain` (`note_fail`, `fail_streak_of`, `clear_fail_streak`) |
| Run: Second wind se zaključa na startu (`begin_fresh_run` → `run_second_wind_cut`); Revive nastavlja isti run s istim brojem. `finish_run` broji pad, a prolaz briše niz | `GameState` |
| Pilula `Second wind · fewer obstacles` (disk s tri crte vjetra umjesto sata) | `RunLevelIntro`, `UiLevels.S_SECOND_WIND` |

Pravila:
- **Broji se samo kamen na kojem Pip stoji.** Ponavljanje pređenog levela (put završen → Play igra 25) i Endless nemaju Second wind i ne broje padove.
- **Pad poslije Revivea** je isti pokušaj: broji se jednom (prvi kraj), isto kao `f<L>` u analitici.
- **Drugi level** (npr. promjena puta iz dev alata) počinje od nule: niz pamti level.
- **Prolaz** (i poslije Revivea) briše niz u toj sezoni. Sezone se broje odvojeno.
- **Stari save** (prije builda 24) nema niz i kreće od nule. Pokvaren red se odbaci.

## 3. Blaža kriva — kalibracija

**Poluge:** gustina prepreka (`obstacle_scale`) i parovi (od L16 rastu upola sporije: 0,31 … 0,40, kao u dizajnu § 12.1). Brzina, rampa, trajanje i plijen se ne mijenjaju.

Zašto ne samo dizajnov prijedlog i zašto ne brzina:
- Dizajnova kriva (od L16 prepreke i parovi rastu upola sporije) jedva pomaže: average L20 5 → 8 %, casual i dalje 0 %.
- Brzina upola sporija skoro ništa ne mijenja u modelu (potrebna gustina 0,43 umjesto 0,40 na L25). Zato brzina ostaje, pa se osjećaj „sve brže“ ne gubi.

**Cilj (prijedlog, odluka 1 u § 8):** prosječan igrač L15 ~35 %, L20 ~30 %, L25 ~20 % po pokušaju (blagi pad prema kraju puta, L25 ostaje „finale“). Kriva je bisekcijom pogođena za average, pa izglađena (`b24_level_calib.py --fit`).

| Level | `obstacle_scale` | `pair_chance` (tabela) | casual | average | skilled |
|---|---|---|---|---|---|
| 15 | 0,87 | 0,30 (0,30) | 9 → 14 % | 29 → 37 % | 54 → 61 % |
| 16 | 0,81 | 0,31 (0,32) | 4 → 10 % | 22 → 34 % | 45 → 57 % |
| 17 | 0,74 | 0,32 (0,34) | 3 → 10 % | 15 → 31 % | 44 → 58 % |
| 18 | 0,66 | 0,33 (0,36) | 1 → 8 % | 12 → 29 % | 35 → 56 % |
| 19 | 0,58 | 0,34 (0,38) | 1 → 8 % | 9 → 30 % | 30 → 57 % |
| 20 | 0,53 | 0,35 (0,40) | 0 → 7 % | 5 → 30 % | 18 → 56 % |
| 21 | 0,48 | 0,36 (0,42) | 0 → 8 % | 3 → 28 % | 17 → 53 % |
| 22 | 0,46 | 0,37 (0,44) | 0 → 8 % | 2 → 26 % | 12 → 50 % |
| 23 | 0,43 | 0,38 (0,46) | 0 → 5 % | 0 → 26 % | 8 → 48 % |
| 24 | 0,42 | 0,39 (0,48) | 0 → 3 % | 0 → 22 % | 8 → 46 % |
| 25 | 0,40 | 0,40 (0,50) | 0 → 3 % | 0 → 16 % | 4 → 43 % |

Tabela: `python scripts/analytics/b24_level_calib.py --n 1000` (1000 runova po ćeliji, bez Revivea).

- Šum je ±2–3 poena po ćeliji, pa susjedni leveli mogu izgledati obrnuto (L19 30 %, L18 29 %). L25 je u dva prolaza bio 16 % i 19 %.
- Sa krivom je tok prepreka od L15 do L25 skoro isti, ~0,55–0,61 reda u sekundi (u tabeli raste 0,70 → 1,51). Težina od L15 dolazi iz brzine, trajanja i parova.
- Casual igrač i sa krivom prelazi L20–25 u 3–8 % pokušaja. Njemu pomaže Second wind (§ 4); krivu ne treba spuštati za njega, jer bi tada vješt igrač prolazio sve iz prve.
- Pravilo za kasnije podešavanje: u modelu −0,05 `obstacle_scale` na L20 diže prolaz prosječnog igrača za ~5–6 poena.

## 4. Second wind

- **Pravilo:** poslije 3 / 6 / 9 padova zaredom na istom levelu (kamen na kojem Pip stoji) sljedeći pokušaj ima ×0,9 / ×0,8 / ×0,7 toka prepreka; najviše 30 % manje. Prolaz vraća na 0. Bez reklame i bez kupovine.
- **Igrač vidi** pilulu `Second wind · fewer obstacles` na uvodu levela (mjesto gdje inače piše `<pojas> · 2:00`). Ništa drugo se ne mijenja ni ne pokazuje.
- **Pokušaja do prolaza** u modelu (očekivano · vjerovatnoća da pređe u 10 pokušaja; ∞ = ne prelazi):

| Level | casual: tabela | + SW | kriva | kriva + SW | average: tabela | + SW | kriva | kriva + SW |
|---|---|---|---|---|---|---|---|---|
| 15 | 11,5 · 60 % | 7,6 · 75 % | 7,4 · 77 % | 5,9 · 86 % | 3,5 · 97 % | 3,2 · 99 % | 2,7 · 99 % | 2,6 · 100 % |
| 18 | 134 · 7 % | 18,5 · 28 % | 11,9 · 58 % | 7,1 · 79 % | 8,4 · 72 % | 6,1 · 85 % | 3,4 · 97 % | 3,1 · 99 % |
| 20 | 330 · 1 % | 102 · 6 % | 13,9 · 53 % | 7,8 · 75 % | 18,5 · 43 % | 10,0 · 60 % | 3,3 · 97 % | 3,1 · 99 % |
| 22 | ∞ · 0 % | 237 · 1 % | 13,0 · 55 % | 8,8 · 66 % | 58,8 · 16 % | 18,3 · 28 % | 3,8 · 95 % | 3,5 · 98 % |
| 25 | ∞ · 0 % | ∞ · 0 % | 38,5 · 23 % | 12,9 · 46 % | 233 · 3 % | 57,4 · 5 % | 6,1 · 84 % | 4,9 · 93 % |

- Sam Second wind ne ruši zid na L20+ (casual L20: 102 pokušaja). Sama kriva ostavi casual igrača na ~14 pokušaja za L20 i ~38 za L25. **Zajedno** casual pređe L15–25 za ~6–13 pokušaja, a average za ~3–5. Zato dizajn (§ 12.1) ide s obje pomoći.
- Vješt igrač sa krivom prelazi L15–25 za ~2 pokušaja; Second wind ga skoro nikad ne dotakne.

## 5. Analitika

| Šta | Gdje | Kad |
|---|---|---|
| `sw` u `summary` | niz padova stigao do nove stepenice (3 / 6 / 9) | **uvijek**, i kad je Second wind isključen: koliko često bi pomogao |
| `swr` / `swp` u `summary` | pokušaji s manje prepreka (prvi kraj) / prelazi s njima | samo kad je uključen |
| `second_wind` {`l` level, `st` stepenica 1–3, `f` padova, `g` kriva 0/1, `d` dan} | rijedak događaj kad se pomoć uključi igraču | samo kad je uključen; najviše 3 po levelu po sezoni |

- Bez ličnih podataka i slobodnog teksta; svi propovi su brojevi.
- Budžet: `sw` / `swr` / `swp` ne prave nove događaje (idu u postojeći `summary`). `second_wind` je rijedak.
- Uključena kriva se vidi po `app_build_number` (build s uključenim prekidačem) i po `g` u `second_wind`.
- `retention_forecast.py aptabase` u sekciji „Leveli 10–25“ ispiše `sw` na 100 padova, `swr` / `swp`, tabelu `second_wind` po stepenici i **presudu** (§ 6).

## 6. Kad i kako uključiti (uputstvo)

**Mjera:** „padova po prelazu“ (`f<L>` / `p<L>`) na kamenu na kojem igrač stoji, svi igrači i sve sezone zajedno. To je kolona iz čitača: `python scripts/analytics/retention_forecast.py aptabase --csv export.csv`. Što je broj veći, to igrači više puta padnu prije nego pređu.

**Kada gledati:** najranije 14 dana poslije uploada builda 23 (analitika v2), i tek kad L15 ima bar **200** pokušaja (`f15` + `p15`). Leveli 16–20 ulaze u ocjenu tek sa **100+** pokušaja. Dok toga nema, presuda je `data` i prekidači ostaju isključeni.

| Presuda | Uslov (padova po prelazu) | Šta uraditi |
|---|---|---|
| `none` | L15 ≤ 3 **i** najgori od L16–20 ≤ 5 | ništa, prekidači ostaju isključeni |
| `second_wind` | između (L15 3–5 ili najgori od L16–20 5–8) | `"second_wind": true` |
| `both` | L15 > 5 **ili** najgori od L16–20 > 8 (≈ medijan pokušaja > 6, prag iz dizajna § 12.1) | `"gentle_curve": true` i `"second_wind": true` |

Za orijentaciju, model s mješavinom igrača (trećina casual, average i skilled, bez odustajanja):
- **bez pomoći:** L15 ~4,5 padova po prelazu, a na L20 casual igrač skoro nikad ne prođe → presuda `both`;
- **s krivom i Second windom:** L15 ~2,4, L20 ~3,2, L25 ~5,7 → ispod cilja iz koraka 4.

Pravi broj zavisi od toga ko igra i koliko brzo odustaje, pa se odlučuje po podacima, ne po modelu.

**Kako uključiti:**
1. U `game/data/run_levels/levels.json` → `"assist"` staviti `true` na prekidač iz presude. Kod se ne dira.
2. Testovi: GUT (cijela svita) i smokei `level_assist|run_smoke|level_path|levels25|levels_endless|economy_balance` (`-Workers 1`). Tri provjere tada **namjerno padnu**: GUT `test_switches_in_the_data`, `level_assist_smoke` (prva provjera) i `test_b24_level_calib.py` (`test_shipped_switches_and_curve_are_sane`). U istom commitu promijeniti njihovo očekivanje na uključen prekidač (N-28 je tako uključio Second wind).
3. Uobičajen release: verzija, `release-check.ps1`, upload. Red u `play-uploads.md`: „pomoć za levele uključena“.
4. **Poslije 14 dana** ponovo pokrenuti čitač. Cilj s pomoći: L15 ≤ 3, L20 ≤ 5, L25 ≤ 7 padova po prelazu.
   - Ako je i dalje iznad cilja, spustiti `obstacle_scale` za 0,05 na levelima iznad cilja i provjeriti modelom (`python scripts/analytics/b24_level_calib.py --levels 15-25`).
   - Ako je prelako (L15–20 < 1 pad po prelazu), vratiti 0,05 gore.
   - Mijenjati samo `"gentle"` u `levels.json`. `obstacle_scale` ne smije rasti od levela do levela, a parovi ne smiju padati; GUT i `test_b24_level_calib.py` to provjeravaju.

## 7. Testovi

- **GUT `test_level_difficulty.gd` (10):**
  - prekidači isključeni u podacima;
  - isključeno = tabela (isti objekat configa, i poslije 5 padova zaredom);
  - kriva mijenja samo L15–25 i samo tok prepreka i parove (brzina, rampa, trajanje, plijen isti; parovi nikad iznad tabele i rastu; `obstacle_scale` ne raste od levela do levela);
  - brojač Second winda 1…12 padova → 0 / 0,1 / 0,2 / 0,3, prolaz briše;
  - Second wind × kriva (0,53 × 0,9 na L20);
  - Revive: isti run, pad poslije Revivea se ne broji dvaput, prolaz poslije Revivea briše niz;
  - Endless i ponavljanje pređenog levela bez pomoći;
  - niz po sezoni i levelu, save (stari i pokvaren);
  - bilješka `second_wind` samo na novoj stepenici (3 / 6 / 9, ne 10), `on` prati prekidač;
  - model `AnalyticsEvents` (`sw` / `swr` / `swp`, događaj samo kad je uključen, samo brojevi, zbir preživi restart).
- **Smoke `level_assist_smoke`:** prava run scena na L20 poslije 4 pada. Isključeno: 1,030 reda prepreka u sekundi, pilula `Sprint · 2:00`. Uključeno: ×0,477 → 0,491 reda u sekundi, pilula `Second wind · fewer obstacles` stane u ekran, trajanje 2:00.
- **Python:** `test_b24_level_calib.py` (6: podaci, primjena krive, pokušaji, ciljevi) i `test_retention_forecast.py` (+6: presuda, Second wind u izvještaju).
- **GUT cijela svita:** 320 / 320 (prazan APPDATA).
- **Povezani smokei** (`-CleanSave -Workers 1`, prekidači isključeni): `level_assist_smoke`, `run_smoke`, `run_revive_resume_smoke`, `levels25_smoke`, `levels_endless_smoke`, `economy_balance_smoke`, `analytics_v2_smoke`, `analytics_send_smoke`, `save_persistence_smoke` OK.
  - `level_path_smoke` pada na provjeri s rokom „path should be open after 0.56 s“. Isti pad je i na osnovnom kodu pod opterećenjem (A/B u [[../build-23/analitika-v2|analitika-v2]] § Status); ne dira ovu izmjenu.
- **Prekidači privremeno uključeni** (provjera uputstva § 6): `levels25_smoke`, `economy_balance_smoke`, `levels_endless_smoke`, `run_smoke`, `run_revive_resume_smoke` OK. Pravila tabele („korak 21–25 = korak 16–20“, sve brže i gušće) i dalje važe, jer kriva ne dira `obstacle_chance` ni brzinu, a parovi s krivom rastu ravnomjerno (0,30 → 0,35 → 0,40).

## 8. Odluke za vlasnika

1. **Cilj kalibracije:** prosječan igrač L15 ~35 %, L20 ~30 %, L25 ~20 % po pokušaju (zadatak je tražio 25–35 % na L20; model daje 37 / 30 / 16–19 %). **Preporuka: da.** L25 ostaje najteži, jer nosi najveći sanduk (2000 coina).
2. **Uključiti tek po podacima (Q14), po pragovima iz § 6.** **Preporuka: da.** Model nema Revive ni stvarne igrače, a čitač sam ispiše presudu.
3. **Tekst pilule** `Second wind · fewer obstacles`. **Preporuka: da**, kao u dizajnu § 12.1. Kraće bi bilo `Second wind`, ali onda igrač ne zna šta se promijenilo.
4. **Second wind i na ponavljanju pređenog levela?** **Preporuka: ne.** Ponavljanje ne blokira napredak, a brojač bi zbunio analitiku.
5. **Second wind odmah, i prije podataka?** Ovo je alternativa preporuci 2. Pomaže samo onome ko padne 3 puta zaredom, a ne mijenja igru ostalima. Preporuka je bila „ne“. **Odluka 2026-12-29 (review N-28): da** — uključen prije javnog izdanja, jer javni igrači su uglavnom lagani i srednji profil, a model kaže da lagan igrač bez pomoći ne pređe L20. Blaža kriva i dalje čeka podatke (§ 6). Analitika `sw` / `swr` / `swp` sada mjeri stvarno djelovanje.

## 9. Šta ostaje

- Model je pretpostavka: pravi brojevi stižu iz analitike v2 (build 23). Prvi pravi export provući kroz čitač i odlučiti po § 6.
- `b24_level_calib.py` uvozi `b24_economy_sim.py` iz dizajn grane (`claude/design-next-wave-f58516`). Radi tek kad su obje grane spojene; čiste funkcije su testirane i bez modela.
- `level_path_smoke`: provjere s rokom (0,56 s / 2 s) padaju pod opterećenjem i na osnovnom kodu — prijedlog za posebnu popravku (rok iz `CampSmokeUtil` ili čekanje na stanje umjesto vremena).
- Pun `smoke-all` ide na integracionoj grani builda 24.
