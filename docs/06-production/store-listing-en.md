---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, launch, store, aso, marketing]
povezano:
  - CHECKPOINT
  - ../01-vision/pitch
  - ../04-experience/art-direction
  - ../05-technical/privacy-policy-draft
  - store-screenshots
ai_sažetak: "Copy-paste EN tekst za Google Play (paket B od 2026-12-11: naslov Merge Meadow: Cozy Flower Run, 7 livada, 175 levela, bez energije i kupovina) i App Store; gotovi grafički materijali su u marketing/store/ (Claude Design, 2026-10-29); paket B, 3D ikona i 7 screenshotova (bez 05) uživo od 2026-12-17; novi set od 8 je u build-23/featuring-store-paket § 6."
---

# Store listing (EN)

> **D4 deliverable.** Kopiraj polja u Play Console / App Store Connect. Gotova grafika (Claude Design round 3, 2026-10-29) je u `marketing/store/` — vidi § Grafika niže i `marketing/store/README.md`.
>
> Činjenice u tekstu prate [[../04-experience/design-drafts/store-assets-cd-brief|store-assets-cd-brief]] §1: 7 livada, 25 levela po livadi = 175 (od FIX-TEL-4, 2026-11-14; slika 05_140_levels.png je zastarjela), Endless poslije levela 15, bez kupovina pravim novcem, bez energije i tajmera. **Ne pisati** „100 levels", Easy/Normal/Hard, „pets".

## App identity

| Polje | Tekst |
|-------|--------|
| **App name** | Merge Meadow |
| **Subtitle** (App Store, 30 znakova max) | Run. Merge. Bloom. |
| **Developer name** | Alem Šahinović |
| **Category** | Games → Casual |
| **Content rating** | Everyone / PEGI 3 *(nakon upitnika)* |
| **Privacy policy URL** | ~~*(hostaj [[../05-technical/privacy-policy-draft\|privacy-policy-draft]] prije submita)*~~ *Ažurirano 2026-12-25:* objavljena na GitHub Pagesu (vidi checklist na dnu) |

---

## Google Play

