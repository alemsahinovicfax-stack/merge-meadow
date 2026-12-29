---
type: produkcija
status: draft
milestone: M8
tags: [build-24, pristupacnost, run, arena, settings]
povezano: [dizajn-sljedeci-talas, arena, kozmetika-paket-3, scope-i-granice, CHECKPOINT]
ai_sažetak: "Build 24 · #19 Mod za ljevake (K11): Settings → Gameplay „Left-handed“ (default off). Run: pauza lijevo, Level · Coin · Seed pomjereni desno istim redom, traka napretka zrcalno u desnom pojasu; Arena: Pip i značka Auto Mergea dolje desno (korpa je u sredini i ostaje). Vodič obasja traku tamo gdje jeste. Swipe, tap i staze isti."
---

# Build 24 · Mod za ljevake (K11)

> Pod-plan za stavku **#19** iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.9.
> Vlasnik je rad tražio 2026-12-25 (glavna sesija „Plan popravki bagova igre“). Grana `claude/b24-arena-c9892b`; u master spaja glavna sesija kad vlasnik kaže.
> Roditelj: [[06-production/_index|produkcija]] · Arena: [[06-production/build-24/arena|arena]] · scope: [[06-production/scope-i-granice|scope-i-granice]].

## 1. Šta igrač vidi

Settings → Gameplay → **Left-handed** („Pause on the left and progress on the right in a run. Pip on the right in the Arena.“), po defaultu isključeno. Djeluje odmah (otvorena Arena premjesti Pipa u istom frejmu).

| Gdje | Desnoruki (kao do sad) | Ljevak |
|---|---|---|
| Run, gornji red | Level 40 (do 504) · Coin 520 · Seed 716 · **Pauza 912–1040** | **Pauza 40–168** · Level 184 (do 648) · Coin 664 · Seed 860–1040 |
| Run, toast pickupa | ispod Seed (462–902) | ispod Seed (606–1046) |
| Run, traka napretka (+ tamni pojas) | lijevi pojas x 24–140 (pojas 0–168) | **zrcalno** u desnom pojasu x 940–1056 (pojas 912–1080) |
| Run, pauza → Sound | X nad pauzom desno, naslov „Sound“ lijevo | X nad pauzom lijevo, naslov desno od X |
| Arena | Pip dolje lijevo, značka Auto Mergea na njegovom donjem desnom uglu | **Pip dolje desno**, značka na donjem lijevom uglu |

Ne mijenja se: swipe, „Tap to move“ (lijeva / desna polovina), staze (170–910, simetrične oko 540), korpa u Areni (u sredini), gnijezdo Nibbsa, pilula zaliha.

## 2. Kod

- `GameState.left_handed` (settings.cfg preko `UiSettings.apply`, ključ `left_handed`, default `false`); promjena zove grupu `UiSettings.LEFT_HANDED_GROUP` → `on_left_handed_changed()`.
- `UiRun.pause_rect(lh)`, `UiRun.hud_rect(rect, lh)` (+144 px = pauza + razmak 16), `UiRun.rail_position / rail_scale` (zrcalno: `scale.x < 0`, lokalni x 0 → 1080 − 24). Traka sama ne zna za mod — cijeli njen crtež (kamenovi, Pip, cvijet, pojas) je u lokalnim koordinatama, pa se zrcali s čvorom.
- `RunController._layout_hud` / `_layout_level_chip` čitaju mod; `on_left_handed_changed` presloži HUD.
- `UiArena.pip_position(field, lh)`; `ArenaAutoMergeBadge.place_by_pip(rect, lh)`; `MergeArenaController.on_left_handed_changed` presloži Pipa i izgura sjemenke iz njegove nove zone (`_repel_chips_from_bag` već gura iz zona korpe i Pipa).
- `Guide.rect_of`: pravougaonik čvora je sad `xf * Rect2(Vector2.ZERO, size)` (omeđujući pravougaonik). Stari `size * xf.get_scale()` je za zrcaljenu traku dao x 1056–1172 i y iznad trake — Godot znak zrcaljenja stavlja na Y (katalog #170). Reflektor „Reach the gate“ sad obasja traku desno.
- `SettingsScreen`: kad je X u lijevoj polovini (pauza ljevaka), naslov trake počinje desno od X.

## 3. Testovi

- GUT `test/unit/test_left_handed.gd` (6): default off; gornji red bez preklapanja u oba moda (Level na max širini), toast ispod Seed; traka zrcalno, van staza i čipova; `Guide.rect_of` zrcaljenog čvora; Pip i značka zrcalno, Pip ne dira korpu; `UiSettings.apply` postavi mod i javi grupi jednom.
- Smoke `scripts/dev/left_handed_smoke.gd` — 3 omjera (1080 × 1920, 1080 × 2400, 1440 × 1920 tablet „keep“) × oba moda, **pravi** `InputEventScreenTouch`: run (sve na ekranu, ništa se ne preklapa, traka van staza, tap na pauzu pauzira a tap na staro mjesto ne, X zvuka nad pauzom i naslov ne ispod X, vodič „Reach the gate“ obasja traku na pravoj strani), Arena (Pip / značka / korpa / pilula, 40 sipanih sjemenki van Pipove zone), Settings red pravim tapom → otvorena Arena odmah premjesti Pipa i vrati ga.
- `text_clip_audit_smoke` (novi red u Settings).
- Slike: `scripts/dev/left_handed_capture.gd` → `docs/06-production/build-24/arena-slike/k11_*` (ne commitaju se): 16:9, 18:9 i 20:9 × run / Arena × desnoruki / ljevak, plus vodič na traci, pauza → Sound i Settings — pregledane, ništa se ne preklapa.
- Rezultat (2026-12-29): GUT **314 / 314**; `left_handed_smoke` OK; `text_clip_audit_smoke` OK; srodni smokeovi OK: `run_hud_v2`, `run_pause_sound`, `arena_auto_merge` (+ `_touch`, `_bughunt`, `_hub`), `arena_first_merge`, `guide`, `guide_tap_through`, `guide_touch`, `home_layout`, `settings_screen`, `settings_slider_touch`, `arena_seed_lean`. `arena_auto_merge_hub` je jednom pao na vremenskom limitu (let za 4,5 s stvarnog vremena na opterećenoj mašini), ponovljen prošao.
- GUT je uhvatio grešku prve ispravke `Guide.rect_of` (`.abs()` nije dovoljan, katalog #170); smoke sad provjerava i tačke trake kroz njen transform, nezavisno od `rect_of`.

## 4. Odluke (umjesto vlasnika, preporuka iz § 12.9)

- **Korpa u Areni ostaje u sredini.** § 12.9 (pisan prije Arene v2) kaže „vreća i Pip zamijene strane“; od Arene v2 korpa je na sredini, pa se mijenja samo Pip (i značka uz njega).
- **Gornji red runa se ne zrcali cijeli** — pauza ide lijevo, a Level · Coin · Seed zadrže redoslijed (čita se isto, coin i sjeme lete u iste čipove), samo pomjereni desno.
- **Traka se zrcali cijela** (i Pip na njoj, i cvijet), da kamenovi i humka ostanu uz ivicu ekrana kao danas.
- Kozmetika paket 3 (ukrasi staze, `kozmetika-paket-3.md`): ukras ide na stranu suprotnu traci — `UiRun.rail_position(GameState.left_handed, …)` kaže gdje je traka.
