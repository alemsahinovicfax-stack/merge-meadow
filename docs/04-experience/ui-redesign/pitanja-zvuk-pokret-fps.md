---
type: iskustvo
status: aktivan
milestone: M8
tags: [ui, redizajn, zvuk, animacija, fps, reduce-motion, memorija, paket, odluke]
povezano:
  - pokret-i-zvuk
  - zvuk-audit-b24
  - slusanje-z3-z4
  - novi-zvukovi
  - vizuelni-jezik
  - CHECKPOINT
ai_sažetak: "Sva pitanja za vlasnika o zvuku, animacijama, FPS-u, Reduce motionu, saveu, memoriji i paketu iz redizajna Shopa/Journala i optimizacija builda 24, na jednom mjestu: odgovori vlasnika od 28. 12. (sve odlučeno: zvuk po preporukama, M1 da, F3 B, mockupi odobreni), top 5, 40 pitanja po temama (kontekst, opcije, preporuka, šta je sada, izvor), odluke donesene po pravilu „igra je uzor”, već riješeno i napomene za spajanje."
---

# Pitanja za vlasnika: zvuk, pokret i FPS

Roditelj: [[04-experience/_index|Iskustvo]] · zvuk i pokret redizajna: [[pokret-i-zvuk]] · novi zvukovi: [[novi-zvukovi]].

Sva pitanja iz posla na zvuku, animacijama i brzini (FPS), skupljena 2026-12-28 iz 10 grana i bilješki
za predaju. Duplikati su spojeni. Istog dana dopunjeno sa 4 pitanja iz audita zvuka (Z3–Z6), provjerom F3
prema FPS grani `604e8ae` i sa 6 pitanja iz poređenja četiri mockupa (O1–O7 → D1, D2, L4, L5, J4, J5; O3 je
B1, a O2 je isto što i stavka kita K1, pa je to jedno pitanje D1).

**Kako odgovoriti:** dovoljno je napisati oznaku i slovo, npr. „S2: B, R4: da, M1: čekaj”. Ako na nešto ne
odgovoriš, ostaje ono što piše pod **Sada**. Preporuke su iz izvora; gdje izvor nije dao preporuku,
preporuka je moja i označena sa ◇.

Riječi: **RM** = Reduce motion (postavka „manje pokreta”). **ms** = hiljaditi dio sekunde; jedan frejm na
60 fps traje 16,7 ms, pa sve preko toga igrač vidi kao trzaj. „Grana" = verzija koda u kojoj je posao
urađen, još nije spojena u glavnu igru.

## Odgovori vlasnika (28. 12.)

Vlasnik je odgovorio na sve. Gdje ispod pod **Sada** piše drugačije, vrijedi odgovor odavde.

| Tema | Odgovor |
|---|---|
| Zvuk | „Ti izaberi po svom”, pa vrijede preporuke: **Z1** odobreno · **Z2** A · **Z3** A · **Z4** C · **Z5** A · **Z6** A · **S2** B · **L1** A · **J2** A · **J3** A · **B1** A |
| M1 — „mali RAM” (D4) | **A**: uključiti sada |
| F3 — save Ormara | **B**: 0,5 s kasnije u pozadini, odmah na pauzi i izlasku |
| Mockupi | **odobreni**; redizajn ide u sljedeći build |
| F1 — telefon | vlasnik sam proba build na svom telefonu; model telefona još ne znamo |
| Sve ostalo (S, L, B, J, R, F, M, D; O1–O7) | **preporuka**: S1 A · S3 A · L2 A · L3 A · L4 A · L5 A · B2 A · B3 B · J1 A · J4 A · J5 A · D1 A · D2 A · R1–R7 A · F2 A · M2 A · M3 A · M4 A · M5 B · M6 A (kad se zna telefon, F1) |

Šta to znači za grane: Z3 i Z4 C = spajanje `claude/audio-z3-z4`; M1 = spajanje `claude/opt-mem-decisions`
(9b4da8e); F3 = nova izmjena na FPS grani (kao F2). K1 ostaje kako jeste (D1 A), a Looks uzima pritisak
kartice iz kita (L5 A, `.mm-press-card`).

## Top 5 odluka koje najviše utiču

1. **F1 — Na kojem telefonu mjerimo?** Svi FPS brojevi redizajna su s laptopa i samo procijenjeni za
   telefon (2–3× sporije). Bez jednog pravog telefona ne znamo da li redizajn drži 60 fps.
2. **M1 — „Mali RAM” način za slabe telefone (D4).** Gotov je: −37 MB memorije na telefonima s ≤ 3 GB RAM-a.
   Pitanje je da li ga uključiti sada ili prvo pogledati da li slabi telefoni padaju (Android vitals).
3. **M4 — Manji paket (V2 + V3).** Igrač bi skidao ~10 MB manje (danas ~46 MB). Traži poseban zadatak i
   probu na telefonu.
4. **S2 — Zvuk kad sezona postane tvoja.** Danas plaćena sezona zvuči skromnije od besplatne. Ovo je
   najvažniji trenutak kupovine u Shopu.
