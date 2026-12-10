---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, zvuk, run]
povezano:
  - plan-fix-tel-6
ai_sažetak: "FIX-TEL-6a: blag zvuk swipea u runu — novi sintetizovan 'lane' (mekan šum + tihi ton koji klizi u smjeru poteza), glasniji u kategoriji game, lijevo / desno različita visina."
---

# 6a — zvuk swipea u runu

> Roditelj: [[plan-fix-tel-6|plan-fix-tel-6]]
> **Status: URAĐENO** (2026-12-08) — izvještaj [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]].

## Stanje

- `player.gd` emituje `lane_changed` na svaki uspješan potez; `run_controller.gd` svira `Sfx.play("lane")`.
- `lane.wav`: `whoosh(0.13 s, 1400 → 3000 Hz)` — kratak, visok, bez tona. Kategorija `ui`, −11,4 dB. Izmjereno: RMS −14 dBFS na 0,13 s; uz muziku runa (stalna podloga) i zvuk sjemenki (`run_seed`, `game`) praktično se ne čuje kao „swipe".
- Potez u zid (lijevo na lijevoj stazi) ne daje ništa — to je u redu.

## Rješenje

1. **Novi `s_lane()` u `scripts/audio/sfx_gen.py`**: mekan „fwip" od ~0,17 s:
   - šum filtriran niže (≈ 500 → 1600 Hz) s mekim početkom (15 ms) i dugim repom — „zrak", ne „šššt";
   - ispod toga tih sinusni ton koji klizi naviše (≈ 520 → 760 Hz, −14 dB ispod šuma) — daje osjećaj pokreta i ne smeta muzici;
   - bez oštrog klika na početku (napad ≥ 10 ms).
2. **Kategorija `game`** (prati glasnoću igre, ne interfejsa), nivo podešen mjerenjem da bude u rangu `pip_land` / `run_seed` (čuje se, ne viče).
3. **Smjer**: desno → pitch × 1,06, lijevo → × 0,94 (`Sfx.play("lane", -1, pitch)`), uz postojeći slučajni raspon ±3 %. Isti fajl, bez novih asseta.
4. Regenerisati samo `lane` (generator ne dira ostale), provjeriti glasnoću skriptom.

## Test

- Postojeći `audio_smoke` (katalog, fajlovi).
- Novi dio u `fix_tel6_smoke`: potez desno i lijevo u runu odsvira `lane` s pitchem > 1 i < 1; potez u zid ne svira.
- Mjerenje: RMS i vrh `lane.wav` u izvještaju (prije / poslije).

## Gotovo kad

- Na laptopu se zvuk jasno čuje uz muziku runa i ne iskače iznad sjemenki.
- Vlasnik na telefonu potvrdi „blago" (lista u izvještaju).
