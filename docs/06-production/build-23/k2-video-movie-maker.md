---
type: tehnicko
status: draft
milestone: M8
tags: [store, video, k2, movie-maker, ffmpeg, build-23]
povezano: [featuring-store-paket, plan-build-22, store-screenshots, dev-workflow]
ai_sažetak: "Tačni koraci za K2 store video: Godot Movie Maker van ekrana i bez zvuka, po jedan kadar u svakom pokretanju dev skripte store_video.gd, iz kopije savea, pa ffmpeg rez, natpisi, muzika i izvoz MP4 1080×1920 ≤ 30 s."
---

# K2 — video za store preko Godot Movie Makera

[[06-production/_index|← Produkcija]] · scenarij i Googleova pravila: [[06-production/build-23/featuring-store-paket|featuring-store-paket]] § 5

Napisano 2026-12-25. **Probni snimak nije napravljen:** radilo je 5 Godot procesa (dozvoljena su najviše 2), slobodnog RAM-a je bilo ~1,3 GB, a ova grana nema `game/.godot/imported`, pa bi prvo trebao pun import. Koraci ispod su zato provjereni samo čitanjem koda i dokumentacije, ne pokretanjem. Prvi korak sesije koja snima (§ 4, korak 0) je proba od 2 sekunde koja provjeri rezoluciju.

---

## 1. Kako Movie Maker radi (bitno za nas)

- `--write-movie <fajl>.avi` snima svaki nacrtani frejm u fajl. Snima offline: igra ne ide u realnom vremenu nego frejm po frejm, pa je video savršeno ravan i na sporom laptopu.
- `--fixed-fps 30`: svaki frejm je tačno 1/30 s vremena igre. Snimanje 5 s videa traje koliko god treba (na ovom laptopu vjerovatno 10–30 s).
- AVI je MJPEG + PCM zvuk. OGV radi samo iz editora, pa ga ne koristimo.
- **Zvuk se snima u fajl, a iz zvučnika se ne čuje.** U Movie Maker modu Godot sam koristi Dummy audio drajver. `--audio-driver Dummy` dodajemo svejedno, po pravilu tihog rada.
- **Rezolucija videa:**
  - kod `stretch/mode="canvas_items"` (naš projekat) video je velik kao **prozor**. Prozor je 540×960, a ekran laptopa je niži od 1920 px;
  - kod `stretch/mode="viewport"` video je velik kao **viewport**: 1080×1920, bez obzira na prozor.

  Zato za snimanje privremeno prebacujemo na `viewport` (§ 3).
- Snimak se završi kad se igra ugasi kroz `get_tree().quit()` (ili `--quit-after N` frejmova). **Ne gasiti Ctrl+C ni Stop-Process:** AVI ostane bez zaglavlja i ne da se otvoriti.
- Movie Maker snima **glavni prozor**, ne SubViewport. `store_capture.gd` crta u SubViewport, pa nova skripta scenu stavlja direktno u `get_root()`.

## 2. Šta treba napraviti u kodu: `game/scripts/dev/store_video.gd`

Dev skripta (`extends SceneTree`) po uzoru na `store_capture.gd`. U AAB ne ulazi: dev skripte su isključene od 10f. U jednom pokretanju snima **jedan kadar**, a koji, kaže varijabla okoline `MM_SHOT`.

**Zajedničko za sve kadrove** (preuzeti iz `store_capture.gd`):
- `CampSmokeUtil.backup_save()` na početku i `restore_save()` na kraju. To je druga zaštita: prva je kopija APPDATA iz § 4;
- `_rich_state()`, uz `reduce_motion = false` (kod vlasnika je Reduce motion uključen);
- `_start_run(season, level)` + isključen signal `hit_obstacle`, pa je Pip neranjiv;
- `_fast_to(run, sec)` za preskakanje do akcije (`Engine.time_scale = 6`). Taj ubrzani dio se snimi, a ffmpeg ga izreže;
- `_stage_pickups()` za plijen ispred Pipa.