5. **F3 — Save Ormara u pozadini.** Svako zatvaranje Ormara danas zaledi igru 12–16 ms, a nekad i do
   32–93 ms. Popravka je mala, ali dira snimanje odjeće.

---

## Shop › Seasons (3)

### S1 · „Open on Home” iz pop-upa sezone
Prototip ne može otvoriti Home, pa pokaže poruku „Opening X on Home” i zatvori pop-up.
- **Opcije:** A) u igri pravi prelaz na Home, sa zvukom dugmeta Play · B) ostati u Shopu s porukom.
- **Preporuka:** A. Igra već tako vodi igrača na polje, a poruka je samo ograničenje prototipa.
- **Sada:** prototip pokazuje poruku.
- **Izvor:** `claude/mock-shop-seasons-d6f2bf`: `shop-seasons.md`, pitanje 9.

### S2 · Zvuk kad sezona postane tvoja (kupovina i besplatno otključavanje)
U igri danas kupovina sezone za coine pušta samo zvuk trošenja coina, a besplatno otključavanje pušta
fanfaru i poruku „X unlocked”. Isti trenutak (sezona je tvoja) zvuči različito.
- **Opcije:** A) kao igra danas: kupovina samo zvuk coina, besplatno fanfara · B) obje dobiju fanfaru:
  kupovina = zvuk coina, pa fanfara 0,3 s kasnije.
- **Preporuka:** B (iz `novi-zvukovi.md`). Plaćena sezona ne smije zvučati skromnije od besplatne. Proslava
  ostaje bez praska čestica (pravilo niže). Ako izabereš B, isto se mijenja i na Home kartici sezone.
- **Sada:** A (mockup prati igru).
- **Izvor:** `claude/mock-shop-seasons-d6f2bf`: `shop-seasons.md`, pitanje 10 · `claude/redesign-sfx-dc426e`:
  `novi-zvukovi.md`, pitanje 2.

### S3 · Pip skoči od radosti poslije kupovine (pop-up sezone)
Poslije kupovine Pip u pop-upu skoči (binky), pa mahne. Igra u Shopu nema Pipa, pa nema uzora.
- **Opcije:** A) zadržati · B) Pip samo stoji.
- **Preporuka ◇:** A. Pip je u pop-upu da pokaže da je sezona tvoja, a Ormar već radi sličan skok kad izabereš izgled.
- **Sada:** A.
- **Izvor:** `claude/mock-shop-seasons-d6f2bf`: `shop-seasons.md`, pitanje 11.

## Shop › Looks (5)

### L1 · Zvuk kad tapneš Pipa u pop-upu izgleda
Danas je tap tih, kao tap na izlog skina u Shopu. Na polju sezone isti tap ima zvuk („pop”).
- **Opcije:** A) dodati isti „pop” zvuk i ovdje (jedan red i u igri) · B) ostaviti tiho.
- **Preporuka:** A. Tap bez zvuka djeluje kao da nije uhvaćen.
- **Sada:** B (tiho).
- **Izvor:** `claude/mock-shop-looks-5266e5`: `shop-looks.md`, pitanje A.

### L2 · Ukras staze u pregledu dolazi svakih ~1,6 s
U pregledu ukrasa staze (Trail) ukras se pojavi svakih ~1,6 s, a u pravom runu rjeđe.
- **Opcije:** A) ostaviti češće, samo u pregledu · B) kao u runu.
- **Preporuka ◇:** A. Pregled traje kratko, a igrač mora vidjeti šta kupuje. Budžet pokreta je ispunjen.
- **Sada:** A.
- **Izvor:** `claude/mock-shop-looks-5266e5`: `shop-looks.md`, pitanje 7.

### L3 · Pejzaž u snimku runa: jedna slika umjesto 5 slojeva
U igri bi se pejzaž oko snimka runa nacrtao jednom kao gotova slika: GPU troši 1,3 ms manje, a memorija je
34 MB manja. Onda se cijelo krilo pejzaža pomjera zajedno, umjesto da se 5 slojeva pomjera svaki svojom
brzinom. Razlika se vidi samo na rubu kadra (±11 dp).
- **Opcije:** A) jedna gotova slika · B) 5 slojeva, kao u mockupu.
- **Preporuka:** A. Ušteda je velika, a razlika jedva vidljiva.
- **Sada:** mockup ima 5 slojeva; plan za igru je A.
- **Izvor:** `claude/redesign-godot-perf-15636b`: `fps-budzet-godot.md`, pitanje 1 i § 8.

### L4 · ‹ › na skinu: jedan zvuk ili dva (O6)
Strelice ‹ › na skinu sviraju `ui_swipe` i `wear` u istom trenutku (`looks.js:617` i `:885`). U Ormaru izbor
skina ima samo zvuk oblačenja (`wardrobe_pressable.gd:14`). Igra strelice nema, pa nema ni uzora.
- **Opcije:** A) jedan zvuk (`wear`), kao Ormar · B) oba zvuka.
- **Preporuka:** A. Dva zvuka u istom trenutku zvuče kao jedan mutan zvuk.
- **Sada:** B.
- **Izvor:** `claude/mock-shop-seasons-d6f2bf`: `design/ui-redesign/_konzistentnost.md` (c42613d), O6 (prijedlog
  za `looks.js:617`).

