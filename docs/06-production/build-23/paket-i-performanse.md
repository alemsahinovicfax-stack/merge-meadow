---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, build-23, build-24, paket, velicina, performanse, memorija, K7]
povezano:
  - plan-build-22
  - integracija
  - scope-i-granice
  - greske-katalog
ai_sažetak: "K7 + performanse: AAB builda 22 (72,8 MB = 69,5 MiB) je 68 % Godot biblioteka za dva ABI-ja i 10 % dex (AdMob SDK); asseti su već štedljivi (WebP lossless, Ogg 46 kbps mono). Sigurne uštede asseta su male; velike (samo arm64, R8, template bez 3D) traže odluku vlasnika. WIP (2026-12-25): mjerenja memorije urađena, uštede i ispravke još nisu primijenjene — vidi wip/package-perf."
---

# Manji paket (K7) i performanse na slabim telefonima

> **WIP — sačuvano 2026-12-25, nije završeno.** Ništa od ušteda još nije primijenjeno. Status, koraci i
> komande: [[06-production/wip/package-perf|wip/package-perf]]. Sirova mjerenja: `docs/06-production/wip/package-perf-data/`.

Grana `claude/package-perf` iz `claude/build23-integration` (`37c6ab9`). Nije pushana, master nije diran.
Sve veličine su u MB = 1 000 000 B (Play Console i Windows pokazuju MiB: 72,8 MB = 69,5 MiB).

## 1. Šta zauzima mjesto (AAB builda 22, `merge_meadow.aab`, SHA `BF6078A1…`)

AAB 72,8 MB, 2 803 fajla, raspakovano 185,5 MB. „Kompr.“ je ono što puni AAB.