**Novo:**
- Scena ide u `get_root()`, ne u SubViewport.
- **Oznaka početka:** kad počne pravi kadar (`time_scale` vraćen na 1), skripta ispiše `REC_IN=<sekunde>` = `Engine.get_frames_drawn() / 30.0`. To je tačan `-ss` za ffmpeg. Na kraju ispiše `REC_OUT=<sekunde>` i pozove `quit(0)`.
- **Pomjeranje Pipa:** `player._step(-1)` / `player._step(1)` u zadanim trenucima. To je isti korak koji pravi swipe (`player.gd:194`), bez prsta na slici.
- **Potez u Areni:** `chip._begin_drag(chip.size * 0.5)`, pa pomjeranje `global_position` kroz Tween ~0,35 s do para, pa `chip._end_drag()` (`arena_seed_chip.gd:360` i `:369`).
- **Muzika ugašena u snimku:** `AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)`. Efekti (bus `SFX`) ostaju. Muzika ide kao jedna traka u montaži, da se ne siječe na svakom rezu.

**Kadrovi** (scenarij u paketu § 5.2; u zagradi je dužina koja ostane u videu):

| `MM_SHOT` | Šta skripta radi | Kadar |
|---|---|---|
| `k01` | Country Bloom L8, `_fast_to(16)`. Pa: plijen (6 coina u Pipovoj stazi, 3 sjemenke u ostalim), grm s nagradom u susjednoj stazi, `_step` u 0,6 s, 1,8 s i 2,9 s. Snima 4,5 s | Run for seeds (4 s) |
| `k02` | Isti run. Balvan u Pipovoj stazi ~500 px ispred, `_step` kad je ~120 px ispred. Snima 2,5 s | tijesno izbjegavanje (2 s) |
| `k03` | Run L8, `_fast_to(dužina levela − 1,5)`: kraj levela, Pip skoči do cvijeta, cvijet procvjeta. Snima do kraja animacije | kraj levela (1,5 s) |
| `k04` | Hub → Arena (`_hub(MetaHubPages.ARENA)`), `_on_bag_clicked()`, pa 2 poteza (tier 1 → 2, pa tier 2 → 3); combo dolazi sam. Snima 5 s | Merge two of a kind (4,5 s) |
| `k05` | Arena s Auto Merge boostom na nivou ≥ 1 (polje u GameStateu iza `get_auto_merge_level()`) i kratkim intervalom: par s mint prstenom sam doleti i spoji se. Snima 2,5 s | Auto Merge (2 s) |
| `k06` | Hub → Home, `open_season_field("country_bloom")`, svih 13 mjesta zrelo (`crystal_stash_domain.grown`), pa 3 berbe (`_on_harvest_piece`). Coini lete u novčanik. Snima 4,5 s | Watch your meadow bloom (4 s) |
| `k07a`–`k07d` | Po jedan run od 1,5 s: Frost Orchard L14, Lantern Meadow L10, Starfall Glade L12. **Ember Fen tek kad je otključan u kodu** (`UNRELEASED_SEASON_ID` uklonjen u buildu 23) | montaža sezona (4–5,5 s) |
| `k08` | Endless Amber Canopy, rekord 4:25 (`endless_best = 265`), `elapsed = 262`, prijeđe rekord → „New best!". Snima 3,5 s | Beat your best (3 s) |
| — | Završni kadar nije iz igre: PNG 1080×1920 (hero Pip + natpis „Merge Meadow" + „No energy. No timers."), napravljen u § 5 | završni kadar (2 s) |

Pravila iz § 5.1 paketa: prava igra u prvih 10 s ✔ (od prve sekunde), ≥ 80 % igranja ✔ (~93 %), bez prstiju na ekranu ✔ (potezi su iz koda).

## 3. Privremeni prekidač za rezoluciju

Fajl `game/override.cfg` (Godot ga čita uz `project.godot`, pa nije potrebna izmjena projekta):

```ini
[display]

window/stretch/mode="viewport"
```

- Napraviti ga neposredno prije snimanja i **obrisati odmah poslije**. Nikad ga ne commitati i nikad ne pokretati `release-check.ps1` dok postoji. Poslije snimanja `git status` ne smije pokazati `game/override.cfg`.
- Ako proba iz § 4, koraka 0, ipak da 540×960: rezerva je `window/stretch/mode.movie="viewport"` u `project.godot`. To je override koji važi samo u Movie Maker modu (oznaka `movie`). Prije oslanjanja na njega proći istu probu.

## 4. Komande (PowerShell, iz roota grane)

**Uslovi prije svakog pokretanja:** najviše 2 Godot procesa i više od 800 MB slobodnog RAM-a:

```powershell
(Get-Process | Where-Object { $_.ProcessName -like 'Godot*' -and $_.ProcessName -notlike '*console*' }).Count
[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)
```

