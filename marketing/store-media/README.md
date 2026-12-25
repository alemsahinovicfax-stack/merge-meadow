# Store media za build 23 — K2 video i K3 screenshotovi

Napravljeno 2026-12-25 na grani `claude/store-media` (iz `claude/build23-integration`, gdje su Ember Fen i sve iz builda 23). Plan: `docs/06-production/build-23/k2-video-movie-maker.md`; scenarij, natpisi i Googleova pravila: `docs/06-production/build-23/featuring-store-paket.md` § 5 i § 6.

> **Ne uploadati prije nego build 23 bude u produkciji.** Slike i video pokazuju Ember Fen, „8 meadows", dnevne ciljeve i poklone, vijenac i Auto Merge. Igrač koji ima build 20/21/22 to ne bi našao.

## Šta je gdje

| Fajl | Šta | U gitu |
|---|---|---|
| `k3/01_run.png` … `k3/08_album.png` | 8 Play screenshotova, 1080×1920, PNG bez alfe, redom za upload | da |
| `k3/endcard.png` | završni kadar videa (nije Play screenshot) | da |
| `k3/html/*.html` | izvor okvira (CD v3 stil); otvori u browseru za pregled | da |
| `merge_meadow_trailer_1080x1920.mp4` | video za *Preview video* (YouTube): 28,2 s, 16,3 MB, H.264 + AAC, 30 fps | da (ispod 20 MB) |
| `merge_meadow_trailer_15s_1080x1920.mp4` | varijanta za Shorts / TikTok / Reddit: 13,8 s, 8,4 MB | da |
| `work/raw/*.png` | sirovi K3 kadrovi iz igre (ulaz za `build_k3.py` i HTML okvire), 3,4 MB | da |
| `work/*.avi`, `work/*.log`, `work/cut/` | sirovi Movie Maker snimci (572 MB), oznake rezova, isječci | ne |

