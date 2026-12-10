---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, home, polje, ekonomija, bug]
povezano:
  - plan-fix-tel-8
  - plan-fix-tel-7c-cvijece-polje
  - plan-fix-tel-8a-run-rasipanje
ai_sažetak: "FIX-TEL-8b: bug — ubrani cvijet nekad ne posivi (Pipovo njuškanje ubija tween berbe); berba na polju dobija rasipanje novčića do brojača + velika šansa za sjeme tog cvijeta koje leti do brojača sjemena; sim ekonomije."
---

# FIX-TEL-8b — Home polje: bug sivila + rasipanje + sjeme

> Roditelj: [[plan-fix-tel-8|FIX-TEL-8]] · prethodni: [[plan-fix-tel-7c-cvijece-polje|7c]] · 2026-12-09

## 1. Bug: cvijet ne posivi odmah

**Prijava:** „nekad neko cvijeće ne posivi odmah, tek kad odem negdje drugo pa se vratim na Home; mislim da je to kad odem mergati, vratim se i skupim sve novčiće — baguje cvijeće koje je tek spojeno u areni.“

**Nađeni uzrok (glavna sesija, potvrditi testom):** `SeasonField._tap_flower` → `flower.play_pick()` (tween: naklon + latice → **tek na kraju** `set_stage(1, true)`), pa `_pip_visit(flower)`. Kad je Pip blizu (`<= PIP_SNIFF_NEAR`) odmah ide `_start_sniff_idle()` → `flower.play_sniff()` → `_kill_fx()` **ubije tween berbe prije callbacka** → cvijet ostane šaren ★3 iako je u GameState ubran. Isto kad Pip stigne prije kraja tweena, i kad nasumično šetajuće njuškanje (`_start_sniff` → `_pick_sniff_flower`) izabere upravo taj cvijet. Popravi ga tek sljedeća izgradnja polja (izlazak s Homea). Poslije Arene je češće jer novi cvijet ima `play_grow` (fresh) i Pip šeta oko novih cvjetova.

**Ispravka (u dubinu, ne samo jedan put):**
- Stanje cvijeta (tier / grey) je **logika, ne kraj animacije**: `play_pick` odmah postavi ciljno stanje (`_target_tier`/`_target_grey`), animacija samo prikazuje prelaz; `_kill_fx()` / `_end_fx()` uvijek primijene ciljno stanje.
- `play_sniff`, `play_nudge`, `play_grow` ne prekidaju berbu (`_picking`) — ili je završe trenutno pa krenu.
- `_pick_sniff_flower` ne bira cvijet koji se bere.
- Provjeri i ostale puteve: `refresh_growth` poslije Arene (season_stage), `_built_stash = _roster_stash()` u `_tap_flower` (prepisuje potpis i tako **sakrije** promjenu rostera iz Arene → novi cvijet se ne izgradi do sljedećeg rebuild-a), `_rebuild_flowers` usred berbe, `_refresh_stages` (preskače `is_picking`), poll 15 s, `apply_season` deferred rebuild.
- Unos u `greske-katalog.md` (#83).

**Test:** u `field_harvest_smoke.gd` (ili novi `field_grey_smoke.gd`): Pip stoji odmah pored cvijeta → tap → poslije ≤ trajanje berbe cvijet je `grey`; tap + odmah `_start_sniff_idle` na isti cvijet; tok „Arena merge (star3 count++) → povratak → tap novog cvijeta“.

## 2. Rasipanje novčića pri berbi

Danas: `meta_hub.show_coin_earn_from` → `FloatPop.earn` („+5“ leti). Novo: `ScatterBurst` (`scripts/visual/scatter_burst.gd`, zajednički s 8a) — novčići (broj komada = coins, max 6) se raspu oko glave cvijeta i odlete do coin čipa u top baru; brojač se osvježi na zadnjem komadu (ne tajmerom 0,45 s). ScatterBurst čvor živi u hubu (iznad top bara), prewarm kad se polje otvori.

## 3. Sjeme uz berbu

„Velika šansa da se pokupi i cvijet zajedno s novčićima — tip cvijeta na koji se klikće; animacija rasipanja ide u svoj zbir, prema brojaču sjemena.“

- Domen `FieldHarvestDomain`: `SEED_CHANCE` (početno 0,6), `DAILY_SEED_CAP` (početno 10), brojanje po danu u saveu (`seeds_day`, `seeds_today`), deterministički test (injektuj rng ili `roll`).
- `GameState.field_pick` vraća Dictionary `{coins, seed_type, seeds}` (ili novu funkciju — pazi na pozivaoce i testove); sjeme ide kroz `add_seeds_to_bag` (poštuje kapacitet korpe; puna korpa → 0 sjemena, oblačić „Bag full“ jednom dnevno, kao cap note).
- Hub: drugi `ScatterBurst` poziv s ilustracijom tog sjemena → seed čip top bara.
- **Sim:** `scripts/dev/economy_sim.gd` — dodaj sjeme iz berbe u `_daily` (iza `MM_SIM_NO_FIELD`), uporedi prije / poslije za casual / average / skilled / casual rush (dani do otključavanja Amber, svi izgledi). Ako se tempo pomjeri > ~8 % na bilo kojem profilu, smanji šansu ili dnevni cap i ponovi. Brojke u `02-design/ekonomija-brojevi.md` (red „berba polja“).
- Pillar 2 (Fair F2P): sjeme je besplatno, bez reklama i kupovine — OK.

## Fajlovi (samo ovi)

`ui/season_field.gd`, `ui/season_field_flower.gd`, `economy/field_harvest.gd`, `autoload/game_state.gd` (samo `field_*` funkcije i save field_harvest), `meta/meta_hub_controller.gd` (samo funkcija za berbu + ScatterBurst čvor), `ui/guide/guide_hub.gd` (samo tekst lekcije home_pick ako se mijenja), `dev/economy_sim.gd`, `dev/field_harvest_smoke.gd` + novi testovi.

## Gotovo kad

- Bug reprodukovan testom PRIJE ispravke (test pada), pa zelen poslije.
- `field_harvest_smoke`, `season_meadow_smoke`, `fixes_1016_smoke`, `season_home_smoke`, `scatter_burst_smoke` zeleni.
- Sim tabela prije / poslije; slika berbe u `fix-tel-8-slike/`.
