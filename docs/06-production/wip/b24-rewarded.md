---
type: produkcija
status: draft
milestone: M8
tags: [wip, build-24, rewarded, j2, reklame]
povezano:
  - rewarded-mjesta
  - scope-i-granice
  - analitika-v2
ai_sažetak: "Status J2 (dva nova rewarded mjesta, isključena) na grani claude/b24-rewarded: kod i testovi gotovi (GUT 326/326, smokeovi OK); ostaju spajanje s drugim b24 granama, odluke vlasnika i uključivanje po pragu iz analitike."
---

# WIP · Build 24 · J2 rewarded mjesta (sačuvano 2026-12-25)

> Roditelj: [[../_index|06-production]] · Glavni dokument: [[../build-24/rewarded-mjesta|rewarded-mjesta]] (pod-plan, prag za uključivanje, model ekonomije, odluke za vlasnika).

**Grana:** `claude/b24-rewarded`, napravljena iz `claude/analytics-v2-a41dcb`.
- Kod: commit `540eec1`.
- Ovaj status i model: sljedeći WIP commit.
- `master` nije diran.

## Gotovo i testirano

- **„Free coins" u Shopu:** red na vrhu Looks, 40 C po odgledanoj reklami, 3 puta dnevno, `N / 3 today` pokazuje koliko je ostalo, poslije `Come back tomorrow`.
- **„×2 coins" na sanduku Level Patha:** ispod Claim. Coini ×2, cvijeće ×1, dok reklama traje Claim čeka. Lista sanduka je u `chest_double_levels`.
- **Prekidači:** `game/data/ads/rewarded_spots.json`, oba **false**. AdManager odbija isključeno mjesto (`invalid_placement`).
- **Pillar 2:**
  - nagrada samo na odgledanu reklamu;
  - reklama ne stigne → `No ad · Retry`, bez nagrade, Claim radi;
  - bez pritiska i odbrojavanja;
  - ništa prije kraja vodiča;
  - dupli tap = jedna reklama.
- **Analitika:** `q_` / `x_` / `w_` / `o_` po mjestu u `summary`. Čitač `retention_forecast.py aptabase` ima sekciju „Rewarded po mjestu" s presudom `data` / `fix` / `off` / `chest` / `on`.

| Test | Rezultat |
|---|---|
| GUT cijela svita | **326 / 326** (2717 provjera) |
| GUT `test_ad_placements.gd` (nov) | 16 / 16 |
| `rewarded_spots_smoke` (stub reklama, pravi dodir) | OK |
| 13 srodnih smokeova (`shop_*`, `loot_ad_retry`, `touch_scroll`, `analytics_*`, `save_persistence`, `meta_hub_flow`, `economy_balance`, `level_path_swipe`) | 13 / 13 OK |
| `text_clip_audit_smoke` (mjesta uključena) | OK, 92 ekrana / 1114 tekstova |
| `retention_forecast` unittest | 34 / 34 |

## Netestirano / poznato

- **`level_path_smoke`** pada na provjeri s rokom („path should be open after 0.56 s"). Pada i na osnovnom kodu. Verzija iz K1 grane (`claude/in-app-review-tech-1e71f2` + `smoke_wait.gd`) na ovom kodu **prolazi**, pa pri spajanju uzmi K1 verziju.
- **Nije pokrenuto:**
  - pun `smoke-all` (pravilo: samo srodni smokeovi);
  - `ads-emulator-check.ps1` za nova mjesta (tek pri uključivanju, s test reklamama);
  - `release-check.ps1`.
- **Nije spojeno** ni s jednom drugom b24 granom. Očekivani konflikti su u bilješci `b24-rewarded-j2-predaja.md` u notes folderu glavne sesije:
  - `game_state.gd` (isto mjesto kao `season_ready` iz b24-journal);
  - `summary_key_ok`;
  - `text_clip_audit_smoke.gd`;
  - `scope-i-granice.md`, `changelog.md`, `greske-katalog.md`.

## Šta ostaje (redom)

1. **Vlasnik bira** (pod-plan § 8). Preporuka:
   - Free coins **2 × 40** i ×2 samo na sanducima **5, 10, 15**;
   - prag 70 % / 50 %;
   - `N / 3 today` = ostalo;
   - bez novog AdMob unita;
   - red ostaje u Looks.
2. **Spajanje u integracionu granu builda 24:**
   - riješi konflikte (zadrži oba reda);
   - uzmi K1 `level_path_smoke`;
   - katalog #180–#181 prenumeriši ako se sudari.
3. **Poslije spajanja:** GUT i smokeovi `rewarded_spots|loot_ad_retry|level_path|shop|text_clip_audit` (`-Workers 1 -CleanSave`).
4. **Build 24 izlazi s isključenim mjestima.** Čekati ≥ 7 dana i ≥ 300 zahtjeva na Revive i duplom plijenu, pa pročitati presudu u čitaču.
5. **Presuda `on` / `chest`:**
   - u `rewarded_spots.json` uključiti prekidač(e) i podesiti `free_coins_daily` i `chest_double_levels`;
   - u istom commitu promijeniti očekivanje u `test_switches_are_off_in_the_data` i u prvom bloku `rewarded_spots_smoke`;
   - `ads-emulator-check.ps1` → `ADS OK`;
   - pa uobičajen release.
6. **14 dana poslije uključivanja:** prihvat `w_` / `o_`, `e_ad`, `r_free_coins` / `r_chest_double`, dani do `season_unlock`. Ako je sadržaj > 10 % brži, smanjiti dnevni limit.

## Komande za provjeru

Godot uvijek headless, jedan proces, s ≥ 1 GB slobodnog RAM-a. GUT ide s `APPDATA` u scratch folder, nikad na pravi save.

```powershell
cd game
$env:APPDATA = "$env:TEMP\mm_gut_appdata"
& "C:\Users\Alem\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64_console.exe" --headless --audio-driver Dummy --rendering-driver opengl3 --path . -s res://addons/gut/gut_cmdln.gd -gconfig= -gdir=res://test/unit -gprefix=test_ad_placements -gexit
```

```powershell
.\scripts\smoke-all.ps1 -Workers 1 -CleanSave -Filter "^(rewarded_spots|loot_ad_retry|shop|touch_scroll|text_clip_audit)_smoke$"
```

```powershell
cd scripts\analytics; python -m unittest test_retention_forecast
```

```powershell
python scripts\analytics\retention_forecast.py aptabase --csv export.csv
```

## Fajlovi u `wip/b24-rewarded/`

| Fajl | Šta je |
|---|---|
| `j2_sim.py` + `b24_economy_sim.py` | Omotač i snimak modela ekonomije na kojem je J2 mjeren (§ 4 pod-plana). `b24_economy_sim.py` je verzija s dizajn grane od 04:54; kasnija verzija (`7b16816`, build 25) se razlikuje. Pokretanje iz ovog foldera: `python j2_sim.py 40` (osnovne varijante) ili `python j2_sim.py 40 base,free40,chest2s,chest15,free80_c2s,free40_c2s,free80_c15`. Traje oko 20 min. |
| `j2_out_main.*`, `j2_out2.*` | Izlaz te dvije serije (dani do Frost / Lantern / Amber po varijanti). |
| `run_when_ram.ps1` | Pomoćna skripta: čeka ≥ 1 GB RAM-a, pa pokrene GUT ili `smoke-all` s jednim radnikom. Putanje worktreeja i Godota su upisane u skriptu, pa ih promijeni prije upotrebe. |
