---
status: draft
tags: [tehnicko, sigurnost]
---

# Sigurnost

## Sažetak

Solo F2P casual igra bez servera — **niski rizik**, ali store i SDK-ovi imaju **minimum** za launch. Duboka sigurnosna revizija **nije prioritet u M6/M7**; checklist za **M8 launch**.

## Kada radimo što

| Faza | Sigurnost | Zašto |
|------|-----------|-------|
| **M6 greybox** | Gotovo ništa | Lokalni prototip, nema storea |
| **M7 slice** | Test SDK ključevi, `.gitignore` | AdMob/IAP test — ne commitaj tajne |
| **M8 launch** | **v1 minimum** ispod | Store zahtjevi + osnovna zaštita |
| **Post-launch** | Proširenja | Kad imaš korisnike i prihod |

**Nije prerano** znati što dolazi na launchu; **jeste prerano** raditi penetration test ili cloud security prije prvog APK-a.

## v1 launch — minimum (M8) ✅ obavezno

| Stavka | Akcija |
|--------|--------|
| **Tajne van gita** | Upload keystore + lozinka (`game/export_credentials/`, `credentials.local.md`), budući Play API / service account ključevi — `.gitignore`. **AdMob App ID i ad unit ID-evi nisu tajne** (stoje u svakom APK-u) → `monetization_config.gd` (odluka 2026-10-23, LAUNCH-PREP) |
| **Minimalni permissions** | Internet + Access network state (AdMob, Billing) + vibrate; SDK-ovi sami dodaju `AD_ID` i `BILLING` — vidi [[platforme|platforme]] |
| **Službeni SDK-ovi** | AdMob + Google Play Billing / StoreKit — ne custom payment |
| **Privacy policy** | URL u store listing (čak i za “ne prikupljamo podatke”) |
| **Lokalni save** | ~~`user://save.json`~~ — nema osjetljivih PII; ne logiraj lične podatke. *Ažurirano 2026-12-25:* stvarni fajlovi u `user://`: `player_save.json` (+ `.tmp`, `.bak`, nečitljivi idu u `player_save.corrupt-<unix>*.json`), postavke `settings.cfg`, red analitike `analytics.json` (bez ID-a). Android Auto Backup (od builda 21, `user_data_backup/allow=true`) ih nosi na igračev Google Drive, ne nama |
| **HTTPS** | Prepušteno ad/IAP SDK-ovima i storeu |
| **Debug build** | Ne objavljuj debug APK s test flagovima na Play |

## v1 — ne radimo (OUT)

| Stavka | Zašto kasnije / nikad |
|--------|----------------------|
| Vlastiti backend / login | Nema u scopeu |
| Cloud save | Nema servera u v1 |
| Anti-cheat | Single-player casual — nepotrebno |
| Certificate pinning | Overkill za offline casual |
| Enkripcija save fajla | Nema osjetljivih podataka |

## Post-launch / v1.1+ (kad zatreba)

- GDPR export/brisanje podataka — **ako** dodaš analytics ili account (*ažurirano 2026-12-25:* analitika postoji od builda 20 — Aptabase, bez ID-a igrača; account nema)
- ~~Firebase Analytics privacy review — ako uključiš analytics~~ — *ažurirano 2026-12-25:* Firebase nije uzet, analitika je Aptabase (vidi Otvorena pitanja)
- IAP receipt validacija — store SDK već radi; server-side samo ako imaš backend
- Security update policy — pratiti Godot/engine CVE

## Checklist prije store submita (M8)

> *Ažurirano 2026-12-25:* igra je na Playu od 2026-12-17, ali kućice ispod niko nije odštikirao — provjeriti i zatvoriti. Release build za Play sada prolazi kroz `scripts/release-check.ps1`.

- [ ] Nema API ključeva u repou
- [ ] Privacy policy URL live
- [ ] Permissions opravdane u store formi
- [ ] Testirani release build (ne debug)
- [ ] Age rating usklađen s contentom (3+)

## Otvorena pitanja

- [ ] Hosting privacy policy (GitHub Pages / Notion — besplatno)
- [x] Analytics u v1 — 2026-12-10: **Aptabase** od builda 20 (bez ID-a, EU, HTTPS, red na disku bez ličnih podataka) → [[../06-production/procjena-igraca|procjena-igraca]] § 8

## Povezano

- [[platforme|platforme]]
- [[../06-production/scope-i-granice|scope-i-granice]]
- [[../06-production/verzije-nakon-launcha|verzije-nakon-launcha]]
