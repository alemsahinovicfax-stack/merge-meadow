# Press kit — Merge Meadow

Statička stranica za novinare, YouTubere i Google (Featuring forma pita za press materijal). HTML + CSS, **bez skripti, vanjskih fontova, kolačića i trackera**. Napravljeno 2026-12-25 (grana `claude/featuring-store-ad4e4d`). Tekst i pravila: `docs/06-production/build-23/featuring-store-paket.md` § 4.

**Nije objavljeno.** Da li i kada ide na internet odlučuješ ti.

## Šta je u folderu

| Fajl | Šta je |
|---|---|
| `index.html` | stranica (engleski) |
| `style.css` | izgled; boje iz CD paketa (ink, warm white, mint, lavender, peach) |
| `fonts/Nunito-Variable.ttf` + `OFL.txt` | font, lokalno (licenca OFL traži da `OFL.txt` ide uz font) |
| `images/icon-1024.png`, `icon-512.png`, `icon-192.png` | 3D ikona (192 je favicon i slika u zaglavlju) |
| `images/pip-crystal-peony.png`, `pip-nova-bloom.png` | hero Pip, providna pozadina, 2113 × 2160 (za preuzimanje) |
| `images/pip-*-640.png` | iste slike, male (256 boja), samo za prikaz na stranici |
| `images/feature-graphic-light.png`, `-dark.png` | banneri 1024 × 500 |
| `images/key-art-1200x630.png` | promo slika 1200 × 630 (zaglavlje članka, društvene mreže) |
| `images/screenshot-*.png` | 5 store screenshotova iz oktobra koji su još tačni (01, 02, 06, 07, 08) |

Kopije su bajt-u-bajt iste kao u `marketing/store/`, pa git ne čuva dva puta isti sadržaj. Nove su samo male verzije (`*-640.png`, `icon-192.png`).

Izostavljeni su zastarjeli screenshotovi: 03 („★3"), 04 („7 meadows") i 05 („140 levels"). Na njihovom mjestu stoje okviri „[FILL]" za nove kadrove iz K3 (paket § 6.2).

## Prije objave: popuni `[FILL]`

U `index.html` traži `fill` (svaki takav element je narandžast na stranici):

1. **Press email** (Factsheet i Contact). Postojeći javni email je `mergemeadow.support@gmail.com`; po zadatku je ostavljen `[FILL]`, da adresu za novinare izabereš sam.
2. **YouTube link** traileru (K2). Link, ne ugrađeni player: YouTube embed bi učitao Googleove skripte i kolačiće.
3. **Link na .zip** svih slika (po želji). Napravi ga ovako:
   ```powershell
   Compress-Archive -Path marketing\press\images\* -DestinationPath marketing\press\merge-meadow-press-images.zip
   ```
   Zatim u `index.html` zamijeni `[FILL: link to a .zip of all images]` sa `<a href="merge-meadow-press-images.zip">Download all images (.zip)</a>`.
4. **Novi screenshotovi:** kad K3 kadrovi postoje, kopiraj ih u `images/` i zamijeni tri okvira `class="placeholder"`.
5. **Ember Fen:** kad je uživo, ispravi rečenice s komentarom `UPDATE` (History i Features: „8 meadows").
6. **What's new:** broj verzije i samo stavke koje su stvarno ušle.
7. **About the developer:** potvrdi da je ovo tvoja prva igra.
8. **Credits:** muzika i zvuk; AI rečenica ako je odlučiš staviti (paket § 8.1, pitanje 3 u § 10).
9. **Dozvola za korištenje materijala** (Contact): rečenica da novinari i YouTuberi smiju koristiti tekst i slike, i u monetizovanim videima. Obriši je ako se ne slažeš.
10. **Logo (wordmark):** poseban fajl s natpisom „Merge Meadow" ne postoji, natpis je samo u bannerima. Ili ga napravi (Claude Design, providni PNG), ili obriši okvir.

## Objava (tvoja odluka)

Najjednostavnije je isti GitHub Pages sajt kao politika privatnosti. Workflow `.github/workflows/privacy-pages.yml` objavljuje **samo folder `privacy/`**, pa:

1. kopiraj cijeli `marketing/press/` u `privacy/press/`;
2. commit + push na `master`;
3. adresa je **`https://alemsahinovicfax-stack.github.io/merge-meadow/press/`**.

Druga opcija je da workflow objavljuje i `marketing/press/`. To je izmjena workflowa, i sljedeća sesija je može napraviti na tvoj zahtjev.

U Featuring formu ide link na stranicu, a ne fajlovi.

## Provjereno 2026-12-25

- Stranica otvorena u browseru: svih 14 slika se učita, font se učita lokalno, 0 skripti, 0 zahtjeva na vanjske adrese (jedini vanjski link je dugme za Google Play).
- Na širini 375 px (telefon) nema vodoravnog skrola, a Pip ide iznad naslova.
