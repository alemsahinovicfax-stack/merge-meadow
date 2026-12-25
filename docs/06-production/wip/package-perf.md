---
type: produkcija
status: draft
milestone: M8
tags: [build-24, paket, velicina, performanse, memorija, K7, wip]
povezano:
  - paket-i-performanse
  - plan-build-22
  - greske-katalog
  - CHECKPOINT
ai_sažetak: "Sačuvano stanje K7 (manji paket) + performanse (2026-12-25): AAB builda 22 izmjeren (69 % Godot biblioteke, 10 % dex), sigurne uštede asseta nađene (~0,57 MB) ali nisu primijenjene; memorija izmjerena (Home 93 MB tekstura), glyph keš fonta Nunito je glavni sumnjivac — koraci i komande za nastavak."
---

# K7 manji paket i performanse — sačuvano za kasnije

Izvještaj (puna tabela i nalazi): [[06-production/build-23/paket-i-performanse|paket-i-performanse]] · plan: [[plan-build-22]] (K7).

- **Grana:** `claude/package-perf` iz `claude/build23-integration` (`37c6ab9`), worktree `mystifying-haibt-0037de`.
- **Sačuvano:** 2026-12-25 na zahtjev vlasnika („da se ništa ne izgubi"). Poslije zadnje izmjene benchu Godot nije pokretan, pa ispis fontova po dimenziji nije provjeren.
- **Nije commitano:** `android-plugins/meadow_notify/` (samo `.gradle/` i `build/`, izlaz Gradlea s grane `claude/notifications`); `docs/06-production/build-23/G2-G4-dnevni-pokloni-slike/` (iz drugog zadatka; `*-slike/` se ne commita).
- **Ništa u igri nije mijenjano.** Novo je samo: bench, alati za analizu i dokumentacija.

## 1. Šta je izmjereno

**Paket (AAB builda 22, 72,8 MB = 69,5 MiB):**
- Godot biblioteke za dva ABI-ja: 49,5 MB (68 %).
- dex: 7,6 MB (10 %). Najveći dio su AdMob Next-Gen SDK, Tink i Guava; R8 se ne koristi.
- Muzika: 5,2 MB. To su 24 Ogg fajla, mono, 24 kHz, ~46 kbps.
- Teksture: 4,2 MB. Svih 556 su WebP lossless.
- Skripte: 1,7 MB. Android res: 1,3 MB. Ostalo je ispod 0,6 MB po stavci.
- Telefon skida oko 45 MB (jedan ABI), a instalirana igra zauzima oko 108 MB.

**Memorija.** Mjereno na laptopu pod 100 % CPU-a od drugih sesija. Zato memorija i broj čvorova vrijede, a vremena ne.

| Faza | Teksture | Static | Čvorova |
|---|---:|---:|---:|
| prazno | 15,9 MB | 45,6 MB | 28 |
| Home | 92,7 MB | 137–145 MB | 2 414 |
| run | 104 MB | 125–137 MB | 338–357 |
| Arena | 105–107 MB | 139–150 MB | 2 601 |

**Gdje su teksture na Homeu.** Popis je našao 38,8 od 92,7 MB:
- **Atlasi Pipa** (4 × 1024 × 2048): 20 MB. Ovo je #120 i već je ispravljeno na grani `claude/b24-cosmetics`; ne duplirati.
- **Cvijeće** (52 × 256²): 13 MB.
- **Ostalo:** sitno.

**Font Nunito.** Ima 25 varijacionih keševa (svaka težina iz `UiStage.font()`), 356 veličina i 321 glyph teksturu. Moje brojanje daje 203 MB, što je više od cijele memorije tekstura, pa je brojanje sumnjivo i treba ga provjeriti.

**Najgori frejmovi pod opterećenjem:**
- boot: 264–577 ms;
- Home: ~500 ms, kad se atlas Pipa završava na glavnoj niti;
- ulaz u Arenu: +472 čvora u jednom frejmu;
- sipanje u Areni: ~400 ms.

**Pokretanje pod opterećenjem:**
- engine i autoloadi: 76–82 s;
- smiren Home: 16–20 s.

Ova vremena treba ponoviti na mirnom računaru.

## 2. Šta je predloženo / urađeno

**Urađeno:**
- Tabela paketa i analiza muzike, tekstura, dexa i fontova.
- Bench `game/scripts/dev/startup_memory_bench.gd`. Mjeri pokretanje, memoriju i frejmove, i objašnjava najgore frejmove: koliko je nastalo čvorova i MB tekstura. Dodatno ima popis tekstura (`MM_TEX=1`), slike (`MM_SHOTS`), JSON (`MM_OUT`) i `MM_STOP=init|home`.
- Alati u `scripts/package-analysis/`:
  - `aab_table.py`: tabela paketa;
  - `aab_diff.py`: poređenje dva paketa;
  - `dex_pkgs.py`: dex po paketima;
  - `ogg_info.py`: podaci o Ogg fajlovima;
  - `unused_assets.py`: nekorišteni asseti;
  - `run_bench.ps1`: pokretanje bencha.
- Sirova mjerenja i slike prije izmjena (Home, run, Arena) u `docs/06-production/wip/package-perf-data/`.

**Predloženo, nije primijenjeno:**
- **S1:** obrisati nekorišten `assets/backgrounds/lane_background.png`. Ušteda 0,106 MB.
- **S2:** dodati `assets/branding/*` u `exclude_filter` AAB preseta. Ušteda 0,46 MB. Godot pri exportu i dalje pravi ikone i splash i sprema sirove `icon_512.png` i `splash_pip.png`.
- **S3:** stari 3D Pip u `game/android/build/res/drawable-xxxhdpi/splash_icon.png` (285 KB). Na xxxhdpi telefonima zamjenjuje naš splash. Prvo treba naći ko ga piše.
- **Za vlasnika:**
  - samo arm64: −25,5 MB AAB-a;
  - template bez 3D: −7 do −10 MB pri skidanju;
  - R8: −2,5 do −3,5 MB.
- **Ne:** ponovno kodiranje muzike, lossy teksture.

## 3. Šta ostaje — koraci redom

1. **Provjeriti fontove.** Pokreni bench sa `MM_STOP=home MM_TEX=1` i pogledaj redove `FONT`: dimenzije, format i veličine po kešu. Uporedi sa 92,7 MB koje javlja renderer.
2. **Ako je font zaista glavni trošak**, izaberi jednu ispravku i potvrdi je slikama prije i poslije (`-Shots`):
   - svesti težine i veličine iz `UiStage.font()` i `style()` na manji skup;
   - ili probati MSDF u importu `Nunito-Variable.ttf` (jedan keš po težini za sve veličine). Rizik: preklapajuće konture varijabilnog fonta.
3. **S1:** `git rm` slike i njenog `.import`, jedan commit. Dokaz: `git grep` i slike iz bencha.
4. **S2:** `exclude_filter` u `game/export_presets.cfg` (preset.2), jedan commit. Onda:
   - kad nijedan drugi Gradle ne radi, napravi UNCHECKED AAB;
   - `aab_diff.py` protiv builda 22;
   - provjeri `base/res/mipmap-*` i `drawable/splash_icon.webp`, sirove PNG-ove i `phone-like-run.ps1` (pokretanje iz paketa).
5. **S3:** nađi ko piše `drawable-xxxhdpi/splash_icon.png`; ponudi da ga pravi `make_app_icons.gd` iz istog izvora kao `splash_android_432`.
6. **Performanse:** ponovi bench na mirnom računaru i nađi 3–5 najvećih troškova:
   - font;
   - ulaz u Arenu (+472 čvora odjednom);
   - sipanje u Areni;
   - gradnja stranica na bootu.

   Ispravi samo sigurne, svaku u svoj commit s testom. Za #120 samo upućuj na `claude/b24-cosmetics`.
7. **CPU vrijeme u `run_bench.ps1`:** `_console.exe` je omotač, pa CPU treba čitati s djeteta (`Win32_Process`, `ParentProcessId`).
8. **Na kraju:**
   - `paket-i-performanse.md` iz draft u aktivan;
   - katalog grešaka od #190;
   - red u `scope-i-granice.md` (K7 je zahtjev vlasnika);
   - changelog.

## 4. Komande za provjeru

```powershell
# bench do Homea s popisom tekstura (jedan Godot, kad je slobodno >= 1 GB RAM-a; van ekrana, bez zvuka)
.\scripts\package-analysis\run_bench.ps1 -Tag font_check -Stop home -Tex
```

```powershell
# cijeli bench + slike Home / run / Arena (prije / poslije izmjene)
.\scripts\package-analysis\run_bench.ps1 -Tag after -Shots
```

```powershell
# AAB samo za mjerenje (merge_meadow_UNCHECKED.aab, NIKAD na Play)
.\scripts\android-export.ps1 -Preset Aab -NoGate
```

```powershell
python -I scripts\package-analysis\aab_table.py game\export\android\merge_meadow_UNCHECKED.aab --top 30
```

```powershell
python -I scripts\package-analysis\aab_diff.py "C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab" game\export\android\merge_meadow_UNCHECKED.aab
```

Poslije svakog importa ili exporta vrati šum EOL-a u `.import` fajlovima i u `game/default_bus_layout.tres` (lista ne smije biti prazna):

```bash
git status --short | grep '^ M .*\.import$' | cut -c4- > noise.txt && [ -s noise.txt ] && git checkout --pathspec-from-file=noise.txt
git checkout -- game/default_bus_layout.tres
```

## Povezano

- [[06-production/build-23/paket-i-performanse|paket-i-performanse]] · [[greske-katalog]] (#120) · [[06-production/_index|← Produkcija]]
