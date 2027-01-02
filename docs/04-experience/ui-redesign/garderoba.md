---
type: iskustvo
status: draft
milestone: M8
tags: [ui-redesign, garderoba, wardrobe, ormar, kozmetika, mockup, trail]
povezano:
  - _index
  - shop-looks
  - journal
  - vizuelni-jezik
  - design-pillars
  - garderoba-plan
ai_sažetak: "Redizajn Garderobe (Ormara), mockup za vlasnika: šta se danas loše vidi (slika 00_danas), preporučena varijanta A (meni kategorija kao Shop Looks, velika bina s onim što Pip nosi, mreža samo tvojih izgleda, Trail s prekidačem po ukrasu i brojem uključenih) i alternativa B (probna kabina: jedan izgled preko cijele bine, traka sličica, dugme Wear); bez Mochija; plan koda je u ugradnja/garderoba-plan."
---

# Garderoba — redizajn (mockup)

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · isti jezik kao [[04-experience/ui-redesign/shop-looks|shop-looks]] i [[04-experience/ui-redesign/journal|journal]] · plan koda: [[04-experience/ui-redesign/ugradnja/garderoba-plan|garderoba-plan]].

Vlasnik je 31. 12. tražio kompletan redizajn Garderobe, „da se bolje sve vidi". Ovo je mockup prije koda.
Napravljen je u istom kitu kao Shop i Journal (`design/ui-redesign/wardrobe/`), s pravim slikama iz igre:
Pip i njegove bine, staza runa, ukrasi uz stazu i okviri Albuma. Mochija nema, jer izlazi iz igre.

Sve slike su 1080 široke i nalaze se u `design/ui-redesign/wardrobe/png/`.
Pregled svih slika na jednoj stranici je `_pregled.png`.

## 1. Šta danas ne valja

Slika: `png/00_danas.png` (tri snimka igre s brojevima).

1. **Garderoba zauzima samo donju polovinu ekrana.** Gornja polovina je zatamnjeno polje koje ništa ne pokazuje.
2. **Mochi je u zaglavlju.** On izlazi iz igre.
3. **Pregled je nizak.** Visok je 300 od 2400 px visine ekrana, a Pip u njemu oko 220 px. Natpisi idu preko slike.
4. **Kartice su sitne.** Četiri su u redu, Pip u kartici je mali, a imena se lome u dva reda.
5. **Vidi se samo red i po kartica.** Drugi red nema imena, ostalo treba skrolati.
6. **Tabovi ne staju u red.** Trail je van ekrana dok ne skrolaš. „Meadow" dodiruje rub taba (Q-09).
7. **Najveće dugme na ekranu je Close.** Da se izbor snima tek kad zatvoriš, ne vidi se nigdje.
8. **Meadow se jedva vidi.** Nijansa se pokazuje na tamnoj smeđoj stazi (Amber Canopy), a kartica je minijatura.
9. **Prazna kategorija izgleda prazno.** Jedna kartica i isprekidana kutija, a dvije trećine prostora stoje prazne.
10. **Album ne liči na novi Journal.** Pregled su apstraktne trake sa sitnim natpisom.

Uz to: **7 od 8 Pip kartica je zaključano** (sivo, s katancem). Garderoba izgleda kao Shop pod ključem,
a ne kao tvoj ormar.

## 2. Preporuka: varijanta A — „Sve tvoje odjednom"

Ideja: Garderoba pokazuje **samo ono što imaš**, veliko i jasno, a ono što nemaš se samo broji i vodi u Shop.

- **Preko skoro cijelog ekrana**, isti sheet kao pop-up u Shop Looksu. Gore je naslov „Wardrobe" i X.
  Dok je Garderoba otvorena, donja traka se ne može dirati. Time nestaje i cijela vrsta bugova kao Q-04,
  gdje je Garderoba ostajala otvorena dok igrač ide u Shop.