### L5 · Pritisak kartice kroz 0,08 s, kao Ormar (O7)
Kartica Ormara se pri dodiru skupi na 0,97 kroz 0,08 s i vrati isto tako (`wardrobe_pressable.gd:92`). Looks
je skupi odmah (`looks.css:195–196`). Kit sada ima token i klasu za to: `.mm-press-card` (stavka K5).
- **Opcije:** A) da, kao Ormar · B) ostaviti odmah.
- **Preporuka:** A. Ista kartica u igri se tako ponaša, a promjena je jedna klasa.
- **Sada:** B.
- **Izvor:** `_konzistentnost.md` (c42613d), O7 i K5 · kit `claude/ui-kit-f5144a` v1.3.

## Shop › Boosters (3)

### B1 · Zvuk u pregledu boostera (Merge Hint, Auto Merge)
Pregled je petlja mini-Arene koja se sama vrti. Dva dokumenta se ne slažu: prototip pušta zvukove Arene u
prva dva kruga, a `novi-zvukovi.md` kaže da je pregled tih (Merge Hint je i u igri tih).
- **Opcije:** A) tiho · B) prva dva kruga sa zvukovima Arene · C) samo prvi krug, tiše (−10 dB).
- **Preporuka:** A (iz `novi-zvukovi.md`). Zvuk bez igračeve radnje zbunjuje, jer igrač misli da se nešto
  desilo. Ako ipak želiš zvuk, onda C.
- **Sada:** B u prototipu. Poslije odluke se usklađuju oba dokumenta.
- **Izvor:** `claude/mock-shop-boosters-cf6204`: `shop-boosters.md`, pitanje 6 · `claude/redesign-sfx-dc426e`:
  `novi-zvukovi.md`, pitanje 3 · `_konzistentnost.md` (c42613d), O3 (isto pitanje).

### B2 · Muncher na kraju petlje pregleda
Kad se petlja vrati na početak, Muncher izblijedi za 0,3 s. Arena nema petlju, pa nema uzora.
- **Opcije:** A) izblijedi · B) odšeta s polja.
- **Preporuka ◇:** A. Kratko je i ne odvlači pažnju od boostera.
- **Sada:** A.
- **Izvor:** `claude/mock-shop-boosters-cf6204`: `shop-boosters.md`, pitanje 7.

### B3 · Loot Burst kad je cilj dostignut
Shop ne otključava sezonu; igrač je otvara na Home. Kartica tada piše „Open Frost Orchard on Home”.
- **Opcije:** A) samo tekst · B) dugme koje vodi na Home, isto kao S1.
- **Preporuka ◇:** B. Isto ponašanje kao u pop-upu sezone, a igrač ne mora tražiti put.
- **Sada:** A (tekst je prijedlog).
- **Izvor:** `claude/mock-shop-boosters-cf6204`: `shop-boosters.md`, pitanje 9.

## Journal (5)

### J1 · Čestice sezone u velikoj slici detalja cvijeta
Detalj cvijeta u igri danas nema čestica (latice, snijeg…); igra ih ima samo na polju sezone. Prototip ih drži
u velikoj slici detalja (16 komada, mirne u RM).
- **Opcije:** A) zadržati · B) mirna slika scene.
- **Preporuka:** A. Scena sezone izgleda živo, a košta malo.
- **Sada:** A.
- **Izvor:** `claude/mock-journal-b1da3d`: `journal.md`, pitanje 1 (pokret i zvuk).

### J2 · Pečat „Complete” kad je sezona završena
- **Opcije:** A) tiho · B) zvuk otkrića, kao trofej livade.
- **Preporuka:** A. Nagrada koju igrač upravo uzme već ima svoj zvuk.
- **Sada:** A.
- **Izvor:** `claude/redesign-sfx-dc426e`: `novi-zvukovi.md`, pitanje 4.

### J3 · Poseban zvuk za skok na poglavlje sezone
Journal ima zvuk okreta stranice i drugi, puniji zvuk (harfa) za otvaranje poglavlja sezone ili skok preko više stranica.
- **Opcije:** A) oba zvuka · B) samo okret stranice, uvijek.
- **Preporuka ◇:** A. Skok na poglavlje je veći događaj, kao otvaranje polja na Home.
- **Sada:** A.
- **Izvor:** `claude/redesign-sfx-dc426e`: `novi-zvukovi.md`, pitanje 5.

### J4 · Prag za okret stranice prstom (O4)
Journal okrene stranicu kad prst pređe 50 px ekrana (zavisi od zuma pregleda), uz omjer osa 1,4 i bez brzog
poteza. Igra okreće na 18 % širine stranice ili na brz potez (320 px/s), uz omjer 1,15
(`swipe_pager.gd:15, 320–322`).
- **Opcije:** A) kao igra, bez brzog poteza (18 %, 1,15) · B) A i brz potez (traži praćenje brzine prsta) ·
  C) ostaviti.
