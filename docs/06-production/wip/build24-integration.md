---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, build-24, integracija, wip]
povezano:
  - integracija
  - CHECKPOINT
ai_sažetak: "WIP build 24 integracije (grana claude/build24-integration): 6 grana spojeno, katalog #118–#127, analitika gb / weekly_bloom / look_buy, popravka vijenca ispod taglinea, GUT 555/555 — ostaje pun smoke-all -Workers 1, rerun palih, A/B na build23-integration i završni izvještaj."
---

# WIP — build 24 integracija (sačuvano 2026-12-25)

Rad je zaustavljen na zahtjev vlasnika i sačuvan za kasnije. Grana `claude/build24-integration` (od `claude/build23-integration` 37c6ab9), pushana na origin; master nije diran, version code / release-check nisu dirani. Glavni izvještaj (nacrt): [[06-production/build-24/integracija|build-24/integracija]].

## Gotovo i testirano

- **Spajanje 6 grana** (`--no-ff`, redom): `b24-level-difficulty` 3c55f5d · `notifications` 08981e4 · `b24-run` 1eb7a9d · `b24-arena-c9892b` 1a3bbd6 · `b24-journal-season-a60a0c` 3dd8580 · `b24-cosmetics` ebe6345. Sukobi i rješenja: izvještaj § 1. Na dan čuvanja nijedna grana nije imala nove commitove (`claude/b24-cosmetics-3` je novi paket 3 — nije za ovaj build).
- **Katalog grešaka** build 24 prenumerisan na #118–#126 (9407e0a), plus novi #127 (tagline / vijenac).
- **Analitika** (ffaa4a7): `gb` u dnevnom zbiru, `weekly_bloom` {s, d}, `look_buy` {it, c, d}, izvor coina `e_week`. GUT + `analytics_v2_smoke` OK.
- **GUT:** 555 / 555, 56 / 56 skripti (log `wip/build24-integration/logs/b24_gut.log`).
- **Pip na polju + poklon** (`build24_pip_gift_capture.gd`, 16:9): OK — uz poklon nema sezonskih rekvizita, poslije predaje pravim dodirom ima.
- **Popravka: vijenac pune livade (D3) ispod taglinea sezone (§ 8.6)** — `main_menu.gd`, `season_stage.gd`. `meadow_trophy_smoke` dopunjen; A/B: stari kod pada, novi prolazi (`logs/ab_trophy_*.log`).
- **Home na 16:9 / 19,5:9 / 21:9** (`build24_home_capture.gd`): OK, bez preklapanja, tačke Arena / Home / Shop gore (`logs/cap2_home_*.log`).
- **Ekonomija build 23 + 24:** sim na spojenim podacima = dizajn § 11.9 (Amber casual −26 %, average −23 %, skilled −10 %). Tabele: `wip/build24-integration/b24_int_sim_report.md`, sirovo: `b24_int_sim.json`.

## Napisano, a netestirano

- Popravka vijenca nije prošla kroz **pun** smoke-all (samo `meadow_trophy_smoke` i Home snimci). Mijenja i `SeasonStage._apply_tagline` (tekst / mjesto taglinea se sada računaju i dok je skriven) — pokriva ga `journal_detail_smoke`, nije pušten poslije izmjene.
- GUT je pušten prije popravke vijenca (popravka je samo UI).
- Izvještaj `build-24/integracija.md` je nacrt: § 5 i § 6 čekaju smoke-all.
- Nove skripte `build24_pip_gift_capture.gd` i `build24_home_capture.gd` još nemaju `.uid` (nastaje na sljedećem `--import`; commitati ga tada).

## Šta ostaje (redom)

1. Provjeriti da li su `b24-*` / `notifications` grane dobile nove commitove (`git rev-list --count claude/build24-integration..claude/<grana>`); ako jesu — spojiti ponovo (`--no-ff`, poruka `-m`).
2. Ako je worktree svjež: `--import` (prvo kopirati AdMob / Billing / AppUpdate `android/bin` i `ios/bin` iz glavnog checkouta), pa vratiti `.import` LF šum.
3. `journal_detail_smoke` i `season_home_smoke` pojedinačno (diraju tagline i polje).
4. **Pun smoke-all jednom**, samo uz ≥ 1 GB slobodnog RAM-a i bez drugih teških Godot procesa: `.\scripts\smoke-all.ps1 -CleanSave -Workers 1` (164 smokea, ~1,5–2 h, pokrenuti u pozadini).
5. Pale ponovo s `-Workers 1 -Filter <ime>`; što i dalje pada — isto na `claude/build23-integration` (A/B); ako pada samo ovdje → popraviti (smoke čeka stanje, ne vrijeme, #115; novi razlog Home tačke, #117).
6. Dopuniti `build-24/integracija.md` § 5 i § 6, commit, javiti glavnoj sesiji.

## Poznati rizici

- Smokeovi koji traže tačan spisak razloga Home tačke mogu pasti zbog novog `season_ready` razloga (#117) — `home_tab_news_smoke` je već dopunjen (korak 5b), ostali nisu provjereni.
- Smokeovi s fiksnim čekanjem padaju pod opterećenjem (6 Godot procesa drugih sesija je radilo istovremeno); prije zaključka uvijek rerun s `-Workers 1`.
- Vijenac je sada ~75 px niže na polju (ispod 2 reda taglinea) — ne dira Goals / korpu / „This week" ni gornji red cvijeća na 3 omjera, ali na drugim omjerima nije gledan.
- Tagline i vijenac zavise od `seasons.json` `tagline` (sve sezone imaju tekst); sezona bez taglinea → vijenac na starih 104 px.

## Komande za provjeru

```powershell
git switch claude/build24-integration
git log --oneline claude/build23-integration..HEAD --first-parent
```

GUT (headless, izolovan APPDATA):

```powershell
$env:APPDATA = "$env:TEMP\mm_b24_appdata"; & "<Godot_console.exe>" --headless --audio-driver Dummy --path game -s res://addons/gut/gut_cmdln.gd -gexit
```

Pojedinačni smoke / pun smoke-all:

```powershell
.\scripts\smoke-all.ps1 -CleanSave -Workers 1 -Filter "meadow_trophy|journal_detail|season_home|analytics_v2"
```

```powershell
.\scripts\smoke-all.ps1 -CleanSave -Workers 1
```

Slike (pravo crtanje, prozor van ekrana): pokretači u `wip/build24-integration/tools/` (`run_b24_captures.ps1`, `run_b24_trophy_ab.ps1`) — putanje u njima pokazuju na stari scratchpad, prepraviti `$sp` prije pokretanja. Ekonomija:

```powershell
python scripts/analytics/b24_economy_sim.py --reps=40 --seed0=2000 --day-min=25 --profiles=casual,average,skilled --variants=base,b23,b23_rec_one --stop-at="amber_canopy otključan" --workers=2 --out=b24_int_sim.json
```

Alati spajanja (`keep_both.py`, `resolve_custom.py` + `resolvers.py`, `renumber_b24.py`) su u `tools/` za slučaj ponovnog spajanja — već primijenjeni, ne pokretati ponovo na istim fajlovima.
