---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, admob, app-ads]
povezano:
  - play-console-sutra
  - admob-setup
ai_sažetak: "app-ads.txt za AdMob s pravim publisher ID-em (pub-5130939300662754), objavljen 2026-11-03 na GitHub user siteu; AdMob potvrda još nije zabilježena; mora na root hostname-a iz Play 'Developer website' (GitHub user site, ne /merge-meadow/)."
---

# app-ads.txt (~~šablon — još NE objavljivati~~ objavljen 2026-11-03)

> Roditelj: [[06-production/_index|06-production]] · Koraci: [[play-console-sutra|play-console-sutra]] § 8

~~`app-ads.txt` ovdje ima `pub-XXXXXXXXXXXXXXXX` umjesto pravog publisher ID-a.~~ *Ažurirano 2026-12-25:* fajl ovdje ima pravi ID `pub-5130939300662754` (od 2026-11-03). Fajl **nije** u `privacy/`: workflow *Privacy policy Pages* objavljuje cijeli `privacy/` folder, pa bi `app-ads.txt` odatle bio na pogrešnoj adresi.

**Gdje mora stajati:** AdMob čita samo hostname iz polja *Developer website* u Play Consoleu i traži `https://<hostname>/app-ads.txt`.

| Developer website u Playu | Gdje crawler traži |
|---------------------------|--------------------|
| `https://alemsahinovicfax-stack.github.io/merge-meadow/` | `https://alemsahinovicfax-stack.github.io/app-ads.txt` |

Znači treba **GitHub user site**: repo tačno imena `alemsahinovicfax-stack.github.io`, s `app-ads.txt` u korijenu (Pages uključen na `main`). Alternativa: vlastita domena.

~~**Kad dobiješ publisher ID** (AdMob → Settings → Account information, `pub-…`): agent zamijeni `XXXXXXXXXXXXXXXX`, napravi/ažurira user-site repo (uz tvoju dozvolu) i provjeri AdMob → Apps → app-ads.txt status (do 24 h).~~

*Ažurirano 2026-12-25:* urađeno 2026-11-03 — user-site repo napravljen, `https://alemsahinovicfax-stack.github.io/app-ads.txt` vraća HTTP 200 s tačnim redom ([[launch-prep-plan]]). Ponovo provjereno 2026-12-21: fajl je tačan, a AdMob piše „Još nema zahtjeva za oglase s datotekom app-ads.txt“ — potvrdiće ga sam kad krenu pravi zahtjevi, s novim jedinicama iz builda 21 ([[analiza-reklame-2026-12-21]] § Šta je provjereno). Status u AdMobu poslije toga nije zabilježen — provjeriti u AdMob → Apps → app-ads.txt.

Zadnje polje `f08c47fec0942fa0` je Googleov certifikacijski ID — uvijek isti.
