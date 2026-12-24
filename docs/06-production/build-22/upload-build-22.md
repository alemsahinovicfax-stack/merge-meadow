---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, release, play, uputa]
povezano: [P09-release, play-uploads, plan-build-22a, upload-build-21]
ai_sažetak: "Uputa za vlasnika: upload builda 22 (1.0.3, code 22) na Google Play. AAB je prošao kapiju 2026-12-24 (RELEASE OK, 69,4 MB, SHA-256 u § 0, commit 0be6f26, sadrži P11–P14). Prvo interni test pa produkcija; release notes za copy-paste (470 znakova); šta probati na telefonu za 16 izmjena, boost Auto Merge i P11–P14; šta javiti poslije."
---

# Upload builda 22 (1.0.3) — uputa

> Za vlasnika. Plan: [[P09-release]] · dnevnik: [[play-uploads]] · prošli put: [[upload-build-21]] · [[_index|← Produkcija]]

> **Stanje (2026-12-24, 21:34):** novi AAB (§ 0, `BF6078A1…`) je prošao kapiju (`RELEASE OK`) s ažuriranjem s Playa ([[P15-azuriranje]]) koje si tražio. Spremno za upload na interni test. AAB od 19:09 (`9FA4676A…`) je zamijenjen jer u njemu nema P15; ne uploaduj ga. Pravi prozor za ažuriranje vidiš tek kad na Play dođe build 23 (vidi [[P15-azuriranje]] § Kako vlasnik testira pravi prompt).
>
> Prije toga (isti dan): novi AAB je napravljen i prošao kapiju (`RELEASE OK`) poslije tvog „Može, napravi AAB“. U njemu je sve iz builda 22: 16 izmjena, boost **Auto Merge** i četiri runde izmjena poslije probe na laptopu ([[P11-journal-tutorial-sezone]], [[P12-automerge-tekst-tacke]], [[P13-pip-automerge-reflektor]], P14 u [[plan-build-22a]] — oblačić s Home polja više ne prelazi na drugu stranicu). AAB od 2026-12-23 (`18D92519…`) je zamijenjen; ne uploaduj ga. Spremno za upload na interni test.

## 0. Šta je spremno

| | |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` |
| Verzija | **1.0.3**, version code **22**, paket `com.mergemeadow.game` (pročitano iz manifesta samog AAB-a) |
| Veličina | **69,5 MB** (72 825 337 bajtova) |
| SHA-256 | `BF6078A171F7DFC7A29BE2F2C41D23AEE18F3B0E056C459F930072290695561F` |
| Napravljen | 2026-12-24 u 21:34, iz commita `985565b` (master) |
| Kapija | `RELEASE OK` (`scripts/release-check.ps1`, 30,9 min, laptop pod opterećenjem): GUT 278 / 278; 140 smoke testova — 20 palo na kopiji tvog savea (zavise od napretka, većinom Arena), svih 20 prošlo na čistom saveu; 3 / 3 testa iz exportovanog paketa; SVG tekst 165 / 165; data JSON 16 / 16; bez test fajlova i dev skripti; manifest: igra, Auto Backup; plugin **PlayAppUpdate** u AAB-u (dex + manifest) |
| Sadržaj | 16 izmjena builda 22; boost **Auto Merge** (s 5 ispravki iz bug-hunta); cvijet na Home polju i Reduce motion (#99); P11 Journal claim sa zvukom, vodič na tap, plijen po sezoni; P12 Auto Merge let se uvijek završi, repovi slova, lekcija Basketa, tačka na tabu Home; P13 novi Pip na traci runa i u Garderobi, Auto Merge ne uzima sjemenku iz ruke, zaobljen reflektor vodiča; P14 oblačić s Home polja ne prelazi na drugu stranicu; **P15 ažuriranje s Google Playa** (prozor za update na hubu, od 3. dana „Update needed“) |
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

### P15 (ažuriranje s Playa, 2026-12-24)

| # | Gdje | Šta treba da vidiš |
|---|---|---|
| 37 | Otvori igru s internetom, pa još jednom u avionskom modu; izađi u pozadinu i vrati se | Igra se otvara i radi normalno, **bez** ikakve poruke o ažuriranju (na Playu nema novije verzije od 22). Pravi Googleov ekran za ažuriranje vidjet ćeš tek kad build 23 bude na internom testu: [[P15-azuriranje]] § Kako vlasnik testira |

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
• New Auto Merge boost: matching Arena seeds merge on their own.
• New run screen: Pip hops stones as a flower grows.
• Each season keeps its own seeds and flowers.
• Tap a 3-star flower in the Journal for bonus coins.
• Tap to move option (Settings > Gameplay) and a calmer swipe.
• Sound controls in the pause menu.
• Red dots show what's waiting, on the Home tab too.
• Sell all shows your coins; Revive keeps the track ahead.
• Many small fixes.
```


## 7. Poslije uploada javi

- „Build 22 uploadan na interni test“, i datum. Agent tada upiše red za code 22 u tablicu [[play-uploads]]. Ranije ne smije, jer kapija čita zadnji code iz tablice.
- Šta si našao na telefonu (§ 4).
- Kad pošalješ u produkciju, i kad Google odobri.