| Dio | Kompr. MB | Raspak. MB | % AAB-a | Fajlova | Napomena |
|---|---:|---:|---:|---:|---|
| Godot biblioteka `libgodot_android.so` · armeabi-v7a (32-bit) | 25,46 | 74,94 | 35,3 | 1 | prebuilt template 4.7 |
| Godot biblioteka · arm64-v8a (64-bit) | 24,01 | 71,15 | 33,3 | 1 | prebuilt template 4.7 |
| `libc++_shared.so` (oba ABI-ja) | 0,85 | 2,33 | 1,2 | 2 | NDK |
| dex (Java/Kotlin) | 7,56 | 19,48 | 10,5 | 3 | AdMob Next-Gen SDK 24 %, Tink kripto 15 %, Guava 9 %, protobuf, androidx; bez R8 |
| Muzika (Ogg) | 5,17 | 5,55 | 7,2 | 24 | 8 sezona × home / run / arena, 14,8 min |
| Teksture (`.ctex`) | 4,16 | 4,19 | 5,8 | 556 | sve WebP lossless, najveća 143 KB |
| Skripte (`.gdc`) | 1,67 | 1,68 | 2,3 | 327 | već komprimovani tokeni (`script_export_mode=2`) |
| Android res (ikone, splash, AdMob / Play layouti) | 1,29 | 1,94 | 1,8 | 544 | |
| Zvukovi (WAV → `.sample`) | 0,54 | 0,57 | 0,7 | 63 | |
| Sirove slike (ikonica + boot splash) | 0,36 | 0,36 | 0,5 | 2 | engine ih čita kao sliku, ne smiju van |
| SVG tekst (`data/svg_src`) | 0,23 | 0,83 | 0,3 | 165 | potreban (katalog #63) |
| Fontovi (Nunito Variable) | 0,15 | 0,15 | 0,2 | 1 | samo jedan; NotoSansSC iz AdMob demoa je već isključen |
| `.import` / `.remap` | 0,13 | 0,15 | 0,2 | 986 | |
| Podaci (json / cfg) | 0,10 | 0,76 | 0,1 | 17 | |
| Meta (META-INF, root, bundle) i ostalo | 0,51 | 1,38 | 0,7 | 104 | |

**Šta igrač stvarno skida:** Play šalje samo jedan ABI. Telefon s arm64 skida ≈ **45 MB** (biblioteka 24,5 + asseti 12,6 + dex 7,6 + dio res-a), 32-bitni ≈ 47 MB. Na telefonu igra zauzima ≈ **108 MB** (biblioteka se čuva raspakovana, 71 MB).

**Zaključak:** 69 % paketa je engine, 10 % AdMob i Google biblioteke. Asseti su već štedljivi: muzika je mono, 24 kHz, ~46 kbps; teksture su WebP lossless; skripte su komprimovane; jedan font. Zato su sigurne uštede asseta male. Velike uštede su samo na engineu i dexu, a te traže odluku vlasnika (§ 2.2).

## 2. Uštede

### 2.1 Sigurne (primijenjene, svaka svoj commit)

Nađene, **još nisu primijenjene** (svaka ide u svoj commit, s dokazom):

| # | Ušteda | AAB | Rizik | Dokaz / provjera |
|---|---|---:|---|---|
| S1 | Obrisati nekorišten `assets/backgrounds/lane_background.png` (+ `.import`) | −0,106 MB | nizak | `git grep lane_background.png` → nema reference (od redizajna staze 2026-09-22 koristi se samo skripta `scripts/visual/lane_background.gd`, istog imena); slike Home / run / Arena prije i poslije |
| S2 | `exclude_filter` AAB preseta + `assets/branding/*` — `.ctex` / `.import` 7 branding slika ne idu u PCK | −0,46 MB | nizak–srednji | Godot ikone launchera i Android splash pravi u editoru pri exportu, a sirove `icon_512.png` i `splash_pip.png` (ikona i boot splash) uvijek sprema mimo filtera. `git grep` → nijedna skripta ni scena ih ne učitava. **Provjeriti exportom:** `base/res/mipmap-*/icon*.webp` i `drawable/splash_icon.webp` postoje, sirovi PNG-ovi postoje, igra se pali iz paketa (`phone-like-run.ps1`) |
| S3 | `game/android/build/res/drawable-xxxhdpi/splash_icon.png` (285 KB PNG u templateu, gitignore) | −0,28 MB | — | **nalaz, ne ušteda:** to je stari 3D render Pipa. Android na xxxhdpi telefonima (većina modernih) uzima njega umjesto našeg `drawable/splash_icon.webp`, pa splash izgleda drugačije nego na ostalim telefonima. Prvo utvrditi ko ga piše (u glavnom checkoutu datum 2026-12-24 22:38) i da li je namjerno — odluka vlasnika |

Ne isplati se: ponovno kodiranje muzike (već 46 kbps mono, a I1 je mijenja), fontovi (jedan Nunito, 0,15 MB), sitne nekorištene ikonice (~25 KB, većinu kod učitava po imenu bez `.svg`, pa grep po imenu fajla laže).

### 2.2 Velike, za odluku vlasnika (nisu primijenjene)

| # | Ušteda | AAB | Skidanje (telefon) | Rizik | Trud |
|---|---|---:|---:|---|---|
| V1 | **Samo arm64** (bez armeabi-v7a) | −25,5 MB (−35 %) | 0 za 64-bitne; 32-bitni telefoni ne mogu instalirati | **visok za ciljnu publiku**: najslabiji telefoni (Android Go, 1–2 GB RAM) su često samo 32-bitni. Prvo pogledati Play Console → Device catalog / Statistika po ABI. | S (jedna kvačica u presetu) |
| V2 | **Godot template po mjeri** (build profil: bez 3D, bez nekorištenih modula, `optimize=size`, LTO) | procjena −14 do −20 MB (oba ABI-ja) | procjena −7 do −10 MB | srednji: svaka nadogradnja Godota traži novi build; modul koji igra koristi (SVG rasterizacija u runtimeu, WebP, Ogg, RegEx, napredni text server) ne smije ispasti. Treba pun GUT + smoke + proba na telefonu. | L (SCons + NDK, sati po ABI-ju) |
| V3 | **R8 (minify) za dex** | procjena −2,5 do −3,5 MB | isto | srednji: Godot i pluginovi zovu Javu preko JNI / refleksije → treba keep pravila (`org.godotengine.**`, `com.poingstudios.**`, `com.mergemeadow.**`). Greška se vidi tek na telefonu (reklame, UMP, ažuriranje, ocjena). Template je gitignore, pa izmjena mora ići kroz export plugin ili `android-export.ps1`. | M |
| V4 | Muzika na ~32 kbps (ponovno kodiranje) | −1,5 MB | isto | srednji: već je 46 kbps mono; lossy → lossy se čuje. Muzika se ionako mijenja u I1 (pravi zvukovi). | S |
| V5 | Teksture lossy WebP | do −2 MB | isto | srednji: SVG crteži s oštrim rubovima dobiju artefakte; treba slika po slika. | M |

Preporuka: V2 i V3 kao zaseban zadatak s probom na telefonu (zajedno ~−10 MB skidanja). V1 tek uz podatke iz Play Consolea. V4 i V5 ne (mali dobitak, vidljiv / čujan rizik).

## 3. Performanse

**WIP.** Mjereno na laptopu dok su druge sesije držale CPU na 100 % (5–8 drugih Godot procesa), zato su **vremena napuhana i bučna**; memorija i broj čvorova ne zavise od opterećenja i pouzdani su. Bench: `startup_memory_bench.gd`, SubViewport 1080 × 1920, čist save.

| Faza | Teksture (renderer) | Static (CPU) | Čvorova |
|---|---:|---:|---:|
| prazno (engine + autoloadi) | 15,9 MB | 45,6 MB | 28 |
| Home (smiren) | 92,7 MB | 137–145 MB | 2 414 |
| run (country_bloom, 12 s) | 104 MB | 125–137 MB | 338–357 |
| Arena (+ sipanje) | 105–107 MB | 139–150 MB | 2 601 |

Pokretanje (pod opterećenjem): engine + autoloadi 76–82 s, hub do prvog frejma 12–14,6 s, do smirenog Homea 16–20 s. Na mirnom računaru treba ponoviti; CPU vrijeme procesa još se ne mjeri (vidi wip).

**Gdje su teksture na Homeu** (popis `MM_TEX=1`, našao 38,8 od 92,7 MB):
1. **Glyph keš fonta Nunito** — 25 keševa (svaka težina iz `UiStage.font()` = posebne varijacione koordinate), 356 parova (veličina, obrub), 321 tekstura. `Image.get_data_size()` sabira 203 MB, što je više od cijele memorije tekstura — brojanje treba provjeriti (detaljni ispis po dimenziji i formatu je dodan, nije pokrenut). Hipoteza: najveći pojedinačni trošak memorije; Godot glyph keš nikad ne briše.
2. **Atlasi Pipa** — 4 × 1024 × 2048 = 20 MB, iz Shopa koji se gradi na Homeu. Ispravka je već na grani `claude/b24-cosmetics` (katalog #120: lijeni atlas + FFDH pakovanje → 1024 × 1024). Ne duplirati.
3. **Cvijeće** — 52 × 256 × 256 SVG tekstura = 13 MB.
4. Ostalo < 1,5 MB po grupi (naslov Albuma 2160 × 168, chrome ikone, `seed.png` 512 × 512, keš `arena_chip_bake`).
5. Muncher rig u Areni: 1024 × 840 = 3,3 MB.

**Najgori frejmovi** (s atribucijom): boot 264–577 ms (+5–10 MB tekstura = gradnja stranica / atlas), Home ~500 ms (+10,7 MB = atlas Pipa koji se završava na glavnoj niti, #120), ulaz u Arenu +472 čvora u jednom frejmu, sipanje u Areni ~400 ms bez novih čvorova i tekstura (skripte). Treba ponoviti na mirnom računaru prije ispravki.

## 4. Kako je mjereno

- Tabela: `aab_table.py` (zip stavke po kategoriji, komprimovana veličina), dex po paketu: `dex_pkgs.py` (class_defs + kod), nekorišteni asseti: `unused_assets.py` (ime fajla, putanja i šabloni `%s` iz koda; svaki kandidat ručno grepom). Skripte su u scratch folderu sesije, nisu dio igre.
- UNCHECKED AAB (`android-export.ps1 -Preset Aab -NoGate`) potpisan je Godotovim **debug** keystoreom (ne release ključem): veličina je ista, a taj AAB sigurno ne može na Play.
- Pokretanje, memorija i frejmovi: `game/scripts/dev/startup_memory_bench.gd` (novo) — pravi hub i run u SubViewportu 1080 × 1920, vsync isključen, prozor van ekrana, bez zvuka, čist save u scratch APPDATA.

## Povezano

- [[plan-build-22]] (K7) · [[integracija]] · [[greske-katalog]] · [[06-production/_index|← Produkcija]]