**Ne koristiti `godot-run.ps1` ni `godot-open.ps1`:** oni gase sve druge Godot procese (`Stop-GodotProcess`), pa bi srušili tuđe sesije. Exe se zove direktno, uz `--rendering-driver opengl3`. Uzima se **console** varijanta: GUI exe na Windowsu gubi ispis, pa se `REC_IN` ne bi vidio. Putanju daje `godot-lib.ps1`, koji samo definiše funkcije:

```powershell
. .\scripts\godot-lib.ps1
$godot = Get-GodotConsoleExecutable
```

**Priprema (jednom po grani):**

```powershell
# a) AdMob binarni fajlovi iz glavnog checkouta (inače import visi na downloadu)
Copy-Item -Recurse -Force "C:\Users\Alem\Desktop\Mobilna igra\game\addons\admob\android\bin" "game\addons\admob\android\"
Copy-Item -Recurse -Force "C:\Users\Alem\Desktop\Mobilna igra\game\addons\admob\ios\bin" "game\addons\admob\ios\"

# b) import (headless, bez prozora i zvuka)
& $godot --headless --audio-driver Dummy --rendering-driver opengl3 --path game --import

# c) vrati ~120 .import fajlova koje import prepiše samo zbog krajeva redova
git diff --name-only -- '*.import' | ForEach-Object { git checkout -- $_ }

# d) kopija savea: pravi save vlasnika ostaje netaknut
$appdata = "$env:TEMP\mm_video_appdata"
New-Item -ItemType Directory -Force "$appdata\Godot\app_userdata" | Out-Null
Copy-Item -Recurse -Force "$env:APPDATA\Godot\app_userdata\Merge Meadow" "$appdata\Godot\app_userdata\"
New-Item -ItemType Directory -Force "C:\Temp\mm_video" | Out-Null
```

**Korak 0: proba rezolucije (2 s, prije svega ostalog):**