Snimci koji nisu u gitu (AVI) su samo u ovom worktreeu: `C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\featuring-store-ad4e4d\marketing\store-media\work\`:
- `store_video.avi`: svi dijelovi, prvi snimak; Arena je tu pukla;
- `fix1.avi`: Endless;
- `fix2.avi`: kraj levela;
- `fix3.avi`: Arena.

Bez njih se video pravi ponovo snimanjem (`record.ps1`).

> **Video još nije pregledan** (stanje 2026-12-25). Montaža je prošla i ffprobe kaže 1080×1920, 28,2 s, ali kadrovi i natpisi u gotovom MP4 nisu gledani. Prije uploada ga pogledaj cijelog.

## K3 — screenshotovi (redom za Play Console)

Play Console → Rast → Prisutnost u trgovini → Glavni store listing → Grafika → *Phone screenshots*: obriši svih 8 starih (stari 05 „140 levels" je ionako zastario), pa dodaj ovih 8 redom. Uz svaku sliku upiši alt tekst:

| # | Fajl | Natpis | Alt tekst (EN, ≤ 140) |
|---|---|---|---|
| 1 | `01_run.png` | Run. Merge. Bloom. / A cozy bunny runner with a merge garden | Pip the bunny runs across three lanes in a sunny meadow, collecting seeds and coins. |
| 2 | `02_merge.png` | Merge two of a kind / Seeds become flowers, flowers become crystal blooms | Seeds on a merge board: one seed moves onto its twin while another pair merges by itself. |
| 3 | `03_bloom.png` | Watch your meadow bloom / Every crystal flower grows in your garden | A meadow full of glowing crystal flowers, with coins flying up from a fresh harvest. |
| 4 | `04_no_energy.png` | No energy. No timers. / Play as long as you like — nothing to buy | Pip stands next to the Play button and a wooden daily chest on the home screen. |
| 5 | `05_meadows.png` | 8 meadows to explore / From sunny fields to a firelit fen | Four meadows side by side: frosty orchard, lantern-lit grass, starry glade and a glowing marsh. |
| 6 | `06_levels.png` | 25 levels in every meadow / Chests and rewards along the way | A winding path of 25 stones with Pip on one of them and reward chests along the way. |
| 7 | `07_endless.png` | Beat your best / An Endless run in every meadow | Pip runs an endless track while the counter shows a new personal record. |
| 8 | `08_album.png` | Fill your Bloom Album / Find every flower in every meadow | The Bloom Album with rows of discovered flowers, one crystal flower sparkling. |

**Provjereno prema pravilima** (paket § 6.1):
- 1080×1920, PNG bez alfe, svaki < 8 MB;
- natpis je u gornjoj petini slike i zauzima manje od 20 % površine (Googleova granica);
- u natpisima nema „Best", „#1", „Top", „New", „Sale" ni poziva na akciju. „New best!" i „New seed!" se vide samo kao dio UI-ja igre (7 i video);
- nema okvira telefona: kartica je zaobljen okvir oko kadra, isto kao u CD v3 setu koji je već na Playu;
- sve slike su iz prave igre (build 23), bez Reduce motiona.

## K2 — video

Scenarij iz paketa § 5.2:

| Vrijeme | Kadar | Natpis |
|---|---|---|
| 0:00–0:06 | run Country Bloom L8: plijen, prelazak staza, tijesno izbjegavanje | Run for seeds |
| 0:06–0:08,2 | kraj levela: Pip prolazi kapiju, „Time!", „Run Complete!" | — |
| 0:08,2–0:12,7 | Arena: sjemenke se sipaju, dvije djeteline → cvijet (×2), Nibbs se smrzne | Merge two of a kind |
| 0:12,7–0:14,7 | Arena: Auto Merge sam spoji par | — |
| 0:14,7–0:18,7 | Home polje: berba, coini lete u novčanik | Watch your meadow bloom |
| 0:18,7–0:23,2 | Frost Orchard, Lantern Meadow, Starfall Glade, Ember Fen | 8 meadows to explore |
| 0:23,2–0:26,2 | Endless Amber Canopy: „New best!" na 4:25 | Beat your best |
| 0:26,2–0:28,2 | završni kadar: hero Pip, „Merge Meadow", „No energy. No timers." | — |

Varijanta od 13,8 s ima iste kadrove, kraće: run 3 s, Arena 3,5 s, polje 2,5 s, livade 3,25 s i završni kadar 1,5 s. Nema kraja levela ni Endlessa.

- Pravila: prava igra od prve sekunde; igranje je ~93 % videa; nema prstiju (potezi su iz koda); nema riječi „Best/New" u natpisima.
- Zvuk: muzika iz igre (`game/assets/audio/music/country_bloom_run.ogg`) i efekti iz samog snimka. Nema tuđih traka. Play ionako pušta video bez zvuka.
- Upload: YouTube *Unlisted*, naslov i opis iz paketa § 5.4 (monetizacija isključena, ugrađivanje dozvoljeno, „not made for kids"), pa URL u Play Console → *Preview video*.

## Kako sve ponoviti

Treba: Godot 4.7 (console exe), ffmpeg na PATH-u, Python s Pillowom, Microsoft Edge (za render okvira, bez prozora).

```powershell
# 1. Snimanje (Godot van ekrana, bez zvuka, iz kopije savea; čeka >= 1 GB slobodnog RAM-a)
.\scripts\store-media\record.ps1
#    samo neki dijelovi u poseban AVI (montaža uzima najnoviji snimak svakog dijela):
.\scripts\store-media\record.ps1 -Parts "arena" -Name fix3

# 2. K3 okviri + završni kadar (Edge bez prozora → PNG bez alfe)
python scripts\store-media\build_k3.py
python scripts\store-media\build_k3.py --only 03_bloom,04_no_energy   # samo neki

# 3. Montaža: trailer ≤ 30 s i varijanta ~14 s (~15 min na laptopu)
python scripts\store-media\edit_video.py
python scripts\store-media\edit_video.py --list   # oznake rezova iz logova
```

- Dijelovi snimka (`store_video.gd`, `MM_SHOT`): `run`, `finish`, `arena`, `home`, `journal`, `meadows`, `endless`.
- `record.ps1` napravi `game/override.cfg` (viewport stretch → 1080×1920) samo dok snima i obriše ga i kad pukne. **Nikad ga ne commitati.**
- Rezovi (sekunde od oznake `REC … IN`) i natpisi su u tabeli `SHOTS` na vrhu `edit_video.py`.