- **Preporuka:** A. Isti pokret prsta onda radi isto u mockupu i u igri, bez obzira na zum.
- **Sada:** C.
- **Izvor:** `_konzistentnost.md` (c42613d), O4 (prijedlog za `journal.js:716–717`).

### J5 · Dva toasta jedan za drugim (O5)
Igra drži najviše 2 toasta; drugi stoji 116 px ispod prvog (`popup_toast.gd:44, 96`). Journal ih stavlja
jedan preko drugog (`journal.js:1339–1344`), a toast je na vrhu ekrana.
- **Opcije:** A) najviše 2, drugi ispod prvog (kao igra) · B) najviše 2, drugi iznad prvog · C) ostaviti.
- **Preporuka:** A (najviše 2, kao igra). Smjer ◇: ispod prvog, jer je toast gore, pa drugi ostaje na ekranu.
- **Sada:** C.
- **Izvor:** `_konzistentnost.md` (c42613d), O5.

## Svi mockupi (2)

### D1 · Dugme van liste: radnja na dodir ili na puštanje (O2, kit K1)
Igra okida radnju dugmeta van liste već kad prst dotakne dugme (`hub_pressable.gd:92–94`). Kit i sva četiri
mockupa je okidaju kad se prst digne. Zvuk tapa je i u kitu na dodir; razlika je samo trenutak radnje.
- **Opcije:** A) ostaviti kit (radnja na puštanje) · B) kao igra (na dodir); tada se mijenja `ui.tapSound` /
  `ui.button` u kitu i sva četiri mockupa zajedno.
- **Preporuka:** A. Zvuk već daje odziv na dodir, a promjena bi dirala sve mockupe odjednom.
- **Sada:** A.
- **Izvor:** `_konzistentnost.md` (c42613d), K1 i O2 · [[pokret-i-zvuk]] § 5.1.

### D2 · Support tab (4. tab) u sva tri Shop mockupa (O1)
Igra bez kupovina za pravi novac nema Support tab (`ui_shop_v2.gd:145`). Boosters ga predlaže kao 4. tab;
Seasons i Looks imaju 3 taba.
- **Opcije:** A) prikazati u sva tri (jedan red u Seasons i Looks) · B) ne prikazivati dok kupovine ne rade.
- **Preporuka:** A (po Boosters pitanju 3).
- **Sada:** Boosters ima 4 taba, Seasons i Looks 3.
- **Izvor:** `_konzistentnost.md` (c42613d), O1 · `claude/mock-shop-boosters-cf6204`: `shop-boosters.md`,
  pitanje 3.

## Zvuk (6)

Z3–Z6 su iz audita zvuka cijele igre (build 24): glasnoća svih 60 efekata i 24 teme je na cilju, a
u zvuku nije ništa mijenjano. Z3 i Z4 su već urađeni na grani `claude/audio-z3-z4` i mogu se preslušati:
[[slusanje-z3-z4]] (fajlovi u `docs/04-experience/ui-redesign/slusanje/` na toj grani).

### Z1 · Poslušaj nove zvukove
Četiri nova zvuka redizajna niko nije slušao uživo; provjereni su samo mjerenjem glasnoće i spektra. To su:
okret stranice, otvaranje poglavlja, „Collect N” i rast cvijeta na bini.
- **Gdje:** `design/ui-redesign/kit/out/motion-demo/journal.mp4` (grana `claude/ui-kit-f5144a`; prva tri
  zvuka) · `design/ui-redesign/shop-seasons/video/shop_seasons_demo.mp4` (grana `claude/mock-shop-seasons-d6f2bf`;
  rast cvijeta) · videi u `design/ui-redesign/journal/video/` (grana `claude/mock-journal-b1da3d`).
- **Opcije:** A) odobreno · B) navedi koji zvuk treba promijeniti.
- **Preporuka:** poslušaj prije ugradnje u igru. Zvuk se lako zamijeni, ali ga je teško ocijeniti iz brojeva.
- **Sada:** zvukovi su u katalogu igre sa oznakom „čeka redizajn”; igra ih još ne pušta.
- **Izvor:** `claude/redesign-sfx-dc426e`: `novi-zvukovi.md`, § Otvoreno.

### Z2 · Zvuk rasta cvijeta na bini pop-upa sezone (`bloom_step`)
U pop-upu sezone cvijet sam poraste T1 → T2 → T3. Igra rast cvijeta na Home polju ne ozvučava, pa je zvuk
nov: tih, svira na T2 i T3, a svaki korak je malo viši ton.
- **Opcije:** A) zadržati · B) bina je tiha.
- **Preporuka:** A, ako ti ne smeta uz zvuk tapa (redesign-sfx: „probaj u mockupu; ako smeta, tiho”).
- **Sada:** A (odlučeno 2026-12-27, grana `claude/redesign-sfx-dc426e` 7a2a80a). T1, ručni tap na tier i RM
  su tihi.
