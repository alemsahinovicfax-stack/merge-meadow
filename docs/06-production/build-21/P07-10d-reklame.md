---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, reklame, admob, privatnost, analitika]
povezano: [plan-build-21, plan-fix-tel-10, analiza-reklame-2026-12-21, privacy-policy-draft]
ai_sažetak: "Build 21 P7: reklame se oporavljaju same (razmak 30 s → 5 min, pristanak ponovo na povratku), „No ad now“ je živo dugme, razlog greške se vidi (Your stats + Aptabase ad_fail s http_403), filter PG, skripta ads-emulator-check.ps1 i politika privatnosti s imenom, državom i PG rečenicom."
---

# P7 — reklame: oporavak, dijagnostika, PG, politika (10d + g7)

> Roditelj: [[plan-build-21]] · izvor: [[plan-fix-tel-10#10d — reklame: ponovni pokušaj i dijagnostika|plan-fix-tel-10 § 10d]], g7 · uzrok „nema reklama“: [[analiza-reklame-2026-12-21]]

## Cilj

Uzrok (partnersko licitiranje → HTTP 403) je riješen novim jedinicama u P0. Ovaj korak čini da:
1. igra sama nađe reklamu kad mreža / pristanak / Google zakaže (bez restarta);
2. igrač ne gleda mrtvo dugme „No ad now“;
3. vlasnik vidi **zašto** nema reklame — na telefonu i u Aptabaseu (403 bi se vidio prvog dana);
4. ima više reklama (filter PG, odluka vlasnika 2026-12-18);
5. prije svakog uploada jedna skripta kaže da Google prima naše jedinice (200, ne 403);
6. politika privatnosti kaže ko je odgovoran (ime, država) i novi filter.

## Stanje u kodu (2026-12-21)

| Mjesto | Danas |
|--------|-------|
| `monetization/ad_manager.gd` | preload neuspjeh → novi pokušaj **svakih 30 s zauvijek** (`PRELOAD_RETRY_SEC`); `_on_ads_started(false)` → reklame ugašene **do restarta**; razlog greške se ne pamti |
| `monetization/admob_backend.gd` | `start` → UMP → `MobileAds.initialize`; greška samo `push_warning` (logcat); `MAX_AD_CONTENT_RATING_G` |
| `ui/loot_screen.gd` | stanje `"none"` → `configure("disabled", "No ad now")` — mrtvo; `ads_ready_changed` nije spojen |
| `ui/settings_screen.gd` | „Your stats“ (5 tapova na verziju): ActivityStatsView + Copy (CSV red `mm1`, čita ga `retention_forecast.py`) |
| `autoload/analytics.gd` + `analytics/analytics_events.gd` | broji samo odgledane (`note_ad`) |
| `privacy/index.html` | § 1 „independent developer“, § 3 „content suitable for all ages“, datum 10. 12. 2026 |
| `scripts/` | nema provjere na emulatoru; prošli put ručno iz logcata (`GMA Debug CONTENT` → `onNetworkRequest` / `onNetworkResponse`) |

## Dizajn i odluke

1. **Razmak ponovnog pokušaja (preload):** 30 s → 60 s → 120 s → 300 s, dalje 300 s; uspjeh vraća na početak; **povratak u igru** (`NOTIFICATION_APPLICATION_RESUMED`) poništi čekanje i pokuša odmah. Posebno za rewarded i interstitial (`AdManager.RetryBackoff`, čista funkcija `delay(attempt)` za GUT).
2. **Pristanak ponovo:** ako start nije dao `can_request`, `AdManager.retry_start()` ponovi UMP + init — na povratku u igru i kad se otvori plijen, **najviše jednom u 60 s**, nikad dok start već radi. Backend ne zove `MobileAds.initialize` dvaput (zastavica). **Odluka agenta:** ne u toku runa (povratak u igru dok je run aktivan čeka plijen) — Googleov prozor ne smije iskočiti usred trčanja.
3. **Živo dugme:** stanje `"none"` → tappable (`secondary`, ikona reklame, natpis **„No ad · Retry“**); tap = novi zahtjev (spinner, isti 8 s) — ako nema pristanka, tap pokrene `retry_start()` i dugme ostane „No ad · Retry“. Novi signal `AdManager.rewarded_ready` (preload uspio) → dugmad u `"none"` se vrate u „Double“ / „Revive“. **Odluka agenta:** natpis kaže i šta tap radi (samo „No ad now“ na živom dugmetu zbunjuje).
4. **Razlog greške:** backend pamti zadnju grešku po formatu (`rewarded` / `interstitial`): kod, poruka, HTTP kod (iz poruke `HttpError(responseCode=403…)`), vrijeme. `AdManager.fail_reason(code, message)` → `http_403` (bilo koji HTTP kod), `no_fill` (3), `network` (2), `invalid_request` (1), `internal` (0); uz to naši `timeout` (8 s bez odgovora), `no_consent`, `show_failed`.
5. **Your stats:** novi red ispod statistike, npr. `Ads · consent OK · rewarded ready · interstitial no fill (3) · 2 min ago`, + dugme **Copy ads** (stari Copy ostaje CSV `mm1` — ne mijenja format za `retention_forecast.py`). Igrači ga ne vide (skriveno, 5 tapova).
6. **Aptabase `ad_fail`:** `{r, p, d}` — `r` razlog (t. 4), `p` = placement (`double_loot` / `revive`) ili format kod preloada (`rewarded` / `interstitial`), `d` = dan od instalacije; **najviše jednom dnevno po razlogu** (pamti se u stanju analitike, preživi restart). `not_earned` (igrač zatvorio reklamu) i `busy` nisu greške — ne šalju se. Data safety: već prijavljeno *Diagnostics → Analytics* (play-console-sutra § 86) — **ništa novo u formularu**.
7. **PG:** `MAX_AD_CONTENT_RATING_PG` + komentar s odlukom. Ciljna publika ostaje 13+.
8. **`scripts/ads-emulator-check.ps1`:** (a) release APK (`android-export.ps1 -Preset Apk`, ako nema svježeg ili `-Rebuild`), (b) **tek onda** emulator (`start-android-emulator.ps1`; nikad istovremeno s Gradleom), (c) instalacija, `logcat -c`, pokretanje, (d) čeka do `-Minutes` (default 6) da se pojave zahtjevi `mads/gma` za **obje** jedinice iz `monetization_config.gd`, (e) ispis po jedinici: kod odgovora i veličina tijela → `ADS OK` (obje 200 s tijelom > 0), `ADS 403`, `ADS EMPTY` (200 bez tijela / nema odgovora), `ADS NONE` (nema zahtjeva — plugin / pristanak). Logcat ide u `game/export/android/ads-check-<vrijeme>.log` (gitignore — provjeriti). Ručni korak u release procesu (P13), ne u `release-check.ps1`.
9. **Politika (g7 + PG):** § 1 „made by **Alem Šahinović**, an independent developer based in **Bosnia and Herzegovina**“; § 3 „Ads are limited to content suitable for general audiences with parental guidance (no mature content).“; Aptabase red: „… and, if an ad could not be loaded, the reason (for example no ad available)“; datum **December 21, 2026**. Država: iz docsa (BiH — AdSense prag, merchant zemlja), ime: developer name na Playu → **vlasnika ne treba pitati**. Objava = push (kraj P12) → workflow *Privacy policy Pages*.

## Koraci implementacije

1. `admob_backend.gd`: PG, `_initialized`, `last_error` po formatu, `consent_label()`, greške u callbackovima.
2. `ad_manager.gd`: `RetryBackoff`, `rewarded_ready` + `ad_failed(p, r)` signali, `retry_start()`, `_notification` (resume), `fail_reason()`, `get_diag()` / `diag_line()`, timeout → `timeout`.
3. `loot_screen.gd` + `ui_popups.gd`: živo dugme, `S_AD_RETRY`.
4. `analytics_events.gd` + `analytics.gd`: `note_ad_fail`, stanje `af`, spoj na `AdManager.ad_failed`.
5. `settings_screen.gd` (+ `ui_settings.gd` tekstovi): red Ads + Copy ads.
6. `scripts/ads-emulator-check.ps1`.
7. Politika: `privacy/index.html`, `privacy-policy-draft.md`, `play-console-sutra.md`.
8. Testovi; pokretanje `ads-emulator-check` (provjera skripte i novih jedinica odmah, ne tek u P13).

## Save i migracija

- Igra: ništa. Analitika (`user://analytics.json`): novi ključ `af` = {dan: [razlozi]}; stari fajl bez njega → prazno (ništa poslano danas).

## Testovi

- GUT `test_ad_manager.gd`: razmak 30/60/120/300/300 i reset; resume poništi čekanje; start bez pristanka → `retry_start` na resume, ne češće od 60 s, ne dok radi; zahtjev bez pristanka pokrene retry; preload uspio → `rewarded_ready`; `fail_reason` za 403 / 3 / 2 / 1 / 0; 8 s bez odgovora → `timeout`; `diag_line` tekstovi; `ad_failed` emit za preload i zahtjev.
- GUT `test_analytics_events.gd`: `ad_fail` jednom dnevno po razlogu, novi dan opet, preživi `to_dict` / `from_dict`, stari fajl bez `af`.
- Novi smoke `loot_ad_retry_smoke`: „No ad · Retry“ je aktivno dugme i stane u širinu; tap → loading; neuspjeh → nazad; `rewarded_ready` → „Double“; Revive isto.
- `activity_stats_smoke` proširen: red Ads postoji, Copy ads daje tekst s „Ads“.
- `ads-emulator-check.ps1` na emulatoru s release APK-om → **ADS OK** za `7206790065` i `7733403673`.

## Rizici

- Ponovni UMP start na povratku može pokazati Googleov prozor ponovo (samo ako je ranije pukao) — zato ne u runu i najviše 1 / 60 s.
- Parsiranje HTTP koda iz poruke ovisi o tekstu SDK-a — ako se promijeni, razlog padne na kod (`internal` / `code_N`), ništa ne puca.
- Emulator na 6 GB laptopu: spor; skripta čeka do 6 min i ne zove Gradle dok emulator radi.

## Kriterij „gotovo“

- Testovi iz § Testovi prolaze; GUT sve; `ads-emulator-check` → ADS OK (ili jasan razlog zašto ne, s odlukom).
- Politika izmijenjena (objava s pushom na kraju P12).

## Rezultat

**2026-12-21 — gotovo u kodu i testovima; provjera na emulatoru ispod.**

| Šta | Kako sada |
|-----|-----------|
| Ponovni pokušaj | rewarded i interstitial odvojeno: 30 s → 1 → 2 → 5 min (dalje 5 min); uspjeh i povratak u igru kreću ispočetka; plijen pokuša rewarded koji čeka ≥ 30 s |
| Pristanak | start bez pristanka → ponovo na povratku u igru (ne usred runa), pri otvaranju plijena i na tap „No ad · Retry“; najviše 1 / 60 s, nikad dok start radi; `MobileAds.initialize` samo jednom |
| Plijen | „No ad · Retry“ — aktivno, tap traži ponovo; reklama stigne unaprijed (`rewarded_ready`) → Double / Revive; igra odbila (nema plijena / revive) → mrtvo „No ad now“ (`off`) |
| Razlog | `http_403` (bilo koji HTTP kod iz poruke), `no_fill`, `network`, `invalid_request`, `internal`, `timeout` (8 s), `no_consent`, `show_failed` |
| Your stats | red „Ads: AdMob · consent OK / Rewarded: … / Interstitial: no fill (code 3) · 2 min ago / Last error …“ + **Copy ads info**; CSV `mm1` isti |
| Aptabase | `ad_fail` {r, p, d}, jednom dnevno po razlogu (ključ `af`, preživi restart); `not_earned` / `busy` nisu greške |
| Filter | PG |
| Politika | § 1 Alem Šahinović, Bosnia and Herzegovina; § 3 PG rečenica; § 2 razlog kad reklama ne stigne; datum 21. 12. 2026 — **objava s pushom (kraj P12)** |
| Skripta | `scripts/ads-emulator-check.ps1`: APK (Gradle) prije emulatora, `GMA Debug CONTENT` → `onNetworkRequest` (slotname) / `onNetworkResponse` (kod) / `onNetworkResponseBody` (bajti), spaja prelomljene linije po niti; `-ParseLog` za gotov log |

**Testovi (APPDATA u scratchu):**
- GUT **184/184** (+8 `test_ad_manager`: koraci razmaka, reset, povratak, pristanak 1 / 60 s i ne dok radi, tap bez pristanka, razlozi iz SDK-a, 403 po imenu, red za Your stats; +1 `test_analytics_events`: `ad_fail` jednom dnevno, restart, stari fajl).
- `smoke-all -CleanSave` (ads / loot / analytics / activity / settings / iap / guide): **15/15**; novi `loot_ad_retry_smoke` OK.
- Parser skripte na umjetnim logovima: ADS OK / ADS 403 / jedinica bez zahtjeva → tačno.
- **Emulator (2026-12-22, `ads-emulator-check.ps1 -Minutes 8`, Pixel_4_API33, release APK sa novim jedinicama): ADS OK** — Rewarded `…/7206790065` **HTTP 200**, 792 883 B; Interstitial `…/7733403673` **HTTP 200**, 362 535 B (prvi zahtjev ~2 min poslije pokretanja — sporo učitavanje igre na emulatoru; UMP: `gdprApplies 0`, pristanak nije tražen). Nove jedinice dakle **pune reklame** (stare su davale 403 zbog partner biddinga). Log: `game/export/android/ads-check-20261222_000520.log` (gitignore).
  - Popravka skripte usput: PowerShell 5.1 sa `ErrorActionPreference Stop` je prekidao skriptu na adb poruku „daemon not running“ na stderr → `Invoke-Adb` (stderr se baca, vraća se stdout; `install` provjerava „Success“). Instalacija APK-a od 236 MB na emulator traje ~10 min na ovom laptopu (malo slobodnog RAM-a).
  - P13 ponavlja provjeru na finalnom buildu (red u planu).

## Povezano — [[plan-build-21]] · [[plan-fix-tel-10]] · [[analiza-reklame-2026-12-21]] · [[_index|← Produkcija]]