> **Paket B iz [[aso-google-play|aso-google-play]] § 3 (pripremljeno 2026-12-11).** Gotov tekst za copy-paste je i u `docs/06-production/play-listing-paste.txt`. Sve tvrdnje provjerene u kodu 2026-12-11: 7 livada (Ember Fen je „Coming soon"), 25 levela po livadi, prepreke balvani i sijeno, dvije sjemenke → cvijet → kristalni cvijet (vodič u Areni), interstitial samo na ekranu plijena poslije runa, dnevni sanduk na Homeu. „Offline" namjerno nije u tekstu dok avionski mod nije provjeren na telefonu (ASO P7).

### App name / naslov na Playu (max 30 znakova)

```
Merge Meadow: Cozy Flower Run
```

*(29 znakova. Ime ispod ikone u igri ostaje „Merge Meadow".)*

### Short description (max 80 znakova)

```
Run with Pip the bunny, merge seeds into crystal flowers. No energy, no timers.
```

*(79 znakova. Bez „cute", „kids", „free" — ciljna publika 13+, Googleova pravila o metapodacima.)*

### Full description

```
Merge Meadow is a cozy merge game with a twist: short bunny runs bring you the seeds, and merging turns them into glowing crystal flowers for your garden.

🏃 RUN
Swipe across three lanes with Pip the bunny, grab coins and seeds, and dodge logs and hay. Each level is a short, relaxing run that fits a coffee break.

🌱 MERGE
Pour your seed bag into the Arena and drag two of a kind together. Two seeds make a flower, and two flowers make a glowing crystal flower. Chain merges for combos, and keep an eye on the hungry Muncher.

🌸 BLOOM
Every crystal flower blooms in your home garden. Harvest your meadow, open chests along the level path, collect the daily chest and unlock the next season.

✨ LOTS TO EXPLORE
• 7 meadows, from Country Bloom to Starfall Glade, each its own little world
• 175 levels with rewards along the way
• An endless runner mode in every season: beat your best
• A Bloom Album to fill and new looks for Pip

💛 FAIR AND RELAXED
• No energy, no timers: play as long as you like
• No purchases: meadows, looks and boosters are all earned with coins from playing
• Ads are optional (double loot or a second chance), plus an occasional short break ad that never interrupts a run
• No account needed

Run today, bloom tomorrow. 🌼
```

*(1247 / 4000 znakova.)*

Kad avionski mod prođe (start, run, Arena, Home, restart bez interneta), red „• No account needed" može postati „• Plays offline, no account needed".

### Grafika i oznake uz ovaj tekst

- **Screenshot 05** (`05_140_levels.png`, „140 levels") **ukloni** iz Playa dok ne napravimo novi kadar s 25 levela — ostaje 7 screenshotova. *Ažurirano 2026-12-25:* urađeno 2026-12-17 (CHECKPOINT). Novi kadar `06_levels.png` („25 levels in every meadow") i novih 8 slika: [[featuring-store-paket]] § 6.
- **Kategorija:** Igre → Casual. **Oznake (do 5):** samo one koje postoje u Playovoj listi i odgovaraju igri — npr. Casual, Merge, Runner, Arcade. Ne: Match 3, Farming, Kids.

<details><summary>Stari tekst (do 2026-12-11)</summary>

Naslov `Merge Meadow`; kratki opis `Run for seeds, merge them into crystal flowers, and grow your cozy meadow.`; pun opis je imao ★1/★2/★3 (igra ih ne prikazuje od FIX-TEL-8) i „Download Merge Meadow" na kraju.

</details>

### ASO keywords

Lista s izvorom i ocjenom konkurencije: [[aso-google-play|aso-google-play]] § 3.4. Najvažnije: *cozy merge*, *cozy runner*, *merge games no energy*, *flower games*, *bunny run*, *relaxing games*, *endless runner*. Ne ciljati: *cute*, *merge runner*, *no ads*.

> Play više nema zasebno polje „promo text"; kratki opis + feature graphic nose hook.

---

## App Store Connect

### Subtitle (30 znakova max)

```
Run. Merge. Bloom.
```

*(18 znakova)*

### Promotional text (170 znakova, bez reviewa)

```
Dash for seeds, merge them into crystal flowers and grow your cozy meadow. 7 meadows, 175 levels and Endless runs. No energy, no timers.
```

### Description

Koristi isti **Full description** kao Google Play (gornji blok). App Store dopušta duži tekst; emoji su OK u opisu.

### Keywords (100 znakova max, comma-separated, bez razmaka nakon zareza)

```
merge,runner,casual,cozy,cute,bunny,pastel,flower,garden,crystal,bloom,lane,arcade
```

*(82 znaka)*

---

## Grafika (gotovo — Claude Design round 3, 2026-10-29)

| Play polje | Fajl | Napomena |
|---|---|---|
| App icon 512×512 | `marketing/store/app-icon-512.png` | **3D Pip od 2026-12-11** ([[../04-experience/design-drafts/ikona-3d-izvjestaj\|ikona-3d-izvjestaj]]); u igri (launcher, adaptivna, mono, splash) od builda 21 — `make_app_icons.gd` |
| Feature graphic 1024×500 | `marketing/store/feature-graphic.png` | svijetla (Country Bloom); tamna rezerva `feature-graphic-dark.png` |
| Phone screenshots (8) | `marketing/store/screenshots/01_…08_*.png` | 1080×1920, redoslijed = brojevi u imenu |
| Promo (nije Play polje) | `marketing/store/promo-1200x630.png` | testeri, GitHub stranica, privacy page |

Pregled svega: otvori `marketing/store/design/store_preview.html` u browseru.

---

## Kontakt i legal (store forma)

| Polje | Vrijednost |
|-------|------------|
| Support email | mergemeadow.support@gmail.com |
| Website | *(opcionalno — GitHub Pages ili landing)* |
| Ads | Yes (AdMob rewarded + optional interstitial) |
| In-app purchases | **No** (v1 samo s reklamama, 2026-10-26 — teme, Sir Pip i boosteri se kupuju coinima iz igre; kad se IAP vrati, ovaj red i blok „Fair free to play" se mijenjaju) |

---

## Prije submita (checklist)

- [x] Privacy policy na javnom URL-u (GitHub Pages, ažurirano 2026-12-10 za Aptabase)
- [x] 8 screenshot PNG (1080×1920) — `marketing/store/screenshots/` (2026-10-29)
- [x] Feature graphic 1024×500 — `marketing/store/feature-graphic.png` (2026-10-29)
- [x] App icon 512×512 — `marketing/store/app-icon-512.png` (2026-10-29)
- [x] Developer name upisan (Play Console) — Alem Šahinović (2026-11-03)
- [x] Naslov + short + full description (paket B) zalijepljeni u Play Console — tekst u `play-listing-paste.txt` (uživo 2026-12-17, s 3D ikonom i 7 screenshotova bez 05)
- [x] Screenshot 05 uklonjen s Playa — 2026-12-17, uz paket B i 3D ikonu (na Playu 7 screenshotova; *ažurirano 2026-12-25*)
- [ ] Content rating upitnik (Play + Apple) — *Ažurirano 2026-12-25:* Play urađen (listing od 2026-12-17 pokazuje PEGI 3); Apple još nije

## Povezano

- [[store-screenshots|store-screenshots]] — redoslijed i capture
- [[../01-vision/pitch|pitch]] — izvor hooka
- [[CHECKPOINT|CHECKPOINT]] — D4