- **Izvor:** `claude/mock-shop-seasons-d6f2bf`: `shop-seasons.md`, pitanje 8 · `claude/redesign-sfx-dc426e`:
  `novi-zvukovi.md`, pitanje 6.

### Z3 · Fanfara se ne smije prekinuti rafalom
Igra može svirati najviše 12 zvukova odjednom. Kad su svih 12 zauzeti, prekine se zvuk koji najduže svira,
a to je obično fanfara (kupovina, otključavanje, čisto polje). Desi se rijetko, samo kad rafal kratkih
zvukova (coini, otkucaji, spajanja) svira preko fanfare.
- **Opcije:** A) zaštititi nagrade i fanfare: prvo prekinuti kratke zvukove, a fanfaru samo ako su svih 12
  fanfare · B) ostaviti.
- **Preporuka:** A. Oko 10 redova koda; čuje se samo u tom rijetkom trenutku, i to na bolje.
- **Sada:** B u igri. Spremno na grani `claude/audio-z3-z4` (`cf6f5b7`); odgovor A = spajanje.
  Za slušanje: [[slusanje-z3-z4]] (`z3_b_danas` i `z3_a_zastita_fanfare`).
- **Izvor:** `claude/audio-opt-b24`: `docs/05-technical/zvuk-audit-b24.md`, § 3 i pitanje Z3; [[greske-katalog]] #157 ·
  `claude/audio-z3-z4`: `zvuk-audit-b24.md` § 9 (A/B, GUT), `slusanje-z3-z4.md`.

### Z4 · Rafal coina je glasniji od fanfare
Kad se skupi više coina (Level Path nagrada, „Sell” u Campu, coini u runu), sviraju 4 coina zajedno i ton
raste. Taj rafal je ~3 dB glasniji od fanfare (najviše ~4), pa je nadjača. Audit je prvo izmjerio ~6,5 dB,
ali to važi samo kad svi coini imaju isti ton. Igra svakom coinu daje malo drugi ton, pa je razlika manja
([[greske-katalog]] #214).
- **Opcije:** A) ostaviti · B) najviše 2 coina zajedno (+1,2 dB iznad fanfare) · C) svaki dodatni coin 2 dB
  tiši (rafal ≈ fanfara, −0,1 dB).
- **Preporuka:** C, poslije slušanja. Rafal i dalje zvuči bogato, ali ne nadjača fanfaru.
- **Sada:** A u igri. Spremno na grani `claude/audio-z3-z4` (`4e85940`); odgovor C = spajanje.
  Za slušanje: [[slusanje-z3-z4]] (`z4_a_danas`, `z4_b_najvise_2_coina`, `z4_c_minus_2db_po_coinu`).
- **Izvor:** `claude/audio-opt-b24`: `docs/05-technical/zvuk-audit-b24.md`, § 3 i pitanje Z4 ·
  `claude/audio-z3-z4`: `zvuk-audit-b24.md` § 3 (ispravka) i § 9, `slusanje-z3-z4.md`.

### Z5 · Muzika manjeg kvaliteta (32 kbps) za manji paket
Muzika je 5,2 MB od 72,8 MB paketa. Na 32 kbps (danas ~45) bila bi 2,3 MB manja, ali zvona i harfa gube sjaj.
- **Opcije:** A) ne · B) da: prvo preslušati 3 teme na telefonu, pa ako je dobro, ponovo izgenerisati sve.
- **Preporuka:** A dok paket ne postane problem. Ušteda je mala, a čuje se; veća ušteda je M4.
- **Sada:** A.
- **Izvor:** `claude/audio-opt-b24`: `docs/05-technical/zvuk-audit-b24.md`, § 4.3 i pitanje Z5.

### Z6 · Šest kratkih zvukova tiših od ostalih
Po standardnom mjerenju glasnoće 6 kratkih zvukova je ≥ 3 dB tiše od ostalih iste vrste: slijetanje
sjemenke, slider, uzimanje sjemenke, žvakanje munchera, sjemenka u runu, prelazak trake. Po mjeri za kratke
zvukove su na cilju, a tri su namjerno stišana poslije slušanja miksa (2026-10-14).
- **Opcije:** A) ostaviti · B) dići za 2–3 dB.
- **Preporuka:** A.
- **Sada:** A.
- **Izvor:** `claude/audio-opt-b24`: `docs/05-technical/zvuk-audit-b24.md`, § 2.3 i pitanje Z6.

## Reduce motion (7)

Grana `claude/reduce-motion-gaps-4ee6ea` je popravila 15 rupa u RM-u (nije spojena). Ovo je ostalo za tebe.

### R1 · Rast novog cvijeta na polju uz RM
Uz RM cvijet i dalje raste od nule (0,42 s), samo bez odskoka.
- **Opcije:** A) samo se pojavi (kratko izblijedi) · B) raste bez odskoka.
- **Preporuka ◇:** A. Pravilo za RM kaže „direktno na kraj ili kratak fade”, a rast je pokret.
- **Sada:** B.
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.1.

