---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-22, run, pauza, zvuk, settings]
povezano: [plan-build-22a, settings]
ai_sažetak: "Build 22 P4 (izmjena 2): pauza u runu ima treće dugme „Sound“ koje otvara Settings samo sa sekcijom Sound (Music, Sound effects, Vibration) — iste kontrole i isti settings.cfg; X i Back vraćaju na pauzu."
---

# P4 — Pauza: dugme za zvuk

## Cilj

Vlasnik: u pauzi treba dugme koje otvara panel za zvuk, s istim kontrolama kao Settings → zvuk.

## Stanje u kodu (prije)

- **Pauza:** `run_controller.gd` `_build_popups` / `_fill_pause` gradi PopupModal „Paused“ s dugmadima Keep running i Quit to Camp.
- **Zvuk:** `settings_screen.gd` `_build_sound` gradi Music i Sound effects (slider + mute) i Vibration. Kontrole su vezane za SettingsScreen (`values`, `_sliders`, `_save`).

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | Treće dugme **„Sound“** (secondary, ikona zvučnika) ispod Keep running i Quit to Camp. | Isti sistem dugmadi kao modal. Dodir ≥ 120 px. Najmanje važno dugme ide zadnje. |
| 2 | „Sound“ otvara **SettingsScreen u načinu `sound_only`** (`open_sound_over`): ista sekcija Sound, ista animacija, isto snimanje u `settings.cfg`. Naslov trake je „Sound“, a sekcija nema svoj naslov. | Doslovno iste kontrole, bez kopije koda. Prekidač i slider se ponašaju kao u Settings (i prstom, `settings_slider_touch`). |
| 3 | X je u traci, iznad mjesta dugmeta pauze (kao X u hubu nad zupčanikom). | Isti obrazac kao u Settings: zatvaraš na istom mjestu na kojem si otvorio. |
| 4 | **Back** dok je zvuk otvoren zatvara samo zvuk; run ostaje na pauzi. Back na pauzi bez zvuka je i dalje Keep running. | Bez toga bi Back zatvorio zvuk i odmah krenuo run. |
| 5 | Run se ne pokreće dok je zvuk otvoren. Ekran pokriva cijelu pauzu, pa Keep i Quit nisu dostupni. | Nema slučajnog nastavka. |

## Testovi

- `run_pause_sound_smoke` (NOVO, pravi `InputEventScreenTouch`):
  - tap na pauzu;
  - redoslijed dugmadi i visina dodira;
  - Sound otvara samo sekciju Sound;
  - tap na slider Music mijenja glasnoću busa;
  - mute Sound effects utiša bus;
  - Back zatvara samo zvuk, a promjene su u `settings.cfg`;
  - X;
  - Back na pauzi je Keep running.
- `settings_screen_smoke`, `settings_slider_touch_smoke`, `audio_smoke`, `run_revive_resume_smoke`, `levels_endless_smoke`, `run_redesign_smoke`, `run_head_contact_smoke`, `loot_logic_smoke`, `meta_hub_smoke`: **10/10**.

## Slike

- `P04-slike/sheet_pause.png` (lokalno): pauza na levelu, zvuk, pauza u Endlessu, pa isto na 20:9. Snimljeno van ekrana (`run_pause_sound_capture.gd`).

## Rezultat

- ✅ 2026-12-22. Animacija je postojeća (klizanje Settings ekrana 0,24 s; uz Reduce motion samo alfa), pa ne treba novo FPS mjerenje.

## Povezano

- [[plan-build-22a]] · [[_index|← Produkcija]]