```powershell
Set-Content -Encoding ascii game\override.cfg "[display]`r`n`r`nwindow/stretch/mode=`"viewport`""
$env:APPDATA = "$env:TEMP\mm_video_appdata"
& $godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --path game --write-movie "C:\Temp\mm_video\probe.avi" --fixed-fps 30 --quit-after 60
ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate -of csv=p=0 "C:\Temp\mm_video\probe.avi"
```

Očekuje se `1080,1920,30/1`. Ako je `540,960`, override nije uhvatio: probati rezervu iz § 3, pa tek onda dalje.

**Jedan kadar:**

```powershell
$env:APPDATA = "$env:TEMP\mm_video_appdata"
$env:MM_SHOT = "k01"
& $godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --path game --write-movie "C:\Temp\mm_video\k01.avi" --fixed-fps 30 -s res://scripts/dev/store_video.gd | Tee-Object "C:\Temp\mm_video\k01.log"
Select-String -Path "C:\Temp\mm_video\k01.log" -Pattern "REC_IN|REC_OUT"
```

Ponoviti za `k02` … `k08`. Kadrovi idu jedan po jedan, nikad dva Godota odjednom.

**Na kraju:** obrisati `game\override.cfg`, pa provjeriti `git status` (samo `store_video.gd` i eventualno njegov `.uid` smiju biti novi).

## 5. Montaža (ffmpeg, već na PATH-u)

Radni folder `C:\Temp\mm_video`. Sve se izvozi istim parametrima, pa spajanje ne treba ponovno kodiranje.

**a) Rez i kodiranje svakog kadra** (`-ss` = `REC_IN` iz loga, `-t` = dužina iz tabele § 2):

```powershell
ffmpeg -y -ss 1.73 -i k01.avi -t 4 -vf "fps=30,format=yuv420p" -c:v libx264 -preset slow -crf 18 -an k01.mp4
```

Zvuk ovdje odbacujemo (`-an`): efekti se uzimaju jednim prolazom u koraku e.

**b) Pločice s natpisom.** Providni PNG 1080×1920 za svaki natpis: tamna pilula (#2D3436) i tekst warm white (#FFF8F0), font Nunito ExtraBold ~76 px, centrirano u gornjoj trećini (y ≈ 300). Pravi ih mala Python skripta s PIL-om i fontom `marketing/store/design/source/fonts/Nunito-Variable.ttf`. Natpisi: *Run for seeds* · *Merge two of a kind* · *Watch your meadow bloom* · *8 meadows to explore* (do Ember Fena: *7 meadows*) · *Beat your best*.

**c) Natpis preko kadra** (vidljiv ≥ 1,5 s, ulazi i izlazi fadeom od 0,2 s):

```powershell
ffmpeg -y -i k01.mp4 -loop 1 -t 4 -i plate_run.png -filter_complex "[1:v]format=rgba,fade=t=in:st=0.2:d=0.2:alpha=1,fade=t=out:st=3.6:d=0.2:alpha=1[p];[0:v][p]overlay=0:0:shortest=1,format=yuv420p" -c:v libx264 -preset slow -crf 18 k01_t.mp4
```

**d) Završni kadar (2 s) iz PNG-a:**

```powershell
ffmpeg -y -loop 1 -t 2 -i endcard.png -vf "fps=30,format=yuv420p,fade=t=in:st=0:d=0.3" -c:v libx264 -preset slow -crf 18 k09.mp4
```

**e) Spajanje i zvuk.** `list.txt` s redovima `file 'k01_t.mp4'` … `file 'k09.mp4'` redom iz scenarija:

```powershell
ffmpeg -y -f concat -safe 0 -i list.txt -c copy trailer_video.mp4
ffmpeg -y -i trailer_video.mp4 -i "game\assets\audio\music\country_bloom_run.ogg" -filter_complex "[1:a]atrim=0:27,asetpts=N/SR/TB,afade=t=in:st=0:d=0.3,afade=t=out:st=25.5:d=1.5[a]" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 160k -ar 48000 -shortest -movflags +faststart merge_meadow_trailer_1080x1920.mp4
```

Efekti iz igre (coini, merge) su po želji: iz svakog `kNN.avi` izvući isti isječak zvuka (`-ss` i `-t` kao u koraku a, `-vn -c:a pcm_s16le`), spojiti ih concatom u `sfx.wav` i umiksati ispod muzike s `amix=inputs=2:normalize=0`, muzika na ~0,8, efekti na ~0,6. Play ionako pušta video bez zvuka, a zvuk se čuje tek na YouTubeu.

**f) Provjera:**

```powershell
ffprobe -v error -show_entries format=duration:stream=width,height,codec_name -of default=nw=1 merge_meadow_trailer_1080x1920.mp4
```

Mora biti ≤ 30 s, 1080×1920, h264 + aac.

**Varijanta 15 s** (Shorts / TikTok): kadrovi k01, k04, k06, k07 i k09; isti koraci, kraći `list.txt`.

**Pejzaž 1920×1080 za Major update karticu** (samo Ember Fen, kad postoji). Portret ide u sredinu, a strane popunjava ista slika, uvećana i zamućena. Bez crnih traka:

```powershell
ffmpeg -y -i ember.mp4 -filter_complex "[0:v]scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,gblur=sigma=30[bg];[0:v]scale=-2:1080[fg];[bg][fg]overlay=(W-w)/2:0,format=yuv420p" -c:v libx264 -crf 18 -c:a copy ember_landscape.mp4
```

Paket § 5.2 predlaže Ember Fen pozadinu iz igre umjesto zamućenja. To je ljepše, ali traži poseban kadar pozadine, pa neka odluči onaj ko snima.

## 6. Šta poslije (vlasnik)

1. Pregledaj `merge_meadow_trailer_1080x1920.mp4`.
2. Upload na YouTube kao *Unlisted*: naslov, opis i postavke su u paketu § 5.4 (monetizacija isključena, ugrađivanje dozvoljeno, bez dobnog ograničenja).
3. Play Console → Main store listing → *Preview video* → YouTube URL.

## 7. Procjena vremena i rizici

- Kod (`store_video.gd`): ~2–3 h za agenta. Najviše vremena traže Arena potezi i berba na polju, jer su vezani za animacije.
- Snimanje: ~10 pokretanja × 1–2 min. Montaža: ~30 min.
- **Rizik:** override rezolucije. Proba iz koraka 0 ga hvata za 2 s.
- **Rizik:** MJPEG kvalitet. Ako je slika mutna, u `override.cfg` dodati sekciju `[editor]` s `movie_writer/mjpeg_quality=0.95`.
- **Rizik:** prvi frejmovi pokazuju učitavanje i ubrzani dio. Režu se preko `REC_IN`.
- Ember Fen kadrovi čekaju build 23, a do tada video ima „7 meadows".
