---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, sljedeci-build, mochi, pratilac, pip, save-migracija, ormar]
povezano:
  - integracija
  - scope-i-granice
  - greske-katalog
  - likovi/_index
  - wardrobe-cd-brief
ai_sažetak: "Mochi (mačak, drugi pratilac) izbačen iz igre 31. 12. 2026 po zahtjevu vlasnika: kod, Ormar (birač „ko trči“ i kartica vodiča), crtež, dev smokeovi, mockupi i živi dokumenti; stari save s Mochijem učita se kao Pip, bez poruke; Pip je jedini pratilac; testovi, A/B starog savea i veličina paketa."
---

# Mochi izbačen iz igre (2026-12-31)

Roditelj: [[06-production/_index|Produkcija]] · Integracija: [[06-production/sljedeci-build/integracija|integracija]]

**Zahtjev vlasnika (31. 12. ~09:30):** „Izbriši ga skroz iz fajlova, da ne postoji u trenutnoj verziji.“ Scope je upisan na master u `b1a4519`.

**Grana:** `claude/remove-mochi`, od vrha integracije `bd2049a`. Lokalna, nije pushana.

| Commit | Šta |
|--------|-----|
| `53e75fe` | Kod igre, migracija savea, GUT testovi |
| `c9f5b68` | Dev smokeovi i snimci |
| `a0ae7af` | Mockupi u `design_handoff_*` |
| `bc997f1` | Živi dokumenti (`docs/03`, `docs/04`, roadmap, spec b25) |
| `d4e0040` | Novi smoke `wardrobe_shop_link_smoke` (dio starog smokea koji važi za Pipa) |
| (ovaj commit) | Ovaj izvještaj, katalog #463, #464, #480 |

## Šta je izbačeno

Mochi nije imao nijedan asset. Nije bilo SVG-a, PNG-a, `data/svg_src` ni JSON podataka. Crtao se kodom (`mochi_draw.gd`). Analitika nije imala Mochi vrijednosti, pa tu nema izmjena.

**Kod (`53e75fe`):**
- `game_state.gd`: nema `COMPANION_MOCHI`, `MOCHI_UNLOCK_CAMP_LEVEL`, `get_camp_progress_level()` ni fasada `format_mochi_unlock_hint`, `try_set_active_companion`, `poll_mochi_unlock_toast`. Ostaju `is_companion_unlocked`, `get_active_companion_id`, `get_companion_display_name`.
- `companions.gd`: samo Pip. Nema otključavanja na Camp Lv 2, toasta ni ključa `mochi_unlock_seen`.
- `mochi_draw.gd` + `.uid`: obrisani.
- `companion_assets.gd` / `companion_config.gd`: nema Mochi crteža, imena ni praga. `draw_run(canvas, scale)` crta samo Pipa.
- `pip_visual.gd`, `pip_placeholder_control.gd`, `merge_arena.tscn`: nema grane za drugog pratioca. `ArenaPip` više nema `companion_id` / `follow_active_companion`.
- `run_progress_rail.gd`: zečić na šini je uvijek Pip (nema `MOCHI_SCALE` ni crtanja mačke).
- `item_preview.gd`: nema `_draw_creature` (sjena i tijelo mačke). Plumbing `subject` ostaje, za budućeg pratioca.
- `season_field.gd`: Pip na polju više ne provjerava „je li Pip aktivan“. Uvijek jeste.
- **Ormar** (`wardrobe_sheet.gd`, `ui_wardrobe.gd`): izbačene pilule „Pip | Mochi“ u redu naslova, poruka u podnaslovu i konstante `RUNNER_*`. Glava sheeta ima naslov i podnaslov, kao prije builda 21. Nema praznog dugmeta ni rupe.
- **Vodič** (`guide_hub.gd`): izbačena lekcija `wardrobe_mochi`. Dok je Ormar otvoren, Home kartice čekaju, kao i prije.