### R2 · Tačke „učitavam” uz RM
Tačke na dugmetu Shopa se uz RM i dalje animiraju, a „Loading” u Journalu stoji.
- **Opcije:** A) obje se animiraju (samo blijede, bez pomjeranja) · B) obje stoje.
- **Preporuka ◇:** A. Pravilo dozvoljava stvarni napredak, a mirne tačke izgledaju kao da je igra stala.
- **Sada:** ostaje kako je (Shop se animira, Journal stoji).
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.2.

### R3 · „✓ Yours” i pauza prije Homea (otključavanje u Campu) uz RM
- **Opcije:** A) iste dužine · B) kraće uz RM.
- **Preporuka ◇:** A. To je informacija, a ne pokret.
- **Sada:** A.
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.3.

### R4 · Crveni bljesak cijelog ekrana kad padneš u runu
- **Opcije:** A) uz RM slabiji ili kraći · B) ostaje isti.
- **Preporuka ◇:** A. Nagli bljesak cijelog ekrana je upravo ono što ljudi sa RM-om izbjegavaju.
- **Sada:** B.
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.4.

### R5 · Iskre na rijetkim sjemenkama u runu uz RM
Ostavljene su, jer pokazuju šta vrijedi pokupiti (dio igre, ne ukras).
- **Opcije:** A) potvrdi · B) ugasi uz RM.
- **Preporuka ◇:** A.
- **Sada:** A.
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.5.

### R6 · Zastavica na Level Pathu i otkrivanje vela uz RM
Zastavica se kratko podigne, a veo izblijedi.
- **Opcije:** A) potvrdi · B) samo se pojave.
- **Preporuka ◇:** A. Kratko je i nosi informaciju.
- **Sada:** A.
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.6.

### R7 · Pogled na Level Pathu klizi do Pipa punim trajanjem
- **Opcije:** A) uz RM kraće (~55 %, kao ostali prelazi) · B) isto.
- **Preporuka ◇:** A. Pomak pogleda je pokret, isti kao prelaz stranice.
- **Sada:** B.
- **Izvor:** `claude/reduce-motion-gaps-4ee6ea`: `reduce-motion-audit-b24.md`, § 4.7.

## FPS i save (3)

### F1 · Telefon za mjerenje
Svi brojevi za redizajn su izmjereni na laptopu; za telefon srednje klase su samo procjena (GPU 2–3×, CPU ~2×
sporiji). Emulator nije mjerodavan.
- **Opcije:** model telefona (tvoj ili posuđen).
- **Preporuka ◇:** najčešći model kod igrača iz klase 3–4 GB RAM-a (Play Console → Statistika → uređaji). Ako
  ga nemaš, onda bilo koji telefon te klase.
- **Sada:** nema telefona; brojevi su procjena.
- **Izvor:** `claude/redesign-godot-perf-15636b`: `fps-budzet-godot.md`, pitanje 2 i § 10.1.

### F2 · Otvaranje polja: save 0,5 s kasnije, u pozadini
Kad otvoriš polje sezone koja je već aktivna, igra je snimala cijeli save u istom frejmu (10–15 ms, do 44 ms).
Sada ga snima 0,5 s kasnije u pozadini. Na pauzi, izlasku i promjeni ekrana snima odmah. Promjena aktivne
sezone se i dalje snima odmah.
- **Opcije:** A) zadržati · B) vratiti staro.
- **Preporuka:** A. Tap je 10 ms brži, a na disku se tada ništa bitno ne mijenja.
- **Sada:** urađeno na grani `claude/game-fps-opt-b656cb` (919c279), nije spojeno.
- **Izvor:** `claude/game-fps-opt-b656cb`: `fps-optimizacija-b24.md`, izmjena 5.

### F3 · Zatvaranje Ormara: save u pozadini
Zatvaranje Ormara snima cijeli save u istom frejmu: prosjek 12–16 ms, a najviše 32–93 ms, zavisno od
opterećenja (vidljiv trzaj). FPS grana ga nije dirala ni u krugovima 2 i 3 (do `604e8ae`). Odgođeni save
koji bi B koristio već postoji (F2, 919c279) i isprazni se na pauzi, izlasku i promjeni ekrana.
- **Opcije:** A) kao sada · B) kao F2: 0,5 s kasnije u pozadini, a odmah na pauzi i izlasku.
- **Preporuka ◇:** B. Rizik: ako igra padne baš u tih 0,5 s, izgubi se samo zadnja promjena odjeće.
- **Sada:** A. Nije dirano, jer je odjeća izbor igrača.
- **Izvor:** `claude/game-fps-opt-b656cb`: `fps-optimizacija-b24.md`, § Otvoreno 4.

## Memorija i paket (6)

