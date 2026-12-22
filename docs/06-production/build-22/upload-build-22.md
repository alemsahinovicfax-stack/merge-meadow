---
type: produkcija
status: draft
milestone: M8
tags: [build-22, release, play, uputa]
povezano: [P09-release, play-uploads, plan-build-22a, upload-build-21]
ai_sažetak: "Uputa za vlasnika: upload builda 22 (1.0.3, code 22) na Google Play — gdje je AAB, prvo interni test pa produkcija, release notes za copy-paste, šta probati na telefonu za svih 16 izmjena i šta javiti poslije. AAB se pravi tek kad vlasnik odobri izgled Run HUD-a (P8)."
---

# Upload builda 22 (1.0.3) — uputa

> Za vlasnika. Plan: [[P09-release]] · dnevnik: [[play-uploads]] · prošli put: [[upload-build-21]] · [[_index|← Produkcija]]

> **Stanje:** kod je gotov i testovi prolaze. AAB **još ne postoji**: pravi se tek kad odobriš novi izgled trake u runu (slike u `P08-slike/`). Poslije odobrenja agent pokrene kapiju i ovdje upiše veličinu i vrijeme.

## 0. Šta je spremno

| | |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` *(poslije odobrenja HUD-a)* |
| Verzija | **1.0.3**, version code **22** |
| Veličina | *(upisuje se poslije kapije)* |
| Kapija | `RELEASE OK` (`scripts/release-check.ps1`) *(poslije odobrenja HUD-a)* |
| Reklame | iste AdMob jedinice kao build 21; tvoj telefon je već AdMob testni uređaj („Alem telefon"), ne treba ništa novo |

Ne uploadaj nijedan drugi `.aab` iz tog foldera. Na primjer, `merge_meadow_UNCHECKED.aab` nije prošao testove.

## 1. Preporuka: prvo interni test, pa produkcija

Isto kao za build 21:

1. Build 22 ide na **interni test**.
2. Probaš ga na telefonu (§ 4).
3. **Promote release → Production** (isti AAB).

**Build 21 (1.0.2):** ako je već u produkciji, build 22 ga zamijeni kad prođe Googleov pregled. Ako još nije poslan u produkciju, nemoj ga slati, nego pošalji 22 kad ga probaš: tako pregled ide jednom.

## 2. Upload na interni test (Play Console)

1. **play.google.com/console** → **Merge Meadow**.
2. Lijevo: **Test and release → Testing → Internal testing**.
3. **Create new release**.
4. Pod *App bundles* prevuci `merge_meadow.aab`, ili **Upload** pa izaberi fajl. Sačekaj da piše **22 (1.0.3)**.
5. **Release name** ostavi kako jeste (`22 (1.0.3)`).
6. **Release notes**: zalijepi tekst iz § 6.
7. **Next**. Dva žuta upozorenja su očekivana i ne blokiraju:
   - nema datoteke za demaskiranje;
   - nema simbola za nativni kod.
8. **Save and publish**, ili **Start rollout to Internal testing**.
9. Na telefonu: Play Store → Merge Meadow → **Update**.

## 3. Prije probe

- Tvoj save ostaje. Build 22 ne briše napredak.
- **Reduce motion** je kod tebe uključen. Na telefonu probaj nove animacije s njim **i** bez njega: *Settings → Gameplay → Reduce motion*.

## 4. Šta probati na telefonu (~15 min), po izmjenama

| # | Gdje | Šta treba da vidiš |
|---|---|---|
| 1 | Donji meni → Shop | Otvara se tab **Looks** |
| 2 | Run → pauza | Dugme za **zvuk**: muzika i efekti, iste kontrole kao u Settings. Back zatvara panel, ne nastavlja run |
| 3 | Run, swipe | **Jedna** staza: kratak potez, i brz i spor. **Dvije** staze u istom potezu: potez je oko 1 cm duži nego za jednu, a prst se poslije prve staze još pomakne. Ako je i dalje preosjetljivo ili pretvrdo, javi: to je jedan broj |
| 4 | *Settings → Gameplay → Tap to move* | Uključeno: tap na lijevu ili desnu polovinu ekrana = jedna staza. Pauza i vodič ne reaguju na tap. Isključeno (default): sve kao prije |
| 5 | Camp → Flowers | Gore **Not recommended to sell**, dolje **Recommended to sell** sa *Sell all* |
| 6 | Camp → *Sell all* | Na dugmetu (i u potvrdi) je ikona coina i iznos |
| 7 | Camp → Seeds | Podnaslov bez „sell only when the bag is full" |
| 8 | Journal | Otvara se **na vrhu**, sezona je cijela na ekranu; ne skrola sam do novog cvijeta |
| 9 | Settings, 5 tapova na verziju | Isto kao prije (Stats ostaje skriveno) |
| 10 | Home, polje: tap na zaključan **Endless** | Poruka „Beat Level 15 to unlock Endless" je **preko** Pipa, ne iza njega |
| 11 | Home: **Basket** | Crvena tačka kad imaš uhvaćeno sjeme većeg rariteta od onog u korpi. Otvoriš korpu → tačka nestane |
| 12 | Svuda | Sve tačke su iste: crvene, gore desno, „dišu", a preko pločice svake 3 s pređe breskvasti odsjaj (Camp, Gift, Upgrades, Looks, Play, Ormar). Uz Reduce motion stoje mirno |
| 13 | Run: coin / sjeme / cvijet | U trenutku skupljanja se vidi **preko** Pipa, ne iza glave |
| 14 | Run: gore i lijevo | Naljepnice (level, coini, sjeme, pauza). Lijevo je tamniji pojas; Pip u tvom skinu (veći, s obrubom) skače po toplim kamenovima, a na pređenim nikne cvjetić. Između skokova diše, trepće i mrda ušima. Cvijet na vrhu raste: sjeme → klica → listići → pupoljak → otvara se. Na kraju Pip skoči do cvijeta, cvijet procvjeta i latice se rasprše. Uz Reduce motion sve stoji, a Pip se samo mekano premjesti |
| 15 | Run: padni → Revive | Gornji dio staze ostane isti (prepreke, coini), a donji je prazan. Ništa ne udari Pipa odmah po nastavku |
| 16 | Journal: cvijet sa ★3 | Kristal svjetluca i titra uz „Tap!". Tap → coini lete u novčanik (30 / 60 / 120 po rijetkosti). Uz Reduce motion: mirna zlatna ivica i „Tap!" |

## 5. Produkcija (kad je proba u redu)

1. Play Console → **Internal testing** → release **22 (1.0.3)** → **Promote release → Production**.
2. Release notes se prenesu sami. Provjeri ih, pa **Next**.
3. **Rollout**: 100 %.
4. **Save**, pa **Publishing overview → Send changes for review**, ako to dugme postoji.
5. Googleov pregled traje od par sati do ~7 dana.

Simboli za rušenja (po želji): isti zip kao za 20 i 21 (Godot 4.7-stable), koraci u [[upload-build-21]] § 6. Upload ih za verziju **22**.

## 6. Release notes (copy-paste, engleski, 470 znakova)

```
What's new in 1.0.3:
• A new run screen: sticker counters, and Pip hops stone to stone as a flower grows to bloom at the finish.
• Tap a 3-star flower in the Journal to collect bonus coins.
• New Tap to move option (Settings > Gameplay) and a calmer two-lane swipe.
• Sound controls in the pause menu.
• Clearer red dots, including one on the Basket when a better seed is waiting.
• Sell all shows the coins you get, and Revive keeps the track ahead.
• Many small fixes.
```


## 7. Poslije uploada javi

- „Build 22 uploadan na interni test“, i datum. Agent tada upiše red za code 22 u tablicu [[play-uploads]]. Ranije ne smije, jer kapija čita zadnji code iz tablice.
- Šta si našao na telefonu (§ 4).
- Kad pošalješ u produkciju, i kad Google odobri.