**Dev skripte (`c9f5b68`):**
- `companion_picker_smoke.gd`: obrisan (g1 birač, T15 kartica vodiča). Njegov dio g6 važi za Pipa, pa živi dalje u `wardrobe_shop_link_smoke.gd` (vidi niže).
- `notify_dots_smoke` / `_capture`: nema tačke na pilulama. Tačka na tabu slota ostaje.
- `p13_pip_capture`: ostaje samo dio šine.
- `reduce_motion_smoke` / `_frames`: provjera skoka bez riga koristi pregled traga (`trail`).
- `wardrobe_demo_catalog`: demo slot mačke je sada demo „Scarf“ za Pipa (swatch), pa provjera 9 tabova u `wardrobe_smoke` ostaje ista.
- `season_sheet_review_smoke`: ne mijenja više pratioca.

**Mockupi (`a0ae7af`):** `wardrobe_data.js` (3 kopije), `ItemPreview.dc.html` (3), `Wardrobe.dc.html` (2), `Wardrobe Specs.dc.html`, `wardrobe_export.json`, README-ovi. `slot_mochi.svg` je obrisan. `node --check` i JSON parse prolaze.

## Stari save

Save s `"active_companion_id": "mochi"` i `"mochi_unlock_seen": true`:
- učita se bez greške;
- aktivni pratilac je Pip;
- igrač ne vidi poruku;
- sljedeće snimanje upiše `"pip"` i nema više ključa `mochi_unlock_seen`.

Save se uvijek gradi iznova iz `to_save_dict()`, pa nepoznati stari ključ sam ispadne. `to_save_dict` sada piše očišćen id (`get_active_id()`), ne sirovi.

`guide_seen` u starom saveu može imati `"wardrobe_mochi"`. To je bezopasno: lekcija ne postoji, niko je ne traži.

**GUT A/B** (`-gselect`, isti testovi na kodu `bd2049a`):

| Test | `bd2049a` | nova grana |
|------|-----------|------------|
| `test_old_save_with_removed_companion_loads_as_pip` | **pada** (učita „mochi“, ključ ostaje) | prolazi |
| `test_save_dict_writes_pip_only` | **pada** (`{"active_companion_id": "cat", "mochi_unlock_seen": false}`) | prolazi |

## Šta je namjerno ostalo

- **Domen `Companions`** sa jednim pratiocem. Zadržava ključ savea `active_companion_id` i ostavlja mjesto za budućeg pratioca (Bramble, H1 u specu b25).
- `git grep -i mochi -- game/` daje tačno 3 reda, sve uz migraciju:
  - `companions.gd:20`: komentar uz migraciju;
  - `test_game_state_save_migration.gd:44, 52`: stari save u testu (to je sam test koji je zadatak tražio).
- **Dokumenti koji nisu mijenjani:**
  - zajednički: `CHECKPOINT.md`, `06-production/_index.md`, `scope-i-granice.md` (scope je koordinator upisao u `b1a4519`);
  - datirani zapisi: `changelog.md`, `greske-katalog.md` (stari unosi), `_archive/`, `build-21` do `build-24`, `plan-build-21`, `plan-fix-tel-10`, `analiza-poslije-builda-21`, `play-uploads`, logovi b24.
- **Promijenjeni živi dokumenti:**
  - `likovi/_index` (sekcija Mochi zamijenjena bilješkom), `svijet-i-lore`, `ideje-identitet-lore`, `ideje-gameplay-ekonomija`;
  - `ui-redesign/_index`, `vizuelni-snimak-stila`;
  - `pip-cd-brief`, `pip-izvjestaj`, `run-cd-brief`, `wardrobe-cd-brief`;
  - `ideje-roadmap-implementacije` (F8.9 precrtan), `wip/design-b25-01be43` (H1 Bramble).
- Store i Featuring tekstovi nisu spominjali Mochija.

## Napomene za spajanje

