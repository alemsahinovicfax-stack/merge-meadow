---
type: produkcija
status: aktivan
milestone: M8
tags: [build-21, release, play, uputa, admob]
povezano: [P13-release, play-uploads, plan-build-21, admob-setup]
ai_sažetak: "Uputa za vlasnika: upload builda 21 (1.0.2) na Google Play korak po korak — gdje je AAB, prvo interni test pa produkcija, release notes za copy-paste, telefon kao AdMob testni uređaj, šta probati na telefonu, simboli za rušenja i šta javiti poslije."
---

# Upload builda 21 (1.0.2) — uputa

> Za vlasnika. Plan: [[P13-release]] · dnevnik: [[play-uploads]] · [[_index|← Produkcija]]

## 0. Šta je spremno

| | |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` |
| Verzija | **1.0.2**, version code **21** |
| Veličina | 69,4 MB (napravljen 2026-12-22 u 17:08) |
| Kapija | `RELEASE OK` (`scripts/release-check.ps1`, 2026-12-22): svi testovi, testovi iz paketa, sadržaj AAB-a |
| Reklame | `ADS OK` na emulatoru (`scripts/ads-emulator-check.ps1`, finalni build 2026-12-22): Rewarded `…/7206790065` i Interstitial `…/7733403673` HTTP 200 s reklamom |

Ne uploadaj nijedan drugi `.aab` iz tog foldera. Na primjer, `merge_meadow_UNCHECKED.aab` nije prošao testove.

## 1. Preporuka: prvo interni test, pa produkcija

**Prvo interni test, pa isti build pošalješ u produkciju jednim klikom („Promote release“).**

Zašto:
- Build 21 mijenja puno toga na telefonu: novi Camp, tutorijal od Levela 1, lakša druga staza, nastavak poslije Revive i popravku reklama.
- Interni test stigne na tvoj telefon za par minuta. Ako nešto ne valja, popravimo i pošaljemo build 22, a nijedan igrač to ne vidi.
- Produkcija ide na Googleov pregled. Prošli put je to trajalo oko 6 dana. Greška u produkciji pogodi sve igrače.
- U produkciju ide **isti** AAB, bez novog uploada.

## 2. Telefon kao AdMob testni uređaj (5 min, prije probe)

Bez ovoga Play verzija na tvom telefonu ne pokazuje reklame dok je ne objaviš. S ovim pokazuje Googleovu probnu reklamu s natpisom **„Test Ad“**. Nju smiješ gledati i kliknuti bez kršenja pravila.

1. Na telefonu nađi **ID oglašavanja**: *Postavke → Google → Sve usluge → Oglasi*. Na nekim telefonima je *Postavke → Privatnost → Oglasi*. Na dnu piše dugačak ID (slova i brojevi s crticama). Kopiraj ga.
   - Ako piše da je ID izbrisan, dodirni *Nabavi novi ID oglašavanja*.
2. Na kompjuteru otvori **admob.google.com** s nalogom na kojem je igra. To je drugi Google nalog, izdavač `pub-5130939300662754`.
3. Lijevo: **Settings (Postavke)** → kartica **Test devices** → **Add test device**.
4. Upiši ovo:
   - **Device name:** npr. `Alem telefon`
   - **Platform:** Android
   - **Advertising ID:** ID s telefona
   - **Gesture:** po želji, npr. *Shake* (otvara Ad Inspector, ne treba ti)
5. **Save**. Google kaže da može potrajati do ~15 min dok počne važiti.

Ako radije hoćeš da ovo uradim ja: pošalji mi ID oglašavanja s telefona. Upisujem ga u AdMob u pregledaču, na nalogu `authuser=1`, tek kad mi potvrdiš.

## 3. Upload na interni test (Play Console)

1. **play.google.com/console** → **Merge Meadow**.
2. Lijevo: **Test and release → Testing → Internal testing**.
3. **Create new release**.
4. Pod *App bundles* prevuci `merge_meadow.aab`, ili **Upload** pa izaberi fajl. Sačekaj da piše **21 (1.0.2)**.
5. **Release name** ostavi kako jeste (`21 (1.0.2)`).
6. **Release notes**: zalijepi tekst iz § 7.
7. **Next**. Dva žuta upozorenja su očekivana i ne blokiraju:
   - nema datoteke za demaskiranje (Godot je ne koristi);
   - nema simbola za nativni kod (§ 6, možeš ih dodati poslije).
8. **Save and publish**, ili **Start rollout to Internal testing**, kako dugme piše.
9. Na telefonu: Play Store → Merge Meadow → **Update**. Ako update ne stiže:
   - otvori link za testere: *Internal testing → Testers → Copy link*;
   - na telefonu, s istim Google nalogom, potvrdi „Become a tester“.

## 4. Šta probati na telefonu (~15 min)

**Staze (P9).** Brzo povuci prstom ~3 cm lijevo ili desno, kao u igri.
- Kratak brz potez treba dati **jednu** stazu.
- Potez od ~3 cm koji traje malo duže (prst ostane dole dok Pip sleti) sada daje **dvije** staze. Tako je zamišljeno; provjeri da se to ne dešava slučajno.
- Ako smeta, javi: to je jedna konstanta.

**Revive (P9b).**
- U **levelu** padni, pa pogledaj Revive reklamu. Pip ustane, odbrojava 3-2-1, pa staza ubrzava oko 2,5 s.
  - Je li odbrojavanje jasno?
  - Je li ubrzanje ugodno, ni presporo ni naglo?
  - Ima li prepreka odmah poslije nastavka?
- Isto probaj u **Endlessu**.
- **Zaključaj ekran usred runa** i usred odbrojavanja. Kad otključaš, igra treba stajati na pauzi. Spuštena traka s obavještenjima ne smije pauzirati.

**Reklame** (poslije § 2). Revive i dupli plijen treba da pokažu „Test Ad“. Interstitial između runova se pojavljuje rjeđe. Ako ne dođe nijedna reklama, javi.

**Novi Camp.**
- **Flowers** ima dvije sekcije: gore *Recommended to sell*, dole *Not recommended to sell*.
- Tap na donji čip, dok iste vrste ima i gore, prebaci izbor gore.
- **Sell all extra**: pojavi se potvrda; poslije prodaje rezerva i sjeme ostaju.
- Crvena tačka i breskvasto svjetlucanje na tabu Flowers pojave se kad dođe **novo** cvijeće za prodaju. Tačka je i na Campu u donjem meniju, vidi se i s Home ekrana.
- Kad otvoriš Flowers, obje tačke se gase.
- Nova lekcija o sekcijama se pokaže prvi put kad otvoriš Flowers.

**Tutorijal od Levela 1.** Tvoj save je prošao tutorijal, pa ga na svom nalogu ne vidiš. Dva načina da ga vidiš:
- **Bolje:** drugi telefon ili drugi Google nalog dodaš kao testera (*Internal testing → Testers*) i instaliraš igru tamo.
- **Brisanje podataka igre** (*Postavke → Aplikacije → Merge Meadow → Pohrana → Obriši podatke*) **briše tvoj napredak i ne može se vratiti**. Ne preporučujem na glavnom telefonu.

**Ostalo, usput:**
- nova ikona;
- jedan krem ekran pri pokretanju;
- na kraju runa „Next level“;
- Mochi u Ormaru (dugme *Looks*);
- Pip na polju reaguje na tap.

## 5. Produkcija (kad je proba u redu)

1. Play Console → **Internal testing** → release **21 (1.0.2)** → **Promote release → Production**.
2. Release notes se prenesu sami. Provjeri ih, pa **Next**.
3. **Rollout**: 100 % (igrača je malo, a postepeno puštanje samo odgađa popravke).
4. **Save**, pa **Publishing overview → Send changes for review**, ako to dugme postoji.
5. Čekaj Googleov pregled: od par sati do ~7 dana.

## 6. Simboli za rušenja (po želji, ~10 min)

Simbole ne pravi naša skripta; daje ih Godot. Isti fajl vrijedi za build **20 i 21**.

1. Skini **`Godot_native_debug_symbols.4.7.stable.template_release.android.zip`** (~780 MB) sa https://github.com/godotengine/godot/releases/tag/4.7-stable u folder *Downloads*.
2. U PowerShellu, u folderu `C:\Users\Alem\Desktop\Mobilna igra`:

```powershell
.\scripts\symbols-trim.ps1 -Zip "$env:USERPROFILE\Downloads\Godot_native_debug_symbols.4.7.stable.template_release.android.zip"
```

3. Rezultat je `game\export\android\native_debug_symbols_4.7_arm.zip`.
4. Play Console → **App bundle explorer** → verzija **21** → **Downloads** → **Native debug symbols** → **Upload**. Ponovi za verziju **20**.

Ako hoćeš da to uradim ja, napiši „skini simbole“. Preuzimanje fajla od 780 MB radim samo uz tvoj pristanak.

## 7. Release notes (copy-paste, engleski, 459 znakova)

```
What's new in 1.0.2:
• Camp shows which flowers are extra and safe to sell, and which ones you need for Boosts and the next season. Sell all extra in one tap.
• A red dot tells you when new flowers are ready to sell.
• Moving across two lanes takes a shorter swipe.
• After a Revive you get a short countdown to get ready.
• Faster harvesting, a new app icon, a clearer start on Level 1, and Mochi is back in the Wardrobe.
• Safer saving and many small fixes.
```

## 8. Poslije uploada javi

- „Build 21 uploadan na interni test“, i datum. Agent tada premjesti red za code 21 u tablicu [[play-uploads]]. Ranije ne smije, jer kapija čita zadnji code iz tablice.
- Šta si našao na telefonu (§ 4). Lista onoga što radi vlasnik je i u [[plan-build-21]] § Kad treba vlasnik.
- Kad pošalješ u produkciju, i kad Google odobri.