- **Meni kategorija kao u Shop Looksu (U2):** Pip · Meadow · Album · Trail. Sve četiri staju u jedan red.
  - Roza tačka znači da u toj kategoriji ima nešto novo.
  - Trail pilula pokazuje broj uključenih ukrasa (npr. „3") iz bilo koje kategorije.
  - Garderoba se otvara na kategoriji s novim stvarima, inače na Pipu (isto pravilo kao Looks).
- **Velika bina s onim što se nosi.** Visoka je oko 930 px (danas 300), a Pip u njoj oko 420 px (danas 220).
  - **Pip** stoji na bini svog skina, iste kao u Shopu.
  - **Meadow** se pokazuje kao staza runa u tvojoj sezoni, s nijansom. „Hold to compare" pokaže stazu bez nijanse.
  - **Album** je prava stranica novog Journala, s okvirom koji nosiš.
  - **Trail** je staza s uključenim ukrasima.
  - Gore lijevo uvijek piše „✓ Wearing", pa je jasno šta je obučeno.
- **Ispod je mreža tvojih izgleda:** 3 kartice u redu umjesto 4, pa je svaka veća (Pip oko 180 px, danas 120).
  - Imena idu u dva reda, bez skraćivanja.
  - Dugmad „Wear" i „✓ Wearing" su ista kao u Shopu.
  - **Tap obuče odmah:** Pip skoči na bini i kratko se pojavi poruka (npr. „Pip wears Pip Sky").
  - Nema više „snimanja na Close".
- **Nema zaključanih kartica.** Na kraju mreže je kartica „+4 more in the Shop". Ona vodi u Shop Looks,
  na istu kategoriju.
- **Ništa novo se ne prodaje u Garderobi** (Pillar 2: bez pritiska, bez tajmera).

### Trail: više ukrasa odjednom

- Svaki ukras ima svoj red: slika, ime, „On · shows in runs" ili „Off", i **prekidač** kao u Settingsu.
- **Koliko ih je uključeno, vidi se na tri mjesta:**
  - na bini („3 on" i sličice tih ukrasa);
  - desno od naslova („3 of 5 on");
  - na Trail pilulici.
- Bina pokazuje stazu na kojoj se uključeni ukrasi smjenjuju nasumičnim redom, kao što će ih igra postavljati.
- ~~**Ukras koji izlazi iz Shopa** (npr. Mushroom Rings) ostaje tvoj, uz natpis „no longer sold, still yours".~~
  **Zastarjelo (Trail v2, 2027-01-01):** Mushroom Rings i Bunting Flags su izbačeni i vraćeni u coine pri
  učitavanju savea, pa ih Ormar ne pokazuje. Slike `a04b` i `a05` i kod mockupa (`RETIRED` u `wardrobe.js`)
  pokazuju stari katalog. Igra je ugrađena po novom (vidi [[04-experience/ui-redesign/ugradnja/garderoba|ugradnja/garderoba]]).
  Ispod je „N more in the Shop · New decor arrives with the seasons".

### Slike varijante A

| Slika | Šta pokazuje |
|---|---|
| `a01_glavni_pip.png` | Glavni pogled (Pip). Honey Pip je upravo kupljen, pa ima NEW, a Pip pilula ima tačku. |
| `a02_meadow.png` | Meadow: staza s nijansom Moonbeam, „Hold to compare", kartice s kružićem boje. |
| `a03_album.png` | Album: stranica Journala s okvirom Pressed Petals. |
| `a04_trail_3_ukljucena.png` | Trail: 3 od 5 uključena (na bini, u naslovu i na pilulici). |
| `a04b_trail_kraj_liste.png` | Trail, kraj liste: Mushroom Rings zadržan, put u Shop. *(Stari katalog: Trail v2 ga je izbacio.)* |
| `a05_trail_ukljuci_jos_jedan.png` | Trail: uključen još jedan („Bunting Flags on · 4 on"); broj se svuda promijeni. *(Stari katalog.)* |
| `a06_obuci_pip_sky.png` | Tap na karticu odmah obuče (Pip Sky) i pokaže poruku. |
| `a07_prazno_pip.png` | Prazno stanje: novi igrač ima samo Classic Pipa, plus široka kartica „8 Pip looks in the Shop · See them ›". |
| `a08_prazno_trail.png` | Prazan Trail: „No decor on", plus kartica „5 trail decor in the Shop". |
| `a09_glavni_16x9.png`, `a10_trail_16x9.png` | Isto na niskom telefonu (16:9). Bina je niža, mreža se i dalje vidi. |

## 3. Alternativa: varijanta B — „Probna kabina"

Ideja: **jedan izgled preko većine ekrana.** Bina je visoka oko 1 440 px, a Pip oko 550 px.

- Strelicama ‹ › listaš svoje izglede. Ispod bine je traka sličica i dugme **Wear**.
- Tap na sličicu ili strelicu samo **proba** izgled („Trying on"). Ništa se ne mijenja dok ne tapneš „Wear Honey Pip".
- **Trail:** sličice ukrasa s kvačicom. Tap uključi ili isključi ukras, a iznad piše „3 of 5 on".
- **Dobro:** najveći mogući prikaz, i proba prije oblačenja.
- **Loše:** ne vidiš sve svoje izglede odjednom, a oblačenje traži dva tapa (proba, pa Wear).

| Slika | Šta pokazuje |
|---|---|
| `b01_glavni_pip.png` | Glavni pogled (Frost Pip se nosi). |
| `b02_proba_honey.png` | Proba Honey Pipa („Trying on", NEW, dugme „Wear Honey Pip"). |
| `b03_meadow.png`, `b04_album.png` | Meadow i Album u kabini. |
| `b05_trail.png` | Trail: 3 od 5 uključena, sličice s kvačicom. |
| `b06_prazno_pip.png` | Prazno stanje: Classic Pip, „Looks you get in the Shop show up here", „+8 Pip looks in the Shop". |

## 4. Zašto A

- Vlasnik je tražio „da se bolje sve vidi". A pokazuje **sve tvoje izglede odjednom** i ujedno ima trostruko veću binu.
- A je **isti jezik kao novi Shop Looks**: meni, kartice s izlogom i dugmad Wear / Wearing. Igrač ništa ne uči ponovo.
- A **oblači jednim tapom**, kao danas. B traži dva.
- Prekidači za Trail su u A najjasniji: red, ime, stanje i prekidač.

## 5. Pitanja za vlasnika

1. **A ili B?** Preporuka je A.
2. **Close dugme:** u A ga nema (zatvara se na X, povlačenjem nadolje, tapom pored ili Back), jer se izbor
   snima odmah. Je li to u redu, ili želiš veliko „Done" dolje?
3. **Trail:** da li dodati brzo „All off" (sve isključi jednim tapom)? U mockupu ga nema, da ostane jednostavno.
4. **Gdje se otvara:** dugme na polju sezone (Home) i link iz Shop Looksa ostaju. Treba li i ulaz iz Campa?

## 6. Kako se otvara mockup

`design/ui-redesign/wardrobe/index.html` (dupli klik u Edgeu ili Chromeu). Sve radi na dodir: meni, kartice i prekidači.

- Stanja: `?state=a` ili `?state=b`.
- Parametri: `&cat=trail`, `&player=empty`.
- Ponovno snimanje: `python design/ui-redesign/wardrobe/render_wardrobe.py png`.
