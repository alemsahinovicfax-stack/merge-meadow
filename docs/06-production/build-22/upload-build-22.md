---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, release, play, uputa]
povezano: [P09-release, play-uploads, plan-build-22a, upload-build-21]
ai_sažetak: "Uputa za vlasnika: upload builda 22 (1.0.3, code 22) na Google Play. AAB je prošao kapiju 2026-12-23 (RELEASE OK, 69,5 MB, SHA-256 u § 0). Prvo interni test pa produkcija; release notes za copy-paste (s Auto Mergeom); šta probati na telefonu za 16 izmjena i boost Auto Merge; šta javiti poslije."
---

# Upload builda 22 (1.0.3) — uputa

> Za vlasnika. Plan: [[P09-release]] · dnevnik: [[play-uploads]] · prošli put: [[upload-build-21]] · [[_index|← Produkcija]]

> **Stanje (2026-12-23):** AAB je napravljen i prošao kapiju (`RELEASE OK`). Odobrio si traku u runu (ciklus 2) i tražio da boost **Auto Merge** uđe u build 22. Oboje je u ovom AAB-u. Spremno za upload na interni test.
>
> **Poslije toga (isti dan):** tri runde izmjena poslije probe na laptopu, [[P11-journal-tutorial-sezone]], [[P12-automerge-tekst-tacke]] i [[P13-pip-automerge-reflektor]]. **AAB iz § 0 ih nema.** Novi AAB pravi tek novi `release-check` poslije tvog OK; tada se § 0 osvježi.

## 0. Šta je spremno