### M1 · „Mali RAM” način (D4)
Na telefonima s ≤ 3 GB RAM-a igra ne drži unaprijed sve slike Pipa za Shop. Memorija je tada 37 MB manja na
Homeu, u runu i u Areni. Na jačim telefonima se ništa ne mijenja. Na slabim se slike Pipa u Looks crtaju tek
kad igrač dođe na Journal ili Shop (kratki trzaji tamo).
- **Opcije:** A) uključiti sada · B) prvo pogledati Android vitals (padovi i zamrzavanja po RAM-u telefona),
  pa uključiti ako slabi telefoni padaju · C) ne.
- **Preporuka:** B.
- **Sada:** gotovo i testirano na grani `claude/opt-mem-decisions` (9b4da8e), nije spojeno.
- **Izvor:** `claude/opt-mem-start-pkg-33cc01`: `optimizacija-memorija-start-paket.md`, § 8 i § 8.1.

### M2 · Ista ušteda za sve telefone (D1, D2, D3)
D1 = slike Pipa za Shop tek kad je Shop blizu (~32 MB) · D2 = poslije ulaska u run pusti slike neobučenih
skinova (~32 MB) · D3 = u runu isprazni keš slova fonta (do ~25 MB). Na svim telefonima, ne samo slabim.
- **Opcije:** A) ne · B) da, pojedinačno.
- **Preporuka:** A. Memorija je već u cilju, a svaka od ovih ušteda donosi kratke prazne kartice ili trzaje.
- **Sada:** ništa nije primijenjeno.
- **Izvor:** `claude/opt-mem-start-pkg-33cc01`: `optimizacija-memorija-start-paket.md`, § 8.

### M3 · Samo 64-bitni telefoni (V1)
AAB bi bio 26 MB manji, ali igrač ne bi skidao ni bajt manje. Najslabiji telefoni (često Android Go, 1–2 GB) ne
bi mogli instalirati igru.
- **Opcije:** A) ne · B) da, ako Play Console pokaže < 0,5 % takvih telefona.
- **Preporuka:** A, dok AAB ne postane problem (granica je 200 MB, imamo 72,7).
- **Sada:** nije rađeno.
- **Izvor:** `claude/opt-mem-start-pkg-33cc01`: `optimizacija-memorija-start-paket.md`, § 7.4 (V1).

### M4 · Manji paket: Godot bez 3D + R8 (V2 + V3)
Igra ne koristi 3D. Posebno složen Godot bez 3D dijela (V2) i skraćen Java kod (R8, V3) zajedno znače ~10 MB
manje za skidanje (procjena).
- **Opcije:** A) da, kao poseban zadatak s probom na telefonu · B) ne sada.
- **Preporuka:** A. Rizik: greška se vidi tek na telefonu (reklame, obavještenja, ažuriranje), zato treba proba.
- **Sada:** nije rađeno.
- **Izvor:** `claude/opt-mem-start-pkg-33cc01`: `optimizacija-memorija-start-paket.md`, § 7.4 (V2, V3).

### M5 · Manje slike (A1, A2)
A1: naslovna slika albuma 2160 → 1080 px i slika sjemena 512 → 256 (−1,5 MB). A2: cvijeće 256 → 192 px (~−5,7 MB),
ali detalj cvijeta u Journalu postaje mekši.
- **Opcije:** A) A1 i A2 · B) samo A1, poslije pogleda na velikom telefonu · C) ništa.
- **Preporuka ◇:** B. A2 mijenja izgled detalja koji redizajn upravo povećava.
- **Sada:** ništa nije primijenjeno.
- **Izvor:** `claude/opt-mem-start-pkg-33cc01`: `optimizacija-memorija-start-paket.md`, § 8 (A1, A2).

### M6 · Brži start (S-P1)
Scena huba bi se mogla učitavati dok se igra još priprema. Moguća ušteda je nekoliko sekundi, ali je rizik
srednji do visok: rijedak pad na startu.
- **Opcije:** A) poseban zadatak s mnogo startova na telefonu · B) ne.
- **Preporuka:** A, ali tek kad postoji telefon za mjerenje (F1).
- **Sada:** nije rađeno.
- **Izvor:** `claude/opt-mem-start-pkg-33cc01`: `optimizacija-memorija-start-paket.md`, § 8 (S-P1).

---

## Odlučeno po pravilu „igra je uzor” (vlasnik može promijeniti)

Ovo je odlučeno jer igra za isti korak već radi tako. Ako želiš drugačije, napiši broj.

