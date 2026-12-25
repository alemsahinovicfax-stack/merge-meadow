---
status: draft
tags: [tehnicko, platforme]
---

# Platforme

## Sažetak

**Android-first** razvoj na HP Windowsu; **jedan Godot projekt** → kasnije export na iOS. Portrait, EN store, ~~oba storea na launchu~~.

> *Ažurirano 2026-12-25:* **v1 je samo Android** (Google Play, uživo od 2026-12-17). iOS je **Faza 4, kasnije** ([[../06-production/plan-build-22|plan-build-22]] § iOS). v1 nema kupovina pravim novcem — samo reklame (`IAP_ENABLED := false`, Billing plugin isključen; BiH nije Google Play merchant zemlja, [[../06-production/play-console-sutra|play-console-sutra]] § 0).

## Strategija razvoja (Android-first)

| Pitanje | Odgovor |
|---------|---------|
| Jedna igra ili dvije? | **Jedna** — isti `game/` folder |
| Razvijamo oba odjednom? | **Ne** — prvo Android dok loop ne radi |
| Kada iOS? | ~~M7 (CHECKPOINT C4)~~ **Faza 4, poslije v1** — export istog projekta preko Maca/CI |
| Uloga iPhonea sad? | Čekanje — koristi se kad imaš iOS build |
| Uloga Androida? | **Primarni** — emulator svaki dan + stariji telefon za fizički test |

iOS i Android dijele ~95% koda u Godotu; razlike su export preset, safe area, store IAP/ads SDK setup.

## Target platforme

| Platforma | v1 launch | Min verzija | Napomena |
|-----------|-----------|-------------|----------|
| Android | ✅ Da | API 24 (Android 7.0+), **target API 36** | Google Play traži target 36 za nove aplikacije od 31. 8. 2026 (Godot 4.7 default) |
| iOS | ~~✅ Da~~ **Ne** — Faza 4 | iOS 15+ | Finalni build zahtijeva Mac ili cloud CI. Prvo: reklame i kupovine van Androida moraju se zatvoriti u release buildu, a ne ići u „stub“ (plan-build-22 § iOS) |

## Orijentacija

- **Portrait** — fiksno (vidi [[../02-design/kontrole-i-input|kontrole-i-input]])
- Landscape — OUT v1

## Store

| Store | Jezik | Monetizacija |
|-------|-------|--------------|
| Google Play | EN (primarno) | AdMob ~~+ Google Play Billing~~ — v1 samo reklame; IAP stvari se kupuju coinima |
| App Store | EN (primarno) | AdMob + StoreKit IAP — Faza 4, ne v1 |

**Kategorija (draft):** Games → Casual / Puzzle  
**Age rating:** Everyone / 3+ (bez nasilja, cute tema)

## Permissions (minimalno)

> *Ažurirano 2026-12-25:* tabela je provjerena u spojenom manifestu build 22 release (versionCode 22, 2026-12-24: `game/android/build/build/intermediates/merged_manifests/standardRelease/…/AndroidManifest.xml` i `build/outputs/logs/manifest-merger-standard-release-report.txt`; lokalni Gradle izlaz, nije u gitu). `BILLING` više nema — Billing plugin je isključen (v1 samo reklame).

Naše (export preset, sva tri Android preseta):

| Permission | Razlog |
|------------|--------|
| Internet | Reklame (AdMob, UMP) ~~, IAP~~ |
| Access network state | AdMob ~~, Billing~~ (provjera veze) |
| Vibrate | Haptika (Settings → vibracija) |

Dodaju SDK-ovi sami (sve dolazi uz Google Mobile Ads SDK `ads-mobile-sdk` 1.4.0 iz Poing plugina):

