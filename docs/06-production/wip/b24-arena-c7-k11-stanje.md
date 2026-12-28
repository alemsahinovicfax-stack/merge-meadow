---
type: produkcija
status: arhiva
milestone: M8
tags: [build-24, wip]
povezano: [b24-arena]
---

# b24-arena: #20 (C7) + #19 (K11) — bilješka sesije

> **Zatvoreno 2026-12-29:** oba ušla (vidi [[06-production/wip/b24-arena|wip/b24-arena]]); `k11/` je primijenjen i obrisan; katalog #150 je postao **#170** (#150 je uzela druga grana), plus #171.
> Premješteno 2026-12-25 iz zajedničkih bilješki sesija (`side-session-notes`) u repo. Glavni status je u [[06-production/wip/b24-arena|wip/b24-arena]]; ova bilješka je samo historija rada.

Grana `claude/b24-arena-c9892b`. Merge `claude/design-next-wave-f58516` je u `9956356`. Grana je pushana kao WIP 2026-12-25. Master nije diran.

- **#20 C7 „sjemenke se pogledaju“** je u kodu i commitan kao WIP:
  - `game/scripts/camp/arena_seed_lean.gd` (`ArenaSeedLean`), `arena_seed_chip.gd` (`set_lean`), `merge_arena_controller.gd` (begin / tick / end / reset);
  - test `test/unit/test_arena_seed_lean.gd`;
  - `scripts/dev/arena_seed_lean_{smoke,bench,capture}.gd`;
  - pod-plan `build-24/sjemenke-se-gledaju.md`.
  - Tok rada:
    1. `sort_custom` s lambdom je izabran (mjereno samo headless).
    2. Jedan prolaz kroz polje: A/B +1,83 ms.
    3. Kandidati izdvojeni pri hvatanju i `MOVE_PX`: A/B +0,59 ms. GUT 308 / 308, smoke OK, slike OK.
  - FPS uslov (+0,3 ms) nije potvrđen na zauzetoj mašini.
- **#19 K11 mod za ljevake** je napisan i premješten iz scratchpada sesije u `docs/06-production/wip/b24-arena/k11/`:
  - `merge_arena_controller.k11.gd` (puna kopija) je zamijenjen s `k11_controller.patch` (samo 2 reda K11);
  - ništa od K11 nije primijenjeno ni pokrenuto;
  - pod-plan je u `build-24/mod-za-ljevake.md`.
- Katalog: #150 = `Guide.rect_of` zrcaljenog čvora (negativna širina) → `.abs()`. Unos je u `k11/katalog_150.md` i još nije u `greske-katalog.md`.
