---
type: produkcija
status: aktivan
milestone: M8
tags: [build-21, release, play, aab, admob]
povezano: [plan-build-21, play-uploads, P10-10b-camp, P07-10d-reklame, admob-setup, upload-build-21]
ai_sažetak: "Build 21 P13: verzija 21 / 1.0.2, release-check do RELEASE OK, provjera reklama na emulatoru za finalni build, push, red u play-uploads i uputa za vlasnika (upload, interni test pa produkcija, release notes, šta probati na telefonu, AdMob testni uređaj, simboli)."
---

# P13 — izdavanje builda 21 (1.0.2)

## Cilj

- Vlasnik je 2026-12-22 odobrio izgled novog Campa („Može“) → AAB za Play.
- Sve iz [[plan-build-21]] § „Na kraju builda“: verzija, kapija, reklame na emulatoru, dnevnik uploada, uputa, push.

## Stanje u kodu (2026-12-22)

- Verzija je na tri mjesta u `game/export_presets.cfg` (`version/code=20`, `version/name="1.0.1"`, tri Android preseta) i u `game/project.godot` (`config/version`, `config/version_code`). `release-check.ps1` pada ako se ne slažu.
- Kapija: `scripts/release-check.ps1`.
  - Koraci: SVG tekst, GUT, smoke-all (kopija savea, pa čist save za pale), 3 testa iz paketa, version code > zadnjeg u [[play-uploads]], AAB i provjera sadržaja (data JSON, bez testova i dev skripti, manifest: igra, Auto Backup).
  - Na kraju piše `RELEASE OK`. AAB izlazi u `game/export/android/merge_meadow.aab`.
- Potpis: `game/export_credentials/android_release.local.cfg` (gitignore). Skripta ga čita sama, agent ne unosi lozinke.
- Reklame: `scripts/ads-emulator-check.ps1`.
  - Release APK (Gradle), pa emulator `Pixel_4_API33`, pa logcat, pa `mads/gma` za obje jedinice.
  - Uspjeh je `ADS OK`. Gradle i emulator nikad istovremeno (6 GB RAM).
