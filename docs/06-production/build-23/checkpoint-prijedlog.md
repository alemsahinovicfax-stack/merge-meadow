---
type: produkcija
status: draft
milestone: M8
tags: [checkpoint, build-23, prijedlog, docs-cleanup]
povezano: [CHECKPOINT, plan-build-22, analiza-poslije-builda-21, featuring-store-paket]
ai_sažetak: "Prijedlog za glavnu sesiju (2026-12-25): novi frontmatter CHECKPOINT-a, nova tabela Gdje smo, nova Sekcija E za period poslije launcha (build 22 → 23 → Featuring) i šta u starim sekcijama označiti ili skloniti. CHECKPOINT nije mijenjan."
---

# Prijedlog za CHECKPOINT (build 23)

[[06-production/_index|← Produkcija]] · [[06-production/CHECKPOINT|CHECKPOINT]] · izvor liste: [[analiza-poslije-builda-21]] § 10

> **CHECKPOINT nisam dirao.** Ovo je prijedlog za glavnu sesiju: blokove ispod može kopirati kakvi jesu. Stanje je pročitano 2026-12-25 iz `master` (6ebfd5f) i iz grana builda 23. Grane se mijenjaju, pa prije primjene provjeri `git log master..<grana>`.

---

## 1. Šta je danas zastarjelo u CHECKPOINT-u

