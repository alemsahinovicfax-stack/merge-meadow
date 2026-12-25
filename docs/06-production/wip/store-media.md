---
type: produkcija
status: draft
milestone: M8
tags: [store, k2, k3, video, screenshots, wip]
povezano: [k2-video-movie-maker, featuring-store-paket, k4-ab-test-plan]
ai_sažetak: "Stanje K2/K3 (2026-12-25, grana claude/store-media): 8 novih Play screenshotova i trailer od 28,2 s i 13,8 s su napravljeni iz build 23 integracije. Video nije pregledan, a natpis „nothing to buy“ treba provjeriti. Rad je sačuvan, nastavak kasnije."
---

# Store media (K2 video i K3 screenshotovi): sačuvano, čeka pregled

[[06-production/_index|← Produkcija]] · plan: [[k2-video-movie-maker]] · natpisi i pravila: [[featuring-store-paket]] § 5 i § 6 · upute: `marketing/store-media/README.md`

Rad je stao 2026-12-25 na zahtjev vlasnika. Sve je sačuvano na grani `claude/store-media`, koja je napravljena iz `claude/build23-integration` (tu su Ember Fen i sve iz builda 23).

## Gotovo

- **K3: 8 screenshotova + završni kadar** u `marketing/store-media/k3/`. Svaka slika je 1080×1920, PNG bez alfe, 270–600 KB. Stil je CD v3 (kartica, Nunito, sprajtovi), a natpisi su iz paketa § 6.2. Alt tekstovi su u README-u.
- **K2 video:**
  - `merge_meadow_trailer_1080x1920.mp4`: 28,2 s, 16,3 MB;
  - `merge_meadow_trailer_15s_1080x1920.mp4`: 13,8 s, 8,4 MB.

  Oba su H.264 + AAC, 30 fps, s muzikom i zvukovima samo iz igre. Oba su u gitu, u `marketing/store-media/`.
- **Pipeline** (sve van ekrana, bez zvuka, iz kopije savea):
  - `game/scripts/dev/store_video.gd`: autopilot igra i snima dijelove, a oznake `REC` idu u log;
  - `scripts/store-media/record.ps1`: Movie Maker 1080×1920 @ 30; čeka ≥ 1 GB RAM-a;
  - `scripts/store-media/build_k3.py`: okviri preko Edgea bez prozora;
  - `scripts/store-media/edit_video.py`: rezovi, natpisi i muzika preko ffmpega.
- **Sirovi kadrovi** `marketing/store-media/work/raw/*.png` su u gitu. AVI snimci (572 MB) su samo u worktreeu: `C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\featuring-store-ad4e4d\marketing\store-media\work\`.

## Ostaje

1. **Pregledati cijeli video** (oba MP4). Kadrovi su provjereni na sirovim snimcima, ali gotov MP4 nije gledan: natpisi, rezovi, glasnoća muzike prema efektima.
2. **Natpis „nothing to buy"** (slika 4, one-line pitch u paketu): provjeriti da li je tačan, s obzirom na plaćene sezone (`paid` strip u `economy/seasons.gd`). Ako nije tačan, promijeniti natpis u `build_k3.py` i paketu § 6.2 i renderovati `--only 04_no_energy`.
3. Po želji, sitnice:
   - slika 5: Frost i Lantern kartice su dosta odsječene na rubu;
   - Arena u videu ima puno istih djetelina (vreća od 50 sjemenki je minimum za sesiju).
4. Upload **tek kad build 23 bude u produkciji**: slike i video pokazuju Ember Fen i „8 meadows". Koraci su u README-u (Play Console screenshotovi + alt tekstovi, YouTube unlisted → *Preview video*).

## Komande za ponovno pravljenje

```powershell
.\scripts\store-media\record.ps1                                # svi dijelovi (~6 min, Godot van ekrana)
.\scripts\store-media\record.ps1 -Parts "arena" -Name fix4       # samo jedan dio u poseban AVI
python scripts\store-media\build_k3.py                          # 8 slika + završni kadar (~8 min)
python scripts\store-media\build_k3.py --only 04_no_energy      # samo jedna slika
python scripts\store-media\edit_video.py                        # oba MP4 (~15 min)
python scripts\store-media\edit_video.py --list                 # oznake rezova po AVI-ju
```

Potrebno je:
- Godot 4.7 console exe;
- ffmpeg na PATH-u;
- Python s Pillowom;
- Edge.

`record.ps1` napravi `game/override.cfg` samo dok snima i obriše ga. Taj fajl se nikad ne commituje. Poslije `--import` u svježem worktreeu vrati LF šum `.import` fajlova prije commita.
