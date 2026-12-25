---
type: produkcija
status: draft
milestone: M8
tags: [wip, build-23, pregled-koda]
povezano:
  - pregled-koda
  - greske-katalog
  - integracija
ai_sažetak: "Status sačuvanog rada na grani claude/b23-review-fixes: pregled koda builda 23 je gotov, 5 grešaka (#130–#134) ispravljeno i testirano (GUT 421/421, 8 smokeova OK); ostaje spajanje u integraciju i pun smoke-all tamo."
---

# b23-review-fixes — status (sačuvano 2026-12-26)

**Grana:** `claude/b23-review-fixes`, od `claude/build23-integration` (`37c6ab9`). Izvještaj: [[06-production/build-23/pregled-koda|pregled-koda]].

## Gotovo i testirano

Pregled diffa `master..claude/build23-integration -- game/` je završen (datumi, save, ekonomija, analitika, UI, Android). Ispravljeno je 5 grešaka. Za svaku je test prvo pao bez ispravke, a s ispravkom prolazi:

| # | Greška | Fajl | Test |
|---|---|---|---|
| #130 | stari save: sanduk uzet prije ažuriranja → „svih 7 dana uzeto“ | `game/scripts/economy/daily_gift.gd` | `test_daily_gift.gd` (2 nova testa + 1 ispravljen) |
| #131 | poslije ponoći ili noći u pozadini tap na Gift kaže „Tomorrow“ | `game/scripts/ui/main_menu.gd` | `daily_gift_smoke` „new day“ |
| #132 | Back s otvorenim prozorom zatvori polje, prozor ostane | `game/scripts/ui/season_stage.gd` | `daily_goals_smoke` (Back) |
| #133 | „Welcome back!“ prebriše otvoren prozor poklona | `game/scripts/ui/main_menu.gd` | `daily_gift_smoke` „comeback waits“ |
| #134 | vijenac nevidljiv poslije promjene sezone u toku ulaza | `game/scripts/ui/meadow_trophy_badge.gd` | `test_meadow_trophy.gd` (1 nov test) |

Rezultati (headless, `--audio-driver Dummy`, scratch `APPDATA`, jedan Godot proces):
- **GUT:** 421 / 421.
- **Smokeovi, svi OK:**
  - `daily_gift_smoke`, `daily_goals_smoke`, `meadow_trophy_smoke`, `wardrobe_smoke`;
  - `settings_screen_smoke`, `level_path_smoke`, `daily_chest_look_smoke`, `notify_dots_smoke`.

Katalog: `docs/05-technical/godot/greske-katalog.md` #130–#134.

## Napisano, a netestirano

Ništa. Sav kod na grani je pokriven testovima iznad.

## Šta ostaje (redom)

1. Integraciona sesija spoji `claude/b23-review-fixes` u `claude/build23-integration`. Grana je od njenog vrha `37c6ab9`; ako se integracija u međuvremenu pomjerila, spojiti ili rebaseati.
2. Tamo pustiti pun `scripts/smoke-all.ps1` (ovdje nije pušten, po pravilu zadatka).
3. Vlasnik odluči o stavkama iz `pregled-koda.md` § 4. Najvažnije:
   - In-App Review troši 60 dana i kad Play ne pokaže karticu (namjerno po K1 § 4);
   - jednom na telefonu provjeriti da Android Back na Homeu ne gasi igru (`quit_on_go_back` nije postavljen u `project.godot`).
4. Prije builda: `scripts/release-check.ps1` → `RELEASE OK`.

## Poznati rizici

- #132 mijenja šta Back radi na polju dok je bilo koji `PopupModal` otvoren: prozor se zatvara tapom van, a prozor koji traži odluku ostaje. `settings_screen_smoke`, `wardrobe_smoke` i `level_path_smoke` prolaze, ali na telefonu Back nije proban.
- `daily_gift_smoke` dio G4 („tap na kutiju iznad Pipa“) pao je jednom pod opterećenjem (7 Godot procesa drugih sesija), a prošao u 3 druga pokretanja. Isti razred kao katalog #115.

## Komande za provjeru

Iz `game/`, u Git Bashu (`$G` = Godot exe, `$AD` = scratch kopija APPDATA da pravi save ostane netaknut):

```
APPDATA="$AD" "$G" --headless --audio-driver Dummy --rendering-driver opengl3 --path . -s res://addons/gut/gut_cmdln.gd -gexit
APPDATA="$AD" "$G" --headless --audio-driver Dummy --rendering-driver opengl3 --path . --script res://scripts/dev/daily_gift_smoke.gd
APPDATA="$AD" "$G" --headless --audio-driver Dummy --rendering-driver opengl3 --path . --script res://scripts/dev/daily_goals_smoke.gd
APPDATA="$AD" "$G" --headless --audio-driver Dummy --rendering-driver opengl3 --path . --script res://scripts/dev/meadow_trophy_smoke.gd
```

Svjež worktree: prvo kopirati `game/addons/admob/android/bin` i `ios/bin` iz glavnog checkouta (inače `--import` visi, katalog #111). Poslije `--import` vratiti `.import` šum (samo krajevi redova).