| | |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` |
| Verzija | **1.0.3**, version code **22**, paket `com.mergemeadow.game` (pročitano iz manifesta samog AAB-a) |
| Veličina | **69,5 MB** (72 860 611 bajtova) |
| SHA-256 | `18D92519EF12D3B787B3B3E0DA1D58C81992A93CE8BC491A9482CE378DB40008` |
| Napravljen | 2026-12-23 u 17:10, iz commita `e3c698b` (master) |
| Kapija | `RELEASE OK` (`scripts/release-check.ps1`, 32,6 min): GUT 213 / 213; svi smoke testovi (pali na kopiji tvog savea prolaze na čistom); 3 / 3 testa iz exportovanog paketa; data JSON 16 / 16; bez test fajlova i dev skripti; manifest: igra, Auto Backup |
| Sadržaj | 16 izmjena builda 22, boost **Auto Merge** (s 5 ispravki iz bug-hunta) i jedna sitna ispravka iz kapije: cvijet na Home polju se ispravi kad uključiš Reduce motion baš dok se „igra" ([[greske-katalog]] #99) |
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

## 4. Šta probati na telefonu (~25 min), po izmjenama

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

### Novi boost Auto Merge (spojen u build 22 2026-12-23)

Za probu treba barem nivo 1 (Home → polje sezone → Boosts). Što je viši nivo, to je kraći razmak između spojeva i brže se proba. Detalji: [[boost-auto-merge]], greške i testovi: [[boost-auto-merge-bugovi]].

| # | Gdje | Šta treba da vidiš |
|---|---|---|
| 17 | Home → polje sezone → **Boosts**, 4. kartica (ispod Twin Seeds) | **Auto Merge**, „Merges a matching pair for you", svijetlo tirkizna kartica. Nivo 1 košta 5 × prvi ★2 cvijet sezone + 100 coina; nivo 4 košta 5 × ★3 + 800 coina |
| 18 | Arena, Auto Merge nivo ≥ 1 | Svakih 8 / 6 / 4 / 2 s (nivo 1 / 2 / 3 / 4) jedan par istih sjemenki dobije mint prsten, uz mekan zvuk doleti jedna drugoj i spoji se. Mala značka je na Pipovom donjem desnom uglu. Auto spoj ne broji combo. Uz Reduce motion let ide ravno, bez rasta |
| 19 | Arena: **dva prsta** | Jedan prst drži djetelinu, drugi tratinčicu; čekaj 2–3 razmaka (na nivou 4 oko 6–8 s). Nijedan **novi** par tih grupa ne smije poletjeti |
| 20 | Arena: **tap na sjemenku u letu** dok prelazi preko druge | Ne uhvati se ništa, ni ona ni sjemenka ispod. Par doleti i spoji se (P12) |
| 21 | Arena: **drži sjemenku mirno** tik uz par koji slijeće | Sjemenka se ne pomakne ispod prsta |
| 22 | Arena: drži **zadnju sjemenku bez para** dok auto spoji zadnji par | „Field cleared" bljesne, a sjemenka u prstu ostaje velika |
| 22a | Arena, nivo 4: **spajaj brzo**, i istu vrstu koja upravo leti (P12) | Svaki par koji krene doleti i spoji se jednom. Nema prekida i ponavljanja animacije |
| 23 | Arena: nivo 4, **puno polje** (30 sjemenki) | Bez trzanja kad par sleti |
| 24 | Arena: igra **u pozadinu**, pa povratak poslije par minuta | Najviše jedan spoj odmah, bez rafala |
| 25 | Arena: **Nibbs** lovi dok boost radi | Nikad ne pojede sjemenku u letu |

### P11 i P12 (izmjene poslije probe na laptopu, 2026-12-23)

| # | Gdje | Šta treba da vidiš |
|---|---|---|
| 26 | Journal: tap na ★3 cvijet | Zvuk berbe i coini se rasprše u novčanik kao na Home polju |
| 27 | Novi save: vodič | Gdje vodič pokazuje jedno dugme / cvijet / tab, tap na njega završi korak, bez „Next" prije toga |
| 28 | Home: druga sezona, pa Camp i Arena | Camp i Arena pokazuju samo sjeme i cvijeće sezone koju igraš |
| 29 | Camp → Flowers: dugo ime (npr. Amber Magnolia) | Rep slova „g" se vidi cijeli, i na kartici i u Trade traci |
| 30 | Novi save: Basket | Lekcija „Choose seeds" se pojavi tek kad uhvatiš prvo sjeme te sezone |
| 31 | Donji meni: poklon / boost / vrjednije sjeme / cvijeće za berbu | Tab **Home** ima crvenu tačku koja diše i svjetluca. Ugasi se kad to riješiš. Journal brojač ★3 nagrada isto svjetluca |

### P13 (izmjene poslije probe na laptopu, 2026-12-24)

| # | Gdje | Šta treba da vidiš |
|---|---|---|
| 32 | Run: traka napretka lijevo, u svakom skinu (Classic, Blossom, Sky, Sir Pip) | Pip je isti kao na Homeu, u skinu koji nosiš; skače s kamena na kamen |
| 33 | Garderoba: pilula „ko trči" | Glava Pipa u skinu koji nosiš (Sir Pip s kacigom) |
| 34 | Arena, Auto Merge nivo 4: uhvati sjemenku čim dobije mint prsten | Ostane ti u prstu i ne pomakne se. Spoji se neki drugi par; ako drugog nema, Auto Merge čeka |
| 35 | Novi save (obriši podatke igre; na laptopu: dev dio Settingsa → Reset tutorial): lekcije vodiča | Reflektor oko onoga na šta vodič pokazuje ima zaobljene uglove i mekan sjaj; oko Pipa u runu i Nibbsa je krug |
| 36 | Home polje: tap na ubran cvijet („Blooms after …"), pa odmah drugi tab u donjem meniju | Oblačić nestane čim Home krene da klizi; ne pojavi se nad Campom, Shopom ni Journalom |

## 5. Produkcija (kad je proba u redu)

1. Play Console → **Internal testing** → release **22 (1.0.3)** → **Promote release → Production**.
2. Release notes se prenesu sami. Provjeri ih, pa **Next**.
3. **Rollout**: 100 %.
4. **Save**, pa **Publishing overview → Send changes for review**, ako to dugme postoji.
5. Googleov pregled traje od par sati do ~7 dana.

Simboli za rušenja (po želji): isti zip kao za 20 i 21 (Godot 4.7-stable), koraci u [[upload-build-21]] § 6. Upload ih za verziju **22**.

## 6. Release notes (copy-paste, engleski, 494 znaka)

```
What's new in 1.0.3:
• New Auto Merge boost: matching Arena seeds merge on their own.
• A new run screen: Pip hops stone to stone as a flower grows to bloom.
• Tap a 3-star flower in the Journal to collect bonus coins.
• New Tap to move option (Settings > Gameplay) and a calmer two-lane swipe.
• Sound controls in the pause menu.
• Clearer red dots, plus one on the Basket when a better seed is waiting.
• Sell all shows the coins you get, and Revive keeps the track ahead.
• Many small fixes.
```


## 7. Poslije uploada javi

- „Build 22 uploadan na interni test“, i datum. Agent tada upiše red za code 22 u tablicu [[play-uploads]]. Ranije ne smije, jer kapija čita zadnji code iz tablice.
- Šta si našao na telefonu (§ 4).
- Kad pošalješ u produkciju, i kad Google odobri.
