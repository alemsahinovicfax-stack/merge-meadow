---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, run, fx, pickup]
povezano:
  - plan-fix-tel-8
  - plan-fix-tel-8b-polje-berba
ai_sažetak: "FIX-TEL-8a: svaki pickup u runu (novčić, sjeme, grm) ide istom animacijom kao grm — komadi se raspu pored Pipa i odlete u brojač, samo ilustracija bez pilule/diska; poruka „+1 Ime“ bez pozadine."
---

# FIX-TEL-8a — Run: rasipanje za svaki pickup

> Roditelj: [[plan-fix-tel-8|FIX-TEL-8]] · 2026-12-09

## Zahtjev

„Sličnu animaciju kao kada Pip prođe kroz grm — cvijeće i sjemena se raspu pa odu prema gore u zbir — generalizovano i za običan novčić i sjeme. Crtanje mi se više sviđa kad se raspe samo novčić, bez bijele pozadine ili viška. Isto za sjemena: samo ilustracija, bez pozadine. I tab gdje piše koliko i koji element je pokupljen — bez fensi pozadina.“

## Stanje prije

| Šta | Gdje | Izgled danas |
|-----|------|--------------|
| Novčić / sjeme na stazi | `run/pickup_fx.gd` (PickupFx) | Let do Pipa + događaj (coin_n1…n5, seed_r1…r3), pa **krem pilula „+1“** s ikonom (`run/pickup_pill.gd`, BG #FFF8F0, rub, sjena) leti do čipa |
| Grm | `run/run_bush_fx.gd` | Prsten + 6 listova; nagrada: goli `icon_coin` sprite-ovi (to se vlasniku sviđa) ili `RewardBush.SeedDisc` (krem disk s rubom + ikona sjemena) |
| Poruka ispod SeedChipa | `ui/run_pickup_feed.gd` → `FloatPop.with_seed` | Tamni krug + svijetli disk + cvijet, pa „+1 Ime“ |

## Rješenje

1. **Zajednički čvor `ScatterBurst`** (`scripts/visual/scatter_burst.gd`, već napravljen u glavnoj sesiji, test `scatter_burst_smoke.gd`). API: `prewarm(n)`, `play(at_screen, tex, count, target, size_px, tag, tick) -> int`, signal `piece_arrived(tag, index, last)`, `duration(n)`, `bump_chip(c)`, budžet `MAX_LIVE 24`, Reduce motion → 1 komad ravno.
2. **Novčić na stazi**: dodir s Pipom ostaje (zvuk + Pip reakcija + kratki događaj ako ne smeta), ali **pilula nestaje** — umjesto nje `ScatterBurst.play(pip, icon_coin, 1…n)`; serija (streak) daje više komada (n = streak, max 5). Brojač raste na `piece_arrived(last)` (kao danas na pill_arrived — `_pending_coins` logika ostaje).
3. **Sjeme na stazi**: ista stvar sa **ilustracijom tog sjemena** (`PickupArt.plant(type_id, tier)` ili ikona tipa iz istog izvora kao run spawn), bez diska; twin = 2 komada.
4. **Grm**: `_play_flyers` prelazi na `ScatterBurst`; sjeme iz grma = ilustracija tipa (ne `SeedDisc`). Prsten i listovi ostaju.
5. **Poruka „+1 Ime“** (`run_pickup_feed.gd`): bez kruga/diska — samo mala ilustracija cvijeta + tekst s obrubom (čitljivost na svakoj sezoni). Dirati samo grane za sjeme u `FloatPop` (`with_seed` crtanje) — `FloatPop.earn` koristi hub i ne smije se promijeniti.
6. **Performanse**: `run_pickups_cpu_bench.gd`, `run_hud_perf_bench.gd` prije / poslije (mjeri „prije“ PRVO, prije izmjene — bez `git stash`). Cilj: nijedan novi čvor po pickupu kad je bazen zagrijan; isti ili manji trošak od pilule.

## Fajlovi (samo ovi)

`run/pickup_fx.gd`, `run/pickup_pill.gd` (ukloniti ili ostaviti neiskorišten — javi), `run/run_bush_fx.gd`, `run/reward_bush.gd` (samo SeedDisc ako se briše), `run/run_controller.gd` (samo pickup / bush handleri i setup), `ui/run_pickup_feed.gd`, `ui/popup/float_pop.gd` (samo seed grana), `data/` json za pickup FX ako treba; testovi `run_pickups_smoke.gd`, `run_hud_v2_smoke.gd`, `run_pickups_capture.gd`, benchovi.

## Gotovo kad

- `run_pickups_smoke`, `run_hud_v2_smoke`, `scatter_burst_smoke` zeleni; brojač novčića / sjemena na kraju runa tačan (ništa se ne izgubi kad je budžet pun ili run završi usred leta).
- Slike prije / poslije (`run_pickups_capture.gd`) u `docs/06-production/fix-tel-8-slike/`.
- Bench brojke prije / poslije u izvještaju.