- Simboli: release-check ih ne pravi. Godot ih daje na GitHubu (`Godot_native_debug_symbols.4.7.stable.template_release.android.zip`, ~780 MB); `scripts/symbols-trim.ps1` ostavi samo arm64 i armv7.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | Verzija **21 / 1.0.2** na sva četiri mjesta. | Plan; Play traži veći code. |
| 2 | Redoslijed: release-check (Gradle AAB), **pa tek onda** ads-emulator-check (Gradle APK, pa emulator). | Emulator i Gradle nikad zajedno (6 GB RAM). |
| 3 | Red za build 21 **ne ide u tablicu** [[play-uploads]] prije uploada. Upisan je pod „Sljedeći“, gotov za premještanje; vlasnik (ili agent na njegovu poruku) ga premjesti u tablicu kad je AAB stvarno uploadan. | Pravilo dnevnika: kapija čita najveći code iz tablice. Red bez uploada bi blokirao ponovni release-check s istim code 21 ako zatreba popravka prije uploada. |
| 4 | **Preporuka: prvo interni test, pa „Promote release“ u produkciju (isti AAB).** | Build 21 mijenja puno toga na telefonu (Camp, tutorijal, staze, Revive, reklame). Interni test je dostupan za par minuta, a produkcija ide na Googleov pregled (prošli put ~6 dana). Greška nađena na internom testu košta jedan novi upload, a u produkciji košta sve igrače. |
| 5 | Simbole agent ne skida sam: skidanje fajla od ~780 MB traži vlasnikov pristanak. U uputi je korak za vlasnika. Isti zip vrijedi i za build 20 (iste 4.7-stable šablone). | Pravilo: preuzimanje fajla samo uz pristanak. |
| 6 | Release notes na engleskom, do 500 znakova, za sve jezike (Play `en-US`). | Igra je na engleskom. |
| 7 | Kapija: pali testovi se ponavljaju s **jednim** radnikom (`-Workers 1`, ranije 2). Nijedan test se ne preskače i svaki i dalje mora proći na čistom saveu. | Prvi release-check je pao na 3 testa s mjerenjem vremena. Sami prolaze; pod opterećenjem 4 Godota uz Docker i aplikacije frejm traje stotine ms ([[greske-katalog]] #95). Robusniji testovi: [[plan-build-22]]. |
| 8 | Robusniji test skoka izbora (`camp_sell_sections`) ide u build 22, ne sada. | Izmjena koda igre poslije kapije traži novu kapiju (~30 min). Test je pao samo u prvom prolazu (kopija savea, 4 radnika); sam i u ponavljanju prolazi. |

## Koraci implementacije

1. `export_presets.cfg` (3×) i `project.godot`: 21 / 1.0.2.
2. `release-check.ps1` u pozadini → `RELEASE OK`.
3. `ads-emulator-check.ps1 -Rebuild` → `ADS OK` za obje jedinice.
4. Uputa `build-21/upload-build-21.md`, red pod „Sljedeći“ u [[play-uploads]], changelog, plan, CHECKPOINT `sljedeci_korak`.
5. Commit i `git push origin master`.

## Save i migracija

- Nema novog. `SAVE_VERSION` se ne mijenja. Build 21 čita save builda 20; novi ključevi (`camp_flowers_seen` i ostali iz P2–P11) su opcioni.

## Testovi

- Sve unutar release-checka: GUT, svi smoke testovi, 3 testa iz paketa, sadržaj AAB-a.
- Emulator: `mads/gma` 200 s reklamom za obje jedinice.
- Na telefonu (vlasnik, interni test): lista u uputi.

## Rizici

- Smoke koji pada samo pod opterećenjem → kapija ga ponovi na čistom saveu. Ako padne i tamo, popravka prije AAB-a.
- Gradle / emulator na 6 GB RAM-a: sporo. Ne preklapati.
- Reklame u Playu: emulator dokazuje da Google prihvata jedinice. Na telefonu tek s testnim uređajem vidimo „Test Ad“, a pravu reklamu tek u produkciji.

## Kriterij „gotovo“

- `RELEASE OK` za code 21 / 1.0.2, `ADS OK`, uputa napisana, push na master. Upload radi vlasnik.

## Rezultat

**2026-12-22 — RELEASE OK, AAB spreman.** Upload radi vlasnik po [[upload-build-21]].

- **Verzija:** 21 / 1.0.2 u sva tri Android preseta i u `project.godot`.
- **release-check, 1. put — RELEASE BLOCKED.** Prvi prolaz 122/127. U ponavljanju na čistom saveu (2 radnika) i dalje padaju `field_harvest_fast_tap`, `field_ready_cue`, `fix_tel6`. Svaki sam (`smoke1.sh`, čist save) prolazi: tapovi 69–461 ms, granica 650.
- **release-check, 2. put — RELEASE OK.** Uz odluku 7, za 27,2 min:
  - GUT 196/196;
  - smoke prvi prolaz 120/127 (kopija vlasnikovog savea, 4 radnika, 15,1 min);
  - ponavljanje 7/7 OK na čistom saveu (1 radnik);
  - 3/3 testa iz paketa, version code 21 > 20.
- **AAB:** `game/export/android/merge_meadow.aab`.
  - 69,4 MB (72 768 361 B), 17:08.
  - SHA256 `22C60C514B9C92B00FB0C5DFB9D68356CAC1BDC3EAEEF46ABA0A270366810DCB`.
  - Data JSON 16/16, bez testova i dev skripti, manifest: igra, Auto Backup.
- **Reklame (emulator):** `ads-emulator-check.ps1 -Rebuild` → **ADS OK** 17:28. Release APK istog koda (236 MB, Gradle gotov prije emulatora), `Pixel_4_API33`. Rewarded `7206790065` HTTP 200, 1 023 787 B; Interstitial `7733403673` HTTP 200, 462 975 B. Prvi zahtjevi tek ~2,5 min poslije starta (spor SDK na emulatoru), u roku od 6 min. Logcat: `game/export/android/ads-check-20261222_172514.log`. AAB poslije toga nepromijenjen (isti SHA256).
- **Simboli:** nisu skinuti (780 MB, uz pristanak vlasnika). Koraci: [[upload-build-21]] § 6.
- **Dnevnik:** red za code 21 je pod „Sljedeći“ u [[play-uploads]], gotov za premještanje u tablicu poslije uploada (odluka 3).
- **Za build 22:** robusniji testovi s mjerenjem vremena i zastoj šestog tapa berbe (~460 ms) → [[plan-build-22]] § Build 22 Tehnika.

## Povezano

- [[plan-build-21]] · [[play-uploads]] · [[P10-10b-camp]] · [[P07-10d-reklame]] · [[admob-setup]] · [[_index|← Produkcija]]