| Mjesto | Danas piše | Istina 2026-12-25 |
|---|---|---|
| frontmatter `sljedeci_korak` | ~9 000 znakova historije, od builda 22 unazad do oktobra | jedan kratak red i link (§ 2) |
| frontmatter `zadnja_sesija` | 2026-12-10 (FIX-TEL-9) | 2026-12-25 |
| frontmatter `test_uredjaji` | „iPhone (iOS test — M7, C4)", nema telefona vlasnika | telefon vlasnika je glavni uređaj (interni test, AdMob testni uređaj „Alem telefon"); iPhone je Faza 4 |
| frontmatter `dokumentacija_zavrsena_do`, `prva_faza_kodiranja`, `sljedeca_runda_dokumentacije` | stanje iz jula i septembra | više ne vodi ničemu; prijedlog: zamijeniti poljima o buildovima (§ 2) |
| § Gdje smo | „Podfaza `d0-prelaunch` — JOURNAL ✅; CAMP-06 čeka playtest" | igra je uživo od 2026-12-17; build 22 čeka upload, build 23 je na granama |
| § Kodiranje — M8 / D0 (sada) | „TI SI OVDJE" prije Play launcha | launch je prošao |
| Sekcija D `:332` | „Production ad unit ID-evi — čeka AdMob nalog" `[ ]` | urađeno: pravi ID-evi od builda 20; nove standardne jedinice 2026-12-21 (build 21) |
| Sekcija D `:337` | RET-01 „čeka App Key vlasnika" | Aptabase šalje od builda 20 (2026-12-11) |
| Sekcija D `:342` | „Shop: remove ads + starter pack — D3 `IAPManager` billing hook" `[x]` | ADS-ONLY (2026-10-27): Remove Ads i kupovine pravim novcem su skriveni |
| Sekcija D `:344-345` | interni test i produkcija `[ ]` | interni test od novembra; produkcija uživo **2026-12-17** (build 20) |
| § Sljedeća akcija (sada) `:351-357` | „D0-P / playtest — CAMP-06 … Ne plaćati Play Console dok D0 nije ✅" (septembar) | zamijeniti linkom na Sekciju E |
| § Aktivne trake `:364` | RET-01 „čeka odluku o analitici" | odluka je pala (Aptabase), kod u buildu 20 |
| § Aktivne trake (svih ~20 „čeka playtest") | playtest u debug buildu | prevaziđeno: sve je u igri na Playu i prošlo je kroz playtestove na telefonu (FIX-TEL-1 … 10, build 21, build 22) |

---

## 2. Novi frontmatter (zamjena cijelog bloka)

```yaml
---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, checkpoint, operativa]
povezano:
  - scope-i-granice
  - plan-build-22
  - featuring-store-paket
ai_sažetak: "Operativni hub — jedini izvor istine za fazu/milestone; frontmatter prvo; prva [ ] u aktivnoj sekciji je sljedeći korak."
aktivna_sekcija: E
b0_aktivan: false
sljedeci_korak: "Build 23: spojiti 6 grana u master (G1, G2–G4, E1+D3, sitnice, K1+tehnika, analitika v2), pa release-check → interni test → produkcija s upravljanim objavljivanjem. Vlasnik: upload builda 22 (build-22/upload-build-22.md), Indie Games Corner do ~2027-01-15, Featuring 2027-01-18 (build-23/featuring-store-paket.md)."
zadnja_sesija: "2026-12-25: build 23 urađen na 6 grana (nije u masteru); featuring i store paket, press kit (marketing/press/), plan za video, čišćenje docsa"
zadnje_azurirano: 2026-12-25
uzivo_na_playu: "build 20 (1.0.1) u produkciji od 2026-12-17"
interni_test: "build 21 (1.0.2) od 2026-12-22, nije pušten u produkciju"
sljedeci_upload: "build 22 (1.0.3, code 22) — RELEASE OK 2026-12-24 iz 985565b, AAB 69,5 MB, čeka vlasnika"
spec_slice: "docs/02-design/spec-vertical-slice.md (source of truth) + ekonomija-brojevi.md"
dev_stroj: "HP laptop, Windows, AMD Radeon integrisana — Godot samo OpenGL"
godot_launch: "scripts/godot-open.ps1 (--rendering-driver opengl3); gasi sve druge Godot procese, ne pokretati dok rade druge sesije"
test_uredjaji:
  - "Telefon vlasnika (Play interni test; AdMob testni uređaj „Alem telefon“) — primarni"
  - "Android emulator Pixel_4_API33 (API 33, host GPU)"
  - "iPhone — tek u Fazi 4 (iOS)"
strategija_platforme: "Android uživo od 2026-12-17; iOS je Faza 4 (kasnije)"
---
```

**Napomene:**
- `uzivo_na_playu`, `interni_test` i `sljedeci_upload` su nova polja. CLAUDE.md dozvoljava CHECKPOINT-u dodatna polja. Sesija na početku iz njih odmah vidi šta je na Playu, a da ne čita historiju.
- Polja o fazama dokumentacije (`dokumentacija_zavrsena_do`, `prva_faza_kodiranja`, `sljedeca_runda_dokumentacije`) bi otišla. Historija ostaje u gitu i u Sekciji A.
- **Prije primjene provjeri:** je li build 21 u međuvremenu pušten u produkciju i je li build 22 uploadan (`play-uploads.md`).
- Postojeći dugi `sljedeci_korak` premjestiti u `docs/06-production/_archive/checkpoint-sljedeci-korak-do-2026-12-25.md`, uz banner, da se ništa ne izgubi.

---

## 3. Nova tabela „Gdje smo"

```markdown
| Polje | Vrijednost |
|-------|------------|
| **Milestone** | **M8** — poslije launcha (Sekcija E) |
| **Na Playu** | build 20 (1.0.1) u produkciji od **2026-12-17**; build 21 (1.0.2) na internom testu; build 22 (1.0.3) RELEASE OK, čeka upload |
| **Sljedeće** | build 23 (Major update: Ember Fen, Daily Goals, pokloni, vijenac, ocjena u igri) → Featuring prijava **2027-01-18** |
| **Igra** | Merge Meadow — cozy lane run + merge arena + Home polje |
| **Engine** | Godot 4.7 (HP laptop / Windows, OpenGL) |
| **Save** | Lokalni JSON `user://player_save.json` (+ `.bak`, atomično pisanje, Android Auto Backup) — bez servera |
| **Zarada** | samo reklame (AdMob rewarded + interstitial na Retry); IAP isključen (BiH nije merchant zemlja) |
| **Analitika** | Aptabase, bez ID-a (od builda 20) |
| **Strategija** | Android uživo; iOS = Faza 4 |
```

Dio „Kodiranje — M8 / D0 (sada)" s dijagramom „TI SI OVDJE" zamijeniti jednim redom: *„Launch je prošao 2026-12-17. Rad ide po buildovima, a plan je u [[plan-build-22]] (build 23 i dalje)."*

---

## 4. Nova Sekcija E (aktivna)

```markdown
## Sekcija E — Poslije launcha: build 22 → build 23 → Featuring

> Plan i backlog: [[plan-build-22]] · featuring i store: [[06-production/build-23/featuring-store-paket|featuring-store-paket]] · rokovi: [[analiza-poslije-builda-21]] § 1

### E1 — Build 22 (1.0.3, code 22)
- [x] RELEASE OK 2026-12-24 (commit `985565b`, AAB 69,5 MB, SHA `BF6078A1…`) — [[06-production/build-22/upload-build-22|upload-build-22]]
- [ ] 👤 Upload na interni test → proba na telefonu → produkcija
- [ ] 👤 Red za code 22 u [[play-uploads]]

### E2 — Build 23 (kod na granama, nije u masteru)
- [x] G1 Daily Goals — `claude/daily-goals-7795df` (5171ddd)
- [x] G2–G4 niz dana, Pipov dnevni poklon, poklon poslije pauze — `claude/daily-streak-b30d57` (4f2b8bc)
- [x] E1 Ember Fen + D3 vijenac livade — `claude/ember-fen-trophy-34fbdf` (e934ab6)
- [x] B9 „New seed!", C3 tačka na Arena tabu, F4 brojanje coina, B15 Endless ciljevi — `claude/small-polish-0d1dcf` (7975008)
- [x] K1 ocjena u igri + save iz novije verzije, test vreća isključena, smoke testovi bez fiksnog vremena — `claude/in-app-review-tech-1e71f2` (1fb4e64)
- [x] Analitika v2 (dnevni sažetak, rijetki događaji; događaji o greškama isključeni do nove politike) — `claude/analytics-v2-a41dcb` (346dece)
- [ ] Spojiti grane u master. Konflikti se očekuju u `scope-i-granice.md`, `changelog.md`, `greske-katalog.md`, `ekonomija-brojevi.md`, `plan-build-22.md` i vjerovatno `game_state.gd`. Poslije spajanja: svi GUT i smoke testovi.
- [ ] 👤 Broj verzije: 1.1 ili 1.0.4
- [ ] 👤 Politika privatnosti i Data safety za analitiku v2, prije uključivanja događaja o greškama
- [ ] `scripts/release-check.ps1` → RELEASE OK
- [ ] 👤 Interni test → telefon → produkcija s **upravljanim objavljivanjem**
- [ ] Release notes: [[06-production/build-23/release-notes-build-23|release-notes-build-23]] (ostaviti samo ono što je ušlo)

### E3 — Store i Featuring
- [ ] 👤 Indie Games Corner forma **do ~2027-01-15** (ocjena ≥ 3,8)
- [ ] K3 novi screenshotovi (paket § 6) i K2 video ([[06-production/build-23/k2-video-movie-maker|k2-video-movie-maker]]) — kad je Ember Fen u masteru
- [ ] 👤 Major update kartica, ≥ 4 dana prije objave builda 23 (paket § 7)
- [ ] 👤 Press kit: popuniti `[FILL]` i odlučiti o objavi (`marketing/press/README.md`)
- [ ] 👤 **Featuring Nomination 2027-01-18**, željeni datum 2027-03-18 (zadnji dan slanja 2027-02-19)
- [ ] Reddit objave 2–3 dana poslije builda 23 (paket § 8)

### E4 — Februar (po podacima)
- [ ] K4 A/B test store listinga: [[06-production/build-23/k4-ab-test-plan|k4-ab-test-plan]]
- [ ] K5 njemački listing (scope odluka vlasnika): [[06-production/build-23/store-listing-de|store-listing-de]]
- [ ] J5 medijacija, G5 notifikacije, BAL-01 — [[plan-build-22]] § Februar

### E5 — Vlasnik, van koda
- [ ] Backup keystorea i lozinke van laptopa · W-8BEN u AdMobu · porez u BiH — [[plan-build-22]] § Posao vlasnika
```

---

## 5. Stare sekcije: šta uraditi

1. **Sekcija D:**
   - `:332` → `[x]` uz „(pravi ID-evi od builda 20; nove standardne jedinice 2026-12-21)";
   - `:337` → dopisati „App Key upisan, Aptabase šalje od 2026-12-11";
   - `:342` → dopisati „poslije ADS-ONLY sakriveno";
   - `:344` → `[x]` „(interni test od novembra 2026)";
   - `:345` → `[x]` „**2026-12-17** (build 20)";
   - `:347` (CPI test) ostaje `[ ]`, uz link na [[trziste-analiza-2026-12]] § 7 (proba retencije, ne kanal rasta).
2. **„Sljedeća akcija (sada)" `:351-357`:** zamijeniti jednim redom: *„Sada: Sekcija E."* Rečenicu „Ne plaćati Play Console dok D0 nije ✅" obrisati (plaćeno 2026-11-03).
3. **„Aktivne trake":** tabelu (~60 redova) premjestiti u `docs/06-production/_archive/checkpoint-trake-do-launcha.md`, uz banner *„Arhivirano 2026-12-25 — sve trake su u igri na Playu od 2026-12-17"*. U CHECKPOINT-u ostaje jedan red s linkom. Tako CHECKPOINT pada s ~434 na ~200 redova, a sesija na početku čita manje.
   - Ako tabela ipak ostaje: u koloni Status svako „✅ čeka playtest" zamijeniti sa „✅ (na Playu)", a RET-01 sa „✅ Aptabase od builda 20".
4. **Sekcija A, B i C** ostaju kakve jesu (historija, sve `[x]`), osim:
   - C4 „iOS na iPhoneu" → dopisati „Faza 4, kasnije";
   - `test_uredjaji` iPhone (vidi § 2).
5. **`aktivna_sekcija: D` → `E`.**

---

## 6. Čišćenje docsa 2026-12-25 (za `zadnja_sesija` i changelog)

Lista iz [[plan-build-22]] § Dokumentacija urađena je na grani `claude/featuring-store-ad4e4d` (osim CHECKPOINT-a, za koji je ovaj prijedlog). Svaka nova tvrdnja provjerena je u kodu (`project.godot`, `game_state.gd`, `player.gd`, `ad_manager.gd`, `monetization_config.gd`, `export_presets.cfg`, `levels.json`, `seasons.json`) ili u novijim docsima.

| Šta | Fajlovi |
|---|---|
| **Arhivirano** u `_archive/` (banner, `_index` red, linkovi ispravljeni) | `d0-functional-audit.md`, `d0-prelaunch-checklist.md` |
| Save i arhitektura: SaveManager nikad nije postojao, save radi GameState (`.tmp`/`.bak`/`corrupt-*`, Auto Backup) | `arhitektura.md`, `sigurnost.md`, `godot/resursi-save.md`, `godot/signali-komunikacija.md` |
| Platforma: iOS je Faza 4; stvarne Android dozvole iz manifesta builda 22; IAP nije u upotrebi (J1); AdMob pravi ID-evi, PG, retry 30→300 s | `platforme.md`, `godot/iap-billing-setup.md` (`status: out-v1`), `godot/admob-setup.md` |
| Dodir: emulacija mišem isključena; swipe iz builda 22; Tap to move | `godot/input-touch.md`, `godot/dev-workflow.md` |
| Ekonomija: nema Orbs/Gems, v1 samo reklame, razlog za IAP je J1 (merchant), ne Pillar 2 | `02-design/ekonomija.md`, `02-design/monetizacija.md`, `troskovi-launcha.md`, `07-meta/otvorena-pitanja.md` |
| Scope: 25 levela po sezoni, sezone više nisu OUT | `scope-i-granice.md` (3 reda; merge sa 9 grana simuliran, 0 konflikata) |
| Izašle ideje označene, duplikat MA-01b izbačen | `verzije-nakon-launcha.md`, `ideje-kad-predloziti.md` |
| Codes 11–19 bez zabilježenog uploada, code 22 čeka upload | `play-uploads.md` (samo bulleti; kapija čita tabelu) |
| Screenshot 05 skinut 2026-12-17 (7 na Playu); app-ads.txt objavljen od 2026-11-03 | `store-listing-en.md`, `app-ads/README.md` |

U `docs/07-meta/changelog.md` dodao sam samo ispravku jednog starog linka (red ~2035, daleko od vrha koji mijenjaju druge grane). Red o čišćenju nisam upisivao: vrh changeloga mijenja još 10 grana, pa bi to bio konflikt. Glavna sesija upisuje jedan red pri spajanju.

**Ostalo zastarjelo, a van liste** (za neku sljedeću sesiju): `scope-i-granice.md` redovi 22, 46, 114, 117 i 136 (stari brojevi levela i runova); `verzije-nakon-launcha.md` redovi 29 i 73; UX-03 (Reset tutorial) izgleda urađen, ali nije označen; `play-console-sutra.md:185` (publisher ID je odavno upisan); CLAUDE.md upućuje na `docs/06-production/otvorena-pitanja.md`, a fajl je u `docs/07-meta/`. Treba provjeriti i da li je vraćanje Auto Backupa testirano na pravom telefonu.