- **`claude/b23-test-hardening(-v2, -v3)`:** mijenjaju `companion_picker_smoke.gd`, a ja ga brišem. Biće modify/delete konflikt. Uzmi **brisanje**. Njihove izmjene za g6 (čekanje stanja kroz `SmokeWait`, `_shop_shows_blossom`) već su prenesene u `wardrobe_shop_link_smoke.gd`. Mijenjaju i `reduce_motion_smoke.gd`, ali na drugim linijama (12, 166, 251–279). Moja izmjena je u pregledu za skok bez riga.
- **`claude/redesign-u2-looks`:** dira `item_preview.gd` na linijama ~192–330, a moje su ~490–570. U2 mijenja komentar `shop_screen.gd:75` („Stari ključ (companion_picker_smoke i sl.)“), pa ga ja nisam dirao. Poslije spajanja tu treba napisati `wardrobe_shop_link_smoke`.
- **`claude/boost-auto-merge`:** dira `game_state.gd` i `guide_hub.gd`, ali ne iste funkcije.
- `greske-katalog.md`: dodani #463, #464, #480 na kraj liste. Ako se brojevi sudare, prenumeriši redom.

## Testovi

Sve headless, `--audio-driver Dummy`, APPDATA u scratch kopiji, kroz kapiju čuvara.

- **Compile** 29 izmijenjenih i povezanih skripti: 0 grešaka.
- **GUT** (svjež save): **854 / 854**, 12 548 asserta.
- **Smokeovi** (`-Workers 1 -CleanSave`, jedan po jedan): **34 / 34**, nijedan ponovljen.
  - Ormar i Shop: `wardrobe`, `premium_pip`, `shop_cosmetic_buy`, `shop_looks_v2`, `notify_dots`, novi `wardrobe_shop_link`.
  - Camp i Arena: `merge_arena`, `arena_redesign`, `arena_feel_a`, `camp_layout`, `pip_rig`.
  - Home polje: `field_pip_life`, `field_pip_holds_loot`, `field_pip_walk`, `field_pip_tap`, `home_layout`, `season_home`, `premium_motif`.
  - Run: `run`, `run_progress_stones`, `run_hud_v2`, `run_redesign`, `season_run`, `touch_rail`.
  - Vodič i ostalo: `guide`, `guide_tap_through`, `tutorial_flow`, `reduce_motion`, `back_button`, `meta_hub_flow`, `text_clip_audit`, `season_sheet_review`, `low_ram_atlas`, `level_path`.
- **Raspored** (zamjena za `screen-matrix`, vidi niže): `PROBE OK`, 0 grešaka na 3 omjera.
- **Veličina paketa** (`--export-pack "Android Release AAB"`): prije (`bd2049a`) 41 111 736 B, poslije 41 101 076 B. **Manje za 10 660 B** (~10 KB).
- `git grep -i mochi -- game/`: 3 reda, svi uz migraciju (vidi gore).

### `screen-matrix` slike nisu napravljene

`scripts/screen-matrix.ps1` otvara pravi prozor (i sa `-Offscreen`, na −12000, −12000). Vlasnikovo pravilo od 31. 12. dozvoljava samo headless Godot. Umjesto slika je urađena headless proba rasporeda na 1080×1920, 1080×2400 i 1440×1920. Stranica je bila 1920, 2400 i 1920 visoka (širi ekran namjerno ostaje 1920). Prvi pokušaj je bio lažno zelen, vidi #464.

- Ormar: nema `RunnerPill`, u glavi su samo `SheetTitle` i `SheetSub`, naslov se ne preklapa s podnaslovom, Close i bina su u ekranu, Pip rig je na bini. Na 1080×2400 sheet stoji pri dnu više stranice (naslov y 987, Close y 2096);
- Arena: `ArenaPip` ima vidljiv rig, u ekranu je (y 1556 / 2036) i više nema `companion_id` / `follow_active_companion`.

Kad su prozori opet dozvoljeni:

```powershell
.\scripts\screen-matrix.ps1 -Offscreen
```

## Katalog

Novi unosi u [[05-technical/godot/greske-katalog|greske-katalog]]: #463, #464, #480.