| Permission | Odakle | Napomena |
|------------|--------|----------|
| `android.permission.AD_ID`, `com.google.android.gms.permission.AD_ID` | Poing AdMob plugin, Ads SDK, `play-services-ads-identifier` | Play Console: Advertising ID deklaracija = **Yes** ([[../06-production/play-console-sutra\|play-console-sutra]]) |
| `READ_BASIC_PHONE_STATE` | Ads SDK | — |
| `WAKE_LOCK`, `FOREGROUND_SERVICE` | `androidx.work` 2.7.0 (WorkManager, zavisnost Ads SDK-a) | Igra ih sama ne koristi |
| `com.mergemeadow.game.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | `androidx.core` 1.12.0 | Interna (`signature`) — ima je samo naša aplikacija |
| ~~`BILLING`~~ | ~~Billing SDK~~ | Nema ga dok je Billing plugin isključen |

- `RECEIVE_BOOT_COMPLETED` (WorkManager) Ads SDK sam izbaci — nije u manifestu.
- **Play in-app update** (build 22 P15, `addons/play_app_update`, `com.google.android.play:app-update` 2.1.0) ne dodaje dozvolu.
- **In-App Review** još nije u igri (K1 u [[../06-production/plan-build-22|plan-build-22]]) — dozvolu provjeriti kad se doda.

**Ne treba:** lokacija, kamera, kontakti, mikrofon.

## Tablet

- Phone layout scaled — **nema dedicated tablet UI u v1** (OUT)

## Dev okruženje (HP Windows + uređaji)

### Tvoj setup (potvrđeno)

| Komponenta | Status | Uloga |
|------------|--------|-------|
| HP laptop, Windows | ✅ | Godot editor, kod, Android APK export |
| Android emulator (AVD) | ✅ Pixel_4 | **Primarni test svaki dan** |
| Stariji Android telefon | — (opcionalno) | Nije potreban za M6 — emulator dovoljan |
| iPhone | ✅ imaš | iOS test u ~~**M7**~~ **Fazi 4** — ne blokira Android dev |

### Android emulator (HP)

**Preporuka:** Android Studio + jedan AVD — dovoljno za cijeli M6/M7 dok ne nabaviš Android telefon.

| Postavka | Vrijednost | Zašto |
|----------|------------|-------|
| Alat | [Android Studio](https://developer.android.com/studio) | SDK + AVD Manager |
| Uređaj | Pixel 4 (ili Pixel 5) | Standardni phone aspect |
| API level | **33** (Android 13) — AVD `Pixel_4_API33` | Godot 4 treba GLES3 guest; API 30 AVD ima samo GLES2 ([[godot/greske-katalog\|greške #7]]) |
| ABI | x86_64 | Brže na laptopu (ako CPU podržava HAXM/Hyper-V) |
| RAM emulatora | 2–3 GB | Ne ubij HP laptop |
| Grafika | Hardware (`-gpu host`) | `scripts/start-android-emulator.ps1` |

**Koraci (jednom):**
1. Instaliraj Android Studio → SDK Platform + Platform Tools
2. Device Manager → Create Virtual Device → Pixel 4 → ~~API 30~~ API 33 x86_64 (vidi tabelu gore; `scripts/start-android-emulator.ps1` sam pravi `Pixel_4_API33`)
3. U Godot: Editor → Export → Android → podesi SDK putanje
4. Deploy: Run Project → odaberi emulator (ili `adb install` APK)

**Godot export na Windows (2026-10-23):** `scripts/android-export.ps1 -Preset Debug|Apk|Aab` (headless, sam instalira build template, Gradle) → `scripts/android-launch-game.ps1 -Apk <putanja>`.

### Godot editor — HP AMD (obavezno)

Vulkan (default) **ne otvara projekte** na ovom laptopu. Uvijek:

- Skripta: `scripts/godot-open.bat` ili `scripts/godot-open.ps1`
- Flag: `--rendering-driver opengl3`
- Detalji: [[godot-dev-setup|godot-dev-setup]]

Novi projekti: renderer **Compatibility** (`gl_compatibility`).

**Kad nabaviš stariji Android:** Settings → Developer options → USB debugging → Godot deploy na uređaj (pouzdaniji od emulatora za FPS).

### Što Windows može / ne može

| Akcija | Windows (HP) | Mac | iPhone |
|--------|----------------|-----|--------|
| Godot development | ✅ | ✅ | — |
| Android APK export | ✅ | ✅ | — |
| Android emulator test | ✅ | — | — |
| iOS IPA export | ❌ | ✅ | — |
| Instalacija na iPhone | ❌ direktno | ✅ (Xcode) | prima build |
| Testiranje igre | emulator | — | ✅ nakon IPA |

### Preporučeni workflow (Android-first)

1. **Svaka sesija (M6+):** Godot na HP → debug APK → **emulator**
2. **Povremeno:** isti APK na **starijem Android telefonu** (kad ga imaš)
3. ~~**M7:**~~ **Faza 4:** kad Android loop radi → iOS export (Mac/CI) → test na **iPhoneu**
4. **Launch:** Google Play internal → ~~TestFlight → production oba~~ production (samo Android, 2026-12-17); TestFlight tek u Fazi 4

### iOS bez vlastitog Maca — opcije

| Opcija | Cijena | Napomena |
|--------|--------|----------|
| Mac na fakultetu / biblioteci | Besplatno | Ograničeno vrijeme |
| Poznaj nekoga s Macom | Varijabilno | Xcode + Apple ID |
| GitHub Actions Mac runner | ~besplatno/minimalno | Automatizirani iOS build |
| MacinCloud / najam | $20–50/mj. | Ako često treba iOS |
| **Launch samo Android prvo** | $25 Play fee | Plan B iz [[../06-production/rizici|rizici]] |

### Godot export preset (plan)

- **Android:** `Android Debug` (APK), `Android Release APK` (emulator / ručni test), `Android Release AAB` (Play) — svi Gradle; release potpisan upload ključem iz `game/export_credentials/`
- **iOS:** export na Macu → Xcode → device ili TestFlight
- Detalji u [[CHECKPOINT|CHECKPOINT]] sekcija B/C

## Launch strategija

1. **Interni test** — Android APK (brži iteracije na slabom laptopu + emulator)
2. **Closed test** — Google Play internal / TestFlight
3. **Production** — ~~oba storea kad monetizacija radi u testu~~ Google Play, 2026-12-17 (v1 samo Android, samo reklame); App Store u Fazi 4

## Otvorena pitanja

- [ ] ~~Google Play account ($25) +~~ Apple Developer ($99) — budget plan (*2026-12-25:* Google Play nalog postoji, igra je uživo)
- [ ] Točan model starijeg Android telefona (za min API test)
- [ ] Mac pristup za iOS — fakultet / prijatelj / GitHub Actions

## Povezano

- [[engine-odluka|engine-odluka]]
- [[performanse|performanse]]
- [[../02-design/spec-vertical-slice|spec-vertical-slice]] (stari ui-ux arhiviran)