| # | Šta | Odluka | Varijanta za probu | Izvor |
|---|---|---|---|---|
| P1 | Traka potvrde kupovine (3 s) | **ostaje**: igra je ima; to je tajmer drugog tapa, a ne odbrojavanje ponude (Pillar 2 ostaje) | `confirmBar:false` | `claude/ui-kit-f5144a`: `pokret-i-zvuk.md` § 5 |
| P2 | Lista sezona | slobodno klizanje kao svuda u igri, **bez lijepljenja** po kartici | `?snap=1` | Seasons, pitanje 6 |
| P3 | Ambijent u Shopu | **ugašen** (igra u Shopu ima samo muziku) | `?amb=1` | Seasons 7 · `novi-zvukovi.md`, pitanje 1 |
| P4 | Prasak čestica poslije kupovine | **bez praska** (Seasons, bina skina u Looks) | — | Seasons § Pokret, red 14 · Looks red 9 |
| P5 | Ukrasi u pregledu boostera | **bez iskri**, bljeska, opruge sheeta, leta cvijeća i vela | — | Boosters § Pokret i zvuk |
| P6 | Paralaksa kartica sezone | **ugašena** (igra ima mirnu panoramu) | `?parallax=1` | Seasons, pitanje 12 |
| P7 | „Swish” iza Pipa pri promjeni trake | **izbačen** | — | Looks, pitanje D |
| P8 | Tap na ukras staze | zvuk tapa, **bez novog zvuka** | — | Looks, pitanje C |
| P9 | Proba izgleda na Pipu | zvuk oblačenja punom jačinom, kao Ormar; nov zvuk se ne pravi | — | `novi-zvukovi.md` (7a2a80a) |
| P10 | Loot Burst kupljen | **bez leta** cvijeća: traka skoči, „−1,000”, poruka „+5 Pumpkin” | — | Boosters, pitanje 8 |
| P11 | Merge Hint kupljen | **bez poruke**: „✓ Yours” + prsten, kao kupovina za coine u igri | — | Boosters, pitanje 10 |
| P12 | Kriva sheeta Boostersa | kao u kodu igre (CUBIC), ne QUINT iz zadatka | — | Boosters, pitanje 11 |
| P13 | Auto Merge nivo kupljen u Shopu | zvuk nadogradnje, kao Boosts sheet na Home | — | Boosters, pitanje 12 |
| P14 | Polje sezone uz RM | odmah T3, bez rasta i bez zvuka bine | — | Seasons, pitanje 13 |
| P15 | Nagrade u Journalu koje čekaju | svaka treperi u svom taktu, kao igra (ne sve zajedno) | — | Journal, pitanje 2 (pokret i zvuk) |
| P16 | Coini nagrade u Journalu i „Collect N” | zvuk otkucaja po coinu, kao igra danas (ne zvuk coina) | — | `pokret-i-zvuk.md` § 4.3 |

## Već riješeno (nije pitanje)

- **Prsten kupovine uz RM** (Looks, pitanje B, i kandidat RM audita): popravljeno u igri. Uz RM ostaje samo
  „✓ Yours”, bez prstena, i u Shopu i na Home kartici. Grana `claude/reduce-motion-gaps-4ee6ea`, nije spojena.
- **U1** (osloboditi hub prije runa): odbačeno mjerenjem, jer Godot to već radi (memorija, § 8).
- **Home livada je bila spora** (5,1 ms po frejmu): FPS grana ju je spustila na 2,2 ms; pop-up sezone sada
  stane u budžet (`fps-budzet-godot.md` § 10.2).
- **Lista novih zvukova je zatvorena:** 4 nova efekta + ambijent (ugašen); sve ostalo je postojeći zvuk igre
  (`pokret-i-zvuk.md` § 4.3).

## Ostala pitanja (ne o zvuku, pokretu ni FPS-u)

Mockupi imaju i pitanja o sadržaju i rasporedu. Ona su u svojim dokumentima:
- Seasons 1–5 (redoslijed sezona, besplatne sezone, „Coming soon”, Pip u pop-upu);
- Looks 1–11 (nijanse livade, „Wear”, Sir Pip, filter, analitika …);
- Boosters 1–5 (Auto Merge u Shopu, Starter Pack, Support; Support u sva tri Shop mockupa je D2);
- Journal 1–4 (tabovi, „Collect N”, tema koju nemaš, prevlačenje).

## Napomene za spajanje

- `claude/redesign-sfx-dc426e` (0a903cf), `docs/04-experience/ui-redesign/slusanje/slusanje.md`, § Povezano: piše da
  je `slusanje-z3-z4.md` „na toj grani”, tj. na kit grani (`claude/ui-kit-f5144a`). Fajl je na grani
  `claude/audio-z3-z4`, u istom folderu (`docs/04-experience/ui-redesign/slusanje/slusanje-z3-z4.md`). Kad se obje
  grane spoje, fajlovi stoje jedan do drugog; tada „na toj grani” zamijeniti s „u istom folderu”. Ispraviti pri
  spajanju, ne na toj grani.

## Povezano

- [[pokret-i-zvuk]] — pokret i zvuk redizajna (kit, igra je uzor)
- [[novi-zvukovi]] — novi zvukovi redizajna
- [[zvuk-audit-b24]] — audit zvuka cijele igre, build 24 (Z3–Z6; grana `claude/audio-opt-b24`)
- [[slusanje-z3-z4]] — fajlovi za slušanje Z3 i Z4 (grana `claude/audio-z3-z4`)
- [[vizuelni-jezik]] — § 9 budžet pokreta
- [[06-production/CHECKPOINT|CHECKPOINT]]
