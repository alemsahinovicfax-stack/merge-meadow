---
type: dizajn
status: aktivan
milestone: M8
tags: [dizajn, store, ikona, 3d, branding, izvjestaj]
povezano:
  - store-assets-izvjestaj
  - store-listing-en
  - aso-google-play
  - play-uploads
  - CHECKPOINT
ai_sažetak: "Nova 3D ikona (2026-12-11, zahtjev vlasnika): Pip s kristalnim božurom, GPU render iz koda (scripts/art/pip_icon_3d.py + .glsl), zlatni sat pozadina, krupni kadar lica; Play 512, adaptivni slojevi, mono i splash u igri; Play ikonu vlasnik mijenja u listingu, launcher ikona ide s buildom 21."
---

# Nova 3D ikona — izvještaj

> Roditelj: [[../_index|04-experience]] · prethodna ikona: [[store-assets-izvjestaj]] · Play tekst: [[../../06-production/store-listing-en|store-listing-en]] · ASO: [[../../06-production/aso-google-play|aso-google-play]]

## Ukratko

Vlasnik je 2026-12-11 tražio bolju ikonu: 3D zec koji drži cvijet i liči na Pipa, privlačna, lijepa i topla. Ikona je **renderovana iz koda na grafičkoj kartici**, bez AI generatora slika i bez preuzetih modela, pa je cijeli lik naš i može se mijenjati.

![[../../../marketing/store/design/review/icon3d_review.png]]

## Šta je na ikoni

- **Pip u 3D:** metvica `#A8E6CF` (u renderu malo zasićenija, da se vidi na malim veličinama), roze unutrašnjost ušiju, desno uho savijeno naprijed, čuperak na glavi, velike tamne oči s iskrom-zvijezdom i dvije tačkice, roze nos, otvorena usta s jezikom, rumeni obrazi, obrve. Unutrašnjost ušiju svijetli kad je svjetlo iza.
- **Kristalni božur:** četiri sloja fasetiranih latica, svijetle vani, tamnoroze u srcu, sa svijetlim rubovima faceta i odsjajem. Pip ga drži šapom za stabljiku, a uz cvijet je list.
- **Pozadina „zlatni sat":** topla narandžasto-koralna, sa zlatnim sjajem iza uha i cvijeta, mekim krugovima svjetla i tri iskrice. Meka sjena iza Pipa ga odvaja od pozadine.
- **Kadar:** krupni plan lica. Na 48–96 px lice i cvijet se čitaju bolje nego u cijelom liku (probane su obje varijante, plus ružina i medna pozadina).

## Fajlovi

| Šta | Gdje |
|---|---|
| Renderer (Python + moderngl, skriveni OpenGL kontekst, bez prozora) | `scripts/art/pip_icon_3d.py` |
| 3D scena (shader: oblici, materijali, svjetla, pozadina) | `scripts/art/pip_icon_3d.glsl` |
| Master fajlovi (1024, 512, adaptivni fg / bg 432, mono 432, značka 1024) | `marketing/store/design/source/icon3d/` |
| Play ikona za upload | `marketing/store/app-icon-512.png` |
| Ikone u igri (launcher, adaptivne, mono, splash) | `game/assets/branding/` (pravi ih `game/scripts/dev/make_app_icons.gd` iz `icon3d/`) |
| Oštar Android splash (xxxhdpi, 1152 px) | `game/android_res/drawable-xxxhdpi/splash_icon.png` (isti skript; `android-export.ps1` ga kopira u Gradle template) |
| Pregled stara / nova | `marketing/store/design/review/icon3d_review.png` · stara ikona: `review/app-icon-512_2d_cd.png` |
| Provjera veličina | `scripts/art/icon_compare_sheet.py`, `scripts/art/icon_review_sheet.py` |

## Ekran pri pokretanju (2026-12-17)

Na buildu 20 vlasnik je vidio dva ekrana: ~1 s taman Androidov ekran s odrezanim starim Pipom, pa svijetli Godotov ekran sa značkom. Od builda 21 je **jedan ekran**: krem pozadina i okrugla 3D značka (zlatna pozadina + Pip s cvijetom, bijeli prsten), koja stoji dok se igra ne učita. Isto je i na starim Androidima (≤ 11) u tamnom modu. Uzrok i rješenje: [[../../05-technical/godot/greske-katalog|greske-katalog]] #90.

- Značka: `icon3d/icon_badge_1024.png` (`pip_icon_3d.py badge --samples 48`, ~75 s) → `make_app_icons.gd` pravi `splash_android_432.png` (Godot export opcija `splash_screen/icon`), `android_res/drawable-xxxhdpi/splash_icon.png` (oštra) i `splash_pip.png` (Godot boot splash, samo desktop).
- Veličina: Android ikona splasha je 288 dp, a vidi se krug od 192 dp. Značka je 184 dp, oko 47 % širine telefona.

Stari 2D master (Claude Design round 3) ostaje u `marketing/store/design/source/icon/`. **Povratak na staru ikonu:** u `make_app_icons.gd` vrati `SRC_DIR` na `source/icon` i pokreni ga ponovo.

## Kako ponovo renderovati

```powershell
python -m pip install --user numpy pillow moderngl
python scripts/art/pip_icon_3d.py preview --size 512 --samples 6 --zoom 0.86 --shift -0.02 -0.16 --out probe.png
python scripts/art/pip_icon_3d.py icons --samples 48      # i značka za splash
& "$env:USERPROFILE\Desktop\Godot_v4.7-stable_win64.exe" --headless --rendering-driver opengl3 --path game --script res://scripts/dev/make_app_icons.gd
.\scripts\godot-import.ps1
```

Pun set traje oko 3 minute na laptopu (AMD Radeon). Pozadina: `--variant 0` zlatni sat (izabrano), `1` ruža, `2` med.

## Provjereno

- Sve ikone se učitavaju u Godotu (headless): 512, 192, adaptivne 432 ×3, splash 560.
- Play zahtjev: 512×512, 32-bit PNG, ~190 KB (limit 1 MB), puna slika bez zaobljenja (Play sam zaobli uglove).
- Adaptivna ikona: lice i cvijet su u sigurnoj zoni (krug 66 dp), a krug i zaobljeni kvadrat daju isti kadar kao Play ikona. Jednobojna ikona za Android teme je silueta zeca s licem, bez cvijeta (cvijet bi bio nazubljena mrlja).
- **Nije provjereno na telefonu**, jer launcher ikona ulazi tek u sljedeći build.

## Šta treba uraditi vlasnik

1. **Play ikona:** Play Console → Povećajte broj korisnika → Prisutnost u trgovini → Glavni unos u trgovini → Grafika → Ikona aplikacije → upload `marketing/store/app-icon-512.png` → Spremi (urađeno 2026-12-11). **Na pregled je slati tek kad je build 20 objavljen**, zajedno s novim tekstom (paket B): Google kaže da novo slanje dok traje pregled gura aplikaciju na kraj reda.
2. **Ikona na telefonu i splash** dolaze s **buildom 21** (prvo ažuriranje poslije objave). Build 20 koji je na pregledu ima staru ikonu; ne mijenjamo ga, da se pregled ne pokreće ispočetka.
3. Kad bude dovoljno posjeta (~100 dnevno), stara i nova ikona se mogu uporediti A/B testom u Play Consoleu („Eksperimenti s unosom u trgovini"; vidi [[../../06-production/aso-google-play|aso-google-play]] D5).
