---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, pregled-koda, sigurnost, greske, release]
povezano:
  - CHECKPOINT
  - greske-katalog
  - pregled-koda
  - pregled-koda-oblak
  - fps-optimizacija-b24
  - optimizacija-memorija-start-paket
  - reduce-motion-audit-b24
  - zvuk-audit-b24
  - ekonomija-brojevi
  - design-pillars
  - tezina-levela
  - analitika-v2
  - play-console-sutra
  - privacy-policy-draft
ai_sažetak: "Faza 1, 1b, 1c, 1d, 1e, 1f i talas 2 bug i security reviewa grana za sljedeći build. Faza 1 (2026-12-28): 3 važna nalaza u procesu izdavanja (N-01–N-03), 7 sitnih, 1 vjerovatan; release skripte popravljene (N-02 0f672e3, N-05 3c2a3a3, N-03 7decfed). Faza 1b (2026-12-29, integracija bdec5b9: razrješenja konflikata, grane b24-run/arena/journal-season/cosmetics-3/rewarded, popravke integracije): razrješenja su ispravna; 1 važan nalaz (N-12: Brisk odmah ispuni dnevni cilj Endlessa, +20/+40 coina), 7 sitnih, 3 vjerovatna; J2 rewarded je stvarno isključen. Faza 1c (2026-12-29, 6b9a851, ekonomija i Pillar 2): 2 važna nalaza (N-24: sjeme runa se gubi kad se igra ugasi na ekranu plijena; N-28 vjerovatno: zid L20/L25 dok su pomoći isključene), 4 sitna (N-23 vraćanje datuma, N-25 tekst tema, N-26 odbrojavanje Starter Packa, N-27 buy_with_coins); Pillar 2 drži; model prihoda lagani / srednji / jaki ≈ 310 / 640 / 2 900 C dnevno (§ 5a). Faza 1d (2026-12-29, privatnost, Play, spremnost za izdanje): AdMob, Android i tajne u redu; 2 važna (N-29: objavljena politika privatnosti ne opisuje analitiku v2; N-30: ručna lista kapije bez buildova 23/24 i D4), 3 sitna (N-31 verzija 22, N-32 veličina AAB-a, N-33 release APK šalje analitiku); tabela spremnosti u § 6. Faza 1e (2026-12-29, rani review talasa 1 redizajna): U5 Art a0d551e i U0a Shop školjka e545cea bez kritičnih i važnih nalaza za ovaj build; .import svih 157 slika po preporuci; premješteni kod Shopa radi kao prije; 6 sitnih (N-34–N-36 alat za pečenje, N-37 sheet ne zaustavlja skrol ispod — važno prije U2/U3a/U3b, N-38 on_hidden, N-39 testovi). Nastavak 1e: U0b 9c24c11 radi kako piše (dugme u listi i dalje okida na puštanje); 1 važan nalaz na spoju U0a i U0b (N-40: ulaz u Shop zove refresh_shop() dvaput u istom frejmu), 3 sitna (N-41 traka van vidnog dijela liste, N-42 hub_page_left van stabla, N-43 -Prune i folderi jedan u drugom); popravke N-34–N-39 i zastoj #302 su provjerene i riješene (U5 db79c49, U0a 979efa9, kapija b3d45d8). Faza 1f (2026-12-31, QA popravke 4021af9, popravke reviewa 7a66a10, FPS krug 8 d61da47, integracija ba65ddf): Back nigdje ne ostaje zaglavljen i usred runa pauzira; #304 drži (ni GUT ni kapija ne pišu pravi save); prefetch je siguran za thread i ugašen pod testovima, ali nije mjeren na telefonu; N-12–N-28 riješeni osim N-17, N-25, N-26; 1 važan nalaz na spoju Q-02 i U0a (N-44: Back na Shop sheetu zatvori sheet i prebaci hub na Home) i sitni N-45 (Back na pregledu trake) su već riješeni na integraciji (b9cfbbc, 2b95383); otvorena 3 sitna (N-46 skok sata unaprijed, N-47 ručni smoke i pravi save, N-48 tap na splashu). Talas 2 (2026-12-31: U3a 7b440d1, U3b 5617fb0, U4 7431850, U1 6c88a93, prilagodljiva težina 5140ffd): nigdje dupla naplata ni dupla nagrada; Collect N plaća kao N tapova jednim saveom; Pillar 2 drži (Support bez IAP-a ništa ne prodaje); Second wind besplatan, save i JSON provjereni po tipu; N-17 i N-25 riješeni; 3 važna (N-49: brzi tapovi poslije kupovine nivoa traka kupe sljedeći nivo bez viđene potvrde; N-55: hero i portret detalja cvijeta se pri prvom otvaranju ne pojave; N-56: knjiga Journala skoči na ulaznu stranicu), 11 sitnih (N-50–N-54, N-57–N-62). Nastavak (§ 2h, vrh 8037bd2 sa U1): U4-c dd85bf6 bez novih nalaza (has_file, peek_texture i red prefetcha u redu, ali N-55 ostaje i u U4-c); Collect N je sve-ili-ništa i kad se igra ugasi; prilagodljiva težina i U4-c se spajaju bez konflikta; završni status: otvorena 3 važna (N-49, N-55, N-56) i 14 sitnih, N-44 i N-45 riješeni na integraciji. Krug četiri grane (2027-01-01, statički, vrh 66f77d8): Mochi izbačen bez gubitka u saveu i bez ostataka u kodu; tap po defaultu ispravan, ali spoj sa zaštitom N-47 u ui_settings.gd ima konflikt; N-46, N-47 i N-48 riješeni na claude/fix-review-small; U2 Looks bez duple naplate i bez FileAccess na .import, 1 važan nalaz (N-63: s filterom Not yours yet četiri brza tapa kupe i drugu stvar) i 5 sitnih (N-64–N-68). Provjera popravki (2027-01-01, 66f77d8): N-49–N-62 riješeni (U3b 882209e, U1 0b18571, U4 8e05b99, U3a e3a55ae; N-54 za frejm, memorija svjesno ostavljena), #362 i #247 u redu, bez novih nalaza; trail-decor-v2 još bez koda. Trail v2 (2027-01-01, 7dfce50): povrat tačno jednom, bez coin exploita, migracija i vreća ispravni; N-69 važan (testovi nisu prilagođeni, kapija pada), N-70 i N-71 sitni (Looks). Krug 4 (2027-01-01, U2 a9e79f6): N-63–N-68 riješeni, bez nove rupe u kupovini; N-72 sitan (Spotlight pomakne mrežu, bez troška coina). Krug 5 (2027-01-01, Trail fcadea8): N-69 riješen, #486 ispravan na svim putevima rezerve; N-70 riješen samo u API-ju (Looks ga ne koristi), N-71 ostaje za spajanje s U2. Krug 6 (2027-01-01, U2 4dc97b3): N-70, N-71 i N-72 riješeni, bez novih nalaza; spoj na integraciju ima samo konflikt u greske-katalog.md, a Trail v2 ulazi istim spajanjem. Krug 7 (2027-01-02, Garderoba 6cf438e): bez novih nalaza; spoj čist, spojiti poslije U2 4dc97b3. Krug 8 (2027-01-02, UZ 8798938, U0a d9f4f74, Garderoba 57e9bbf): bez novih nalaza; spoj UZ × Garderoba traži git rm ui_redesign_capture.gd. Krug 9 (2027-01-02, Garderoba 12d4101, UZ 043fc3e, U0a 46b8714): N-73 sitno (PriorityLoad reap posla koji vlasnik drži, prazna bina); ostalo ispravno, spoj čist. Faza 2 (2027-01-02, integracija bd2049a..e0909d4): N-74 sitno (statički keš bine izbacuje dijelove druge bine); migracije, RealSaveGuard i zajedničko stanje ispravni. Krug 10 (2027-01-02, Garderoba 12d4101..9109b96): N-73 i N-74 zatvoreni; tekstura iz niti sigurna bez force_sync (izvor Godota 4.7); N-75 i N-76 sitno. Krug 11 (2027-01-02, Garderoba f8afef8, build 1.1.1): N-75 i N-76 zatvoreni; N-77 sitno (povratak na spreman skin u zadnja ~3 frejma pripreme susjeda). Krug 12 (2027-01-02, Garderoba 184ca1f, build 1.1): N-77 zatvoren; bez novih nalaza; sukob samo u katalogu grešaka."
---

# Sljedeći build — bug i security review, faza 1, 1b, 1c, 1d, 1e, 1f, talas 2, krug četiri grane, provjera popravki, Trail v2, krug 4, krug 5, krug 6, krug 7, krug 8, krug 9, faza 2, krug 10, krug 11 i krug 12

> **2026-12-28.** Samo čitanje i probe. Ni u jednoj tuđoj grani ništa nije mijenjano. Popravke dolaze u fazi 2, poslije spajanja na `claude/next-build-integration`.
> **Baza:** `a483b75` (`claude/build24-integration`). Pregledani su vrhovi grana kakvi su bili 2026-12-28 popodne (tabela u § 1).
> **Kako:** na FPS grani je pokrenut skill `code-review` (high), čitanjem kroz `git show <sha>:…`; na ostalim granama pregled je rađen ručno, po istim pitanjima (pozivi, stanje i save, tajming, null, testovi). Security je rađen ručno: tajne, export preseti, skripte, Android pluginovi i manifest, analitika, save, `FileAccess`.
> **Nije ponavljano** ono što već piše u [[06-production/build-23/pregled-koda|pregledu builda 23]] (grana `claude/b23-review-fixes`) i u `build-24/pregled-koda-oblak.md` (grana `origin/cloud/b24-review`).
> Godot u ovoj fazi nije pokretan, jer nijedan nalaz nije trebao igru da se dokaže. Dokazi su `git` i PowerShell probe; svaka je navedena uz nalaz.
> **Faza 1b (2026-12-29):** pregledano ono što faza 1 nije: integracija `claude/next-build-integration-88396f` do `bdec5b9`. Nalazi N-12–N-22, § 2b i § 4b.
> **Faza 1c (2026-12-29):** ekonomija i Pillar 2 cijelog builda na `6b9a851` (integracija poslije popravki faze 1b). Nalazi N-23–N-28 su u § 2c, provjereno u § 4c, model prihoda u § 5a.
> **Faza 1d (2026-12-29):** privatnost, Play pravila i spremnost za izdanje na `6b9a851`. Nalazi N-29–N-33 su u § 2d, tabela spremnosti u § 6.
> **Faza 1e (2026-12-29):** rani review talasa 1 redizajna: U5 Art `a0d551e` i U0a Shop školjka `e545cea`. Nalazi N-34–N-39 su u § 2e. Nastavak istog dana: U0b `9c24c11` i provjera popravki (U5 `db79c49`, U0a `979efa9`, kapija `b3d45d8`); nalazi N-40–N-43.
> **Faza 1f (2026-12-31):** QA popravke `4021af9`, popravke reviewa `7a66a10`, FPS krug 8 `d61da47` i popravke integracije `461e9bf`, `cb5dda9`, `c22bd40`, sve na integraciji `ba65ddf`. Nalazi N-44–N-48 su u § 2f; N-44 i N-45 su na integraciji već riješeni (`b9cfbbc`, `2b95383`).
> **Talas 2 (2026-12-31):** U3a `7b440d1`, U3b `5617fb0`, U4 `9e20c3c` / `7431850`, U1 `6c88a93` i prilagodljiva težina `5140ffd`. Spoj je gledan na vrhu integracije `226b602`. Nalazi N-49–N-62 su u § 2g.
> **Talas 2, nastavak (2026-12-31):** U4-c `dd85bf6`, dublje prilagodljiva težina, Collect N kad se igra ugasi i spoj na `8037bd2` (sa U1 i #245). Bez novih ID-a; završna tabela statusa je na kraju § 2h.
> **Krug četiri grane (2027-01-01):** statički, bez Godota: `remove-mochi` `0e9cecc`, `u2-looks-finish` `78a7434`, `run-tap-default` `7706e19` i `fix-review-small` `b51ee21`. Spoj je gledan na vrhu integracije `66f77d8`. Nalazi N-63–N-68 (svi u U2) su u § 2i; N-46, N-47 i N-48 su riješeni.
> **Provjera popravki (2027-01-01):** U3b `882209e`, U1 `0b18571`, U4 `8e05b99`, U3a `e3a55ae`, U0b `d2c664c` i `11e9730` na integraciji `66f77d8`. Svi N-49–N-62 su riješeni, bez novih nalaza (§ 2j). `trail-decor-v2` je preskočen jer još nema kod.
> **Trail v2 (2027-01-01):** `claude/trail-decor-v2` @ `7dfce50`, statički. Povrat izbačenih ukrasa je tačno jednom, nema coin exploita, a migracija i vreća su ispravne. Nalazi N-69 (važan: testovi nisu prilagođeni, kapija pada), N-70 i N-71 su u § 2k.
> **Krug 4 (2027-01-01):** popravke N-63–N-68 na `claude/u2-looks-finish` `a9e79f6`, statički. Svih 6 je riješeno, bez nove rupe u kupovini. Novi sitni nalaz je N-72 (Spotlight), u § 2l.
> **Krug 5 (2027-01-01):** Trail v2 `fcadea8`, statički. N-69 je riješen, a #486 (restore iz rezerve) je ispravan na svim putevima. N-70 je riješen samo u API-ju (Looks ga još ne koristi). Novih nalaza nema (§ 2m).
> **Krug 6 (2027-01-01):** U2 dopuna `4dc97b3`, statički. N-70, N-71 i N-72 su riješeni, a tiho zatvaranje pop-upa (N-64) je ispravno. Novih nalaza nema. Spoj na integraciju ima samo konflikt u tekstu, u `greske-katalog.md` (§ 2n).
> **Krug 7 (2027-01-02):** Garderoba `6cf438e`, statički. Novih nalaza nema. Spoj na integraciju i sa U2 `4dc97b3` je čist; Garderobu spojiti poslije U2 `4dc97b3` (§ 2o).
> **Krug 8 (2027-01-02):** UZ `8798938`, U0a `d9f4f74` i Trail API Garderobe `57e9bbf`, statički. Novih nalaza nema. Jedini konflikt pri spajanju je UZ × Garderoba, `ui_redesign_capture.gd` (modify/delete), a fajl ostaje obrisan (§ 2p).
> **Krug 9 (2027-01-02):** bina Garderobe `12d4101` (`PriorityLoad`), Collect N UZ `043fc3e` i meni filtera U0a `46b8714`, statički. Jedan nov nalaz, **N-73** (sitno): tuđi `start()` sačeka posao bine koji vlasnik još drži, pa ta bina ostaje prazna uz grešku u logu svaki frejm. Spoj na `e0909d4` je čist (§ 2q).
> **Faza 2 (2027-01-02):** cijela integracija `bd2049a..e0909d4`, statički. Jedan nov nalaz, **N-74** (sitno · izgled): bina Looksa i bina Ormara izbacuju jedna drugoj statički keš dijelova, pa se skin pokaže bez oblaka, latica i pahulja. Migracije (Mochi → boosteri → Trail povrat), `RealSaveGuard` na svih 10 pisača i zajedničko stanje Shop / Looks / Ormar su ispravni (§ 2r).
> **Krug 10 (2027-01-02):** Garderoba `12d4101..9109b96` (PriorityLoad radi jedan posao odjednom, bez `force_sync`; popravke N-73 i N-74), statički i uz izvorni kod Godota `4.7-stable`. N-73 i N-74 su zatvoreni, i za RESIZED i za LowRamMode. Tekstura iz niti je na GL Compatibility sigurna i bez `force_sync`. Dva nova sitna nalaza: **N-75** (otkazane pripreme bine idu u nizu i drže niti poola) i **N-76** (pod LowRamMode `park()` ne oslobađa ništa). Ništa ne blokira kapiju (§ 2s).
> **Krug 11 (2027-01-02, build 1.1.1):** Garderoba `claude/wardrobe-n75-n76` `f8afef8` (popravke N-75 i N-76, povratak ‹, headless bez niti), statički. N-75 i N-76 su zatvoreni: otkazivanje je sigurno, pumpa radi samo dok ima posla, headless promjena ne dira telefon, a atlas Pipa više ne čeka nit. Nov sitan nalaz **N-77**: povratak ‹ u zadnja ~3 frejma pripreme susjeda ostavi slike bine i Pipa susjeda. Uz to brojevi u katalogu (#525 je na integraciji drugi unos) (§ 2t).
> **Krug 12 (2027-01-02, build 1.1):** Garderoba `claude/wardrobe-n75-n76` `184ca1f` (`_ready_art` i `_restore_ready()` za N-77), statički. N-77 je zatvoren, i slučaj iz § 2t i prekid izlaskom iz stabla. `_ready_art` ne smeta N-76. Nema novih nalaza. Spoj na integraciju ima samo sukob u katalogu grešaka: zadržati obje strane (§ 2u).

## 0. Ukratko

- **Kritičnih nalaza nema** ni u fazi 1 ni u fazi 1b. Grane faze 1 ne daju besplatne coine, ne kvare save i ne šalju lične podatke.
- **Važna su 3 nalaza, i sva su u procesu izdavanja, a ne u igri:**
  1. popravke builda 23 nisu ni u jednoj integraciji;
  2. kapija ne provjerava plugin podsjetnika;
  3. novi perf preset će blokirati kapiju čim se podigne version code.
- **Tajni u repou nema.** Keystore, `.env` i `*.local.*` nisu ni u jednoj grani ni u stablu `a483b75`, a `.gitignore` ih pokriva.
- **Kapija AAB-a i dalje je zaključana.** `android-export.ps1 -Preset Aab` bez `release-check.ps1` odbija posao. Novi `PhonePerf` je debug APK s drugim paketom (`com.mergemeadow.game.perf`), a skripta odbija AAB koji sadrži dev scenu. Postojeća rupa: ako se export prekine sa Ctrl+C, okolina terminala ostaje otključana (N-05, popravljeno u `3c2a3a3`).
- **Faza 1b (integracija `bdec5b9`):**
  - razrješenja konflikata u merge commitima su ispravna: nijedno ponašanje nije izgubljeno, nema duplih poziva ni pogrešno zadržane strane;
  - **važan je 1 nalaz:** Brisk start (#18) odmah ispuni dnevni cilj „Endless 2 min” (N-12). Uzrok je spoj s dnevnim ciljevima builda 23;
  - nova rewarded mjesta (J2) su stvarno isključena na tri mjesta, pa besplatnih coina nema. Prije uključivanja treba popraviti N-13 i N-16;
  - ostalo je sitno: izgled u modu za ljevake, testovi, Journal, memorija.
- **Faza 1c (ekonomija i Pillar 2, `6b9a851`):**
  - Pillar 2 drži: nema kazne za propušten dan, nema energije, a pravog novca nema (IAP je isključen). Jedino odbrojavanje (Starter Pack, N-26) je uspavano;
  - **2 važna nalaza:** sjeme iz runa se gubi ako se igra ugasi na ekranu plijena (N-24, postojeće), a lagani i srednji igrač udaraju u zid L20 / L25 dok su pomoći isključene (N-28, model);
  - vraćanje datuma ponovo daje dnevne nagrade (N-23, proba). Sitno je dok nema IAP-a;
  - model prihoda: lagani ~310 C dnevno (63 % iz dnevnih nagrada), srednji ~640, jaki ~2 900. Jaki igrač završi sav besplatni sadržaj za ~3 sedmice, a kupi sve za ~8 (§ 5a).
- **Faza 1d (privatnost, Play, spremnost za izdanje, `6b9a851`):**
  - AdMob, Android i tajne su u redu:
    - prave reklamne jedinice samo u release buildu;
    - pristanak (UMP) prije prve reklame, PG i 13+;
    - target SDK 36 ispunjava Play zahtjev;
    - dozvola za obavještenja tek na „Yes, please";
    - nijedna tajna u 304 commita ni u logovima exporta;
  - **2 važna nalaza:** objavljena politika privatnosti ne opisuje analitiku v2 i build 24, pa je vlasnik mora objaviti prije uploada (N-29). Ručna lista kapije ne zna za build 23 i 24, ni za D4 (N-30);
  - sitno: verzija je još 22 / 1.0.3 (N-31), veličina AAB-a nema prag (N-32), a release APK šalje analitiku (N-33). N-07 (zvukovi `pending`) je i dalje otvoren;
  - tabela spremnosti je u § 6.
- **Faza 1e (rani review talasa 1 redizajna):**
  - **U5 Art (`a0d551e`):**
    - `.import` svih 157 slika je po preporuci: UI i fx Lossless, scena sezone ASTC 4×4 HQ, sve bez mipmapa;
    - skripta čeka čuvara, koristi privremeni APPDATA i gasi samo svoj Godot;
    - nema `FileAccess` na `res://` asset, a u igri U5 ne dodaje kod;
    - 3 sitna nalaza u alatu: nepoznat format tiho postane ASTC (N-34), zastarjele slike ostaju u AAB-u (N-35), a greška pri čitanju čuvara znači „može" (N-36);
  - **U0a Shop školjka (`e545cea`):**
    - premješteni kod kupovina radi kao prije: zaštite, save, analitika, IAP isključen, dodir;
    - novi zajednički dijelovi imaju 2 uspavane greške. Najvažnija: otvoren sheet ne zaustavlja skrol stranice ispod (N-37), a mora se popraviti prije nego što ga U2, U3a ili U3b koriste. Druga: brz treći tab preskoči `on_hidden()` (N-38);
    - novi testovi ne pokrivaju uspjeh kupovine ukrasa ni pravi dodir preko sheeta (N-39);
  - **U0b Zajedničko (`9c24c11`):**
    - dugme u skrol listi i dalje okida na puštanje. `action_on_release`, traka (`attach_rail`), `PartMotion` (shader kao resurs), kapa ambijenta i fanfara kupljene sezone rade kako piše, a testovi mogu pasti;
    - **važan je 1 nalaz, i to na spoju s U0a:** ulaz u Shop zove `refresh_shop()` dvaput u istom frejmu (N-40);
    - sitno i uspavano: traka van vidnog dijela liste i dalje hvata dodir (N-41), a `hub_page_left` pri izlasku iz huba stiže kad je stranica van stabla (N-42);
    - Settings još ne javlja promjenu Reduce motiona novim pokretima (`u0b-shared.md` § Za UZ, tačka 1). To mora ući s U1 i U4;
  - **popravke:** N-34–N-39 i zastoj #302 su riješeni (U5 `db79c49`, U0a `979efa9`, kapija `b3d45d8`). Popravka N-35 je ostavila jednu sitnicu: `-Prune` i folderi jedan u drugom (N-43).
- **Faza 1f (QA popravke, popravke reviewa, FPS krug 8, integracija `ba65ddf`):**
  - **Back (Q-02):**
    - nijedno stanje ne ostaje zaglavljeno, a usred runa Back pauzira;
    - **važan je 1 nalaz, na spoju s U0a:** Back na otvorenom Shop sheetu zatvori sheet i odmah prebaci hub na Home (N-44). Pogađa i sheetove U3a, U1 i U3b;
    - sitno: na Homeu jedan Back zatvori i pregled trake i Boosts sheet (N-45);
    - oba su na integraciji već riješena (`b9cfbbc` #242, `2b95383` #243). Ovaj review ih je našao nezavisno, na starijem vrhu `ba65ddf`;
  - **#304:** nijedan put kroz GUT ni kapiju ne piše i ne briše pravi save, a kapija i dalje pada na svaki kod ≠ 0. Rupa je samo smoke pokrenut ručno (N-47);
  - **FPS krug 8:**
    - prefetch je siguran za thread (rezultat se uzima jednom, nema statičkog koda koji dira autoloade) i ugašen je pod svim testovima;
    - na telefonu nije mjeren, ni hladan start ni D4;
    - tap na splashu može pogoditi dugme Homea (N-48, postojalo i prije);
  - **popravke reviewa:**
    - N-12–N-28 su riješeni, osim N-17 (U4), N-25 (U1) i N-26 (uspavano);
    - N-23 („dan igre") ima posljedicu: poslije skoka sata unaprijed dnevne nagrade stoje dok pravi datum ne stigne (N-46, odluka vlasnika);
  - popravke integracije `461e9bf`, `cb5dda9` i `c22bd40` su u redu.
- **Talas 2 (U3a, U3b, U4, U1, prilagodljiva težina):**
  - **ekonomija:**
    - nigdje nema duple naplate ni duple nagrade;
    - Collect N plaća isto kao N tapova, jednim saveom;
    - Loot Burst ne prodaje ono što se ne može iskoristiti;
    - Second wind je besplatan i bez reklame;
  - **Pillar 2:** bez IAP-a Support ništa ne prodaje za novac. Tekst „not available in your country yet" nije tačan (N-51);
  - **save i JSON:** `season_fail_streak` i `second_wind_steps` se provjeravaju po tipu i ograničavaju;
  - **3 važna nalaza:**
    - U3b: brzi tapovi poslije kupovine nivoa traka kupe i sljedeći nivo, a potvrda se ne vidi (N-49);
    - U4-b: hero sezone i portret u detalju cvijeta se pri prvom otvaranju ne pojave (N-55);
    - U4-a: swipe koji se vrati ili zatvaranje Settingsa vraća knjigu Journala na ulaznu stranicu (N-56);
  - **sitno:**
    - potvrde: tri odvojena mehanizma potvrde kupovine (N-50, N-59);
    - Free coins red po imenu funkcije (N-52, uspavano);
    - nepreuzeti zahtjevi threada u tri paketa (N-53);
    - performanse: pregled traka van budžeta (N-54), zaglavljena priprema pop-upa (N-62);
    - „Not found yet" i Back (N-57);
    - pop-up sezone: dugme kupovine na dodir (N-58), poruke kupovine se ne crtaju (N-60), Pipov nalaz (N-61);
  - **ranije stavke:** N-17 je riješen uklanjanjem starog reda Journala, a N-25 novim opisima tema u U1;
  - **#413:** test koji se ne učita sada obara GUT kapiju (exit 5), bez lažnih uzbuna.
  - **nastavak (§ 2h):**
    - U4-c (`dd85bf6`): topli tap više ne čeka sliku tiera, a keš `has_file` i red prefetcha su u redu. N-55 ostaje i u U4-c, pa ga popraviti na toj verziji;
    - Collect N je sve-ili-ništa i kad se igra ugasi;
    - prilagodljiva težina i U4-c se na `8037bd2` spajaju bez konflikta;
    - završni status: otvorena su **3 važna (N-49, N-55, N-56)** i 14 sitnih, a N-44 i N-45 su riješeni na integraciji.

## 1. Pregledane grane

| Grana | Vrh | Šta je u igri (van `dev/`) | Pregled |
|---|---|---|---|
| `claude/game-fps-opt-b656cb` | `dc47aac` | `ui_pip.gd` (skriven rig, čuvani pogledi, prioritet atlasa), polje i cvijeće, oblačić i kartica poklona, ambijent, Arena bake, postepena gradnja pozadine | skill `code-review` + ručno |
| `claude/fps-f3-wardrobe-save` | `f3ec60e` | `cosmetics.gd`: odgođen save Ormara | ručno |
| `claude/opt-mem-start-pkg-33cc01` | `ca6e465` | `GlyphCacheTrim`, susjedne stranice u threadu, `_reap_abandoned`, `exclude_filter` AAB-a | ručno |
| `claude/opt-mem-decisions` | `b5a2ae8` | + D4 `LowRamMode` (`item_preview`, `run_controller`, `ui_pip`) | ručno |
| `claude/reduce-motion-gaps-4ee6ea` | `0c1d8a0` | `UiMotion` u 15 animacija, `settings_screen._cover_below`, `home_stage_hint` | ručno |
| `claude/audio-z3-z4` (sadrži `audio-opt-b24` `97c88de`) | `cce8efa` | `audio_manager.gd` (zaštita fanfare, `stack_db`), `sounds.json` | ručno |
| `claude/redesign-sfx-dc426e` | `0a903cf` | 4 nova efekta + ambijent u `sounds.json` (još nisu u kodu igre) | ručno |
| `claude/redesign-godot-perf-15636b` | `6180ac9` (novi vrh poslije `16b7fc7`) | samo dev alati; preset „Android Phone Perf", `android-export.ps1`, `phone-perf-run.ps1` | ručno, security |
| build 23 + 24 (`master...a483b75`) | `a483b75` | samo ono što prethodni pregledi nisu pokrili: WIP commit `a483b75` (vijenac ispod taglinea), Android pluginovi i manifest, `release-check.ps1`, analitika | ručno, security |
- **Krug četiri grane (2027-01-01, § 2i):**
  - **Mochi izbačen** (`0e9cecc`): save se migrira bez gubitka (mochi postaje Pip), ništa plaćeno ne nestaje i nigdje ne ostaje poziv uklonjenog koda. Spoj je bez konflikta;
  - **tap po defaultu** (`7706e19`): migracija settings.cfg i tap u lekcijama su ispravni. Pri spajanju je pravi konflikt u `ui_settings.gd` sa zaštitom N-47, pa treba zadržati oba (§ 3);
  - **N-46, N-47 i N-48 su riješeni** (`b51ee21`):
    - dan igre se odmrzne bez dodatne nagrade (svaki dan najviše jednom);
    - dev skripte ne pišu pravi save;
    - tap na splashu ne stigne do Homea;
  - **U2 Looks** (`78a7434`): nema duple naplate, coini ne idu ispod nule, nema `FileAccess` na `.import`, Pillar 2 drži, a `453ff2d` je ispravan. Nalazi:
    - **1 važan:** N-63, s filterom „Not yours yet" četiri brza tapa kupe i drugu stvar;
    - 5 sitnih: N-64–N-68;
  - popravke talasa 2 koje su na integraciji (`882209e`, `0b18571`, `8e05b99`, `e3a55ae`) ovaj krug nije provjeravao.
- **Provjera popravki talasa 2 (2027-01-01, § 2j):**
  - svih 14 nalaza N-49–N-62 je riješeno na integraciji `66f77d8`. N-54 je riješen za frejm, a memorija pregleda je svjesno ostavljena;
  - #362 (brojač novčića huba) i #247 su u redu;
  - novih nalaza nema;
  - `trail-decor-v2` još nema kod, pa je preskočen.
- **Trail v2 (2027-01-01, § 2k):**
  - povrat Mushroom Rings i Bunting Flags ide tačno jednom (dvostruko učitavanje, pad, `.tmp` / `.bak`, novija verzija savea), u istom snimanju kao brisanje stvari. Nema coin exploita, a cloud i import puta nema;
  - migracija, API, vreća i sezonski filter su ispravni. Po frejmu nema posla koji raste s brojem ukrasa;
  - **N-69 (važno):** commit ne dira testove. 2 GUT testa i 4 smokea padaju, a testovi povrata iz speca ne postoje, pa je kapija izdanja blokirana;
  - N-70 i N-71 su sitni (Looks: zaključani sezonski ukras; `MULTI_WEAR_SLOTS` pri spajanju s U2).
- **Krug 4 (2027-01-01, § 2l):**
  - N-63–N-68 su riješeni na U2 `a9e79f6`. N-63: kupljena kartica ostaje na mjestu do sljedećeg izbora, a tapovi 3 i 4 je samo obuku. Pop-up, kategorija i Sir Pip su sigurni, a pretrage nema;
  - smoke `looks_review_fixes_smoke` šalje pravi `InputEventScreenTouch` (`TouchDrive`);
  - novi N-72 je sitan: nestanak Spotlighta pomakne mrežu, pa brzi tap otvori pop-up druge stvari, bez kupovine.
- **Krug 5 (2027-01-01, § 2m):**
  - #486: restore iz `.tmp` ili `.bak` više ne gazi snimanje iz učitavanja. Provjereni su svi putevi rezerve, a pokvaren glavni save se i dalje spašava;
  - N-69 je riješen: 6 testova povrata s pravim fajlom, 21 GUT test Trail v2, prilagođeni stari testovi i 9 smokeova;
  - N-70 je riješen samo u API-ju (`cosmetic_locked_reason`, `is_cosmetic_for_sale`). Looks ga još ne koristi, pa se radi pri spajanju s U2, zajedno s N-71.
- **Krug 6 (2027-01-01, § 2n):**
  - N-71: prekidač On/Off uključuje samo kupljen ukras iz kataloga. „Wearing" čita listu uključenih, pa je tačan i poslije povrata i poslije migracije;
  - N-70: zaključan sezonski ukras nema cijenu ni potvrdu, ni na kartici ni u pop-upu (ni kroz ‹ ›), a tap kaže razlog;
  - N-72: Spotlight ostaje do sljedećeg izbora. Tiho zatvaranje pop-upa (N-64) je ispravno;
  - spoj `4dc97b3` na integraciju `5b3470a` ima samo konflikt u `greske-katalog.md` (zadržati oba bloka). Istim spajanjem ulazi i Trail v2.
- **Krug 7 (2027-01-02, § 2o):**
  - Garderoba `6cf438e`: tap odmah obuče i snima jednom, uskoro. Brzi tapovi ne ostavljaju dva izbora u slotu ni nekupljenu stvar;
  - zatvaranje usred animacije, Back (samo Ormar, ne polje) i link „+N more" su ispravni. Mrtvih tapova, ostataka Mochija, `FileAccess` na `res://` i konstanti 1633 / 1920 nema;
  - spoj je čist. Redoslijed: poslije U2 `4dc97b3`, jer vrh nosi stare smokeove Looksa.
- **Krug 8 (2027-01-02, § 2p):**
  - UZ: niko ne puni obrisani ambijent ni obrisane capture skripte. 4 zvuka bez `"pending"` se puštaju u kodu, a budžet (7 927 / 8 192 KB) je isti;
  - U0a `is_fully_open()`: isti izraz koji je igra već koristila, pa se ponašanje igre ne mijenja; smokeovi čekaju ispravno;
  - Garderoba `5de836b`: pravi `set_trail_enabled` (vlasništvo, slot i „već tako" provjerava Cosmetics), bez dvostrukog slušaoca;
  - spoj: sve čisto osim UZ × Garderoba (`ui_redesign_capture.gd`, modify/delete → `git rm`).
- **Krug 9 (2027-01-02, § 2q):**
  - **N-73** (sitno): `PriorityLoad._reap_done` sačeka i posao koji vlasnik još drži, a `is_done()` tada pita WorkerThreadPool za nepoznat ID i zauvijek vraća `false`. Bina tog skina (Ormar ili pop-up Looksa) ostaje prazna, a „Invalid Task ID" ide u log svaki frejm. Rijetko: dvije bine, jedan frejm;
  - ostalo kod `PriorityLoad` je ispravno: threadovi, textura do `force_sync`, zatvaranje prije kraja, brza otvaranja i prewarm runa;
  - Collect N (#374): cijeli zbir u zraku od tapa, svaki cvijet skida svoj iznos, kraj tačno na novčaniku i kad Journal ode; meni filtera (#522) je na z 19.
- **Faza 2 cijele integracije (2027-01-02, § 2r):**
  - **N-74** (sitno · izgled): `LookStagePip._atlas_cache` je statički, a `_ready_key` je po bini. `park()` i LRU jedne bine izbace skin druge, pa `prepare` izađe („spreman") i `_apply_ready` sakrije dijelove. Tok je čest: pop-up X → Ormar → pop-up X. Uz LowRamMode isto i bez Ormara (postojeće od U2);
  - migracije savea: redoslijed u kodu je Mochi (u memoriji) → boosteri (snimi) → Trail povrat (snimi). Ishod ne zavisi od redoslijeda, povrat je idempotentan, a #486 i save iz novije verzije su pokriveni;
  - `RealSaveGuard`: svih 10 pisača u `user://` ga pita, a grane poslije N-47 ne dodaju nov pisač;
  - Shop, Looks i Ormar dijele kozmetiku kroz iste metode i signale. Obrisane klase i Mochi funkcije nigdje nisu pozvane; jedino `fps_spike_probe` (dev) zove obrisane metode Ormara.
- **Krug 10 (2027-01-02, § 2s):**
  - N-73 i N-74 su zatvoreni u `b2a643c`, uključujući RESIZED i LowRamMode. Testovi za oba padaju na starom kodu;
  - izbacivanje `force_sync` je ispravno. Na GLES3 tekstura iz niti dobije RID odmah, a inicijalizaciju izvrši prvi poziv RenderingServera s glavnog threada (`flush_if_pending`), prije svake upotrebe. „t is null" daje samo dummy renderer (`RID_PtrOwner` bez thread-safe);
  - **N-75** (sitno · performanse): napuštene pripreme se ne otkazuju, a uz mutex blokiraju niti poola. Zadnji skin, atlas Pipa i async snimanje čekaju;
  - **N-76** (sitno · LowRam): `park()` pusti samo rječnike, a VRAM i dalje drže `PartMotion` i slike bine. Zato `b2a643c` gradi atlas iznova pri svakom otvaranju;
  - VRAM je ~2,6 MB po bini (slike ≤2,3 MB + atlas ≤0,33 MB), a `_ready_cache` ne dodaje ništa. Binu s teksturama iz niti ne vrti nijedan automatski test, nego samo smokeovi u prozoru i telefon.
- **Krug 11 (2027-01-02, § 2t, build 1.1.1):**
  - N-75 je zatvoren u `f8afef8`: red na glavnom threadu, `cancel()` (posao iz reda se ne pokrene, rezultati posla u toku se puste kad se sačeka) i pumpa samo dok posao postoji. Atlas Pipa više ne čeka nit;
  - N-76 je zatvoren: skrivena bina pod LowRam pušta slike, teksture i mreže. Ponovno otvaranje crta mint podlogu dok se ne pripremi (nije crna) i ne učitava dvaput;
  - headless bez niti dira samo `if not use_threads`;
  - **N-77** (sitno · izgled): povratak ‹ na spreman skin pokriva samo rani prozor. U zadnja ~3 frejma pripreme susjeda bina ostane sa slikama i Pipom susjeda;
  - komentari upućuju na katalog #525–#528, koji grana ne upisuje, a #525 je na integraciji drugi unos.
- **Krug 12 (2027-01-02, § 2u, build 1.1):**
  - N-77 je zatvoren u `6a115bd` i `a99b49a`: povratak na spreman skin vrati slike i skin Pipa iz `_ready_art`, a kad je bina već na spremnom skinu, ništa ne radi. Test pokriva kasni prozor iz § 2t;
  - `_ready_art` se pod LowRam pušta zajedno sa svim ostalim, a bez LowRama drži iste teksture kao `_sky`, `_back` i `_front`;
  - spoj na `e25a47d`: tekstualni sukob samo u `greske-katalog.md` (#525–#526 integracija, #527–#531 grana), zadržati obje strane.

## 2. Nalazi

| ID | Težina | Grana · commit | Gdje | Šta | Status |
|---|---|---|---|---|---|
| N-01 | **važno** | `claude/b23-review-fixes` `3d428b0` | integracija | popravke #130–#134 builda 23 nisu ni u b24 ni u sljedećoj integraciji | potvrđeno (git) |
| N-02 | **važno** · security/release | build 24 `a483b75` | `scripts/release-check.ps1:177-199` | kapija ne provjerava plugin `MeadowNotify` (podsjetnici) | **popravljeno** `0f672e3` (proba) |
| N-03 | **važno** · release | `redesign-godot-perf` `6180ac9` | `game/export_presets.cfg:1016`, `release-check.ps1:124-125` | 4. Android preset s `version/code=22` ruši kapiju pri podizanju koda | **popravljeno** na perf grani `7decfed` (proba) |
| N-04 | sitno | `opt-mem-start-pkg` `b5a2ae8` | `scripts/package-analysis/run_bench.ps1:27-38` | bench ostavlja `APPDATA` i `MM_*` u terminalu | potvrđeno (proba) |
| N-05 | sitno · security (postojeće) | master / b22 | `release-check.ps1:147-150`, `android-export.ps1:56-59` | `MM_RELEASE_GATE=1` i lozinka keystorea ostaju u okolini terminala | **popravljeno** `3c2a3a3` (proba: 8/16 pada na starom kodu) |
| N-06 | sitno | b23 fixes ↔ opt-mem ↔ FPS ↔ sfx | `docs/05-technical/godot/greske-katalog.md` | brojevi u katalogu grešaka se sudaraju (#128–#134) | potvrđeno (git) |
| N-07 | sitno · test | `redesign-sfx` `0a903cf` | `game/scripts/dev/audio_smoke.gd:132-148`; `sounds.json` „ambience" | `pending` gasi provjeru poziva; ambijent ide u AAB bez ijednog poziva | potvrđeno (čitanje) |
| N-08 | sitno · privatnost/podaci | `redesign-godot-perf` `6180ac9` | `game/scripts/autoload/analytics.gd:50` | perf APK šalje analitiku na produkcijski Aptabase ključ | potvrđeno (čitanje) |
| N-09 | sitno | `game-fps-opt` `dc47aac` | `game/scripts/visual/lane_background.gd:64, 219, 287` | `finish_theme` može prepisati noviji `apply_theme` | potvrđeno (čitanje), danas uspavano |
| N-10 | sitno | `game-fps-opt` `dc47aac` | `game/scripts/camp/arena_chip_bake.gd:94` | bake čipova se može pokrenuti dvaput poslije izlaska i povratka u stablo | potvrđeno (čitanje), danas uspavano |
| N-11 | sitno | build 24 `a483b75` | `game/scripts/dev/field_pip_life_smoke.gd:199` | smoke pada i bez novih grana (prijave dvije sesije) | **vjerovatno** (nije pokretano ovdje) |
| N-12 | **važno** · ekonomija | `b24-run` `55bade4` (#18) × build 23 G1 `5171ddd`, spojeno u `512f54d` | `game/scripts/autoload/game_state.gd:2236` | Brisk start odmah ispuni dnevni cilj „Endless 2 min" (+20 coina, i ide u bonus za sva tri) | **riješeno** · `7defe27` (A/B) |
| N-13 | sitno (postojeće) · **važno prije uključivanja J2** | build 21 (Double/Revive); `b24-rewarded` `540eec1` | `ad_manager.gd:439-462`; `shop_screen.gd:255-259, 290`; `level_path_reward_popup.gd:237-254`; `loot_screen.gd:411` | reklama koja se učitava ne može se otkazati, a nagradu isplaćuje ekran; kad ekran ode, reklama iskoči kasnije i ne plati ništa | **riješeno** · `0b311f3` |
| N-14 | sitno · izgled (plaćena stvar) | `b24-cosmetics-3` `d1ff52e` × `b24-arena` K11 `fb461f0` | `run/run_trail_decor.gd:14`, `visual/ui_run.gd:116-122` | mod za ljevake: traka napretka i mali Pip prekrivaju kupljeni ukras staze | **riješeno** · `155c43b` (A/B) |
| N-15 | sitno · test | `b24-arena` C7 `b2445df` / `17e86c5` | `game/scripts/dev/arena_pour_light_smoke.gd:98-100` | smoke traži `Art`, a crtež je sada `Tilt/Art`; pada uvijek, pa popravka FIX-TEL-3 nema živ test | **riješeno** · `27d202b` |
| N-16 | sitno · uspavano (J2 isključen) | `b24-rewarded` `540eec1` | `game/scripts/monetization/rewarded_spots.gd:85-102` | vraćanje datuma na telefonu ponovo daje dnevni limit „Free coins" | **riješeno** · `f3cae02` / `55c5657` |
| N-17 | sitno · izgled | integracija `e3dd1d2` (oblak #6) | `game/scripts/ui/collection_journal_row.gd:183` | bedž „This week" se crta preko zalijepljenog zaglavlja sezone (z 3 > 2) | **riješeno** · U4-b `7431850` (red uklonjen) |
| N-18 | sitno · izgled | `b24-journal-season` `3b0d348` (#15) | `game/scripts/ui/season_field.gd:780`, `season_field_pip.gd:245` | poslije Ormara Pip ostane u stanju „drži nalaz" praznih šapa do 20 s | **riješeno** · `67d666b` (A/B) |
| N-19 | sitno · memorija | spoj `1b12e1d` (cosmetics-3 × opt-mem D4) | `game/scripts/ui/item_preview.gd:371` | slike ukrasa staze u pregledu ne poštuju `LowRamMode` / `near_hub_page` | **riješeno** · `6516fdd` (A/B) |
| N-20 | sitno · podsjetnici | integracija `597d7eb` (oblak #10) | `game/scripts/autoload/reminders.gd:97, 103` | popravka „Back s Homea zakaže podsjetnik" možda ne radi na Androidu: plugin je ugašen prije `_exit_tree` | **riješeno** · `c40e423` + `cb5dda9` |
| N-21 | sitno · izgled | `b24-arena` K11 `fb461f0` | `visual/ui_run.gd:108`, `run/run_controller.gd:2187` | mod za ljevake: poruka plijena („+N") prekriva cvijet cilja na traci | **riješeno** · `155c43b` (A/B) |
| N-22 | sitno · test | integracija `de623f5` (#2), `73f2e2a` (#11b) | `journal_detail_smoke` korak 7b; provjera keša `FlowerAssets` | dvije nove provjere ne mogu pasti ni bez popravke | **riješeno** · `d2aa691` (A/B) |
| N-23 | sitno · ekonomija | integracija `6b9a851` (build 23 G1–G4, Arena, weekly) | `game_state.gd:2551, 2560`; `daily_gift.gd:207`; `daily_goals.gd:63, 84`; `arena.gd:69` | vraćanje datuma ponovo daje dnevni sanduk, Pipov poklon, nove ciljeve i strop Arene | **riješeno** · `55c5657` (vidi N-46) |
| N-24 | **važno** · gubitak plijena (postojeće) | integracija `6b9a851` (od F3) | `game_state.gd:2186, 742, 2477` | sjeme runa i udvostručeno sjeme nisu u saveu dok igrač ne tapne Camp ili Retry; gašenje igre na ekranu plijena ih briše | **riješeno** · `479ac74` |
| N-25 | sitno · tekst | integracija `6b9a851` | `monetization_config.gd:166-196` | „Cosmetic only — no extra loot" na temama koje donose punu sezonu i ~5 780 C | **riješeno** · U1 `1a3a7f3`, na integraciji `8037bd2` |
| N-26 | sitno · Pillar 2, uspavano | integracija `6b9a851` | `monetization_config.gd:116, 139`; `visual/ui_shop_v2.gd:250` | Starter Pack: odbrojavanje 7 dana i „Expired" (FOMO) kad se IAP vrati | otvoreno (uspavano) |
| N-27 | sitno · uspavano | integracija `6b9a851` (postojeće) | `economy/cosmetics.gd:61` | `buy_with_coins` daje IAP stvar s cijenom 0 besplatno | **riješeno** · `5009a2e` |
| N-28 | **važno** · balans | integracija `6b9a851` (prekidači BAL-01) | `data/run_levels/levels.json` → `assist` | lagani igrač nikad ne pređe L20, srednji nikad L25 (pomoći isključene) | **riješeno** · `7be7e33` (+ #411 `5140ffd`) |
| N-29 | **važno** · privatnost, Play | `master` `cc6643d` × integracija `6b9a851` | `privacy/index.html`; `analytics_events.gd:221-469, 690` | objavljena politika privatnosti ne opisuje analitiku v2 i build 24 (ekonomija, zarada reklama, ishod pristanka …) | potvrđeno (poređenje) |
| N-30 | **važno** · kapija | integracija `6b9a851` | `scripts/release-check.ps1:42, 204-232` | ručna lista za telefon nema nijednu stavku buildova 23 i 24; D4 se ne provjerava na uređaju | potvrđeno (čitanje) |
| N-31 | sitno · izdanje | integracija `6b9a851` | `export_presets.cfg:47-48, 548-549, 782-783`; `release-check.ps1:137-146` | verzija je 22 / „1.0.3" i kapija bi je pustila (plan: 23 / 1.1) | potvrđeno (čitanje) |
| N-32 | sitno · izdanje | integracija `6b9a851` | `release-check.ps1:201-202` | nema praga ni poređenja za veličinu AAB-a | potvrđeno (čitanje) |
| N-33 | sitno · podaci | integracija `6b9a851` | `analytics_events.gd:116-117` | release APK (emulator, proba) šalje analitiku kao prava igra | potvrđeno (čitanje) |
| N-34 | sitno · alat, test | U5 `a0d551e` | `scripts/dev/redesign_bake.gd:396, 399`; `redesign_common_art_smoke.gd:45-49` | nepoznat format uvoza (greška u kucanju) tiho postane ASTC; smoke poredi `.import` samo sa `_bake.json` istog alata | **riješeno** · `db79c49` |
| N-35 | sitno · alat, veličina | U5 `a0d551e` | `scripts/dev/redesign_bake.gd:149-153` | puno pečenje zadrži stavke i PNG-ove za izbačen ili preimenovan art; idu u AAB, a test ne pada | **riješeno** · `db79c49` (ostatak: N-43) |
| N-36 | sitno · proces | U5 `a0d551e` | `scripts/redesign-bake.ps1:48, 52, 75-79` | greška pri čitanju `state.json` računa se kao `ok_godot: true` | **riješeno** · `db79c49` (i u `redesign-bench.ps1`: `b3d45d8`) |
| N-37 | sitno danas · **važno prije U2 / U3a / U3b** | U0a `e545cea` | `ui/shop/shop_sheet.gd:69, 113-114, 192-196`; `ui/touch_scroller.gd:52-58, 88-91` | otvoren sheet ne zaustavlja skrol stranice ispod (`TouchScroller` čita dodir u `_input`); `open()` usred zatvaranja se gubi | **riješeno** · `979efa9` |
| N-38 | sitno · uspavano | U0a `e545cea` | `ui/shop_screen.gd:199, 204, 225-229` | brz treći tab ubije prelaz, pa stranica koja izlazi ne dobije `on_hidden()` | **riješeno** · `979efa9` |
| N-39 | sitno · test | U0a `e545cea` | `test/unit/test_shop_purchase_flow.gd:19-36, 98-101, 164-166`; `scripts/dev/shop_shell_smoke.gd:70-71, 219, 416-432` | grana uspjeha kupovine ukrasa, IAP povratni pozivi i pravi dodir preko sheeta / na dugme nisu testirani | **riješeno** · `979efa9` |
| N-40 | **važno** · performanse (spoj) | U0b `9c24c11` × U0a `979efa9` | `meta/meta_hub_controller.gd:407, 411`; `ui/shop_screen.gd:336-345, 383-392` | ulaz u Shop zove `refresh_shop()` dvaput u istom frejmu (`refresh_for_meta_hub`, pa `hub_page_entered`) | potvrđeno (čitanje); trošak **vjerovatno** |
| N-41 | sitno · uspavano | U0b `9c24c11` | `ui/touch_scroller.gd:138`; `ui/swipe_pager.gd:184-194` | traka odskrolana van liste (i stranica pod pokrovom) i dalje hvata dodir i blokira swipe huba | potvrđeno (čitanje) |
| N-42 | sitno · uspavano | U0b `9c24c11` | `meta/meta_hub_controller.gd:1009-1014` | pri izlasku iz huba `hub_page_left` stiže kad je stranica van stabla; tween i `get_tree()` tu ne rade | potvrđeno (čitanje, dokumentacija Godota) |
| N-43 | sitno · alat | U5 `db79c49` | `scripts/dev/redesign_bake.gd` (`stale_pngs`, `_find_pngs`) | `-Prune` briše tuđe slike kad je `out` jednog manifesta iznad foldera drugog | potvrđeno (čitanje) |
| N-44 | **važno** · UX (spoj) | integracija `ba65ddf` (Q-02 `a0ffd14` × U0a `979efa9`) | `ui/shop/shop_sheet.gd:361`; `autoload/back_nav.gd:80-99, 155` | Back na otvorenom Shop sheetu zatvori sheet i odmah prebaci hub na Home (sheet ne zove `note_back_handled`); pogađa i sheetove U3a, U1 i U3b | **riješeno** · `b9cfbbc` (#242, na integraciji) |
| N-45 | sitno · UX (spoj) | U3b `5617fb0` × integracija `ba65ddf` | `ui/main_menu.gd:1008` (`ba65ddf`), `:1839-1844` (`5617fb0`) | na Homeu jedan Back zatvori i pregled trake i Boosts sheet ispod njega | **riješeno** · `2b95383` (#243, na integraciji) |
| N-46 | sitno · dnevne nagrade (rijetko, duga posljedica) | popravke reviewa `55c5657` | `autoload/game_state.gd:146, 1189, 2617` | poslije skoka sata unaprijed dnevne nagrade stoje dok pravi datum ne stigne | **riješeno** · `cbb8f6c` (`claude/fix-review-small`, na integraciji `66f77d8`; § 2i) |
| N-47 | sitno · proces (postojeće) | integracija `ba65ddf` | `test/save_guard.gd`; 14 skripti u `scripts/dev/` | zaštita pravog savea važi samo za GUT; smoke pokrenut ručno piše pravi save | **riješeno** · `68822de` (`claude/fix-review-small`, na integraciji `66f77d8`; § 2i) |
| N-48 | sitno · dodir (postojeće) | integracija `ba65ddf` (krug 8 skraćuje prozor) | `meta/meta_hub_controller.gd:314`; `autoload/scene_router.gd:98-103` | tap na splashu može pogoditi dugme Homea poslije prvog frejma | **riješeno** · `2e76e41` (`claude/fix-review-small`, na integraciji `66f77d8`; § 2i) |
| N-49 | **važno** · ekonomija u igri, UX | U3b `c342a00` (`226b602`) | `ui/boosts/boost_track_card.gd:226-255`; `ui/boosts/boost_track_sheet.gd:448-483`; `ui/shop_buy_button.gd:65-73, 113-131` | za 0,6 s „✓ Lv N" dugme se može tapnuti: treći tap naoruža nevidljivu potvrdu, četvrti kupi sljedeći nivo | **riješeno** · `882209e` (na integraciji `66f77d8`; § 2j) |
| N-50 | sitno · UX | U3b `c342a00` | `boost_track_card.gd:29, 226-236`; `boost_track_sheet.gd:58, 448-459` | potvrda traka mimo `ShopPurchaseFlow`: preživi promjenu taba, više potvrda istovremeno | **riješeno** · `882209e` (u Shopu; Home ima svoj token; § 2j) |
| N-51 | sitno · tekst (Pillar 2 iskrenost) | U3a `5df5f69` | `visual/ui_shop_boosters.gd:107, 109` | bez IAP-a: „not available in your country yet", a IAP je isključen svugdje | **riješeno** · `e3a55ae` (§ 2j) |
| N-52 | sitno · uspavano (J2, U2) | U3a `5df5f69` | `ui/shop/shop_page_support.gd:21, 61-70` | Free coins red se seli po imenu funkcije Looksa; preimenovanje u U2 = dva reda, jedna reklama plati dvaput | **riješeno** · `e3a55ae` (vlasnik reda `FREE_COINS_PAGE`; U2 ga prebaci na `support`; § 2j) |
| N-53 | sitno · thread / memorija | U3b `c342a00`, U4 `9e20c3c` / `7431850`, U1 `1a3a7f3` | `boost_track_sheet.gd:244-260`; `boost_stage_run.gd:1018-1047`; `journal/journal_page.gd` `begin()`; `shop/season_sheet.gd:447-494` | `load_threaded_request` bez `load_threaded_get` (keš prvi, prekinut skok ili fokus) | **riješeno** · `882209e`, `0b18571`, `8e05b99` (§ 2j) |
| N-54 | sitno · performanse | U3b `c342a00` | `boost_track_card.gd:281-310`; `BoostTrackSheet.for_host` | kartica sama gradi cijeli sheet pregleda van budžeta huba; Shop i Home drže po jedan | **riješeno za frejm** · `882209e`; memorija (5,2 MB po sheetu) svjesno ostavljena (§ 2j) |
| N-55 | **važno** · izgled | U4-b `7431850` (`226b602`) | `ui/flower_detail_sheet.gd:1125-1139, 1186-1194, 1240`; `visual/ui_journal.gd:700-701` | hero sezone, portret i uglovi detalja cvijeta se pri prvom otvaranju ne pojave (`_process` nikad ne pita `tex()`) | **riješeno** · `8e05b99` (na U4-c verziji; § 2j) |
| N-56 | **važno** · UX | U4-a `9e20c3c` (`226b602`) | `ui/collection_journal.gd:275-276, 296-321`; `ui/swipe_pager.gd:310-330`; `meta/meta_hub_controller.gd:392-411, 877-879` | swipe koji se vrati ili zatvaranje Settingsa ponovo pokrene posjetu: knjiga skoči na ulaznu stranicu, NEW nestane | **riješeno** · `8e05b99` (§ 2j) |
| N-57 | sitno · Back | U4-b `7431850` | `flower_detail_sheet.gd:166, 387-391, 575-583`; `collection_journal.gd:285, 708-710` | „Not found yet" ostaje otvoren poslije odlaska donjim menijem; prvi Back na drugoj stranici se izgubi | **riješeno** · `8e05b99` (§ 2j) |
| N-58 | sitno · dodir | U1 `1a3a7f3` | `ui/shop/season_sheet_buy.gd:28-33` | veliko dugme kupovine u pop-upu sezone okida na dodir (bez `action_on_release`) | **riješeno** · `0b18571` (§ 2j) |
| N-59 | sitno · UX | U1 `1a3a7f3` | `ui/shop/season_sheet.gd:586-597` | zatvaranje pop-upa ne otkaže naoružanu potvrdu; kartica u listi kupi jednim tapom | **riješeno** · `0b18571` (§ 2j) |
| N-60 | sitno · **važno kad se IAP uključi** | U1 `1a3a7f3` | `season_sheet_buy.gd:154-187`; `shop_page_seasons.gd:494-498` | poruke kupovine se u pop-upu ne crtaju (`status_text`) | **riješeno** · `0b18571` (§ 2j) |
| N-61 | sitno · izgled | U1 `1a3a7f3` | `ui/season_field.gd:2035-2063`; `shop/season_sheet.gd:764-775` | pregled polja u pop-upu uzme Pipov nalaz poslije runa; Home ga ne pokaže | **riješeno** · `0b18571` (§ 2j) |
| N-62 | sitno · performanse | U1 `1a3a7f3` | `shop/shop_page_seasons.gd:218-220, 261-268, 427-430`; `season_sheet.gd:418-420` | priprema pop-upa se zaglavi između dvije sezone; `_process` stranice ne stane | **riješeno** · `0b18571` (§ 2j) |
| N-63 | **važno** · ekonomija u igri | U2 `78a7434` | `ui/shop/shop_page_looks.gd:251-257, 544-551`; `visual/ui_shop_looks.gd:274-279`; `ui/shop_screen.gd:136`; `ui/shop/shop_look_card.gd:149-163` | s filterom „Not yours yet" kupljena kartica odmah nestane, a sljedeća upadne pod prst: četiri brza tapa kupe i drugu stvar | **riješeno** · `42554d7` (U2 `a9e79f6`; § 2l) |
| N-64 | sitno · UX | U2 `78a7434` | `ui/shop/look_sheet.gd:103, 221-223`; `shop_page_looks.gd:206-220` | zatvaranje pop-upa Looksa ne otkaže naoružanu potvrdu; kartica u listi kupi jednim tapom (kao N-59) | **riješeno** · `930bfcb` (§ 2l) |
| N-65 | sitno · UX | U2 `78a7434` | `look_sheet.gd:169-176`; `look_sheet_buttons.gd:46-60`; `ui/shop_buy_button.gd:73-95, 132-150, 161-163` | poslije kupovine › na sljedeću stvar: dugme još 0,6 s crta „✓ Yours", a potvrda ispod se ne vidi | **riješeno** · `1708fe2` (§ 2l) |
| N-66 | sitno · Back | U2 `78a7434` | `ui/shop/looks_filter_menu.gd`; `autoload/back_nav.gd:158` | Back s otvorenim menijem filtera vrati hub na Home | **riješeno** · `58b58c7` (§ 2l) |
| N-67 | sitno · izgled | U2 `78a7434` | `shop_page_looks.gd:184-199`; `shop_look_window.gd:14-15, 40, 46, 213`; `shop_look_card.gd:24, 65, 142` | zalijepljeni meni kategorija (z 0) i meni filtera (z 2) crtaju se ispod slika kartica (z 4–18) | **riješeno** · `3fd38de` (snimkom nije gledano; § 2l) |
| N-68 | sitno · izgled | U2 `78a7434` | `shop_page_looks.gd:487-502, 608-615, 663-669` | brz prelaz kategorija ostavi grupu poluprozirnu, a prikaz bez animacije je ne vrati | **riješeno** · `5a0efcd` (§ 2l) |
| N-69 | **važno** · proces / testovi | trail `7dfce50` | `test/unit/test_trail_decor_catalog.gd:5-9, 31-46`; `test/unit/test_trail_decor_spawn.gd:62-65`; `dev/wardrobe_smoke.gd:32-34, 120-127`; `dev/shop_looks_v2_smoke.gd:23-26, 175-178`; `dev/run_trail_decor_smoke.gd:49-57, 165-169`; `dev/left_handed_smoke.gd:93, 170` | commit ne dira nijedan test: 2 GUT testa i 4 smokea padaju na novom katalogu i na `trail_on`, a testovi iz speca § 7 (povrat jednom, migracija, vreća) ne postoje; kapija izdanja pada | **riješeno** · `cbb89bf` (testovi), `1b6085d` (#486; § 2m) |
| N-70 | sitno · UX (Pillar 2 iskrenost) | trail `7dfce50` (Looks na integraciji i U2) | `economy/cosmetics.gd:232`; `ui/shop/shop_purchase_flow.gd:92-110`; `GameState.trail_locked_reason` bez pozivaoca | sezonski ukras zaključane sezone stoji u Looksu kao običan (i „Need N more coins"), a kupovina završi s „Didn't go through" bez razloga | **riješeno** · API `1b6085d`, Looks `21dadee` i `4dc97b3` (§ 2n) |
| N-71 | sitno · UX / spajanje | trail `7dfce50` × U2 `78a7434` | `visual/ui_shop_looks.gd:141` (U2); `ui/shop/shop_page_looks.gd:300-306` (U2); `economy/cosmetics.gd:330-339` | spoj je čist, ali `MULTI_WEAR_SLOTS` ostaje `[]`: Looks pokazuje samo zadnji uključeni kao Wearing, a Wear / Take off gasi sve ostale ukrase | **riješeno** · `461d262`, smoke `228a6c2` (§ 2n) |
| N-72 | sitno · UX | U2 `a9e79f6` (i `78a7434`) | `ui/shop/shop_page_looks.gd:106-111, 255, 603-632` | kupovina zadnje najnovije stvari kategorije sakrije Spotlight, grupa skoči 342 px, pa brzi tap otvori pop-up druge stvari (kupovine nema) | **riješeno** · `49b94c9`, smoke `272d5c5` (§ 2n) |
| N-73 | sitno · thread / izgled (rijetko) | Garderoba `12d4101` | `visual/priority_load.gd:28-29, 50-58, 81-87`; `ui/shop/look_stage_pip.gd:155, 379` | `start()` druge bine (`_reap_done`) sačeka posao koji vlasnik još drži; `is_done()` pita WorkerThreadPool za sačekan ID, pa zauvijek vraća `false`: bina tog skina prazna, „Invalid Task ID“ u logu svaki frejm | **riješeno** · `b2a643c`, test `test_priority_load` (§ 2s) |
| N-74 | sitno · izgled (spoj U2 × Garderoba; uz LowRamMode i sam U2) | U2 `8e1e2b7` × Garderoba `afaa16b` (spoj `c7a50ec`) | `ui/shop/look_stage_pip.gd:50-51, 153, 325-341, 385-393, 514, 590-603`; `wardrobe_sheet.gd:131`, `look_sheet.gd:223` | statički keš dijelova bine dijele bina Looksa i Ormara, a `_ready_key` je po bini: `park()` / LRU jedne izbaci skin druge, pa `prepare` izađe i `_apply_ready` sakrije oblake, latice i pahulje (pop-up X → Ormar → pop-up X) | **riješeno** · `b2a643c`, test `test_look_stage_shared_cache`, smoke `looks_wardrobe_stage_parts_smoke` (§ 2s) |
| N-75 | sitno · performanse (telefon, brzo listanje) | Garderoba `12d4101` (bez otkazivanja) + `8354726` (mutex) | `visual/priority_load.gd:26, 52-57`; `ui/shop/look_stage_pip.gd:395-396`; `look_sheet.gd:147, 165`; `wardrobe_sheet.gd:650` | napuštene pripreme bine se ne otkazuju, a uz `_lock` čekaju u nizu i blokiraju niti poola: zadnji skin kasni, a „pip atlas“ i async snimanje čekaju nit (poslije 1,2 s atlas Pipa na glavnom threadu) | **riješeno** · `f8afef8` (build 1.1.1; § 2t) |
| N-76 | sitno · memorija / LowRam | U2 `8e1e2b7` (`park`) + Garderoba `b2a643c` (ponovna priprema) | `ui/shop/look_stage_pip.gd:338-353, 439-441, 581-622`; `visual/part_motion.gd:73-74` | pod LowRamMode `park()` pusti samo rječnike: atlas drže `PartMotion`, slike bine `_sky/_back/_front`, a obje bine žive cijeli hub. Ponovno otvaranje istog skina zato gradi atlas iznova, bez uštede | **riješeno** · `f8afef8` (build 1.1.1; § 2t) |
| N-77 | sitno · izgled (rijetko, brzo › ‹) | Garderoba `f8afef8` (popravka povratka ‹); uzrok od U2 | `ui/shop/look_stage_pip.gd:166-173, 486-506, 603-615` | povratak ‹ na spreman skin u zadnja ~3 frejma pripreme susjeda: priprema je već upisala `_sky/_back/_front`, `_rows` i skin Pipa susjeda, a `prepare` samo zaustavi pripremu i izađe, pa bina spremnog skina crta slike i Pipa susjeda | **riješeno** · `6a115bd`, `a99b49a` (§ 2u) |

### 2a. Popravke prije faze 2 (2026-12-28)

Koordinator je tražio da se release skripte poprave odmah, prije faze 2. Ostale nalaze su dobile sesije koje drže taj kod. Svaka popravka je u svom commitu, s probom. Ništa nije pushano.

| ID | Ko popravlja | Commit | Proba | Stanje |
|---|---|---|---|---|
| N-02 | ova sesija | `0f672e3` na `claude/review-bug-sec-e13111` | `scripts/release/release-gate-test.ps1 -Only plugins`: 7/7; pravi paketi: AAB builda 22 pada (fale PlayInAppReview i MeadowNotify), AAB builda 24 prolazi | gotovo |
| N-05 | ova sesija | `3c2a3a3` na `claude/review-bug-sec-e13111` | `release-gate-test.ps1 -Only env`: 16/16 na novom kodu, 8/16 pada na `a483b75` | gotovo |
| N-03 | perf sesija (dogovor niže) | `7decfed` na `claude/redesign-godot-perf-15636b` | `scripts/release/android-presets-test.ps1` (njihova); ovdje ponovljeno na pravom presets fajlu iz `6180ac9` | gotovo |
| N-04 | opt-mem sesija | — | — | dodijeljeno |
| N-06, N-11 | integracija | — | — | dodijeljeno |
| N-07 | završni korak redizajna (UZ) | — | — | dodijeljeno |
| N-08 | perf sesija | `03dbe28` (vidljiv na perf grani, ovdje nije pregledan) | — | kod njih |
| N-09, N-10 | FPS sesija | — | — | dodijeljeno |

**Dogovor za N-03.** Popravak je trebao imati dvije strane: preset (perf sesija) i kapiju (ova sesija). Perf sesija je u `7decfed` već popravila i stranu kapije:
- `scripts/release/android-presets.ps1` čita `version/code` i `version/name` samo iz preseta „Android Debug", „Android Release AAB" i „Android Release APK", po imenu;
- kapija pada kad se ta tri razlikuju, kad jedan fali ili postoji dvaput, ili kad nema `version/code`;
- verzija za Play i za poređenje s `project.godot` uzima se iz AAB preseta.

Zato je dogovoreno ovako:
- **perf preset ne mora pratiti code** i smije ostati na svom, jer ga kapija ne gleda;
- moja verzija istog popravka je povučena, da se dvije izmjene istih redova u `release-check.ps1` ne sudare;
- perf sesija je obaviještena.

Provjereno: na pravom `export_presets.cfg` iz `6180ac9` tri release preseta su podignuta na 23, a perf je ostao na 22. Stara kapija tada pada s „različit version/code: 22, 23", a nova prolazi s code 23.

**Spajanje.**
- `git merge-tree` ove grane (`3c2a3a3`) sa `claude/redesign-godot-perf-15636b` (`6e569ac`), `claude/next-build-integration-88396f`, `claude/opt-mem-decisions` i `claude/game-fps-opt-b656cb`: 0 konflikata.
- Na spojenom stablu ove i perf grane prolaze oba testa kapije: `release-gate-test.ps1` 23/23 i `android-presets-test.ps1`.
- `android-plugins.ps1` se učitava tek u koraku 5, da ne bude u istom redu kao `android-presets.ps1` s perf grane.

**Kapija ostaje zaključana za ručni AAB.**
- `android-export.ps1 -Preset Aab` bez kapije i dalje odbija posao (test „rucni -Preset Aab bez kapije je odbijen").
- Poslije prekinute kapije odbija i iz istog terminala; na starom kodu je tu prolazio.
- Kapija i dalje postavlja `MM_RELEASE_GATE=1` samo dok traje njen AAB export; test potvrđuje da ga `android-export` tada dobije.
- `-SkipSmokes` i dalje dobija `-NoGate`.

`release-check.ps1` u cjelini nije pokretan (treba Godot i ~20 min). Testirani su njegovi dijelovi: lažni repo, lažni Godot, lažni paketi.

### N-01 · Popravke builda 23 nisu ni u jednoj integraciji — važno

- **Gdje:** `claude/b23-review-fixes` (`3d428b0`): 5 popravki s testovima, #130–#134.
- **Dokaz:**
  - `git merge-base --is-ancestor claude/b23-review-fixes claude/build24-integration` → nije predak;
  - isto za `claude/next-build-integration-88396f` (`e7ae42c`);
  - `stanje-sesija.md:48` kaže „Spojiti u integraciju", ali to još nije urađeno.
- **Scenarij:** sljedeći build ode bez ovih popravki, pa u igru ponovo uđe pet poznatih grešaka:
  - igrač ostavi igru preko noći, a ujutro Gift kaže „Tomorrow" (#131);
  - Back zatvori polje ispod otvorenog prozora (#132);
  - „Welcome back!" prebriše prozor poklona (#133);
  - stari save pokaže svih 7 dana niza uzeto (#130);
  - vijenac ostane nevidljiv (#134).
- **Popravka:** spojiti `claude/b23-review-fixes` u `claude/next-build-integration` prije faze 2. Testovi `test_daily_gift`, `test_meadow_trophy`, `daily_gift_smoke` i `daily_goals_smoke` dolaze s granom. Katalog i komentari u kodu se pri spajanju renumerišu (N-06).

### N-02 · Kapija ne provjerava plugin podsjetnika — važno (security/release)

- **Gdje:** `scripts/release-check.ps1:177-199` (`a483b75`).
  - Manifest se provjerava samo za `PlayAppUpdate` i `PlayInAppReview`.
  - `$dexWant` traži samo njihove klase.
  - Plugin `MeadowNotify` iz builda 24 (G5: `game/addons/meadow_notify`, `POST_NOTIFICATIONS`, WorkManager) se ne provjerava.
- **Scenarij:**
  - `addons/meadow_notify/plugin.cfg` ispadne iz `editor_plugins` u `project.godot` (merge, editor);
  - ili `bin/MeadowNotify-release.aar` nije sagrađen.
  - `Reminders` tada vidi `Engine.has_singleton("MeadowNotify") == false` i sve je tiho no-op. Igra radi, nijedan test ne pada, a kapija kaže `RELEASE OK`.
  - Igrači koji su pristali na podsjetnike nikad ne dobiju poruku. To je isti razred greške kao build bez skinova (#63–#65).
- **Popravka:**
  - u provjeru manifesta dodati `org\.godotengine\.plugin\.v2\.MeadowNotify` i `android\.permission\.POST_NOTIFICATIONS`;
  - u `$dexWant` dodati `Lcom/mergemeadow/meadownotify/MeadowNotifyPlugin;`, `Lcom/mergemeadow/meadownotify/ReminderWorker;` i `Landroidx/work/WorkManager;`.
- **Test:** proba s privremeno isključenim pluginom mora dati `RELEASE BLOCKED`.
- **Popravljeno (`0f672e3`):** lista pluginova je u `scripts/release/android-plugins.ps1`: meta-data i dozvola u manifestu, klase u dexu, za sva tri plugina. Kapija pada s imenom plugina koji fali. Test `scripts/release/release-gate-test.ps1 -Only plugins` ima lažne pakete: bez plugina, bez dozvole, bez `ReminderWorker`, multidex i APK raspored. Na pravim paketima AAB builda 22 (2026-12-24) pada jer fale PlayInAppReview i MeadowNotify, a AAB builda 24 (opt-mem, 2026-12-27) prolazi.

### N-03 · Perf preset s `version/code=22` blokira kapiju — važno (release)

- **Gdje:**
  - `game/export_presets.cfg:1016`: preset „Android Phone Perf" (`6180ac9`) ima `version/code=22`;
  - `scripts/release-check.ps1:124-125` uzima **sve** `version/code=` iz fajla i traži da budu isti;
  - poruka na `:135` kaže „sva tri Android preseta".
- **Dokaz:** `git show 6180ac9:game/export_presets.cfg | grep version/code` daje 4 reda (47, 548, 782, 1016).
- **Scenarij:** za sljedeći build vlasnik po poruci podigne kod u tri preseta (Debug, AAB, APK) na 25. Kapija stane s porukom `Android preseti imaju različit version/code: 22, 25.`. Kapija ostaje zatvorena, ali na dan izdavanja ne pušta build, a poruka šalje na pogrešna tri preseta.
- **Popravka (jedna od dvije):**
  - `release-check.ps1` čita `version/code` samo iz preseta po imenu (Android Debug / Release AAB / Release APK) i provjerava ih;
  - ili perf preset prati isti kod, a poruka kaže „sva četiri".
- **Test:** proba na kopiji `export_presets.cfg` s perf presetom na drugom kodu.
- **Popravljeno na perf grani (`7decfed`):** kapija čita samo tri preseta po imenu (prva opcija), a perf preset ne mora pratiti code. Dogovor je u § 2a.

### N-04 · `run_bench.ps1` ostavlja `APPDATA` i `MM_*` u terminalu — sitno

- **Gdje:** `scripts/package-analysis/run_bench.ps1:27-38` (`b5a2ae8`). Skripta postavlja `$env:APPDATA`, `MM_STOP`, `MM_TEX`, `MM_OUT`, `MM_SHOTS` i sve iz `-Env` (`MM_LOW_RAM=1`, `MM_GLYPH_TRIM=force`, …) i ništa od toga ne vraća.
- **Dokaz (proba):** skripta koja postavi `$env:APPDATA` i `$env:MM_LOW_RAM`, pokrenuta sa `& .\x.ps1` → poslije nje u istom terminalu `APPDATA=C:\scratch_appdata MM_LOW_RAM=1`.
- **Scenarij:**
  - vlasnik pusti bench, pa u istom terminalu `godot-open.ps1`: igra radi s praznim scratch saveom („nestao napredak");
  - ili pusti `release-check.ps1` / `smoke-all.ps1`: igra iz paketa na PC-u čita `MM_LOW_RAM` (`low_ram_mode.gd`) i `MM_GLYPH_TRIM` (`glyph_cache_trim.gd`), pa kapija testira drugi način igre nego telefon.
  - Pravi save vlasnika nije u opasnosti, jer APPDATA pokazuje na scratch.
- **Popravka:** kao `scripts/redesign-bench.ps1:64-69`: zapamtiti staru vrijednost i vratiti je u `finally`, ili postaviti okolinu samo za Godot proces (`ProcessStartInfo.EnvironmentVariables`).

### N-05 · Otključana kapija i lozinka keystorea ostaju u terminalu — sitno, security (postojeće, od builda 22)

- **Gdje:**
  - `scripts/release-check.ps1:147-150`: `$env:MM_RELEASE_GATE = "1"`, pa `Run "android-export.ps1"`, pa `Remove-Item Env:MM_RELEASE_GATE`, bez `try/finally`;
  - `scripts/android-export.ps1:56-59`: path, user i lozinka keystorea idu u `$env:GODOT_ANDROID_KEYSTORE_RELEASE_*` sesije i ostaju tamo.
- **Scenarij:**
  - Ctrl+C dok traje export AAB-a (više minuta) prekine skriptu prije reda 150, pa u terminalu ostane `MM_RELEASE_GATE=1`. Sljedeći ručni `android-export.ps1 -Preset Aab` u tom terminalu napravi `merge_meadow.aab`, AAB s **pravim** imenom, bez testova. Ostaje samo pravilo da se ne uploada ručno.
  - Lozinka keystorea je u okolini svakog procesa koji se kasnije pokrene iz tog terminala (Godot, Python, agent alati).
- **Dokaz (proba, `release-gate-test.ps1 -Only env -From <a483b75>`):** prava skripta se pusti u lažnom repou i prekine kao Ctrl+C (`PowerShell.Stop` u istom procesu). Na starom kodu pada 8 od 16 provjera:
  - poslije prekida AAB exporta u terminalu ostaje `MM_RELEASE_GATE=1`, pa ručni `-Preset Aab` iz tog terminala prođe kapiju;
  - poslije Ctrl+C usred exporta ostaje lozinka keystorea, a path i user ostaju i poslije običnog pada;
  - `GRADLE_OPTS` ostaje promijenjen;
  - keystore env koji je korisnik sam postavio skripta briše;
  - **dodatno nađeno:** Ctrl+C usred GUT-a ostavi `APPDATA` na scratch kopiji, pa igra iz tog terminala čita prazan save.
- **Popravka:** `try { … } finally { Remove-Item Env:MM_RELEASE_GATE … }` u `release-check.ps1`; u `android-export.ps1` vratiti (obrisati) `GODOT_ANDROID_KEYSTORE_RELEASE_*` u `finally` poslije exporta, ili ih dati samo Godot procesu.
- **Popravljeno (`3c2a3a3`):**
  - `release-check.ps1` vraća `MM_RELEASE_GATE` i `APPDATA` u `finally`;
  - `android-export.ps1` drži keystore iz cfg i `GRADLE_OPTS` u okolini samo dok traje export, a u `finally` vraća sve na staro;
  - env koji je korisnik sam postavio skripta više ne dira.
  - Ista proba na novom kodu: 16/16.

### N-06 · Brojevi u katalogu grešaka se sudaraju — sitno

| Broj | `b23-review-fixes` | druga grana |
|---|---|---|
| #130, #131 | Gift / stari save | opt-mem (#128–#131) |
| #132 | Back na polju | FPS (`dc47aac`, i kroz merge u `redesign-godot-perf`) |
| #133 | Welcome back | opt-mem; i komentar u `startup_memory_bench.gd` |
| #134 | vijenac | redesign-sfx |

- **Scenarij:** posljedice su konflikti pri spajanju i dva različita unosa s istim brojem. Komentari u kodu b23 (`daily_gift_smoke.gd`, `game_state` / `main_menu` „greske-katalog #131/#132/#133") pokazuju na pogrešan unos.
- **Popravka:** pri spajanju N-01 renumerisati unose b23 na slobodan blok i u istom commitu ažurirati komentare. Novi blok dogovoriti s koordinatorom.

### N-07 · `pending` u katalogu zvuka gasi provjeru; ambijent ide u AAB nekorišten — sitno (test)

- **Gdje:** `game/scripts/dev/audio_smoke.gd:132-148` (`0a903cf`): efekat s poljem `pending` preskače provjeru „nešto ga pušta". `sounds.json` dobija i sekciju `ambience`, ali `AudioManager` čita samo `sfx` i `music` (`audio_manager.gd:177-178`).
- **Scenarij:**
  - kad redizajn Shopa i Journala uđe, a `pending` ostane, smoke neće uhvatiti zvuk koji nijedan ekran ne pušta;
  - `shop_seasons.ogg` (~105 KB) i 4 WAV-a (~260 KB) idu u AAB i kad ih ništa ne pušta (ambijent je „opcionalan, odluka vlasnika").
- **Popravka:**
  - u fazi 2 (redizajn ugrađen) obrisati `pending` iz sva 4 efekta, da `audio_smoke` ponovo traži pozive;
  - ambijent ili ugraditi po odluci vlasnika, ili ga ne spajati (ili dodati u `exclude_filter` AAB-a) dok odluke nema.

### N-08 · Perf APK šalje analitiku na produkcijski ključ — sitno (privatnost/podaci)

- **Gdje:** `game/scripts/autoload/analytics.gd:50` + `AnalyticsEvents.should_enable` (`analytics_events.gd:108`): uključeno je na svakom Androidu koji nije headless. Preset „Android Phone Perf" (`6180ac9`) je cijela igra (sve autoloade) s dev scenom kao glavnom i `permissions/internet=true`.
- **Scenarij:** mjerenja na telefonu šalju sesije i događaje na `APP_KEY` igre, sa `isDebug: true`. Aptabase ih drži u debug prikazu, ali se pomiješaju s internal-test debug sesijama i troše kvotu. Lični podaci se ne šalju (provjereno: isti događaji kao igra).
- **Popravka:** `should_enable(...) and not OS.has_feature("phone_perf")` (preset već ima `custom_features="phone_perf"`).
- **Test:** GUT za `should_enable` s tom zastavicom.

### N-09 · `finish_theme` može prepisati noviji `apply_theme` — sitno (uspavano)

- **Gdje:** `game/scripts/visual/lane_background.gd:219` (`begin_theme`), `:287` (`finish_theme`), `:64` (`apply_theme`) (`dc47aac`). `apply_theme` ne briše pripremu u toku (`_next`).
- **Scenarij:** u redizajnu (snimak runa u Looksu):
  1. `begin_theme(amber)` je u toku;
  2. igrač promijeni aktivnu sezonu → `apply_theme()`;
  3. zatim `finish_theme()` vrati Amber stazu.
  
  Danas igra ovaj API ne zove.
- **Popravka:** `_next = {}` na početku `apply_theme`, a `finish_theme` neka provjeri da je `_next.id` još tražena sezona.

### N-10 · Bake čipova Arene se može pokrenuti dvaput — sitno (uspavano)

- **Gdje:** `game/scripts/camp/arena_chip_bake.gd:94` (`dc47aac`). `_exit_tree` vraća statični `_baking` na `false`, ali korutina `bake()` nastavlja ako se čvor vrati u stablo.
- **Scenarij:** domaćin (stranica Arene) izađe iz stabla i vrati se usred bakea. `ensure()` pokrene drugi baker, pa oba pišu u `_cache` i prave po jedan SubViewport. Danas se stranice huba ne vade iz stabla.
- **Popravka:** broj generacije bakea; stara korutina izađe kad se broj promijeni.

### N-11 · `field_pip_life_smoke` pada i na bazi — vjerovatno

- **Gdje:** `game/scripts/dev/field_pip_life_smoke.gd:199` („no seasonal interaction").
- **Dokaz:** dvije sesije (FPS i memorija) nezavisno javljaju da pada i na kodu bez njihovih izmjena, u istom satu. Ovdje nije pokretano.
- **Scenarij:** `smoke-all` / `release-check` za sljedeći build stane na smokeu koji nije vezan za izmjenu, ili ga neko preskoči i time sakrije pravu grešku.
- **Popravka:** u fazi 2 pokrenuti ga 3× na `a483b75` i na integraciji (`-Workers 1`, scratch APPDATA). Ako pada i na bazi, naći uzrok (zavisnost od vremena ili opterećenja; `_wait_life` čeka 14 s × `TS`), pa dodati unos u katalog.

## 2b. Faza 1b — ono što faza 1 nije pregledala (2026-12-29)

> **Baza:** `claude/next-build-integration-88396f` na `bdec5b9` (vrh u 01:02, poslije toga nije mijenjan). Pregled od `a483b75` do vrha.
> **Šta:**
> 1. razrješenja konflikata u svim merge commitima (`git show --remerge-diff`);
> 2. grane builda 24 koje oblak nije pregledao: `b24-run`, `b24-arena`, `b24-journal-season`, `b24-cosmetics-3`, `b24-rewarded`, `b23-test-hardening`;
> 3. popravke same integracije (commiti „Integration: …" i popravke nalaza oblaka #1–#13).
>
> **Kako:** razrješenja konflikata i fajlove koje dira više grana pregledala je ova sesija. Grane su podijeljene na tri pregledača (subagente), koji su kod samo čitali kroz `git show`. Svaki njihov nalaz ova sesija je ponovo pročitala u kodu na `bdec5b9`. Pogrešni nalazi su izbačeni (§ 4b).
> **Proba:** jedan headless Godot (`--headless --rendering-driver opengl3 --audio-driver Dummy`, scratch APPDATA, watchdog `ok_godot: true`) na mini projektu u scratchu. U njemu su kopije `daily_goals.gd` i `rewarded_spots.gd` sa `bdec5b9`, bez izmjena. Igra i save vlasnika nisu dirani.

### Razrješenja konflikata — bez nalaza

| Merge | Konflikt u kodu igre | Razrješenje |
|---|---|---|
| `512f54d` b24-run | `upgrade_price_button.gd` (K10 znak rijetkosti × let #17); `ui_pip.gd` `_build_view` (FPS čuvani pogledi × korpa #14) | oba zadržana. `_draw_price` ima jedan `var x`. Korpa se skida u `_take_view` (`remove_child` + `queue_free`) i kači iznova u `_put_view` / `_build_view` prije `_sync_hidden()`, pa ne ulazi u čuvan pogled. |
| `8f7aa61` b24-rewarded | `game_state.gd` (weekly_seed / season_ready × rewarded_spots), `level_path_reward_popup.gd`, `shop_screen.gd`, analitika | unija: oba polja u deklaracijama, `_ready`, `_build_save_text` i `_apply_save_dict`; K1 `_note_review_moment` + J2 ×2; `_sync_new_looks` + Free coins |
| `1b12e1d` cosmetics-3 | `item_preview.gd` (D4 `_may_request_atlas` × ukras staze) | oba zadržana. `_until_near_scroll_view` i dalje treba ukrasu (`:375`), ali ukras ne prolazi D4 provjeru (N-19). |
| `91f702f` b23-review-fixes | samo brojevi u komentarima i testovima (#130–#134 → #230–#234) | u redu |
| ostali (`bdec5b9`, `c7aeef9`, `571c0f8`, `4a2d87c`, `323639c`, `3a32c74`, `9896b0a`, `1c48c75`, `879e586`, mockupi) | samo `docs/` ili `design/` (i `sfx_gen.py`) | u redu |

Fajlovi koje bez konflikta mijenja više grana: `run_controller.gd` (run, arena, cosmetics, integracija #4/#8/#12) i `game_state.gd` (run, arena, journal, rewarded). Pročitani su u cjelini na vrhu:
- `_run_duration` se postavlja u `_apply_run_level_config`, koji `_reset_common` zove i za nov run i za Revive. Endless daje `INF`, pa i Brisk.
- `_next_bush_at` i plan zlatnog grma kreću od sata na startu.
- Korpa se namješta u svakom `_reset_common`.
- Ključevi savea se ne sudaraju (`endless_brisk_seasons`, `free_coins`, `weekly_*`, `season_ready`).
- `endless_start_sec`, `pip_best_find` i `left_handed` namjerno nisu u saveu: prva dva žive samo u memoriji, a `left_handed` je u `settings.cfg`.

Grane redizajna (`ui-art`, `ui-capture`, `ui-kit`, četiri mockupa, `redesign-godot-perf`) u `game/` donose samo `scripts/dev/*`, koje AAB izbacuje (`exclude_filter`), plus izmjene analitike i preseta koje su pregledane kao N-03 / N-08.

### N-12 · Brisk start odmah ispuni dnevni cilj Endlessa — važno (ekonomija)

- **Gdje:** `game/scripts/autoload/game_state.gd:2236`. `finish_run` zove `_daily_goals_note_run(…, elapsed)` sa **satom** runa. `daily_goals.gd:185` broji cilj kad je `endless and elapsed >= ENDLESS_GOAL_SEC (120)`.
- **Uzrok:** ni jedna grana sama nema grešku, nastala je spajanjem:
  - Brisk (#18, `55bade4`) pokreće sat od 120 s;
  - `b24-run` nije imao dnevne ciljeve (build 23 G1, `5171ddd`), pa je #18 ispravio samo provjeru polja, dva reda iznad (`elapsed - run_start_clock()`, `:2231`).
- **Scenarij:** igrač ima rekord sezone ≥ 4:00, pa mu se nudi Brisk. Pokrene Brisk i udari u prvu prepreku (ili Pauza → Quit) poslije 1 s. `finish_run` dobije `elapsed` ≈ 121 i cilj „Last 2 min / In one Endless run" je gotov: +20 coina, a cilj ulazi i u bonus za sva tri (+40 coina, +3 sjemenke). Može se ponavljati svaki dan bez igranja.
- **Dokaz (proba):** `note_run(true, 121.0, true, 0, 0)` na kopiji `daily_goals.gd` vraća mjesto 0 kao gotovo. Sa stvarno odigranim vremenom (1 s) cilj nije gotov.
- **Popravka:** u `finish_run` jednom izračunati `var played := elapsed - run_start_clock()` i dati ga i `run_counts_for_field` i `_daily_goals_note_run`. Rekord i Endless ciljevi i dalje idu po satu, namjerno.
- **Test:** GUT u `test_endless_brisk.gd`:
  1. rekord 300 s, dnevni cilj vrste `endless`, `begin_endless_run(true)`;
  2. `finish_run({}, 0, true, 125.0, 0, true)` ostavi napredak na 0;
  3. `finish_run(…, 240.0, …)` u novom runu ga podigne na 1.
- **Napomena za vlasnika (nije greška):** jednokratni cilj Endlessa 5:00 (400 coina) Brisk igrač dostigne poslije 3:00 stvarne igre. Težina je ista kao od 2:00, pa je pošteno, ali neka vlasnik potvrdi.

### N-13 · Reklama koja se učitava ne može se otkazati; nagradu isplaćuje ekran — sitno danas, važno prije uključivanja J2

- **Gdje:**
  - `game/scripts/monetization/ad_manager.gd:439-462`: kad reklama nije unaprijed učitana, `_request_admob_rewarded` čeka do 8 s (`REWARDED_LOAD_TIMEOUT_SEC`), pa je prikaže. Ništa to ne može otkazati.
  - nagradu isplaćuje ekran koji je tražio reklamu:
    - Free coins: `shop_screen.gd:290`;
    - ×2 na sanduku: `level_path_reward_popup.gd:237`;
    - Double i Revive: `loot_screen.gd:348`.
  - Svaki od tih ekrana se u `_exit_tree` odjavi sa signala AdManagera.
- **Scenarij:**
  - **Danas (build 21+):** reklama nije unaprijed učitana. Igrač tapne Double (stanje „loading"), pa u tih 8 s tapne Camp ili Retry. Ta dugmad tada rade (`loot_screen.gd:298-299`). Loot ekran nestane, a reklama se učita i iskoči preko Campa ili usred novog runa. Igrač je odgleda, `rewarded_completed` nema slušaoca i plijen se ne udvostruči. Reklama je došla u trenutku koji igrač nije izabrao (Pillar 2), a analitika je broji kao datu nagradu.
  - **J2 (kad se uključi):** isto vrijedi za Free coins (prelazak na drugu stranicu pa Play) i za ×2. Kod ×2 scrim pokriva samo stranicu (`popup_modal.gd:25`), pa tabovi huba vjerovatno ostaju dostupni.
  - **×2 i kasna isplata:** isplata ide 0,55 s poslije reklame kroz tween popupa (`:249-254`). Ako je stranica Level Patha tada van ekrana, tween stoji (`meta_hub_controller.gd:465`, `PROCESS_MODE_DISABLED`). Ako se aplikacija ubije u tom prozoru, odgledana reklama ne plati ništa (sanduk ostaje za ×1).
- **Popravka:**
  - `AdManager.cancel_rewarded(placement)` (povećati `_reward_serial`, očistiti `_busy`), pozvati iz `_exit_tree` ovih ekrana i iz `SceneRouter.change_to`. Druga mogućnost: zapamtiti scenu pri zahtjevu i ne prikazati reklamu ako se scena promijenila.
  - Isplatu premjestiti u autoload: GameState sluša `rewarded_completed` i odmah upisuje i snima, a ekrani rade samo prikaz.
- **Test:** GUT s lažnim AdMob backendom čiji `load_rewarded` callback kasni. Zatražiti `free_coins` iz ShopScreena, osloboditi Shop, pa javiti „ok". Očekuje se da `show_rewarded` nije pozvan i da je `busy_placement() == ""`. Isti test napraviti i za `double_loot`.

### N-14 · Mod za ljevake: traka napretka prekriva kupljeni ukras staze — sitno (izgled, plaćena stvar)

- **Gdje:**
  - `game/scripts/run/run_trail_decor.gd:14`: ukras je uvijek uz desni rub (`CENTER_X := 995` u bazi 1080, otprilike od 920 do 1070), jer je traka napretka lijevo.
  - K11 (`ui_run.gd:116-122`) u modu za ljevake ogleda traku na desnu stranu: `rail_position` x = 1080 − 24 = 1056, `scale.x < 0`. Kamenčići i mali Pip (`run_progress_rail.gd:32-37`) tada su otprilike na x 912–1030.
- **Scenarij:** ljevak kupi Crystal Posts (4000 coina). U runu traka i mali Pip stoje preko većine ukrasa, a ukras puni traku.
- **Popravka:** kad je `GameState.left_handed` uključen, `CENTER_X = 1080 − 995 = 85`, i isto ogledalo u pregledu u Shopu/Ormaru.
- **Test:** varijanta `run_trail_decor_smoke` s `left_handed = true`: pravougaonik ukrasa ne siječe pravougaonik trake iz `UiRun.rail_position` / `rail_scale`.

### N-15 · `arena_pour_light_smoke` pada poslije C7 — sitno (test)

- **Gdje:** `game/scripts/dev/arena_pour_light_smoke.gd:98-100` traži `chip.get_node_or_null("Art")`. Od C7 (`arena_seed_chip.gd:130-140`) crtež je dijete novog čvora `Tilt`, a `_set_fly_offset` (`:437`) mu daje poziciju `−size/2` i kad sjemenka miruje.
- **Scenarij:** smoke uvijek javi „a landed chip must show its art at rest". Popravka FIX-TEL-3 (lijeni crtež pri sipanju) time nema živ test. Nijedna kapija ga ne zove, pa pada tiho kad ga neko pusti ručno.
- **Popravka:** tražiti `"Tilt/Art"` i provjeriti `art.position + chip.size * 0.5 ≈ 0` (ili `chip.get("_fly_offset") ≈ 0`).
- **Test:** pustiti smoke headless prije i poslije popravke.

### N-16 · Vraćanje datuma ponovo daje dnevni limit „Free coins" — sitno (uspavano, J2 isključen)

- **Gdje:** `game/scripts/monetization/rewarded_spots.gd:85-102`. Brojač se veže za ključ dana (`free_day != today` → novi limit).
- **Scenarij:** igrač 30.12. iskoristi 3 reklame, vrati datum na 29.12. i dobije još 3, pa vrati na 30.12. i dobije još 3. Svaka nagrada i dalje traži odgledanu reklamu, pa to nisu besplatni coini, nego farmanje. `daily_gift.gd:131-144` već ignoriše sat vraćen unazad, pa je ponašanje nedosljedno.
- **Dokaz (proba):** na kopiji `rewarded_spots.gd`: 3 × 40 na 30.12., limit 0; na 29.12. opet +120; na 30.12. opet +120.
- **Popravka:** kao `daily_gift`: kad je `ActivityLog.day_number(today) < day_number(free_day)`, računati kao `free_day` (ili ne dati ništa).
- **Test:** GUT: 3 uzimanja na „2026-12-30", pa `free_coins_left("2026-12-29") == 0` i `take_free_coins("2026-12-29") == 0`.

### N-17 · Bedž „This week" se crta preko zalijepljenog zaglavlja — sitno (izgled)

- **Gdje:** `game/scripts/ui/collection_journal_row.gd:183` (`e3dd1d2`, oblak #6). Bedž je sada dijete reda sa `z_index = 2`. Redovi su u `ListScroll` (`z_index 1`, `collection_journal.tscn:105`), pa je apsolutni z bedža 3. Zalijepljeno zaglavlje sezone (`collection_journal.gd:692`) ima z 2.
- **Scenarij:** red sjemena sedmice ode pod zalijepljeno zaglavlje, a žuta pilula se nacrta preko desnog dijela zaglavlja i prekrije „x / 6 kept". Prije `e3dd1d2` bedž je bio u liniji imena (apsolutni z 1). Bedž NEW (`:252`, z 2) to radi od ranije.
- **Popravka:** `_sticky.z_index = 3` (isto kao poklopci; po redoslijedu u stablu poklopci ostaju gore) ili oba bedža na z 1.
- **Test:** proširiti korak 7 u `journal_detail_smoke`: red sedmice pod zaglavljem, a apsolutni z bedža ≤ z zaglavlja.
- **Napomena:** redizajn Journala (mockup) može ovo zamijeniti. Provjeriti u fazi 2.

### N-18 · Poslije Ormara Pip „drži nalaz" praznih šapa — sitno (izgled)

- **Gdje:**
  - `game/scripts/ui/season_field.gd:780` (`play_apply_moment`, zove ga `main_menu.gd:1924` poslije Ormara) → `season_field_pip.play_apply` → `_begin_clip` (`season_field_pip.gd:245`) → `drop_seed(false)`;
  - stanje polja ostaje `_PipState.HOLD`, a `_find` ostaje pun (`season_field.gd:1976-1990`).
- **Scenarij:** poslije runa Pip drži najbolje sjeme. Igrač otvori Ormar, promijeni skin ili šešir i zatvori ga. Sjeme nestane, a Pip ostatak od 20 s stoji praznih šapa. Tap i dalje pokaže „Best find: …", a `pip_find()` i dalje javlja nalaz.
- **Popravka:** u `play_apply_moment`, kad je `_pip_state == HOLD`, prvo `_end_find(false)`, ili poslije klipa ponovo `hold_seed`.
- **Test:** korak u `field_pip_holds_loot_smoke`: dok drži, pozvati `play_apply_moment()`, pa provjeriti `(_state() == HOLD) == not _held().is_empty()`.

### N-19 · Slike ukrasa staze u pregledu ne poštuju `LowRamMode` — sitno (memorija)

- **Gdje:** `game/scripts/ui/item_preview.gd:371` (`_wait_for_decor`) čeka samo `_until_near_scroll_view()` (`:271`). Spoj `1b12e1d` je D4 provjeru `_may_request_atlas()` (`:263`, LowRamMode + `near_hub_page`) zadržao samo za atlas skina.
- **Scenarij:** na telefonu s ≤ 3 GB RAM-a kartice ukrasa u Shopu učitaju do 11 SVG tekstura i kad Shop nije susjedna stranica. SVG-ovi su mali (oko 150×220), pa je uticaj mali.
- **Popravka:** u `_wait_for_decor` čekati na `_may_request_atlas()`.
- **Test:** LowRamMode uključen, hub na Homeu, napraviti Shop i provjeriti `decor_loaded() == false` na karticama ukrasa.

### N-20 · Popravka #10 (podsjetnik na Back) možda ne radi na telefonu — vjerovatno

- **Gdje:** `game/scripts/autoload/reminders.gd:97` (`_exit_tree` → `leave()`) i `:103` (`is_instance_valid(_backend)`), commit `597d7eb`. Sam commit kaže „Not yet checked on a phone".
- **Zašto vjerovatno:** pri gašenju na Androidu Godot (`java_godot_lib_jni.cpp`, `_terminate`) prvo odjavi singletone pluginova (JNISingleton `MeadowNotify` se oslobodi), a tek onda zove `main_loop_end()` → `SceneTree.finalize()` → `_exit_tree` autoloada. Ovo je iz poznavanja izvornog koda Godota, nije provjereno na 4.7. Ako je redoslijed takav, `leave()` tiho izađe i podsjetnik se ne zakaže. To je baš slučaj koji je #10 trebao popraviti.
- **Zašto test prolazi:** GUT `test_quit_by_back_schedules_on_exit_tree` drži lažni backend živ, pa ne modelira redoslijed gašenja.
- **Popravka:** zakazati dok je plugin još živ. U Reminders hvatati `NOTIFICATION_WM_GO_BACK_REQUEST` i zvati `leave()` kad je `get_tree().quit_on_go_back` uključen. Usput: `quit_on_go_back` nije postavljen u `project.godot` (podrazumijevano je `true`); to je otvoreno od pregleda builda 23.
- **Dokaz:** na telefonu ili emulatoru uključiti podsjetnike, Back na Homeu, pa `adb shell dumpsys jobscheduler | grep -i meadow` (ili logcat plana). U GUT-u osloboditi lažni backend prije `remove_child(rem)`; tada test treba pasti na sadašnjem kodu.

### N-21 · Mod za ljevake: poruka plijena prekriva cvijet cilja — vjerovatno (izgled)

- **Gdje:** `ui_run.gd:108` (`hud_rect`) u modu za ljevake pomjeri `FEED_RECT` na x 606–1046, y 214–364 (`run_controller.gd:2187`). Cvijet cilja ogledane trake (`run_progress_rail.gd:54-55`) je otprilike na x 964, y 312–472. Poruke se crtaju iznad trake.
- **Scenarij:** u levelu s modom za ljevake svaka poruka „+N" prekrije cvijet cilja (pupoljak → cvijet, i meta vodiča „Reach the gate"). U običnom rasporedu se ne preklapaju.
- **Popravka:** u modu za ljevake ograničiti desni rub poruke na `TRACK_RIGHT` (910) ili je staviti ispod Coin čipa.
- **Dokaz:** snimak `left_handed_capture.gd` s porukom na ekranu (čeka dozvolu za prozor), ili headless provjera da se `pickup_feed.get_global_rect()` ne siječe s gornjih 300 px `Guide.rect_of(progress_rail)`.

### N-22 · Dvije nove provjere ne mogu pasti — vjerovatno (test)

- **`de623f5` (oblak #2):** u `journal_detail_smoke` 7b provjera „ne smije ništa preuzeti" ne može pasti. Red pod zalijepljenim zaglavljem (t2) se čuva tek na T2, pa nema zonu preuzimanja ★3. Pravi test je provjera otvaranja detalja, a ona bi pala bez popravke.
  - **Popravka:** pod zaglavlje staviti red ★3 (t3), da se pokrije i `T3ClaimZone`.
- **`73f2e2a` (oblak #11b):** provjera čita `FlowerAssets._cache` / `_pending`, koji su statični i zajednički cijelom procesu smokea. Ako je druga stranica huba već učitala `<other>_t2`, provjera prolazi i bez popravke.
  - **Popravka:** očistiti keš na početku koraka ili tražiti teksturu koju niko drugi ne učitava.
- Ovdje nije pokretano. Nalaz je pregledača, a ova sesija je provjerila samo da fajlovi i commiti postoje.

## 2c. Faza 1c — ekonomija i Pillar 2 za cijeli sljedeći build (2026-12-29)

> **Baza:** `claude/next-build-integration-88396f` @ `6b9a851`.
> **Kako:**
> - prihode i troškove su pročitala dva pregledača (subagenta) kroz `git show`;
> - ključne brojke, rupe i Pillar 2 provjerila je ova sesija u kodu;
> - probe: headless Godot (`--audio-driver Dummy`, scratch APPDATA, watchdog `ok_godot: true`) na kopijama `daily_gift.gd`, `daily_goals.gd` i `activity_log.gd` sa `6b9a851`, bez izmjena;
> - model prihoda: `scripts/analytics/b24_economy_sim.py` (Python, bez Godota) na privremenom checkoutu `6b9a851` u scratchu (§ 5a).
>
> **Odluka koordinatora (N-12):** jednokratni cilj Endlessa 5:00 (400 C) Brisk igrač dobija tek poslije 5:00 **stvarne** igre. Ide u popravku N-12.

### N-23 · Dnevne nagrade nemaju zaštitu od pomjeranja sata — sitno (ekonomija, varanje)

- **Gdje:** `_today_key()` (`game_state.gd:2551`) je lokalni datum telefona. Svaka dnevna provjera poredi samo „≠ zadnji dan":
  - dnevni sanduk G2: `last_daily_chest_day != _today_key()` (`game_state.gd:2561`);
  - Pipov poklon G4: `pip_day != today` (`daily_gift.gd:207`);
  - dnevni ciljevi G1: `needs_roll` / `ensure` (`daily_goals.gd:63, 84`), a gotovi nepokupljeni ciljevi se pri tom isplate sami;
  - strop Arena combo coina: `combo_coin_day != today` (`arena.gd:69`);
  - weekly bloom: `week == current_week_key()` (`weekly_seed.gd:163`);
  - Free coins (N-16, isključeno).

  Samo poklon za povratak (G3, `touch`, `daily_gift.gd:140`) ignoriše sat vraćen unazad.
- **Scenarij:** igrač mijenja datum telefona 30.12. → 29.12. → 30.12. … Svaka promjena ponovo otvori sanduk niza (75–150 C + 5–8 sjemena, niz ide dalje), Pipov poklon (20 C + 1) i nov skup dnevnih ciljeva. Skok sata za 3+ dana unaprijed svaki put da i poklon za povratak (150 C + 6 rijetkih sjemena).
- **Dokaz (proba):**
  - 10 promjena datuma: 10 sanduka (+930 C) i 10 Pipovih poklona (+200 C);
  - poklon za povratak se vraćanjem sata unazad ne pokrene (taj dio je zaštićen);
  - tri skoka od po 3 dana unaprijed: 3 poklona za povratak;
  - dnevni ciljevi se izvlače iznova na svakoj promjeni.
- **Težina:** igra nema IAP (`IAP_ENABLED := false`), tabele rekorda ni razmjene, pa varalica kvari samo svoju igru. Zato je sitno. Ako se IAP vrati, ova rupa postaje važna.
- **Popravka:** jedan „dan igre" koji ne ide unazad: `game_day = max(_today_key(), najveći viđeni dan)`. Isti obrazac već ima `touch()`. Svi dnevni sistemi koriste taj dan. Skok unaprijed i dalje radi, kao u većini igara, ali poslije njega dnevne nagrade stoje dok pravi datum ne stigne.
- **Test:** GUT: sanduk uzet 30.12., pa `can_claim_daily_chest()` na 29.12. i opet 30.12. = false. Isto za Pipov poklon, ciljeve i Arena strop.

### N-24 · Sjeme iz runa se ne snima dok igrač ne tapne Camp ili Retry — važno (postojeće)

- **Gdje:**
  - `finish_run` (`game_state.gd:2186-2265`) upiše coine runa u novčanik i snimi save, ali sjeme drži samo u `last_seed_bag`, u memoriji;
  - `last_seed_bag`, `last_run_coins`, `loot_doubled`, `resume_pending` i `carry_*` nisu u saveu (`_build_save_text`, `game_state.gd:742`; nijedno `apply` ih ne čita);
  - sjeme ide u korpu tek kroz `deposit_loot_to_camp`: `go_to_camp` (`:1368`), `begin_fresh_run` (`:2456`) ili `camp_controller.gd:87`;
  - `_notification` na pauzi i zatvaranju (`:668-684`) samo snima, a ne prebacuje plijen.
- **Scenarij:**
  1. igrač završi run i na ekranu plijena zatvori aplikaciju (prevlačenje iz liste aplikacija), ili ga nešto prekine pa Android ugasi igru u pozadini. Sjeme tog runa nestane, coini ostanu;
  2. igrač pogleda reklamu Double na telefonu s malo RAM-a, a Android ugasi igru dok reklama traje. Udvostručeno sjeme nestane;
  3. Revive (reklama): `_apply_revive_clawback` skine pola coina i odmah snimi (`:2494-2513`). Ako se igra ugasi prije nastavka runa, `resume_pending` se ne vrati, pa igrač ostane i bez tih coina i bez nastavka.
- **Zašto važno:** sjeme je glavni put napretka (cvijeće, nadogradnje, otključavanje sezona), a Pillar 1 kaže „barem nešto za kamp". Gubi se ono što je igrač pošteno skupio ili za što je gledao reklamu. Grešku nije unijela ova integracija; postoji od F3 (`last_seed_bag`).
- **Popravka:**
  - u `finish_run` odmah staviti sjeme u korpu (`add_seeds_to_bag`), a `last_seed_bag` ostaviti samo za prikaz i za ×2, koji tada dodaje razliku u korpu;
  - ili snimati `pending_loot` (sjeme, stanje ×2, revive) i vratiti ga pri učitavanju.
- **Test:** GUT: `finish_run` sa sjemenom, pa `_build_save_text` → novi GameState → `apply`; sjeme mora biti u korpi. Isto poslije `double_loot_placeholder` i poslije `request_revive`.

### N-25 · Plaćene teme: „Cosmetic only — no extra loot", a donose punu sezonu s nagradama — sitno (tekst; Pillar 2 ako se IAP vrati)

- **Gdje:** `monetization_config.gd:166-196`: opis sve četiri teme (Moonlit Warren, Coral Tide, Starfall Glade, Ember Fen) je „Cosmetic only — no extra loot or magnet power.". Tema je zapravo cijela sezona (`seasons.gd`) sa svojim sjemenjem, 25 levela i redom nadogradnji.
- **Scenarij:** tema košta 10 000 C, a vraća jednokratno oko 5 780 C:
  - sanduci puta 4 200 C (`level_path.gd:34`);
  - Endless ciljevi 950 C (`endless_goals.gd:11`);
  - ★3 u Journalu 330 C (`game_state.gd:67`);
  - trofej polja 300 C (`meadow_trophy.gd:12`);
  - uz to cvijeće sanduka i novo sjeme.

  Danas se teme kupuju samo coinima, pa nema plaćanja za prednost. Tekst ipak nije tačan. Ako se IAP vrati, tema za € postaje i izvor coina i napretka, što opis skriva.
- **Popravka:** tekst npr. „New season: own seeds, path and rewards. No extra power in runs." Ili, ako vlasnik želi da tema zaista bude samo izgled, ukloniti nagrade puta u temama. To je odluka vlasnika.

### N-26 · Starter Pack ima 7-dnevno odbrojavanje — sitno, uspavano (IAP isključen)

- **Gdje:** `monetization_config.gd:139` („7 days only."), `STARTER_PACK_DAYS`; `game_state.gd:1198-1205` (`starter_pack_seconds_left`); prikaz „%dd left" / „%dh left" (`visual/ui_shop_v2.gd:250-251`) i veo „Expired" s katancem (`shop_support_card.gd:193-215`).
- **Scenarij:** kad se IAP vrati, novi igrač u Shopu vidi ponudu koja ističe za 7 dana od prve instalacije. To je FOMO i odbrojavanje, a pitanje Pillar 2 („ima li FOMO-a, odbrojavanja") je tu da ih ne bude. Starter pack je po Pillar 2 dozvoljen, ali odbrojavanje nije dio toga. Danas se kartica ne gradi (`shop_screen.gd:414-417`).
- **Popravka:** prije uključivanja IAP-a ukloniti rok (ponuda bez isteka, ili do kupovine), ili to svjesno upisati u `design-pillars.md` kao izuzetak.

### N-27 · `Cosmetics.buy_with_coins` ne provjerava izvor ni cijenu 0 — sitno, uspavano

- **Gdje:** `game/scripts/economy/cosmetics.gd:61-74`. `_try_spend_coins(0)` vraća true (`game_state.gd:1891-1892`). `pip_knight` (Sir Pip) ima `source: "iap"` i `coin_cost: 0` (`cosmetics.json:104-106`), a prodaje se za 3 000 C kroz `IAPManager.buy_with_coins` (`monetization_config.gd:201-209`).
- **Scenarij:** svaki budući UI put koji pozove `Cosmetics.buy_with_coins("pip_knight")` dao bi Sir Pipa besplatno. Danas ga zove samo `shop_screen.gd:667`, a kartice za coine se prave samo za `source: shop`, pa nije dostupno. (U fazi 1b je ovo bila samo napomena, § 4b.)
- **Popravka:** u `buy_with_coins` odbiti stvar kad `source != "shop"` ili `coin_cost <= 0`.
- **Test:** GUT: `buy_with_coins("pip_knight")` vraća false i ne daje stvar.

### N-28 · Zid na L20 / L25 (pomoći isključene) — važno · vjerovatno (model)

- **Gdje:** `game/data/run_levels/levels.json` → `"assist"`: `gentle_curve: false`, `second_wind: false`. Odluka BAL-01 / Q14 (`build-24/tezina-levela.md`): uključiti tek kad analitika v2 pokaže zid.
- **Scenarij** (model iz § 5a, kod na `6b9a851`, po 10 putovanja za svaki profil):
  - **lagani igrač** (casual, ~2 runa dnevno) ni u jednoj sezoni ne pređe L20 za 500 dana (0/10 putovanja). Zaglavi na L15–18. Gubi sanduke L20 i L25: 3 000 C i 15 ★3 po sezoni, a to je 71 % coina sa staze. „Kraj besplatnog sadržaja" ne stiže nikad. Sezone se ipak otključavaju, jer ★3 stižu iz mergea, samo sporo: Frost oko 64. dana, Amber oko 225. dana;
  - **srednji igrač** (average, ~8 runova) pređe L20 (Country oko 13. dana), ali L25 ni u jednoj besplatnoj sezoni (0/10). Gubi 2 000 C i 10 ★3 po sezoni;
  - **jaki igrač** nema zid.

  Ovo je stanje koje dobija svaki novi igrač kad build ode javno.
- **Dokaz:** model `b24_economy_sim.py` (§ 5a) i kalibracija u `tezina-levela.md` § 4: casual bez pomoći treba ~330 pokušaja za L20. Model nije kalibrisan na stvarnim igračima, pa je nalaz **vjerovatan**. Sigurno je samo da su prekidači isključeni.
- **Prijedlog:** odluka vlasnika prije javnog izdanja:
  - uključiti barem `second_wind`. Dotiče samo igrača koji padne 3 puta zaredom na istom kamenu, pa vještom igraču ništa ne olakšava. Po tabeli § 4 tog dokumenta, Second wind sam spušta casual na L20 sa ~330 na ~102 pokušaja, a sa krivom na ~6–13;
  - ili ostaviti oba isključena i zid gledati u analitici (`retention_forecast.py aptabase`), ali uz rok, jer javni igrači su uglavnom lagani i srednji profil.

### Pillar 2 — pregled cijelog builda (faza 1c)

Pitanje: ima li FOMO-a, odbrojavanja ili kazne za propušten dan, i je li ijedna plaćena prečica jača od besplatnog puta?

- **Kazna za propušten dan: nema.**
  - niz od 7 dana se ne vraća unazad (`MISSED_STEP_BACK := 0`, `daily_gift.gd`);
  - gotovi a nepokupljeni dnevni ciljevi isplate se sami pri sljedećem izvlačenju (`daily_goals.gd:84`);
  - niz Arene se nikad ne briše;
  - propuštena sedmica samo ne da weekly bloom;
  - povratak poslije 3+ dana daje poklon (G3).
- **FOMO i odbrojavanje: samo uspavano.** Jedino odbrojavanje je Starter Pack (7 dana, N-26), a ta kartica se bez IAP-a ne gradi. Weekly seed i weekly bloom se mijenjaju po sedmici, ali bez sata i bez gubitka.
- **Plaćena prečica: danas nema pravog novca.**
  - `IAP_ENABLED := false`, a plugin naplate je isključen. Remove Ads i Starter Pack se ne nude;
  - sve kupovine u Shopu su za coine. Pillar 2 provjerava kupovine pravim novcem, pa zid kupljiv coinima nije njegova tema;
  - rewarded reklame: Double loot nema dnevni strop i sa Loot Boostom daje do ×4 plijena, a Revive se dobija samo reklamom. Oboje je na ✅ listi Pillara 2 („rewarded revive, dupli loot"). Procjena koliko reklame dodaju je u § 5a.
- **Ako se IAP vrati, prvo ovo:**
  - **N-26:** odbrojavanje Starter Packa;
  - **N-25:** tema za € je i izvor oko 5 780 C. Opis to skriva;
  - **Loot Burst** (`booster_loot_burst`, +5 ★3 prema sljedećoj besplatnoj sezoni) je jedina stvar za novac koja direktno ubrzava napredak. Pillar 2 dozvoljava „consumable boostere u kampu", ali cijenu treba postaviti tako da ne preskače zid N-28;
  - **N-27:** zaključati `buy_with_coins`;
  - **N-23:** zaštita od pomjeranja sata postaje važna čim coini vrijede novca.

## 2d. Faza 1d — privatnost, Play pravila i spremnost za izdanje (2026-12-29)

> **Baza:** `claude/next-build-integration-88396f` @ `6b9a851`. Vrh grane je u međuvremenu `15f2def`: 3 commita perf mjerenja redizajna, koji ne diraju ništa od ovoga.
> **Kako:**
> - pregled je rađen samo čitanjem, kroz `git show` / `git grep`;
> - politika privatnosti je upoređena sa `privacy/index.html` na `master` (objavljena verzija, „Last updated: December 21, 2026");
> - tajne su tražene u istoriji svih 304 commita `master..15f2def`, u logovima exporta u glavnom checkoutu (samo brojanje, vrijednosti nisu čitane ni ispisane) i u ispisu kapije;
> - Play zahtjev za target SDK je provjeren na [developer.android.com](https://developer.android.com/google/play/requirements/target-sdk) i u [Play Console pomoći](https://support.google.com/googleplay/android-developer/answer/11926878).
>
> Godot nije pokretan.

### N-29 · Objavljena politika privatnosti ne opisuje analitiku v2 koju sljedeći build šalje — važno (Play, privatnost)

- **Gdje:** `privacy/index.html` na `master` (zadnja izmjena `cc6643d`, 2026-12-21) naspram `game/scripts/analytics/analytics_events.gd` na `6b9a851`.
- **Šta politika danas kaže:**
  - install date i dan igre poslije instalacije;
  - pređeni leveli, runovi, minute i odgledane reklame po danu;
  - razlog kad reklama ne stigne;
  - prekretnice;
  - verzija, OS, model telefona, jezik, slučajni broj sesije.
- **Šta build šalje, a politika ne spominje:**
  - zbir `summary` (`:690`): coini zarađeni i potrošeni po izvoru, prodaja u Campu, prelaz i pad levela 10–25, Second wind, **procijenjena zarada reklama po mjestu i valuta**, zahtjevi i neuspjesi rewarded reklama po mjestu;
  - `boost_up` (`:421`), `season_unlock` (`:439`), `first_fail` (`:338`), `guide_skip` (`:456`);
  - `consent` (`:469`): je li Googleov prozor za pristanak bio na ekranu i šta je ishod;
  - `second_wind` (`:409`), dnevni ciljevi `goals_open` / `goal_done` / `goals_bonus` (`:248`), `weekly_bloom` i `look_buy` (`:270`);
  - `review_prompt_shown` (`:233`) i `update_*` (`:221`).

  Tekst za sve ovo osim builda 24 već postoji u `build-23/analitika-v2.md` § 5. Tamo piše i da se objavi **prije uploada builda 23**. Build 23 nije uploadan, pa tekst nije objavljen, a nijedna grana ne mijenja `privacy/index.html` (provjereno kroz `git log --all -- privacy/index.html`).
- **Zašto važno:** Play pravila o korisničkim podacima traže da politika potpuno opiše šta aplikacija skuplja. Build bi išao javno s politikom koja prešućuje ekonomiju, zaradu reklama i ishod pristanka.
- **Data safety formular se ne mijenja:** svi novi podaci spadaju u već prijavljene *App interactions* i *Diagnostics* (`play-console-sutra.md` § 4), dok je `ERROR_EVENTS_ENABLED := false` (`analytics_events.gd:44`, provjereno).
- **Popravka** (vlasnik, jer push u `master` odmah objavljuje stranicu):
  1. odobriti tekst iz `analitika-v2.md` § 5 i dopuniti ga podacima builda 24, npr. „daily goals completed, looks bought with coins, whether the rating and update prompts were shown, and whether the game eased a level after repeated fails";
  2. objaviti stranicu prije uploada.
- **Prijedlog za kapiju:** jedna lista „događaji koje politika pokriva" (datum politike + imena). Kapija pada ako `AnalyticsEvents` šalje ime kojeg na listi nema.

### N-30 · Ručna lista kapije za telefon ne zna za build 23 i 24; D4 se nigdje ne provjerava na uređaju — važno (kapija)

- **Gdje:**
  - `scripts/release-check.ps1:204-232`: korak 6/6 „Provjeri rukom na telefonu";
  - `:42`: testovi iz paketa su samo `svg_source_smoke`, `touch_scroll_smoke` i `shop_open_smoke`.
- **Problem:** lista ima 27 stavki iz buildova 14–22. Nema nijedne za ono što je novo u sljedećem buildu i što se vidi tek na telefonu:
  - dozvola za obavještenja na Androidu 13+ i da podsjetnik stvarno stigne sutradan (G5; N-20 je baš to pitanje);
  - prozor za ocjenu (K1);
  - Googleov prozor za pristanak u EU i Settings → Privacy choices;
  - dnevni ciljevi, Pipov poklon i niz dana (G1, G2, G4);
  - Second wind (N-28, ako se uključi);
  - redizajn Shopa i Journala;
  - **D4 mali RAM:** faza 1b (§ 2b) je tražila da se na telefonu vidi da `OS.get_memory_info().physical` stvarno stiže, jer inače `LowRamMode` nikad ne radi. U kapiji to ne piše nigdje. `low_ram_atlas_smoke` radi samo na PC-u (korak 2), ne iz paketa i ne na Androidu.
- **Scenarij:** kapija kaže `RELEASE OK`, vlasnik prođe staru listu, a build ode bez ijednog pogleda na nova Android ponašanja. Isto se desilo s buildom 1.0.1 (code 10): skinovi i Nibbs nisu provjereni, a kapija je nastala baš zbog toga (`greske-katalog` #63).
- **Popravka:**
  - dopuniti listu stavkama iznad;
  - stavke za stare buildove skratiti na one koje još mogu puknuti;
  - za D4 dodati u Settings → Your stats (ili dijagnostiku) red „RAM: N MB · low-RAM mode on/off" i stavku „pogledaj red na telefonu".

### N-31 · Verzija u integraciji je i dalje 22 / „1.0.3" i kapija bi je pustila — sitno (izdanje)

- **Gdje:** `game/export_presets.cfg:47-48, 548-549, 782-783` (`version/code=22`, `version/name="1.0.3"`); `game/project.godot:18, 25`; `scripts/release-check.ps1:137-146`.
- **Scenarij:**
  - kapija traži samo da je code veći od zadnjeg u `play-uploads.md`. Tamo je zadnji 21, jer build 22 nije uploadan, pa 22 prolazi;
  - plan je 23 / 1.1, ali ništa to ne traži, a ime verzije kapija ne gleda;
  - ako je AAB 22 ikad poslan na interni test a nije upisan, Play odbije tek pri uploadu.
- **Popravka:**
  - u integraciji podići code i ime na sva tri Android preseta i u `project.godot` (23 / „1.1.0" ili kako vlasnik odluči);
  - kapija neka pada i kad je ime verzije isto kao u zadnjem redu `play-uploads.md`.

### N-32 · Kapija ne ograničava veličinu AAB-a — sitno (izdanje)

- **Gdje:** `scripts/release-check.ps1:201-202` samo ispiše `AAB N MB`.
- **Kontekst:**
  - build 20 je na Playu 46,4 MB za novu instalaciju, a AAB builda 21 je imao 69,4 MB;
  - art redizajna još nije u integraciji: `game/assets` ima 12,7 MB i na `master` i na `15f2def`;
  - Play odbija AAB čija je osnovna instalacija veća od 200 MB. Mnogo prije toga veći paket znači sporiju instalaciju i manje instalacija na slabim telefonima (D4 profil).
- **Popravka:**
  - pad iznad praga (npr. 150 MB);
  - upozorenje kad AAB naraste preko 20 % u odnosu na zadnji upload;
  - veličinu AAB-a upisivati u `play-uploads.md` (kolona) da kapija ima s čim da poredi.

### N-33 · Release APK šalje analitiku kao prava igra — sitno (kvalitet podataka)

- **Gdje:** `analytics_events.gd:116-117` (`should_enable`); `analytics.gd:50-54`.
- **Problem:** analitika je ugašena samo u editoru, headlessu i perf APK-u (N-08 je popravljen: feature `phone_perf`, a `android-export.ps1:181` to provjerava).
  - **Debug APK** (preset „Android Debug") šalje;
  - **release APK** (preset „Android Release APK", za emulator i probu na telefonu) šalje kao prava igra.
- **Scenarij:** svaka instalacija APK-a na emulatoru (agenti, `emulator-low-ram-testing`) ili na telefonu vlasnika upiše novu kohortu (`day` d=0) u Aptabase:
  - debug Aptabase vodi odvojeno (`isDebug` → prikaz *Debug*), pa on ne smeta;
  - release APK ide u prave podatke i može se izdvojiti samo po modelu (`sdk_gphone…`), a telefon vlasnika nikako.

  Retencija i ekonomija u `retention_forecast.py` tako broje test instalacije kao igrače.
- **Popravka:** release APK preset označiti feature tagom (npr. `sideload`, kao `phone_perf`) koji isključuje slanje, i dodati tu provjeru u `android-export.ps1`. AAB za Play ostaje kakav jeste.

## 2e. Faza 1e — rani review talasa 1 redizajna (2026-12-29)

> **Šta:**
> - U5 Art: `claude/redesign-u5-32e2d8` @ `a0d551e`;
> - U0a Shop školjka: `claude/redesign-u0a-8a5e3f` @ `e545cea`.
>
> Oba su jedan commit na `6b9a851`, pa je diff rađen prema `6b9a851`. `498a5d5` nije predak `a0d551e`.
>
> **U0b** (`claude/redesign-u0b-b4b6cb`) je commitao kasnije (`9c24c11`, 05:32) i pregledan je u dijelu „U0b Zajedničko" niže. Popravke U5 (`db79c49`), U0a (`979efa9`) i kapije (`b3d45d8`) su provjerene u „Provjera popravki". Nalazi tog nastavka su N-40–N-43.
> **Kako:** samo čitanje (`git show` / `git grep` / `git diff`). Uz to je pročitan čuvar laptopa `C:\Users\Alem\mm-watchdog\watchdog.ps1`, ali nije mijenjan.
>
> Godot nije pokretan: čuvar je pri provjeri davao `ok_godot: false`, a nijedan nalaz ne treba igru da se dokaže.

### U5 Art — `claude/redesign-u5-32e2d8` @ `a0d551e`

Jedan commit na `6b9a851`: 334 fajla, od toga 157 PNG-ova s `.import` i `_bake.json` u `game/assets/ui/redesign/common/`. Ostalo su alat `game/scripts/dev/redesign_bake.gd`, `scripts/redesign-bake.ps1`, manifest `design/ui-redesign/bake/common.json` (plus `_probe/`), smoke `redesign_common_art_smoke.gd`, GUT `test_redesign_bake.gd` i izvještaj `ugradnja/u5-art.md`. Kod koji igra izvršava U5 ne dodaje.

**Provjereno i u redu:**

- **Čuvar laptopa:** prije svakog Godota skripta čeka da `state.json` kaže `ok_godot: true` (`redesign-bake.ps1:47-59`, poziv u `:62`). Rupa za grešku pri čitanju je opisana u N-36.
- **Privremeni APPDATA:**
  - svaki Godot dobija svoj prazan folder `%TEMP%\mm_bake_appdata_<guid>`;
  - stari APPDATA se vraća u `finally` (`:63-73`), pa pravi save ostaje netaknut.
- **Gasi samo svoje procese:** `Stop-Process -Id $p.Id` gađa samo proces koji je skripta pokrenula, i to tek kad istekne `TimeoutSec` (`:75-78`). Skripta ne zove `godot-run`, `godot-watch` ni `godot-open`.
- **Zastavice:** `--headless --audio-driver Dummy --rendering-driver opengl3` su i na pečenju (`:143`) i na uvozu (`:194`).
- **Putanje:**
  - sve ide od korijena repoa (`godot-lib.ps1`, a u alatu `_abs()`);
  - u repo se piše samo u `out` iz manifesta i u `.md5` fajlove u `game/.godot/imported`;
  - logovi idu u `%TEMP%`;
  - `-Out` i `-Report` pišu gdje im se kaže, a uvoz tada preskaču (`:162`);
  - uvoz radi samo za izlaz unutar `game/` (`:174`);
  - probni manifesti imaju `out: "-"`, pa bez `-Out` padaju i ne mogu ništa upisati u igru (`redesign_bake.gd:136-139`);
  - `-RevertEolNoise` vraća samo praćene fajlove kojima se promijenio jedino kraj reda (`--ignore-cr-at-eol`, `:215-223`).
- **`.import` za svih 157 slika odgovara preporuci iz `u5-art.md` § Preporuka po grupi:**

  | Grupa | Slika | `compress/mode` | `high_quality` | `mipmaps/generate` | `fix_alpha_border` | `size_limit` |
  |---|---|---|---|---|---|---|
  | `ui/*` | 46 | 0 (Lossless) | false | false | true | 0 |
  | `fx/*` | 54 | 0 (Lossless) | false | false | true | 0 |
  | `season_scene/*` (back, front, parts) | 57 | 2 (VRAM) | **true** (ASTC 4×4 na telefonu, BPTC na desktopu) | false | true | 0 |

  - VRAM slike imaju oba uvezena fajla (`path.astc`, `path.bptc`), a `project.godot` ima `import_etc2_astc=true`;
  - filter teksture u Godotu 4 nije parametar uvoza, a projekt ga ne mijenja (podrazumijevano linearno);
  - Journal crta scenu sezone u traci visokoj 104 dp, ali preko širine, kao i kartica (`journal/spec.md:93`, bench k = 0,941), pa mipmape ne trebaju.
- **`FileAccess` na `res://` asset s `.import`:** nema ga.
  - Alat čita SVG izvore iz `design/ui-redesign/art`, a to je van `game/` i nema `.import`;
  - `_bake.json` se čita kroz `FileAccess` i ide u paket kao `.json` resurs (`export_filter="all_resources"`). U4 i U1 će ga tako čitati za pomake dijelova, i to je ispravno;
  - smoke `.import` čita kroz `ConfigFile`, a slike kroz `load()`.
- **Van AAB-a:** alat i smoke su u `scripts/dev/*`, koje AAB preset isključuje (`export_presets.cfg:515`), a `design/` je van `game/`. Debug, release APK i perf preseti `scripts/dev/*` ne isključuju, ali to je postojeće stanje, nije od U5.
- **LowRamMode:** U5 ne učitava ništa u igri, pa nema ni šta prekršiti.
  - Pravila za učitavanje (vidljive kartice, sheet sakrije ono ispod, Looks i Journal samo trenutni) su plan za U1, U4 i U2 (`u5-art.md` § LowRam). Provjeravaju se kad ti paketi stignu.
  - Napomena za U1 i U4 (vjerovatno): na GPU-u bez ASTC-a (npr. Adreno 3xx) Godot ASTC sliku pri učitavanju raspakuje u RGBA8. Scena tada u VRAM-u zauzima ~4× više (back 1016 × 680: ~0,7 → ~2,8 MB). Ti telefoni su obično baš oni sa ≤ 3 GB RAM-a. Budžet VRAM-a po ekranu (1,9–8,8 MB) zato treba provjeriti i za taj slučaj.
- **Mogu li testovi pasti:**
  - GUT `test_redesign_bake.gd` ima 8 testova s tačnim očekivanim vrijednostima (pravougaonici, pikseli, parametri) i pada čim se funkcija pokvari;
  - smoke pada:
    - kad nema `_bake.json`;
    - kad je lista slika prazna (`n > 0`);
    - kad fali slika ili `.import`;
    - kad se razlikuje veličina ili parametar;
    - kad VRAM slika nije višekratnik 4 ili ima mipmape;
  - smoke je u kapiji: `smoke-all.ps1:28` uzima svaki `scripts/dev/*_smoke.gd`;
  - šta ne može uhvatiti piše u N-34 i N-35.

### N-34 · Alat tiho pretvara nepoznat format uvoza u ASTC, a smoke to ne vidi — sitno (alat, test)

> **Riješeno** · `db79c49` (provjereno 2026-12-29, § 2e „Provjera popravki").

- **Grana · commit:** `claude/redesign-u5-32e2d8` @ `a0d551e`.
- **Gdje:** `game/scripts/dev/redesign_bake.gd:396, 399` (`PRESETS.get(preset, PRESETS["astc"])`), `:375`; `game/scripts/dev/redesign_common_art_smoke.gd:45-49`.
- **Šta:**
  - ime predloška koje ne postoji (greška u kucanju) ne obori pečenje, nego dobije parametre ASTC-a;
  - u `_bake.json` ostane upisano pogrešno ime (`"import": "loseless"`), a `params` su ASTC;
  - `redesign-bake.ps1` te parametre upiše u `.import`;
  - smoke poredi `.import` sa `_bake.json`, a oba je napisao isti alat, pa prolazi.

  Preporuka po grupi iz `u5-art.md` (UI i fx Lossless, scena VRAM + HQ) nigdje se ne provjerava.
- **Scenarij:**
  1. Paket talasa 2 (npr. U2 Looks) u svom manifestu napiše `"import": "loseless"` za okvire kartica.
  2. Ako su stranice slika višekratnik 4 (npr. 368 × 460), ne padne ni provjera višekratnika.
  3. Okviri za 9-slice idu kao ASTC 4×4: zamućeni rubovi, a uglovi 9-slicea nisu tačni na pikselu.
  4. Kapija prolazi.
- **Dokaz:** čitanje (`import_params` na `:393-404`; smoke na `:45-55` poredi samo s `params` iz `_bake.json`).
- **Prijedlog:**
  - nepoznato ime predloška (string, ili `base` u rječniku) treba da bude `_fails.append("…: nepoznat import '…'")`;
  - smoke treba da dobije malu tabelu `tag` → očekivani `compress/mode` i `high_quality` (`ui`, `fx` → 0; `season_scene.*` → 2 + true);
  - kad paketi talasa 2 dodaju svoje grupe, svaki dodaje svoj red u tu tabelu.

### N-35 · `_bake.json` zadržava stavke za izbačen art; stari PNG ostaje u AAB-u — sitno (alat, veličina)

> **Riješeno** · `db79c49`, a ostatak je N-43 (provjereno 2026-12-29, § 2e „Provjera popravki").

- **Grana · commit:** `claude/redesign-u5-32e2d8` @ `a0d551e`.
- **Gdje:** `game/scripts/dev/redesign_bake.gd:149-153` (počinje od starog `_bake.json`), `:160-167`. Nigdje se ne briše PNG koji više nije u manifestu.
- **Šta:**
  - pečenje dopunjava stari `_bake.json` umjesto da ga napravi iznova. To treba za `--only` (djelimično pečenje ne smije izgubiti druge stavke), ali važi i za puno pečenje;
  - kad se SVG preimenuje ili izbaci, njegov PNG, `.import` i red u `_bake.json` ostaju;
  - smoke prolazi, jer stari fajl i dalje postoji;
  - `redesign-bake.ps1` mu svaki put krpi `.import`.
- **Scenarij:**
  1. U1 preimenuje `ui/ribbons/ribbon_gold.svg` u `ribbon_amber.svg` i ponovo peče.
  2. Dobije novu sliku, ali `ribbon_gold.png` ostaje praćen u gitu, uvezen i u AAB-u.
  3. Kod sezona je to skuplje: dio scene je do 848 × 680 ASTC.
  4. `git status` ništa ne pokazuje, a nijedan test ne pada.
- **Dokaz:** čitanje.
- **Prijedlog:**
  - na punom pečenju (bez `--only` i `--list`) `meta_items` početi prazan;
  - za svaki PNG u `out` koji nije u novom `_bake.json` ispisati `BAKE FAIL zastarjele slike: …`, ili ih uz zastavicu `--prune` obrisati zajedno s `.import`;
  - smoke: rekurzivno izlistati `*.png` u `ROOT` i pasti na svaki koji nije u `_bake.json`.

### N-36 · `redesign-bake.ps1` pusti Godot kad ne može pročitati stanje čuvara — sitno (proces)

> **Riješeno** · `db79c49`; isti problem u `redesign-bench.ps1` riješen je u `b3d45d8` (provjereno 2026-12-29, § 2e „Provjera popravki").

- **Grana · commit:** `claude/redesign-u5-32e2d8` @ `a0d551e`.
- **Gdje:** `scripts/redesign-bake.ps1:48, 52`; `:75-79`.
- **Šta:**
  - kod je `catch { $ok = $true }`: greška pri čitanju ili parsiranju `state.json` računa se kao dozvola;
  - čuvar piše stanje sa `Out-File` (`C:\Users\Alem\mm-watchdog\watchdog.ps1:94`), koji prvo isprazni fajl pa ga piše. Ako skripta čita baš u tom trenutku, dobije prazan ili pola JSON-a, `ConvertFrom-Json` baci grešku, i Godot krene i kad je `ok_godot: false`;
  - ako fajla nema, skripta ne čeka uopšte. To je u redu na drugom računaru, ali to nigdje ne ispiše;
  - kad istekne `TimeoutSec`, `throw` dođe prije brisanja privremenog APPDATA, pa folder ostaje u `%TEMP%` (sitnica).
- **Scenarij:** laptop je vruć i čuvar upravo piše `ok_godot: false`. Pečenje u istom trenutku pročita prazan fajl i pokrene Godot (pečenje 157 slika traje minutama).

  Prozor je kratak, par milisekundi u svakom krugu čuvara, pa je to rijetko (**vjerovatno**). Ali pravilo „Godot samo uz `ok_godot: true`" je namjerno zatvoreno kad nešto nije jasno, a ovdje je otvoreno.
- **Dokaz:** čitanje skripte i čuvara.
- **Prijedlog:**
  - `catch { $ok = $false }`, jer petlja već čeka 15 s i pokuša opet;
  - kad fajla nema, ispisati jedan red „[bake] čuvar nije nađen";
  - APPDATA brisati u `finally`;
  - van repoa (vlasnikov alat): čuvar neka piše u `state.json.tmp`, pa `Move-Item -Force`.

### U0a Shop školjka — `claude/redesign-u0a-8a5e3f` @ `e545cea`

Jedan commit na `6b9a851`, 44 fajla (+3 516 / −987):

- `shop_screen.gd` je razbijen na školjku i dijelove u `game/scripts/ui/shop/`:
  - stranice `shop_page_{seasons,looks,boosters,support}.gd`;
  - zajednički tok kupovine `shop_purchase_flow.gd`;
  - `shop_sheet.gd` i `shop_toast.gd`;
- novi testovi: `shop_shell_smoke.gd`, GUT `test_shop_purchase_flow.gd`, sonde `scripts/dev/shop_probes/*` i bench `shop_shell_bench.gd`;
- četiri postojeća smokea (`coin_offers`, `iap_off`, `ember_fen`, `fixes_1016`) sada Shop pitaju kroz sonde.

Pregled je rađen čitanjem, uz jednog pomoćnog agenta koji je uporedio staro i novo ponašanje. Svaku tvrdnju iz nalaza sam ponovo provjerio u kodu.

**Provjereno i u redu (premješteni kod se ponaša kao prije):**

- **Kupovine za coine:**
  - `buy_cosmetic` = stari `_on_cosmetic_buy_confirmed` (`shop_screen.gd:665-683` na `6b9a851`);
  - `coin_buy_confirmed` = stari `_on_coin_buy_confirmed`.
  - Isti je redoslijed: kraj potvrde → kupovina → osvježavanje → kartica. Isti su i `spend_pop`, mjehurić „treba još", bilješka `look_buy` i ponori `look`, `season` i `shop`.
  - Prave zaštite su i dalje u `IAPManager.buy_with_coins` i `GameState.buy_cosmetic_with_coins`, a U0a ih ne dira.
- **Pojedine ponude:**
  - Sir Pip za coine, Merge Hint i plaćene teme su nepromijenjeni;
  - Loot Burst se nudi samo dok važi `can_buy_loot_burst()`;
  - „Free coins": AdManager se spaja u `_enter_tree` i odspaja u `_exit_tree`.
- **IAP isključen:**
  - stranica Support ne gradi kartice ni Restore link;
  - tab je skriven, a `select_tab("support")` se odbija;
  - ulaz otvara Looks.
- **Dodir:** dugmad kupovine su i dalje u `ScrollContainer` stranice, pa okidaju na puštanje. `TouchScroller` i dalje zove `cancel_press`.
- **Pravila projekta:**
  - nema `FileAccess` na `res://` asset;
  - `@onready` tipovi nisu mijenjani;
  - nema novih učitavanja tekstura van novih lica dugmeta.
- **Stari API:** svi getteri i delegati koje zovu smokeovi i igra i dalje postoje.
- **Prepravljeni smokeovi:** sonde rade isto što i stari kod. Tap je i dalje `emit_signal("clicked")`, a provjera „Support ne prodaje" je isti izraz (`support_probe.gd`).

  Napomena za review U3a: `support_probe.gd` kaže da U3a mijenja `sells_for_money` „po novim karticama". Zaštita „IAP isključen ne prodaje ništa za novac" tako prelazi u fajl koji mijenja paket koji pravi Support, pa tu izmjenu treba posebno pogledati.

**Za U0b, kad commita:**

- kuke huba `hub_page_entered`, `hub_page_left` i `hub_prewarm_step` (`shop_screen.gd:354-386`) danas niko ne zove, osim smokea (`meta_hub_controller.gd` zove samo `refresh_for_meta_hub`). To je po planu za U0b. Kad ih U0b spoji, provjeriti tri stvari:
  - da footer tab zove `hub_page_left`, jer inače otvoren sheet ostaje ispod sljedeće stranice i prvi Back ga zatvori nevidljivo;
  - da kartice ne ostanu neosvježene kad gradnju završi `_finish_build()` poslije `hub_prewarm_step`. `_finish_build()` osvježava samo dok je spojen vlastiti korak (`:159-164`), a danas pokrivene putanje pozovu `refresh_shop()` odmah poslije, pa je ovo **vjerovatno** bez posljedica;
  - koliko košta učitavanje četiri skripte stranica na glavnoj niti (`shop_screen.gd:128`, `load(...)`). One više nisu zavisnosti `shop_screen.tscn`, pa ih učitavanje u pozadinskoj niti ne pokupi. To treba izmjeriti sa `shop_shell_bench.gd`.

**Ishod (U0b `9c24c11` i U0a `979efa9`):**

- footer tab i swipe zovu `hub_page_left`, a Shop tada zatvori sheet bez animacije: riješeno;
- `hub_prewarm_step` Shopa sam zove `refresh_shop()` kad gradnja završi, pa kartice ne ostanu neosvježene: u redu;
- skripte stranica su sada `preload` (#302): riješeno.

Na samom spoju je nastao novi problem, N-40.

### N-37 · Otvoren `ShopSheet` ne zaustavlja skrol stranice ispod — sitno danas, važno prije U2 / U3a / U3b (uspavano)

> **Riješeno** · `979efa9` (provjereno 2026-12-29, § 2e „Provjera popravki").

- **Grana · commit:** `claude/redesign-u0a-8a5e3f` @ `e545cea`.
- **Gdje:**
  - `game/scripts/ui/shop/shop_sheet.gd:69` (veo `MOUSE_FILTER_STOP`), `:192-196` (`under`), `:219` (zaglavlje);
  - `game/scripts/ui/touch_scroller.gd:52-55` (`_usable`), `:58` (`_input`), `:88-91` (`_begin`).
- **Šta:**
  - veo sheeta zaustavlja samo GUI događaje;
  - `TouchScroller` stranice sluša u `_input()`, prije GUI-ja, i provjerava samo da je lista vidljiva i da je prst u njenom pravougaoniku. Grupu `shop_sheet_open` ne gleda niko; `block_hub_swipe` poštuje samo `SwipePager`;
  - `under` se sakrije tek kad je sheet otvoren do kraja, a uz providan veo (podrazumijevani, alfa 0,48) dokumentacija kaže da `under` ostane null.
- **Scenarij:**
  1. U2 otvori sheet stavke Looksa preko liste.
  2. Igrač povuče prstom gore ili dolje po sheetu ili velu.
  3. Lista Looksa ispod se skrola. Ako sheet ima svoju listu, skrolaju obje.
  4. Kad igrač povuče ručku sheeta, sheet ide dolje, a `_show_under()` odmah vrati stranicu. Stranica se skrola zajedno sa sheetom, i pomak ostaje i kad se sheet vrati na mjesto.
- **Usput (isti fajl):** `open()` se ignoriše dok se sheet zatvara (`:113-114`; `_open` postane false tek u `_finish_close`). Tap na istu karticu u ≤ 0,28 s poslije zatvaranja se izgubi.
- **Zašto testovi ne vide:** `shop_shell_smoke` povlači sa `simulate_drag` (`:175, 185`), a veo zove direktno preko `_on_veil_input` (`:219`). Pravi dodir preko sheeta nijednom ne prođe kroz `TouchScroller`.
- **Dokaz:** čitanje. Nijedna stranica još ne otvara sheet, pa na telefonu nije viđeno.
- **Prijedlog:**
  - `TouchScroller._usable()` treba da vrati false dok postoji čvor u grupi `shop_sheet_open`, a lista nije unutar tog sheeta. Alternativa: sheet dok je otvoren drži `SceneRouter` blok za sve osim sebe;
  - `open()` usred zatvaranja: obrnuti tween (kao `close()` usred ulaza);
  - u `shop_shell_smoke` dodati pravi `InputEventScreenTouch` / `ScreenDrag` (`Input.parse_input_event`) preko otvorenog sheeta i provjeriti da `scroll_vertical` stranice ostane isti.

### N-38 · Prekinut prelaz taba preskoči `on_hidden()` stranice koja je izlazila — sitno, uspavano

> **Riješeno** · `979efa9` (provjereno 2026-12-29, § 2e „Provjera popravki").

- **Grana · commit:** `claude/redesign-u0a-8a5e3f` @ `e545cea`.
- **Gdje:** `game/scripts/ui/shop_screen.gd:199` (`_page_tween.kill()`), `:204` (`p.visible = false`), `:225-229` (`tween_callback` sa `outgoing.on_hidden()`).
- **Šta:**
  - novi ugovor stranice (`shop_page.gd`) obećava par `on_shown()` / `on_hidden()`;
  - kad igrač tapne treći tab dok prelaz traje (~0,2 s, Reduce motion ~0,11 s), tween se ubije prije povratnog poziva;
  - stranica koja je izlazila se sakrije u petlji na `:204`, ali `on_hidden()` ne dobije.
- **Scenarij:**
  1. Paket talasa 2 (U1 `PartMotion`, U2 animacija stavke) pokrene petlju u `on_shown()` i gasi je u `on_hidden()`.
  2. Igrač brzo tapne Seasons → Looks → Boosters.
  3. Petlja Seasonsa radi i dok je stranica skrivena, i troši frejmove.

  Danas nijedna stranica nema `on_hidden()` (u `shop_page.gd:109` je prazan), pa je ovo uspavano.
- **Dokaz:** čitanje.
- **Prijedlog:** prije `kill()` zapamtiti stranicu koja je izlazila. Ako tween nije završio, za nju pozvati `on_hidden()` i vratiti `modulate.a = 1`. GUT ili smoke: dva brza `select_tab` zaredom, pa brojač `on_hidden` na probnoj stranici.

### N-39 · Novi testovi U0a ne mogu pasti na dijelu onoga što tvrde — sitno (test)

> **Riješeno** · `979efa9` (provjereno 2026-12-29, § 2e „Provjera popravki").

- **Grana · commit:** `claude/redesign-u0a-8a5e3f` @ `e545cea`.
- **Gdje:** `game/test/unit/test_shop_purchase_flow.gd:19-36, 98-101, 116, 164-166`; `game/scripts/dev/shop_shell_smoke.gd:70-71, 175, 185, 208, 219, 416-432`.
- **Šta (`test_shop_purchase_flow.gd`):**
  - `buy_cosmetic` uvijek dobije karticu `null`, pa grana uspjeha (`shop_purchase_flow.gd:100-105`) nikad ne radi. Brisanje `GameState.cosmetics_changed.emit(...)`, `show_bought()` ili `spend_pop()` ne obori nijedan test u fajlu;
  - `connect_iap()` se ne zove, pa `_on_purchase_completed` i `_on_purchase_failed` ovdje nisu testirani. Pokrivaju ih samo `coin_offers_smoke` (toast Loot Bursta, Sir Pip obučen);
  - zaštita za sezonu zaključanu za test (`:164-166`) se tiho preskoči, jer je `LOCK_UNRELEASED_SEASONS := false` (`economy/seasons.gd:32`).
- **Šta (`shop_shell_smoke.gd`):**
  - `_played()` vrati true kad nema `AudioManager`-a (`:70-71`), pa provjere zvuka tada prolaze same od sebe. AudioManager je autoload, pa je ovo slabo mjesto, ne greška;
  - sheet se testira samo preko `simulate_drag`, `_on_veil_input` i `_emit_clicked`, pa propušta N-37;
  - pravi dodir (`:416-432`) koristi golu `ShopCard` bez dugmeta kupovine. Pravilo „dodir na dugme kupovine nije tap kartice" se nikad ne isproba pravim dodirom.
- **Šta ima zube:**
  - potvrda i istek, i to i sa zastarjelim tajmerom;
  - bilješka `look_buy`, ponori coina i tačan iznos u novčaniku;
  - zaštita „već kupljeno" u `money_buy`.
- **Dokaz:** čitanje.
- **Prijedlog:**
  - u GUT-u dati `buy_cosmetic` probnu `ShopCard` i provjeriti `cosmetics_changed` (signal), `show_bought` i `spend_pop`;
  - jedan test sa `connect_iap()` i lažnim `purchase_completed` / `purchase_failed`;
  - zaključan test sezone isprobati preko `override` umjesto konstante;
  - u smokeu pravi dodir na dugme kupovine u kartici, plus dodir iz N-37.

### U0b Zajedničko — `claude/redesign-u0b-b4b6cb` @ `9c24c11`

Jedan commit na `6b9a851`, 27 fajlova (+2 820 / −56). U igri mijenja:

- `touch_scroller.gd`: vodoravna traka `attach_rail`;
- `hub_pressable.gd`: `action_on_release`;
- `ui_motion.gd`: tokeni redizajna i grupa `RM_GROUP`;
- `season_ambient.gd`: kapa, `move_to` i Reduce motion;
- `audio_manager.gd`: fanfara kupljene sezone (S2 B);
- `sfx.gd`: `bloom_step`;
- `meta_hub_controller.gd`: kuke stranica, red pripreme i pokrov za prvo crtanje.

Novo je `part_motion.gd` sa dva shadera. Ostalo su testovi (`touch_rail_smoke`, `hub_prewarm_smoke`, `touch_drive.gd`, dva GUT-a), dvije PowerShell skripte i izvještaj `u0b-shared.md`.

Pregled je rađen čitanjem. U0a i U0b su odvojene grane na `6b9a851`, pa je njihov spoj provjeren čitanjem obje grane (`979efa9` i `9c24c11`), bez spajanja i bez pokretanja. Godot ni ovdje nije pokretan: čuvar je pri provjeri davao `ok_godot: false`, a nijedan nalaz ne traži igru da se dokaže.

**Provjereno i u redu:**

- **Dugme u skrol listi i dalje okida na puštanje.** Stari put `HubPressable` (bez `action_on_release`) je isti kao prije:
  - `_sound_done` je na tom putu uvijek false, pa zvuk i signal idu kao do sada;
  - `_input` dugmeta je ugašen (`set_process_input(false)` u `_ready`), a sve podklase zovu `super._ready()`.
- **`action_on_release`:**
  - van liste zvuk ide na pritisak, a u listi i traci na puštanje. `clicked` ide samo na puštanje na dugmetu (± `TAP_SLOP`);
  - emulirani miš s telefona se proguta, a gleda se samo prvi prst (`index 0`);
  - pomak veći od 12 px poništi pritisak, i kroz `gui_input` i kroz `_input`. Swipe huba zato ne okine dugme: dugme je dublje u stablu od pagera, pa njegov `_input` vidi pomak prvi;
  - kad puštanje pojede neko drugi (pager), `_drop_stale_press` pusti dugme odmah poslije, pa ne ostane pritisnuto;
  - `_input` dugmeta radi samo dok je prst dolje.
- **Traka (`attach_rail`):**
  - os je zamijenjena na svim mjestima (`_axis`, `_cross`, `_get_value`, `_set_value`), pa uspravna lista radi isto kao prije;
  - traka u listi: `TouchScroller` liste je `INTERNAL_MODE_BACK` dijete, pa `_input` dobije prije trake. Ko prvi pređe prag, uzme gestu (`_claim_gesture`), a drugi je pusti. Dijagonala ne skrola nijedno;
  - traka je u `block_hub_swipe`, pa gesta koja krene na njoj ne pomjeri hub.
- **`touch_rail_smoke` može pasti** na svakom od ovih pravila. Ima ~40 provjera s pravim `InputEventScreenTouch` / `ScreenDrag`, i kroz `Input` s emuliranim mišem. Šta ne pokriva piše u N-41.
- **`PartMotion`:**
  - shader je `preload` resurs (`part_motion.gd:22-23`), nigdje nema `Shader.new()`;
  - materijal je po instanci jer nosi svoju teksturu parametara, a njihanje dijeli najviše 2 × 16 materijala;
  - tekstura parametara je RGBAF i čita se sa `texelFetch` i `filter_nearest`. Zato ne treba linearno filtriranje float tekstura, koje dio Mali i PowerVR GPU-ova nema;
  - `custom_aabb` je postavljen, pa 2D renderer ne odsiječe dijelove koji se pomjeraju (#316).
- **Reduce motion:**
  - uniform `still` i grupa `RM_GROUP` rade;
  - Settings tu grupu još ne zove (`u0b-shared.md` § Za UZ, tačka 1). Do tada prekidač ne zaustavi `PartMotion` i ambijent na ekranu koji je već otvoren. Taj red mora ući zajedno s U1 i U4 (§ 5, tačka 8).
- **`SeasonAmbient`:**
  - kapa bira čestice ravnomjerno kroz sve slojeve;
  - `max_particles = 0` ostavlja Home i run kao do sada;
  - `move_to` koristi `reparent`, pa vrijeme petlje ne skoči;
  - pod Reduce motion petlja stvarno stane (`set_process(false)`).
- **Fanfara kupljene sezone (S2 B):**
  - rok je po satu (`Time.get_ticks_msec()`), pa dug frejm kupovine ne skrati 0,3 s;
  - stari tajmer poništi serijski broj;
  - dok je fanfara zakazana, tuđi `unlock` se ne pusti drugi put;
  - obnova kupovina ide kroz `purchase_restored`, a ne `purchase_completed` (`iap_manager.gd:604-606`), pa pri pokretanju igre nema lažne fanfare;
  - GUT `test_season_unlock_sound` provjerava prozor 250–480 ms i ostale slučajeve.
- **Kuke huba:**
  - i footer tab i swipe idu kroz `_on_page_changed` → `_sync_page_hooks`. Shop zato dobije `hub_page_left`, a U0a tada zatvori sheet bez animacije (`shop_screen.gd:397-402` na `979efa9`). To rješava prvu stavku iz liste „Za U0b" iznad;
  - red pripreme radi najviše jedan komad po frejmu i samo kad je hub miran 120 ms, a skup komad plati pauzom;
  - stari Journal `prewarm()` ide kroz isti red i, kao i prije, samo dok Journal nije na ekranu.
- **Pokrov za prvo crtanje:**
  - stanje stranice se čuva jednom, s brojačem (`_cover_pages`, #312);
  - dodir vrati sve prije GUI-ja, a izlazak iz huba prekine pokrov;
  - da li je crtanje stvarno skriveno iza pozadine, headless ne vidi. To mjeri U4 na prozoru.
- **`TouchDrive`** je u `scripts/dev/`, koje AAB isključuje, i koristi ga samo dev kod. `class_name` u `scripts/dev/` već postoji (`CampSmokeUtil`).
- **Skripte:** `redesign-bench.ps1 -Script` i `screen-matrix.ps1 -Script` / `-Offscreen` samo dodaju parametar. Ne gase tuđe procese i ne diraju APPDATA van onoga što su već radile.

### N-40 · Na spoju U0a i U0b ulaz u Shop zove `refresh_shop()` dvaput u istom frejmu — važno (performanse, poslije spajanja)

- **Grana · commit:** spoj `claude/redesign-u0b-b4b6cb` @ `9c24c11` i `claude/redesign-u0a-8a5e3f` @ `979efa9`. Svaka grana je sama za sebe u redu.
- **Gdje:**
  - `game/scripts/meta/meta_hub_controller.gd:407` (`_refresh_embedded_page(index)` → `:829` `page.refresh_for_meta_hub()`);
  - `:411` (`_sync_page_hooks()` → `:496` `cur.call("hub_page_entered")`);
  - `game/scripts/ui/shop_screen.gd:336-345, 383-386, 391-392` (na `979efa9`).
- **Šta:**
  - pri promjeni stranice hub prvo zove `refresh_for_meta_hub()` nove stranice, pa odmah `hub_page_entered()`;
  - Shop u `hub_page_entered()` opet zove `refresh_for_meta_hub()`. Ulaz (`_enter_shop`) se u istom frejmu preskoči, ali `refresh_shop()` se ne preskoči;
  - `refresh_shop()` osvježi sve kartice na sve četiri stranice, prođe kroz sve kartice (`let_touch_through`) i javi hubu (`_notify_hub_chrome`). Sve to se u frejmu ulaska u Shop uradi dvaput;
  - isto se desi kad hub krene sa Shopa (`_finish_boot` → `_on_page_changed`).
- **Scenarij:** igrač pređe na Shop swipeom ili tabom. U frejmu kad Shop postane trenutna stranica `refresh_shop()` radi dvaput.

  Danas cijeli `refresh_for_meta_hub` Shopa traje ~10,4 ms na laptopu (`hub_switch_bench`, `u0b-shared.md` § FPS), a veći dio toga je `refresh_shop()`. Na telefonu je to nekoliko puta više, i to baš u frejmu koji redizajn mjeri (`hub_shop_first_1s`).
- **Zašto testovi ne vide:**
  - U0a kuke zove ručno (`shop_shell_smoke`);
  - U0b ima probnu stranicu koja samo bilježi pozive (`hub_prewarm_smoke`);
  - na `9c24c11` Shop još nema `hub_page_entered`, pa ni FPS tabela U0b ovo ne mjeri.
- **Dokaz:** čitanje obje grane. Koliko košta drugi poziv nije mjereno: **vjerovatno** +5–8 ms na laptopu. Izmjeriti `hub_switch_bench` poslije spajanja.
- **Prijedlog:**
  - u hubu: stranici koja ima `hub_page_entered` ne zvati `refresh_for_meta_hub()` u `_refresh_embedded_page()`, jer je kuka zamjenjuje. To važi i za Journal kad U4 doda kuke;
  - ili u Shopu: `hub_page_entered()` ne radi ništa kad je `_entered_frame == Engine.get_process_frames()`;
  - test poslije spajanja: jedna promjena stranice = tačno jedan poziv `refresh_shop()`.

### N-41 · Traka odskrolana van liste i dalje hvata dodir i blokira swipe huba — sitno, uspavano

- **Grana · commit:** `claude/redesign-u0b-b4b6cb` @ `9c24c11`.
- **Gdje:**
  - `game/scripts/ui/touch_scroller.gd:138` (`_scroll.get_global_rect().has_point(pos)`);
  - `game/scripts/ui/swipe_pager.gd:184-194` (`should_block_hub_swipe_at` gleda samo `is_visible_in_tree()` i pravougaonik);
  - `game/scripts/meta/meta_hub_controller.gd:613-641` (pokrov).
- **Šta:**
  - `TouchScroller` i `SwipePager` gledaju cijeli pravougaonik čvora, a ne da li ga lista oko njega odsijeca;
  - `attach_rail` izričito podržava traku u listi. Kad se lista odskrola, traka leži iznad ili ispod vidljivog dijela liste: preko zaglavlja, tabova Shopa ili donjeg menija;
  - GUI tu radi dobro, jer odsječene kontrole ne primaju dodir. `_input` to ne zna.
- **Scenarij:**
  1. Paket stavi traku u listu, npr. red sezona.
  2. Igrač skrola listu dolje, pa traka ode ispod zaglavlja.
  3. Igrač povuče vodoravno preko zaglavlja da pređe na drugu stranicu huba.
  4. Nevidljiva traka se pomjeri i `TouchScroller` pojede gestu. `SwipePager` vidi traku u `block_hub_swipe` i hub se ne pomjeri.

  Isto se desi i na frejm-dva dok je stranica pod pokrovom pomjerena na mjesto trenutne (`:634`): njeni čvorovi u `block_hub_swipe` blokiraju swipe koji tada krene.
- **Zašto je uspavano:**
  - prema specovima traka Journala stoji iznad knjige, a traka sekcija Looksa je zalijepljena iznad liste (`journal/spec.md:49, 102`; `shop-looks/spec.md:51`);
  - `touch_rail_smoke` testira traku u listi samo dok je lista na vrhu (`_home`, `scroll_vertical = 0`).
- **Dokaz:** čitanje.
- **Prijedlog:**
  - u `TouchScroller._begin` i u `should_block_hub_swipe_at` tačka mora biti i u pravougaoniku svakog roditelja koji odsijeca (`ScrollContainer` ili `clip_contents`). Dovoljna je jedna pomoćna funkcija u `drag_scroll.gd`;
  - u `should_block_hub_swipe_at` preskočiti čvor koji ne radi (`not ctrl.can_process()`), jer je stranica pod pokrovom ugašena;
  - u `touch_rail_smoke`: skrolati listu tako da traka ode iznad nje, povući vodoravno preko tog mjesta i provjeriti da se hub pomjeri, a traka ne.

### N-42 · Pri izlasku iz huba `hub_page_left` stiže kad je stranica već van stabla — sitno, uspavano (ugovor kuke)

- **Grana · commit:** `claude/redesign-u0b-b4b6cb` @ `9c24c11`.
- **Gdje:** `game/scripts/meta/meta_hub_controller.gd:1009-1014` (`_exit_tree` → `hub_page_left`); API u `u0b-shared.md` § Kuke huba.
- **Šta:**
  - Godot zove `_exit_tree` roditelja tek kad su sva djeca izašla iz stabla;
  - zato stranica pri izlasku iz huba dobije `hub_page_left()` dok je `is_inside_tree()` false. Tada je `get_tree()` null, a `create_tween()` javi grešku;
  - API to ne kaže, a ista kuka se pri običnoj promjeni stranice zove dok je stranica u stablu.
- **Scenarij:** U1, U2 ili U4 u `hub_page_left()` / `on_left()` pokrene tween zatvaranja ili zove `get_tree().call_group(...)`. Pri svakom ulasku u run (hub izlazi) log dobije grešku, a taj dio posla se ne uradi.

  Danas je lanac U0a siguran: `on_left()` je prazan, a `close(false)` ne treba stablo.
- **Zašto testovi ne vide:** probna stranica u `hub_prewarm_smoke` samo zapiše „left" i ne gleda `is_inside_tree()`.
- **Dokaz:** čitanje, i dokumentacija Godota 4 za `Node._exit_tree`: kod čvora s djecom zove se zadnji, kad su sva djeca već izašla iz stabla.
- **Prijedlog:**
  - u API-ju (`u0b-shared.md`) napisati: pri izlasku iz huba `hub_page_left` dolazi van stabla, pa tu bez tweena, `get_tree()` i zvuka;
  - ili da hub zove `hub_page_left` prije nego što scena ode, npr. iz `SceneRouter`-a prije promjene scene;
  - u `hub_prewarm_smoke` probna stranica neka zapiše i `is_inside_tree()` u trenutku poziva.

### Provjera popravki (2026-12-29)

| Nalaz | Popravka | Šta je provjereno | Status |
|---|---|---|---|
| N-34 | U5 `db79c49` | `import_error()` obori pečenje za nepoznat predložak, `base` i parametar (`KNOWN_PARAMS`), i na nivou manifesta i po stavci. `import_params()` više nema tihi ASTC. Smoke ima svoje tabele `POLICY` (po tagu) i `PRESET_MEANS`, nezavisne od alata, i pada na tag bez reda | **riješeno** · `db79c49` |
| N-35 | U5 `db79c49` | Puno pečenje pravi `_bake.json` iznova. Zastarjeli PNG obori pečenje, a `--prune` ga obriše s `.import` i samo s fajlovima iz `.godot/imported` (regex). Kad ijedna slika padne, ništa se ne piše i ne briše. Smoke pada na PNG bez reda. Ostala je jedna sitnica, N-43 | **riješeno** · `db79c49` |
| N-36 (pečenje) | U5 `db79c49` | `Test-GateOnce`: Godot samo uz `ok_godot: true`. Fajl koji fali, nečitljiv ili prazan znači „čekaj". Bez foldera čuvara ispiše jedan red i ne čeka. Privremeni APPDATA se briše u `finally`, i poslije isteka vremena | **riješeno** · `db79c49` |
| N-36 (bench) | kapija `b3d45d8` | Ista rupa je bila i u `redesign-bench.ps1`: fajl koji fali značio je „ne čekaj". Nova `godot-gate.ps1` pušta samo pravi JSON `true` i praznu `reserved_for`. Fajl koji fali, prazan ili pola JSON-a znači „čekaj". `godot-gate-test.ps1` ima 15 provjera, i za fajl koji postane ispravan dok se čeka | **riješeno** · `b3d45d8` |
| N-37 | U0a `979efa9` | Sheet od `open()` do kraja zatvaranja ugasi `_input` svakom `TouchScroller`-u ispod sebe (`find_children`, ~1 ms), a svoje ostavi. Vrati ih u `_finish_close` i `_exit_tree`. `open()` usred zatvaranja okrene sheet nazad. Smoke vuče pravim dodirom preko sheeta, ručke i vela i provjerava `scroll_vertical` | **riješeno** · `979efa9` |
| N-38 | U0a `979efa9` | Odmah poslije `kill()` školjka zove `_finish_leaving()`, koji stranici što je izlazila da `on_hidden()` i vrati joj alfu. Novi su signali `page_shown` / `page_hidden`. Smoke: brz treći tab, pa povratak na stranicu koja je izlazila | **riješeno** · `979efa9` |
| N-39 | U0a `979efa9` | GUT: uspješna kupovina ukrasa na probnoj kartici (`cosmetics_changed`, `show_bought`, „−N"), IAP povratni pozivi kroz `connect_iap()` i zaključana sezona kroz `season_locked()`. Smoke: pravi dodir na dugme kupovine u kartici | **riješeno** · `979efa9` |
| #302 (zastoj `load()`) | U0a `979efa9` | Skripte stranica su `preload` u školjci, pa se prevode u pozadinskoj niti zajedno sa scenom. Skripta sekcije Boosts ide kroz `BackgroundLoad`. `UiShopV2.visible_tabs()` (još ima `load`) zovu samo Shop i njegova tab traka. Smoke provjerava da su stranice učitane u niti | **riješeno** · `979efa9` |

Čuvar laptopa (`watchdog.ps1`, vlasnikov alat van repoa) sada piše `state.json` preko privremenog fajla i `Move-Item`. Pola JSON-a se zato više ne vidi, ali fajl na tren fali. Baš zato je „fajl fali = čekaj" u obje kapije ispravno. U praksi obje kapije odlučuju isto, jer čuvar sam stavi `ok_godot: false` dok traje tuđa rezervacija.

### N-43 · `-Prune` briše tuđe slike kad je `out` jednog manifesta iznad foldera drugog — sitno (alat)

- **Grana · commit:** `claude/redesign-u5-32e2d8` @ `db79c49`. Nastalo je popravkom N-35.
- **Gdje:** `game/scripts/dev/redesign_bake.gd`: `stale_pngs` / `_find_pngs` (rekurzivno kroz `out`) i puno pečenje u `_bake_manifest`; `design/ui-redesign/bake/README.md`.
- **Šta:**
  - puno pečenje proglasi zastarjelim svaki PNG ispod `out` (rekurzivno) koji nije u njegovom `_bake.json`;
  - ako paket talasa 2 stavi `out` na folder iznad tuđeg (npr. `game/assets/ui/redesign`, gdje je i `common/`), ili dva manifesta pišu u isti folder, tuđe slike ispadnu „zastarjele". Bez `-Prune` pečenje pada, a s `-Prune` ih obriše zajedno s `.import`;
  - README kaže „svaki paket peče svoju grupu", ali ni alat ni README ne kažu da folderi ne smiju biti jedan u drugom.
- **Scenarij:**
  1. U1 napravi `seasons.json` s `out: game/assets/ui/redesign` i stavkama `seasons/…`.
  2. Prvo pečenje padne s listom svih slika iz `common/`.
  3. Neko ga pokrene ponovo s `-Prune` da prođe, i sve slike iz `common/` se obrišu.

  Git ih vraća, pa šteta nije trajna.
- **Dokaz:** čitanje.
- **Prijedlog:**
  - `_find_pngs` neka ne ulazi u podfolder koji ima svoj `_bake.json`;
  - alat neka obori pečenje kad dva manifesta u istom pozivu imaju isti `out`;
  - u README dodati red: „jedan manifest = jedan `out` folder; folderi ne idu jedan u drugi".

## 2f. Faza 1f — QA popravke, popravke reviewa, FPS krug 8 i popravke integracije (2026-12-31)

> **Šta:** tri grane i tri popravke, sve već spojeno u integraciju `ba65ddf`:
>
> - `claude/qa-fixes` @ `4021af9` (od `2a73a90`);
> - `claude/review-fixes-c6927f` @ `7a66a10` (od `6b9a851`);
> - `claude/game-fps-opt-b656cb` @ `d61da47`, krug 8: `79c963d`, `355f470`;
> - popravke integracije `461e9bf`, `cb5dda9` i `c22bd40`.
>
> **Kako:** samo čitanje (`git show` / `git grep` / `git diff`), bez Godota. Spoj grana je provjeren na `ba65ddf`.
>
> Pregled je počeo 29. 12. Prekinut je pauzom i nastavljen 31. 12. Dva pomoćna agenta iz 29. 12. nisu završila, a nastavak im je odbila automatska provjera dozvola. Zato je faza 1f u cijelosti pročitana ručno.
>
> Nalazi su N-44–N-48. N-44 i N-45 su na integraciji već popravljeni (`b9cfbbc` #242 i `2b95383` #243, 31. 12. noću, poslije `ba65ddf`). Ovaj review ih je našao nezavisno, a popravke su provjerene čitanjem.

### QA popravke — `claude/qa-fixes` @ `4021af9`

**Provjereno i u redu:**

- **Q-02, Android Back (`back_nav.gd`):**
  - Back stiže kao obavještenje cijelom stablu, roditelj prije djece. `BackNav` (dijete `SceneRoutera`) ga dobije prije ekrana, a odluku donosi tek na kraju frejma (`call_deferred`). Tada već zna je li neki ekran Back iskoristio (`note_back_handled`).
  - **Zaglavljeno stanje nisam našao:**
    - prozor koji traži odluku (`dismiss_on_scrim = false`) namjerno ostaje;
    - za vrijeme promjene scene Back ne radi ništa (`is_input_blocked`);
    - van huba (run, loot) Back nikad ne gasi igru;
    - `BackNav` ima `PROCESS_MODE_ALWAYS`, a odgođeni poziv radi i kad je stablo pauzirano.
  - **Back usred runa** pauzira, a na pauzi znači Keep running (`run_controller.gd`, `_on_back_request`). Dok je otvoren zvuk, Back zatvara samo njega. Kraj runa i loot: ništa.
  - **Redoslijed:**
    - Settings se dodaje hubu kao zadnje dijete, pa stranice obavještenje dobiju prije njega. Tada `SettingsScreen.is_open` još vraća true, jer Settings izlazi iz grupe tek u svom `close()`, pa jedan Back ne zatvori dva sloja;
    - Journal zatvara detalj cvijeta u `on_meta_page_left`, a Home zatvara Ormar, korpu i Boosts sheet (Q-04). Polje sezone gleda `_is_hub_on_home()`. Zato sakrivena stranica ne pojede Back.
  - **Prozor zatvoren Backom** se zatvara samo ako bi se zatvorio i tapom van, pa je to isto kao tap: `scrim_tapped` niko ne sluša.
  - **Izlaz:** drugi Back u 2 s ide kroz `quit_game()`, koji prvo zakaže podsjetnike (`cb5dda9`). GameState snima i na `NOTIFICATION_PREDELETE`, a put gašenja je isti kao ranije s `quit_on_go_back`.
- **Q-05, pauza na gubitak fokusa:**
  - radi samo na telefonu i samo dok run ide ili teče odbrojavanje;
  - `PAUSED` poslije `FOCUS_OUT` ne pauzira drugi put, jer stanje više nije „running";
  - rewarded reklame se pokazuju na ekranu plijena, gdje run ne ide, pa reklama ne okine pauzu.
- **Q-06 i Q-07:**
  - `z_index = 64` mijenja samo crtanje. Redoslijed dodira je isti, jer `PopupRoot` ostaje odmah poslije `FailFlash`;
  - prazna kutija „If you quit" se više ne pravi.
- **Q-01, keš glifova:**
  - unos se čuva kad je k × 64 = n × m za veličinu n koja je bila na rasporedu;
  - provjera je opreznija nego treba (ne gleda obrub), pa košta samo memoriju (+1,4–2,7 MB, mjereno);
  - nivo m je uvijek > 0, pa nema dijeljenja nulom;
  - A/B po pikselima je u commitu.
- **Q-04 i Q-13, Ormar:**
  - `_to_apply()` primijeni samo slotove koje je igrač mijenjao;
  - `_on_cosmetics_changed` se tokom vlastitog snimanja preskoči (`_closing`);
  - `_save_now()` snimi izbor na `APPLICATION_PAUSED` i `WM_CLOSE_REQUEST`.
- **Q-12:** tajmer od 1 s na Homeu. Staje sa stranicom (`PROCESS_MODE_DISABLED`) i radi samo prelaz „uzeto danas → čeka".
- **Q-14:** `ArenaSeedLean.holds(chip)` gasi nagib samo za sjemenku koju prati.
- **Q-09** (širina tabova Ormara) je samo raspored i nije gledan dublje.

### FPS krug 8 — Home u threadu od starta i sivi shader pod splashom (`d61da47`)

Odgovori na tri pitanja koordinatora:

- **Sigurnost threada:**
  - `SceneRouter._init` traži Home, Journal i Camp kroz `BackgroundLoad.request`. Rezultat uzima samo `packed()`, i to tačno jednom (`load_threaded_get`, pa `_boot_pending.erase`);
  - `BackgroundLoad._drain` preskače uzeto (`INVALID_RESOURCE`), pa se rezultat nigdje ne uzima dvaput.
  - U skriptama koje thread učitava nema statičkih inicijalizatora koji diraju autoloade. Nijedan `_static_init` ni `static var` ne poziva funkciju autoloada, osim konstantnih `Vector4` / `PackedVector2Array` (`safe_area_helper.gd:16-18`, `level_path_kit.gd:74`).
  - Nema ni skriptovanih resursa (`extends Resource`) koji bi se pravili u threadu. Učitavanje scene zato ne izvršava kod igre, pa je nevažno što autoloadi poslije `SceneRoutera` još nisu u stablu.
  - Ostaje rizik u samom Godotu: thread prevodi skripte stranica dok glavni thread prevodi autoloade 4–11. Takav prozor ranije nije postojao. Čitanjem se ne može isključiti, a provjeren je samo na laptopu.
- **Rani tap:**
  - prije prvog frejma igrač ne može ništa pritisnuti. Hub u prvom frejmu gradi Home i susjede, a `packed()` čeka thread dok je splash na ekranu;
  - Android dodire sa splasha drži u redu i preda ih tek poslije tog frejma. Tap sa splasha tada može pogoditi dugme Homea na istom mjestu (N-48). To je postojalo i prije; krug 8 samo skraćuje prozor (9 s → 1–2 s na laptopu).
- **D4 (mali RAM):**
  - učitava se isti skup scena kao prije, jer hub u prvom frejmu uvijek gradi početnu stranicu i oba susjeda (`_load_neighbors`). Mijenja se samo vrijeme;
  - Journal i Camp su se u threadu učitavali i prije (od 27. 12.), pa vrh memorije nije novi;
  - mjereno je samo na laptopu s `MM_LOW_RAM=1`: prvi frejm 6 893 → 1 831 ms. Na telefonu nije mjereno, i dokument kruga 8 to sam navodi (§ 16).
- **Pod testovima je stvarno ugašeno:**
  - GUT, `smoke-all`, `phone-like-run` i `screen-matrix` pokreću Godot sa `-s` / `--script`;
  - `test_tests_do_not_prefetch` provjerava živi `SceneRouter` pod GUT-om (ni `_boot_pending` ni `_boot_warm`);
  - export i `--import` ne pokreću autoloade.
- **Sivi shader:**
  - `prewarm_grey` doda `ColorRect` od 2 × 2 px s `MOUSE_FILTER_IGNORE`, pa ništa ne blokira dodir;
  - odgođeni poziv `SceneRoutera` ide prije `_finish_boot` huba (isti red, ranije u njemu), pa se shader plati u prvom frejmu, pod splashom.
- **Uspavano, bez ID-a:**
  - `is_kept()` sada vraća true i za scenu koja se još učitava (`scene_router.gd:139-140`);
  - `meta_hub_controller.gd:221` to čita kao „gotovo" i zove `_load_page`, koji onda čeka thread na glavnom threadu;
  - to se može desiti samo kad hladan start ne počne na Homeu, a danas uvijek počne (`meta_hub_pending_page = MAIN`).

### Popravke integracije

- **`461e9bf`:** `@(...)` oko cijelog pipelinea. S jednim kandidatom `[0]` je ranije davao jedno slovo. `godot-lib-test.ps1` to provjerava. U redu.
- **`cb5dda9`:**
  - `BackNav.quit_game()` zove `Reminders.leave()` prije `quit()`;
  - `leave()` je idempotentan (`_left`), pa ga kasniji `_exit_tree` ne ponavlja;
  - put na `WM_GO_BACK_REQUEST` u `reminders.gd` ostaje samo kad je `quit_on_go_back` uključen. U redu.
- **`c22bd40`:**
  - `New-SmokeRunRoot` dodaje PID i brojač, pa dva kruga nikad ne dijele folder;
  - briše se samo unutar foldera radnika (`-CleanSave`), nikad u `Roaming`. U redu.

### Popravke reviewa — `claude/review-fixes-c6927f` @ `7a66a10`

Čitanjem su provjereni N-13, N-20, N-23, N-24, N-27, N-28 i #304. Za ostale je prihvaćen A/B dokaz iz `review-popravke.md`: test koji bez popravke pada, s popravkom prolazi. Taj kod nije čitan red po red, i tako piše i u tabeli.

| Nalaz | Popravka | Šta je provjereno | Status |
|---|---|---|---|
| N-12 | `7defe27` | A/B: bez popravke padaju sva 3 nova GUT testa | **riješeno** · `7defe27` (A/B) |
| N-13 | `0b311f3` | Ekran koji traži reklamu se pamti slabom referencom, s serijskim brojem. Reklama koja se učitava se otkaže kad ekran izađe iz stabla ili stane (`can_process`). „cancelled" se ne broji kao kvar reklame, a reklama koja je već na ekranu se ne prekida. `SceneRouter.change_to` otkaže i reklamu bez vlasnika. Pauzirano stablo (`Guide`) se na ekranu plijena ne dešava | **riješeno** · `0b311f3` |
| N-14, N-21 | `155c43b` | A/B: `left_handed_smoke` bez popravke ima 6 padova | **riješeno** · `155c43b` (A/B) |
| N-15 | `27d202b` | u integraciji | **riješeno** · `27d202b` |
| N-16 | `f3cae02` | zamijenjeno širim N-23 | **riješeno** · `f3cae02` / `55c5657` |
| N-17 | — | U4-b briše `collection_journal_row.gd`; van `dev/` ga ništa ne koristi (§ 2g) | **riješeno** · `7431850` |
| N-18 | `67d666b` | A/B: `field_pip_holds_loot_smoke` korak 3b | **riješeno** · `67d666b` (A/B) |
| N-19 | `6516fdd` | A/B: `low_ram_atlas_smoke` 1c | **riješeno** · `6516fdd` (A/B) |
| N-20 | `c40e423`, `cb5dda9` | Poslije Q-02 Back više ne gasi igru preko `quit_on_go_back`, pa N-20 radi kroz `BackNav.quit_game()`. Pročitano gore | **riješeno** · `c40e423` + `cb5dda9` |
| N-22 | `d2aa691` | A/B: obje provjere padaju bez popravki oblaka | **riješeno** · `d2aa691` (A/B) |
| N-23 | `55c5657` | Jedan `game_day()` = najveći lokalni dan koji je igra vidjela, u saveu. Stari save ga izvede iz najkasnijeg dana dnevnih nagrada. Analitika i ActivityLog i dalje broje pravi datum. Posljedica je N-46 | **riješeno** · `55c5657` (vidi N-46) |
| N-24 | `479ac74` | `pending_loot` i `pending_revive_coins` su u saveu, a `recover_pending_loot()` se zove pri učitavanju. `deposit_loot_to_camp()` briše vreću prije snimanja, pa Camp pa gašenje ne plati dvaput. Kraj nastavljenog runa poravna povrat | **riješeno** · `479ac74` |
| N-25 | — | U1 mijenja opise 4 teme u „a full season … No extra power in runs" (§ 2g) | **riješeno** · `1a3a7f3` (na integraciji `8037bd2`) |
| N-26 | — | uspavano dok su kupovine isključene | otvoreno (uspavano) |
| N-27 | `5009a2e` | `buy_with_coins` odbije stvar koja nije iz Shopa ili ima cijenu ≤ 0 | **riješeno** · `5009a2e` |
| N-28 | `7be7e33`, pa `5140ffd` | Second wind uključen, besplatan i bez reklame. #411 ga proširuje stepenicama (§ 2g) | **riješeno** · `7be7e33` |
| #304 | `b2ce143` | vidi ispod | **riješeno** · `b2ce143` |

**#304 — može li ijedan put pisati ili obrisati pravi save:**

- **GUT kroz `gut-run.ps1`:**
  - kad je `APPDATA` pravi `Roaming`, krug ide na svoj privremeni folder (`mm_gut_appdata_<guid>`), koji se poslije briše;
  - pozivaočev `APPDATA` (release-check, smoke) ostaje kakav je.
- **GUT pokrenut direktno:**
  - hook iz `.gutconfig.json` (`test/save_guard.gd`) prekine krug prije prvog testa;
  - `_ready` autoloada je tada već prošao, isto kao pri pokretanju igre;
  - pravi folder je sve ispod `%USERPROFILE%\AppData\Roaming` (velika slova, `\`, `/` i završna crta su svejedno), a nepoznato se računa kao pravo.
- **GUT panel u editoru** ne čita `.gutconfig.json`:
  - testovi na bazi `game_state_test_base.gd` se tu preskoče;
  - ostali testovi GameState mijenjaju samo u memoriji i vrate ga;
  - `test_save_guard.test_this_run_is_on_a_scratch_folder` tu pada, pa krug nije zelen.
- **Brisanje:**
  - brišu se samo vlastiti privremeni folderi: `mm_gut_appdata_*`, `mm_release_gut_appdata`, te fajlovi u folderu radnika pod `-CleanSave`;
  - ništa ne briše ispod `Roaming`.
- **Kapija i dalje radi:**
  - `gut-run.ps1` daje exit 3 (krug odbijen), 4 (nijedan test) i, na grani prilagodljive težine, 5 (`f33fced`: skripta testa se nije učitala);
  - `release-check.ps1` svaki kod ≠ 0 čita kao „GUT testovi padaju";
  - `test/*` i `.gutconfig.json` su van AAB-a (`exclude_filter`).
- **Jedina rupa** je van GUT-a, smoke pokrenut ručno (N-47).

### N-44 · Back na otvorenom Shop sheetu zatvori sheet i odmah prebaci hub na Home — važno (UX, spoj Q-02 i U0a) · riješeno `b9cfbbc`

- **Status:** **riješeno na integraciji** `b9cfbbc` (#242), uz GUT `test_back_nav_shop_sheet` i korak 3b u `back_button_smoke`. Popravka je ista kao prijedlog ispod: `note_back_handled()` u `shop_sheet.gd` i grupa `shop_sheet_open` u `page_idle()`.
- **Grana · commit:** integracija `ba65ddf`. To je spoj Q-02 (`a0ffd14`) i U0a (`979efa9`); svaka grana je sama za sebe u redu. Javljeno koordinatoru, pa ispravljeno kad se vidjelo da je već popravljeno.
- **Gdje:**
  - `game/scripts/ui/shop/shop_sheet.gd:361` (`_notification`: `close()` bez `SceneRouter.note_back_handled()`);
  - `game/scripts/autoload/back_nav.gd:80-99` (`_after_back` → `hub.call("go_to_page", MAIN_PAGE)`);
  - `back_nav.gd:155` (`page_idle()` ne gleda grupu `shop_sheet_open`).
- **Šta:**
  - `ShopSheet` je napisan prije Q-02. Na Back se zatvori, ali to ne javi `BackNav`-u;
  - na kraju frejma `BackNav` misli da Back niko nije iskoristio. Stranica nije Home, a `page_idle()` ne zna za Shop sheet, pa pošalje hub na Home.
- **Scenarij:** igrač u Shopu otvori sheet (Boosters, sezona, pregled trake) i pritisne Back. Sheet se zatvori i hub u istom potezu klizne na Home. Igrač je htio samo zatvoriti sheet.
- **Koga pogađa:** sve što nasljeđuje `ShopSheet`: `ShopBoosterSheet` (U3a), `SeasonSheet` (U1) i `BoostTrackSheet` (U3b, i u Shopu i na Homeu), a i Looks (U2) ako koristi `ShopSheet`.
- **Zašto testovi ne vide:**
  - `back_button_smoke` je napisan na grani bez Shop sheetova;
  - U0a je testirao sheet bez `BackNav`-a.
- **Dokaz:** čitanje `ba65ddf`.
- **Prijedlog:**
  - u `shop_sheet.gd:361` pozvati `SceneRouter.note_back_handled()` prije `close()`;
  - u `back_nav.gd` `page_idle()` vratiti false dok grupa `shop_sheet_open` nije prazna;
  - test u `back_button_smoke`: otvoren Shop sheet, Back → sheet zatvoren, hub i dalje na Shopu, `last_action == "screen"`.

### N-45 · Na Homeu jedan Back zatvori i pregled trake i Boosts sheet ispod njega — sitno (spoj U3b i Q-02) · riješeno `2b95383`

- **Status:** **riješeno na integraciji** `2b95383` (#243). `_close_sheet_on_back` prvo zatvori otvoren pregled i javi `note_back_handled`, a Boosts sheet ostaje.
- **Grana · commit:** spoj U3b `5617fb0` (baza `2bd8bff`, prije Q-02) i integracije `ba65ddf`.
- **Gdje:** `game/scripts/ui/main_menu.gd:1008` (`_close_sheet_on_back`, `ba65ddf`) i `main_menu.gd:1839-1844` (`_close_upgrades_sheet`, `5617fb0`).
- **Šta:**
  - pregled trake (`BoostTrackSheet`) je dijete `UpgradesOverlay`-a, pa obavještenje dobije poslije Homea;
  - Home vidi otvoren Boosts sheet i zatvori ga. `_close_upgrades_sheet()` usput zatvori i pregled.
- **Scenarij:** igrač na Homeu otvori Boosts, pa pregled jedne trake, i pritisne Back. Oba se zatvore, a očekivano je da se zatvori samo pregled. U Shopu isti pregled zatvara samo sebe.
- **Dokaz:** čitanje.
- **Prijedlog:** u `_close_sheet_on_back`, prije Boosts sheeta, zatvoriti `_boost_preview` ako je otvoren (`_boost_preview.close()`, `note_back_handled`).

### N-46 · Poslije skoka sata unaprijed dnevne nagrade stoje dok pravi datum ne stigne — sitno (rijetko, duga posljedica; odluka vlasnika)

- **Grana · commit:** `claude/review-fixes-c6927f` @ `7a66a10` (N-16 `f3cae02`, N-23 `55c5657`). Isto je i na `ba65ddf`.
- **Gdje:** `game/scripts/autoload/game_state.gd:2617` (`game_day()`), `:146` i `:1189` (`max_seen_day`).
- **Šta:**
  - `game_day()` je najveći dan koji je igra ikad vidjela. Sat pomjeren unaprijed podigne `max_seen_day` i zadnje dane nagrada;
  - kad se sat vrati, sanduk, Pipov poklon, dnevni ciljevi, Free coins, Arena i weekly bloom čekaju da kalendar stigne taj dan. Komentar u kodu to i kaže.
- **Scenarij:** telefon se upali s krivim datumom (prazna baterija, ručno namješten sat, putovanje sa sporom sinhronizacijom). Igrač otvori igru dok je datum, recimo, 2027-06-01. Kad se sat ispravi, dnevne nagrade stoje pet mjeseci.

  Rijetko je, ali igrač tada misli da je igra pokvarena, a podrška ne može ništa.
- **Zašto je to odluka:** pravilo „dan nikad ne ide nazad" je zaštita od varanja satom. Svaka olakšica vraća dio varanja.
- **Dokaz:** čitanje.
- **Prijedlog** (vlasnik bira):
  - (a) ostaviti kako jeste i dodati red u FAQ / podršku;
  - (b) dan više od 2 dana ispred pravog datuma računati kao grešku sata. Tada `max_seen_day` i zadnje dane nagrada spustiti na jučer, jednom po skoku. Varalica tako dobije najviše jednu nagradu više po skoku, a pošten igrač ne čeka mjesecima;
  - u oba slučaja dodati GUT test „skok godinu unaprijed pa nazad".

### N-47 · Zaštita pravog savea važi samo za GUT; smoke pokrenut ručno piše pravi save — sitno (proces, postojalo i prije)

- **Gdje:** `game/test/save_guard.gd` (samo GUT hook i baza testova); 14 skripti u `game/scripts/dev/` direktno snima (`save_player_save` / `flush_save`).
- **Šta:**
  - sve skripte za pokretanje izoliraju `APPDATA`: `smoke-all`, `phone-like-run`, `screen-matrix`, `redesign-bench`, `gut-run` i `release-check`;
  - ali smoke pokrenut ručno (`godot --path game --script res://scripts/dev/x_smoke.gd`) nema nikakvu zaštitu. Pravilo „APPDATA = kopija" je samo dogovor agenata (memorija „Isolate smokes via APPDATA").
- **Scenarij:** agent ili vlasnik pokrene jedan smoke direktno da brže provjeri popravku. Test snimi svoje stanje u vlasnikov pravi save: coine, sezonu, `reduce_motion`, tokene.
- **Dokaz:** čitanje. `godot-run.ps1` (vlasnikova igra) jedini namjerno koristi pravi save.
- **Prijedlog:** zajednički pomoćnik smokeova (`SmokeWait` ili novi `smoke_save_guard.gd` u `scripts/dev/`) na startu zove isto pravilo kao `SaveGuard.refusal()` i ugasi smoke s jasnom porukom. `MM_ALLOW_REAL_SAVE=1` ga može namjerno preskočiti.

### N-48 · Tap na splashu može pogoditi dugme Homea poslije prvog frejma — sitno (vjerovatno; postojalo i prije, krug 8 ga skraćuje)

- **Grana · commit:** integracija `ba65ddf` (stanje i prije kruga 8).
- **Gdje:**
  - `game/scripts/meta/meta_hub_controller.gd:314` (`_finish_boot`: prvi frejm gradi Home i susjede, a `packed()` čeka thread);
  - `game/scripts/autoload/scene_router.gd:98-103` (blokada ulaza postoji samo poslije `change_to`).
- **Šta:**
  - dok traje prvi frejm, splash je na ekranu i glavni thread ne obrađuje ulaz;
  - Android dodire čuva u redu i preda ih poslije tog frejma, a ulaz tada nije blokiran (`fps-optimizacija-b24.md`, „Prvi dozvoljeni tap");
  - pritisak i puštanje sa splasha stignu Homeu skoro zajedno.
- **Scenarij:** igrač, nestrpljiv, tapne splash na mjestu gdje će biti „Play" ili karta sezone. Kad se Home pojavi, krene run ili se otvori polje, a da igrač Home nije ni vidio.
- **Dokaz:** čitanje. Na telefonu nije provjereno, zato je **vjerovatno**.
- **Prijedlog:**
  - na kraju `_finish_boot` postaviti blokadu ulaza `SceneRoutera` na `INPUT_BLOCK_MS` (400 ms; isto što radi `change_to`). Sva dugmad već poštuju `is_input_blocked()` (`HubPressable`, `UiClickButton`, `TouchScroller`, Arena);
  - test u `cold_start_probe` ili `phone-like-run`: dodir poslan prije prvog frejma ne okida dugme.

## 2g. Talas 2 redizajna i prilagodljiva težina (2026-12-31)

> **Šta:**
>
> - U3a `claude/redesign-u3a-boosters` @ `7b440d1`;
> - U3b `claude/redesign-u3b-boosts` @ `5617fb0`;
> - U4 `claude/redesign-u4-journal`: U4-a `9e20c3c`, U4-b @ `7431850`;
> - U1 `claude/redesign-u1-seasons` @ `6c88a93`;
> - prilagodljiva težina `claude/adaptive-difficulty` @ `5140ffd` (od `ba65ddf`).
>
> U3a, U3b i U4 su već spojeni na vrhu integracije `226b602`. U1 i prilagodljiva težina još nisu.
>
> **Kako:** samo čitanje, bez Godota. Tri pomoćna agenta su pročitala U3a + U3b, U4 i U1. Svaki njihov nalaz koji je ovdje dobio ID ponovo je provjeren u kodu, a u tekstu piše gdje se oslanja samo na agenta. Prilagodljivu težinu i spoj paketa pregledao je ovaj review sam.
>
> **Fokus koordinatora:** save i ekonomija, Pillar 2, thread, Back, tihi konflikti u `shop_screen.gd`, `game_state.gd` i `FlowerAssets`, te tip vrijednosti iz savea i JSON-a.
>
> Nalazi su N-49–N-62.

### U3a Shop Boosters i Support (`7b440d1`) i U3b Boosts (`5617fb0`)

> Pregled je rađen čitanjem baze `2bd8bff` i spoja na vrhu integracije `226b602`, gdje su U3a i U3b spojeni (`84df84b`, `9147fd6`). Pomoćni agent je pročitao oba paketa. Svaki nalaz ispod je ponovo provjeren u kodu `226b602` prije upisa.
>
> Integracija je sama već popravila tri stvari: #242 = N-44, #243 = N-45 i #244 (smokeovi traže karticu traka po imenu, `2b95383`).

**Provjereno i u redu:**

- **Kupovine za coine:**
  - `iap_manager.buy_with_coins`: provjere ponude, „već imaš" i cilja Loot Bursta, pa `_try_spend_coins` prije davanja i povrat ako davanje ne uspije;
  - `coin_buy_confirmed` je jednokratan kroz `confirm_id`;
  - kupovina za novac ima zaštite busy, owned i zaključan test sezone (`shop_purchase_flow.gd:176-186`).
- **Loot Burst** (`boosters._grant_loot_burst`):
  - jedan save; kad su sve sezone otvorene, daje sjemenke;
  - ★3 se upiše u Album;
  - kartica pokaže „Home" kad je cilj ispunjen, pa se ne prodaje ništa što se ne može iskoristiti.
- **Nivo traka** (`game_state._try_upgrade_track`):
  - vrata `upgrade_state == UP_CAN` blokiraju max i nedovoljno novca;
  - cvijeće i coini se troše zajedno, pa jedan `save_player_save()`.
- **Pillar 2 i Support:**
  - dok je IAP isključen, kartice nemaju cijenu (`NA_STATE`) ni odbrojavanje Starter Packa (N-26 je time i ovdje miran);
  - Restore postoji samo uz uključen IAP;
  - `grant_free_coins` ima dnevnu kapu;
  - ništa za pravi novac se ne vidi bez IAP-a.
- **`ShopSheet` u U3a i U3b:**
  - pauzira `TouchScroller` ispod (N-37) i zatvara se na `hub_page_left`;
  - `open_hint_sheet` otkaže potvrdu kupovine.
- **Pozornice traka:**
  - `_process` radi samo dok se pregled igra, a Reduce motion koristi tajmer;
  - `prepare_all` ima čuvar od 10 s;
  - `UiPip.atlas_ready` ima rezervu od 1,2 s, pa čekanje atlasa ne visi.
- **Spoj:**
  - `shop_screen.gd`: U3a mijenja `get_booster_card`, a U1 `get_season_card`. Između su 2 nepromijenjena reda, pa git spaja bez konflikta;
  - `main_menu.gd`: Home sve sheetove zatvara kroz `_close_upgrades_sheet()`, a ta funkcija u U3b zatvara i pregled trake.

### N-49 · Brzi tapovi poslije kupovine nivoa traka kupe i sljedeći nivo, a da potvrda nije viđena — važno (ekonomija u igri, UX)

- **Grana · commit:** U3b `c342a00` (`5617fb0`); isto je i na integraciji `226b602`.
- **Gdje:**
  - `game/scripts/ui/boosts/boost_track_card.gd:226-255` (`_on_buy`, `buy_now`);
  - `game/scripts/ui/boosts/boost_track_sheet.gd:448-483`;
  - `game/scripts/ui/shop_buy_button.gd:65-73, 113-131` (`configure`, `_play_buying`).
- **Šta:**
  - poslije kupovine `buy_now` vrati dugme u `COINS_BUY_FLOWERS`, koje se može tapnuti, pa pusti „✓ Lv N" na 0,6 s;
  - `_buying` u to vrijeme samo mijenja crtež: `disabled = not is_tappable()` ostaje false, a `_on_buy` ne gleda `is_buying()`;
  - treći tap tada naoruža potvrdu, ali lice i dalje crta „✓ Lv N", pa se potvrda ne vidi. Četvrti tap kupi sljedeći nivo.
- **Scenarij:**
  - igrač dvaput tapne i kupi Lv 1, pa odmah opet dvaput tapne (nestrpljiv dupli tap);
  - kupljen je i Lv 2. Cvijeće i coini su potrošeni za nivo čiju cijenu igrač nije vidio, a potvrda postoji upravo da se to ne desi;
  - stari put s Home cijenom drži dugme isključenim tokom bljeska (`upgrade_price_button._set_final`), a nova kartica i sheet su to izgubili.
- **Zašto važno:** novac je samo u igri (Pillar 2 ne krši), ali troši ga brže nego što igrač može vidjeti. Ne može se vratiti.
- **Dokaz:** čitanje `226b602`. Postojeći `boost_same_level_smoke` šalje dva tapa, ne četiri.
- **Prijedlog:**
  - u oba `_on_buy` na početku: `if btn.is_buying(): return`. Alternativa: `ShopBuyButton._emit_clicked` neka ne šalje klik dok je `_buying`, što pokriva svako dugme Shopa;
  - smoke: četiri brza tapa → tačno +1 nivo, pa poslije 0,6 s potvrda radi normalno.

### N-50 · Potvrda traka ne zna za zajedničku potvrdu Shopa: ostaje naoružana poslije promjene taba i može ih biti više — sitno (UX)

- **Grana · commit:** U3b `c342a00`.
- **Gdje:** `boost_track_card.gd:29, 226-236` i `boost_track_sheet.gd:58, 448-459` (svoj `_confirm_token`), naspram `shop/shop_purchase_flow.gd:31, 62` (`confirm_id`, `request_confirm`, `cancel_confirm`).
- **Šta:** kartica i sheet traka imaju svoju potvrdu od 3 s, mimo `ShopPurchaseFlow`. Zato je ne otkazuju ni promjena taba (`_show_page` → `cancel_confirm()`), ni `hub_page_left`, ni potvrda druge kartice.
- **Scenarij:**
  - igrač naoruža Magnet, pređe na Looks i vrati se u roku od 3 s, pa jedan tap kupi nivo;
  - ili Magnet, Loot i Merge Hint stoje u „Confirm" u isto vrijeme.
- **Dokaz:** čitanje.
- **Prijedlog:** potvrdu traka voditi kroz `flow.request_confirm("track:" + track)`, ili je otkazati u `on_hidden` / `hub_page_left` stranice Boosters i kad flow potvrdi nešto drugo.

### N-51 · Bez IAP-a Support kaže „not available in your country yet" — sitno (tekst, Pillar 2 iskrenost)

- **Grana · commit:** U3a `5df5f69`.
- **Gdje:** `game/scripts/visual/ui_shop_boosters.gd:107` (`S_STORE_NOTE`) i `:109` (`S_NA_BUBBLE`).
- **Šta:** IAP je u v1 isključen u svim zemljama, a tekst kaže da „u tvojoj zemlji još nije". To nije tačno. Igrač može pomisliti da je igra regionalno ograničena ili da kupovine „uskoro" dolaze u njegovu zemlju.
- **Dokaz:** čitanje.
- **Prijedlog:** neutralan tekst, npr. „Store purchases aren't available yet. Everything in the game can still be earned by playing." i oblačić „Not available yet".

### N-52 · Free coins red se seli po imenu funkcije: ako U2 preimenuje funkciju, jedna reklama plati dvaput — sitno (uspavano: J2 isključen, U2 još nije stigao)

- **Grana · commit:** U3a `5df5f69`.
- **Gdje:**
  - `game/scripts/ui/shop/shop_page_support.gd:21` (`LOOKS_ROW_BUILDER`) i `:61-70` (`builds_free_coins_row`);
  - oba lista na `AdManager.rewarded_completed`: `shop_page_looks.gd:75, 118-122` i `shop_page_support.gd:96, 148-152`.
- **Šta:** Support gradi red samo kad skripta Looksa nema funkciju `_add_free_coins_row`.
- **Scenarij:** U2 zadrži red, a funkciju preimenuje. Oba reda postoje i oba plate `grant_free_coins()` na istu reklamu. Kapa dnevno ograniči štetu, ali je reklama za pola cijene.
- **Dokaz:** čitanje.
- **Prijedlog:**
  - jedna konstanta `FREE_COINS_PAGE := "support"` u `UiShopV2`, koju čitaju obje stranice;
  - GUT test: tačno jedna stranica gradi red.

### N-53 · Zahtjevi `load_threaded_request` ostaju nepreuzeti (U3b, U4, U1) — sitno (thread i memorija, vjerovatno)

- **Grana · commit:** U3b `c342a00`, U4 `9e20c3c` / `7431850`, U1 `1a3a7f3`. Isti obrazac, tri mjesta.
- **Gdje:**
  - U3b: `game/scripts/ui/boosts/boost_track_sheet.gd:244-260` (`stage_script`) i `boost_stage_run.gd:1018-1047` (`_job_pick_json`, `_job_art`);
  - U4: `game/scripts/ui/journal/journal_page.gd` `begin()` (~:127-131) isprazni `_loading` bez `load_threaded_get`;
  - U1: `game/scripts/ui/shop/season_sheet.gd:447-476, 493-494`. Koraci 7–9 traže 18 PNG-ova pozadine, a preuzimaju ih tek koraci 11–13, pa promjena fokusa između ostavi zahtjeve.
- **Šta (U3b):**
  - obje funkcije prvo pitaju `ResourceLoader.has_cached(path)`. Kad thread završi, resurs je u kešu, pa kod uzme `load(path)` ili preskoči `load_threaded_get`;
  - zahtjev iz `load_threaded_request` tako nikad nije preuzet. Ne prolazi ni kroz `BackgroundLoad`, koji pri izlasku preuzme sve.
- **Šta (U4, U1):** zahtjev prekinut skokom stranice ili promjenom fokusa se nikad ne preuzme. Završeni resurs ostaje u ResourceLoaderu do izlaza (`BackgroundLoad._drain` ga ne zna). To ruši pravilo Journala „teksture najviše 2 sezone", a skrol kroz sve sezone u Shopu može zadržati većinu od 144 PNG-a pozadina.
- **Scenarij:**
  - pri gašenju ili promjeni scene ostaju nepreuzeti zadaci. To je obrazac poruka „still in use" i curenja iz kataloga #39. Na telefonu je izlaz već spor (#149);
  - na telefonu s malo RAM-a (D4) se memorija puni.
- **Dokaz:** čitanje (U3b i U4 lično, U1 prema agentu); log ni memorija nisu gledani.
- **Prijedlog:**
  - jedno pravilo za sve pakete: svaki `load_threaded_request` ide kroz `BackgroundLoad.request` / `take`, ili se, kad je status `LOADED`, uvijek pozove `load_threaded_get` prije provjere keša;
  - prekinute zahtjeve staviti u red i preuzeti kasnije.

### N-54 · Kartica traka sama gradi cijeli sheet pregleda van budžeta huba; dva sheeta ostaju u memoriji — sitno (performanse, vjerovatno; nije mjereno)

- **Grana · commit:** U3b `c342a00`.
- **Gdje:**
  - `game/scripts/ui/boosts/boost_track_card.gd:281-310` (`_process` → `_step` → `sheet_for_card()`);
  - `BoostTrackSheet.for_host` (Shop i Home imaju svoj primjerak).
- **Šta:**
  - kad hub ne vodi pripremu duže od 2 frejma, kartica u svom `_process` napravi cijeli `BoostTrackSheet`, pa korak po korak priprema 4 pozornice;
  - pravljenje sheeta (labele, fontovi, čipovi) je jedan komad u jednom frejmu, van pokrova i prewarma huba;
  - Shop i Home drže svaki svoj sheet s 4 pripremljene pozornice: trka od ~1 900 redova, Pip rigovi i vinjete iz SubViewporta.
- **Scenarij:** prvi ulaz u Shop daje skok frejma. Na telefonu s 4–6 GB RAM-a (D4) ostaju dvije kopije pregleda.
- **Dokaz:** čitanje. Trošak nije mjeren, zato je **vjerovatno**.
- **Prijedlog:**
  - izmjeriti `hub_switch_bench` (prvi Shop) i `MM_LOW_RAM=1` memoriju sa i bez pregleda;
  - ako se potvrdi: sheet graditi samo pod prewarmom huba, jedan primjerak dijeliti ili ga osloboditi na `hub_page_left`, i pripremati samo pozornicu odabranog traka.

**Sitnice bez ID-a** (pročitane; nisu greške koje igrač vidi, ili su danas nedostižne):

- `_on_boost_preview_bought` (`main_menu.gd:1110`) ne zove `_notify_hub_chrome()`. Tačka „može nadogradnja" u traci huba može kasniti do sljedećeg osvježavanja; coin chip se osvježi sam.
- `BoostTrackSheet` pamti `_season` pri otvaranju (`:334`), a `UiBoosts.try_buy` naplati `upgrade_sheet_season_id()` u trenutku kupovine. Danas se to dvoje ne može razići:
  - Home zatvori Boosts sheet, a s njim i pregled, na svaki prelaz polja;
  - Shop sheet se zatvori na `hub_page_left`.

  Ako se to ikad promijeni, `try_buy` treba primati sezonu.
- `boost_stage_run._scroll_layers` pravi 2 prazna rječnika po frejmu (`_kit.get("far", {})`). `merge_hint_stage` pravi Panel i StyleBox po petlji, ne po frejmu.
- PickupArt JSON se čita lancem `.get().get()` bez provjere tipa. To su podaci iz paketa, ne iz savea, pa nije security.
- `ui_shop_boosters.loot_icon()` učitava PNG od ~115 KB sinhrono kad se ciljna sezona promijeni.
- `shop_page_boosters._cover_rows` vraća staru prozirnost redova ako se raspored promijeni dok je Merge Hint sheet otvoren.
- **Testovi:**
  - `test_support_guard` šalje `short_tapped` direktno, a ne tap;
  - `support_probe` za cijenu traži samo „€" i „$". Bolje je provjeriti da nijedna kartica Supporta bez IAP-a nije ni NA ni OWNED;
  - za N-49 test ne postoji.

### U4 Journal — U4-a `9e20c3c` i U4-b `7431850`

> Pregled je rađen čitanjem U4-a (od `2bd8bff`) i U4-b (od `b06ba0f`), oba spojena na `226b602` (`137bc20`, `226b602`). Pomoćni agent je pročitao paket. N-55, N-56 i N-57 su ponovo provjereni u kodu `226b602`.

**Provjereno i u redu (ekonomija i save):**

- **Collect N** (`claim_journal_t3_batch`, `game_state.gd` ~2107):
  - isto pravilo kao jedan claim (`is_journal_t3_claimable`);
  - zastavica se postavi prije `_add_coins`, a ponovljen id se preskače (`paid.has`);
  - iznos je po rijetkosti, a coini idu po cvijetu, pa analitika vidi N zapisa kao N tapova;
  - tačno jedan sinhroni `save_player_save()`, a nijedan kad se ništa ne plati;
  - `test_journal_t3_batch` pada na duplo plaćanje, na N saveova (gleda `.bak`) i na save bez plaćanja.
- **Dupli tap:**
  - kartica sakrije pilulu i obriše `_claim`;
  - detalj provjeri zastavicu prije claima;
  - Collect N na stranici koja odlazi se odbije;
  - u najgorem slučaju GameState vrati 0.
- **Back:** detalj se zatvara i javi `note_back_handled` (`flower_detail_sheet.gd:387-391`, katalog #421). Grupa je ista kao `G_FLOWER` u `BackNav`-u, a detalj se zatvara na odlasku sa stranice.
- **Dodir:**
  - panel ispod sheeta je `PROCESS_MODE_DISABLED`;
  - knjiga i traka su u `block_hub_swipe`;
  - dugmad u listama okidaju na puštanje.
- **Ostalo:**
  - `edge_w` shadera okretanja stranice je ograničen iznad nule;
  - ukloneni `collection_journal_row.gd` i simboli `UiJournal` se van `dev/` nigdje ne koriste. **N-17 je time riješen.**

### N-55 · Hero sezone i portret rijetkosti se pri prvom otvaranju detalja cvijeta nikad ne pojave — važno (izgled, U4-b)

- **Grana · commit:** U4-b `7431850`; isto je i na integraciji `226b602`.
- **Gdje:**
  - `game/scripts/ui/flower_detail_sheet.gd:1125-1139` (`_Hero.apply`), `:1186-1194` (`_process`, `_draw`), `:1240` (uglovi fotografije);
  - `game/scripts/visual/ui_journal.gd:700-701` (`tex_pending` = `_tex_wait.has(path)`).
- **Šta:**
  - `_process` i `_draw` zovu `_Util.tex(_scene_path)` samo kad putanja **nije** na čekanju;
  - `_tex_wait` briše samo `UiJournal.tex()`, pa putanja ostaje „na čekanju" dok god je sheet otvoren, a `_process` vrti prazno svaki frejm;
  - portret se dodijeli jednom (`null` na prvi zahtjev) i više se ne pita;
  - uglovi se crtaju bez `tex_for_draw`, pa niko ne zakaže ponovno crtanje.
- **Scenarij:** igrač otvori cvijet bilo koje sezone osim onog koji je priprema već otvarala. Hero ostane samo ravna boja neba, bez scene i bez portreta rijetkosti. Pojavi se tek na ‹ / ›, jer `apply()` opet pita.
- **Zašto testovi ne vide:** `journal_detail_smoke` otvara samo pripremljeni cvijet.
- **Dokaz:** čitanje `226b602`.
- **Prijedlog:**
  - u `_process` zvati `_Util.tex(_scene_path)` svaki frejm, dok ne vrati sliku ili dok putanja ne prestane čekati;
  - za scenu i uglove koristiti `UiJournal.tex_for_draw`;
  - portret pitati ponovo u istom `_process`;
  - smoke: otvoriti cvijet druge sezone i provjeriti da hero ima teksturu poslije N frejmova.

### N-56 · Swipe koji se vrati na Journal ili zatvaranje Settingsa vraća knjigu na ulaznu stranicu — važno (UX, U4-a)

- **Grana · commit:** U4-a `9e20c3c` (`collection_journal.gd:278` tamo); na integraciji `226b602`.
- **Gdje:**
  - `game/scripts/ui/collection_journal.gd:275-276` (`refresh_for_meta_hub` → `_begin_visit`) i `:296-321`;
  - `game/scripts/ui/swipe_pager.gd:310-330` (`_end_drag` uvijek šalje `page_changed`, i za istu stranicu);
  - `game/scripts/meta/meta_hub_controller.gd:392-411` (`_on_page_changed` → `_refresh_embedded_page`) i `:877-879` (`_on_settings_closed`).
- **Šta:**
  - kratak vodoravni potez koji se vrati na istu stranicu, i svako zatvaranje Settingsa, ponovo pokrene `_begin_visit`;
  - tada je `_entry_sid()` ≠ trenutna stranica albuma (ili su se unosi promijenili, jer je NEW već upisan kao viđen), pa `_apply_pages(true)` gradi knjigu iznova od ulazne stranice.
- **Scenarij:** igrač je u Journalu na sezoni Z i malo povuče zaglavlje ili listu sezona vodoravno, pa se stranica vrati; ili otvori i zatvori Settings. Tada:
  - knjiga skoči na ulaznu stranicu, uz sinhronu gradnju u tom frejmu;
  - NEW bedževi nestanu usred posjete (spec § 3.4 kaže: tek pri odlasku);
  - poslije claima se zvuk „discover" pusti ponovo (`_after_claim` ne računa `_has_new` iznova);
  - `refresh_top_bar` usred leta coina Collect N pomakne brojač.
- **Dokaz:** čitanje `226b602`.
- **Prijedlog:**
  - u `_begin_visit`: ako je posjeta već aktivna (`_active`), osvježiti na mjestu i zadržati `_album.current_season_id()`;
  - u `_after_claim` ponovo izračunati `_has_new`;
  - po želji, hub neka ne zove `_refresh_embedded_page` kad se indeks nije promijenio.

### N-57 · „Not found yet" ostaje otvoren kad se iz Journala ode donjim menijem; prvi Back na drugoj stranici se izgubi — sitno (Back, U4-b)

- **Grana · commit:** U4-b `7431850`. U U4-a je to bio toast.
- **Gdje:**
  - `game/scripts/ui/flower_detail_sheet.gd:166` (`is_open()` = `_is_open`), `:575-583` (`open_mystery` ne postavlja `_is_open`), `:387-391`;
  - `game/scripts/ui/collection_journal.gd:285` i `:708-710` (`close_flower_detail` zatvara samo kad je `is_open()`).
- **Šta:**
  - `on_meta_page_left` zatvara samo detalj, a sheet „Not found yet" ostaje otvoren;
  - overlay ostaje `visible` i u grupi `flower_detail_open`, pa `BackNav.page_idle()` misli da je nešto otvoreno.
- **Scenarij:** igrač tapne karticu „???", pa Home u donjem meniju (ostaje dostupan, #13). Dalje:
  - prvi Back na Homeu tiho zatvori sheet van ekrana, bez savjeta za izlaz;
  - u Shopu prvi Back ne vodi na Home;
  - kad se igrač vrati u Journal, sheet je još otvoren.
- **Dokaz:** čitanje `226b602`. Swipe huba nije blokiran: `should_block_hub_swipe_at` gleda pravougaonik na ekranu, a stranica je van ekrana.
- **Prijedlog:**
  - `close_flower_detail` neka zatvori i `close_mystery()`;
  - `_notification` overlaya neka reaguje samo kad je Journal trenutna stranica huba.

**Sitnice bez ID-a (U4):**

- **Brojač coina može ići unazad tokom Collect N** (`collection_journal.gd:503-523`):
  - novčanik se podigne pri tapu, a hub dobije `total` „u zraku" tek kad poleti zadnji cvijet. Ako u tom razmaku sleti coin drugog claima, brojač pokaže pun iznos, padne za `total`, pa opet raste;
  - prijedlog: `hold_coins(total)` na hubu pri tapu;
  - usput: sa 6 cvjetova je u zraku do 26 coina, ne 24.
- **Prefetch odmah prati blokirajuće učitavanje:** `flower_detail_sheet.gd:910` traži T1–T3, a `apply_art` (`:1147`) i `_Tier._draw` (`:1325`) odmah zovu `FlowerAssets.get_texture`, koji čeka `load_threaded_get`. Otvaranje i svaki ‹ › mogu platiti do 3 teksture u frejmu.
- **Dev alat zove uklonjenu funkciju:** `scripts/dev/ui_redesign_capture.gd:491` zove `UiJournal.order_seasons`, koju je U4-b uklonio. Journal dio `ui-redesign-capture.ps1` zato pada; smoke nije.
- **Neigriva sezona** (nisko povjerenje): ★3 nagrada u sezoni koja nije igriva se u kartici i detalju ne nudi, a `count_collection_journal_news` je i dalje broji. Bedž Journala se tada ne gasi. Uslov je rijedak: tema koja je bila kupljena pa oduzeta, ili vraćen save.
- `_claim_lock` (`collection_journal.gd:466-468`) se postavi i skine oko sinhronog poziva, pa ništa ne štiti. Šteta nema, jer GameState čuva svaki claim.

### U1 Sezone u Shopu — `6c88a93` (kod `1a3a7f3`, od `2bd8bff`)

> Pregled je rađen čitanjem grane; U1 još nije spojen u integraciju (`226b602`). Pomoćni agent je pročitao paket. N-58, N-59 i N-60 su ponovo provjereni u kodu `6c88a93`.
>
> Agentov nalaz 1 (Back na `SeasonSheet` ide na Home) je **N-44**. Riješen je u baznoj klasi `ShopSheet` (`b9cfbbc`), pa U1 popravku dobije spajanjem. Smoke U1 šalje samo `ui_cancel`, pa poslije spajanja treba pustiti `back_button_smoke` sa `SeasonSheet`-om.

**Provjereno i u redu:**

- **N-25 je riješen:** opisi 4 teme u `monetization_config.gd:166-196` sada kažu „a full season with its own seeds, level path and rewards. No extra power in runs." SKU, cijene i `season_id` su isti.
- **Bez duple naplate:**
  - `IAPManager.buy_with_coins` provjeri vlasništvo, potroši coine, vrati ih ako davanje ne uspije i snimi prije `purchase_completed`;
  - `Seasons.unlock_free` ponovo provjeri sve uslove.
- **Cijena:** prikazana cijena je i naplaćena cijena (`get_coin_price` na dugmetu, u napomeni i u naplati).
- **Pop-up i lista dijele jedno stanje** (`SeasonSheetBuy` → `card.tap_button()`). Fanfara ide samo jednom, iz `AudioManager`-a.
- **Pillar 2 (IAP isključen):** samo cijene u coinima, bez tajmera, popusta i „limited". PROGRESS objašnjava šta fali.
- **Lista:**
  - kartice okidaju na puštanje, a pomak otkazuje tap;
  - pop-up pauzira skrolove ispod i zatvara se na promjenu stranice huba, skrivanje taba i „Open on Home".
- **Thread:** `FlowerAssets` uzima svaki rezultat jednom, a `_drain` pokupi ostatak pri izlazu.

### N-58 · Veliko dugme kupovine u pop-upu sezone okida na dodir, ne na puštanje — sitno (dodir)

- **Grana · commit:** U1 `1a3a7f3`.
- **Gdje:**
  - `game/scripts/ui/shop/season_sheet_buy.gd:28-33` (`_init`, bez `action_on_release`);
  - `game/scripts/ui/hub_pressable.gd:111-113` (van skrola: klik na pritisak).
- **Šta:** X, čipovi i dugmad nivoa u pop-upu imaju `action_on_release = true` (pravilo O2), a dugme kupovine nema.
- **Scenarij:** pop-up ima ručku za povlačenje. Potez koji počne na dugmetu naoruža potvrdu, ili kupi ako je potvrda već naoružana. Igrač ne može kliznuti s dugmeta da odustane.
- **Dokaz:** čitanje.
- **Prijedlog:**
  - `buy.action_on_release = true` u `_init`;
  - u `season_sheet_smoke` zamijeniti `emit_signal("clicked")` pravim `InputEventScreenTouch`.

### N-59 · Zatvaranje pop-upa sezone ne otkaže naoružanu potvrdu — sitno (UX; isti obrazac kao N-50)

- **Grana · commit:** U1 `1a3a7f3`.
- **Gdje:** `game/scripts/ui/shop/season_sheet.gd:586-597` (`close`) naspram `shop_page_seasons.gd:333` (otvaranje otkazuje).
- **Šta:** otvaranje pop-upa, promjena taba, besplatno otključavanje i „Open on Home" otkazuju potvrdu, a zatvaranje ne.
- **Scenarij:** igrač u pop-upu tapne 10 000, predomisli se i tapne X. Kartica u listi još ~2,5 s stoji u potvrdi, i jedan tap kupi sezonu. Kartica pokazuje ✓ lice, pa je vidljivo.
- **Dokaz:** čitanje.
- **Prijedlog:** `flow.cancel_confirm()` na `closing` pop-upa.

### N-60 · Poruke kupovine („Cancelled", „Pending", „Didn't go through") se u pop-upu ne crtaju — sitno danas, važno kad se IAP uključi

- **Grana · commit:** U1 `1a3a7f3`.
- **Gdje:** `game/scripts/ui/shop/season_sheet_buy.gd:154-187` (`_draw` ne crta `status_text`), `shop_page_seasons.gd:494-498` (`card_for_sku` vraća red pop-upa), `shop/shop_purchase_flow.gd:237-246`.
- **Šta:**
  - dok je pop-up otvoren, flow šalje status redu pop-upa, a red ga ne crta. Red ne zove ni `clear_status()`;
  - bez IAP-a ovdje stiže samo `grant_failed`, kad se coini vrate bez poruke. Uz IAP bi svaki neuspjeh bio tih.
- **Dokaz:** čitanje.
- **Prijedlog:** crtati status iznad napomene, kao `SeasonShopCard._draw_status_on`, i obrisati ga u `_on_clicked`.

### N-61 · Pregled polja u pop-upu sezone uzme Pipov „najbolji nalaz" poslije runa, pa ga Home nikad ne pokaže — sitno (izgled)

- **Grana · commit:** U1 `1a3a7f3`.
- **Gdje:** `game/scripts/ui/season_field.gd:2035-2063` (`_find_allowed`, `_find_try`) i `game/scripts/ui/shop/season_sheet.gd:764-775`.
- **Šta:** `_find_allowed()` ne gleda `preview_tier`. Polje pregleda je na ekranu, pa kopira `GameState.pip_best_find` i obriše ga (`:2060`).
- **Scenarij:** igrač završi run i otvori pop-up neke sezone prije Homea.
  - Pip u pregledu drži sjeme iz runa, i to pri svakom sljedećem otvaranju pop-upa dok Shop živi;
  - na Homeu tog trenutka nema.

  Nagrada se ne gubi: nalaz je samo prikaz, a plijen je već u Campu.
- **Dokaz:** čitanje.
- **Prijedlog:** `_find_allowed()` (i vjerovatno `_life_allowed`) neka vrati false kad je `preview_tier > 0`.

### N-62 · Priprema pop-upa se može zaglaviti između dvije sezone, pa `_process` stranice nikad ne stane — sitno (performanse, vjerovatno)

- **Grana · commit:** U1 `1a3a7f3`.
- **Gdje:** `game/scripts/ui/shop/shop_page_seasons.gd:218-220, 261-268, 427-430` i `season_sheet.gd:418-420`.
- **Šta:**
  - `_set_focus` mijenja `_focus_id`, a `_prep_id` preskoči dok je pop-up otvoren;
  - poslije zatvaranja `_process` priprema A, a `prewarm_step` priprema C. Svaki poziv s drugim id-om vrati `_prep_i` na 0, pa nijedna priprema ne završi.
- **Scenarij:** lista stane na A i priprema krene. Igrač opet skrola i u roku od 0,25 s tapne karticu, pa se tajmer smirivanja okine dok je pop-up otvoren i pomjeri fokus na C. Posljedice:
  - priprema Shopa nikad ne završi;
  - stranica troši CPU dok je na ekranu;
  - sljedeći tap radi punu pripremu u frejmu tapa.
- **Dokaz:** čitanje; tajming nije proban, zato je **vjerovatno**.
- **Prijedlog:** jedan izvor istine. Pri zatvaranju pop-upa postaviti `_prep_id = _focus_id`, a `prewarm_step` neka koristi `_prep_id`.

**Sitnice bez ID-a (U1):**

- **JSON dijelova sezone se čita bez provjere veličine i tipa:**
  - `season_card_art.gd:256-257` (`off[0]`/`off[1]`), `:358-360` (`r[3]`);
  - `season_sheet.gd:543`: `flowers` ide u tipiziran `Dictionary`.

  Podatke pravi `pack_season_parts.py`, pa nije security. `palette()` i `motions()` čitaju fajl iznova na svaki poziv ako prvo parsiranje ne uspije.
- **Pozadine pozornice** se traže samo za indekse 0–5 (`season_sheet.gd:473`). Sedmi cvijet bi radio sinhroni `load()` u `_draw_stage`.
- **Svaki novi fokus liste:**
  - obriše `_bg_tex`, ponovo traži 18 PNG-ova i gradi polje od 13 cvjetova u jednom koraku (~10–20 ms po komentaru u kodu);
  - prekinuta priprema ostavlja zahtjeve za teksture (vidi N-53).
- **`season_backdrop.gd:100-129`:** nedovršeni `prep_state` za veličinu koja se nikad ne nacrta ostaje u statičnom `_scenes` do kraja sesije.
- **Besplatno otključavanje** ne pušta „✓ Yours", jer `_unlock_free` prvo otkaže potvrdu, a `configure` animira samo iz `COINS_CONFIRM`.
- **Testovi:**
  - `shop_open_smoke` broj kartica poredi s `list_defs()`, istom funkcijom koja gradi listu;
  - `season_sheet_smoke` ne gleda `wallet_coins` poslije kupovine u pop-upu.

### Prilagodljiva težina — `claude/adaptive-difficulty` @ `5140ffd` (od `ba65ddf`)

**Provjereno i u redu:**

- **Pillar 2:**
  - Second wind je besplatan i bez reklame;
  - ne kupuje se i ne daje plijen. `obstacle_scale` i `pair_chance` mijenjaju samo tok prepreka; pickupi i plijen ostaju isti;
  - nagrade puta su jednokratne po levelu, pa lakši prolaz ne pravi farmu.
- **Brojanje padova:**
  - niz raste samo na kamenu na kojem Pip stoji (`frontier`);
  - izlazak (`quit`) se ne broji, a pad poslije Revivea se ne broji dvaput (`after_revive`);
  - prolaz briše niz;
  - Endless i ponavljanje pređenog levela nemaju Second wind (`second_wind_step_for_next_run`).
- **Save (security):**
  - `season_fail_streak` se pri učitavanju provjerava po tipu: red mora biti `Dictionary`;
  - `level` se ograniči na 1…`LEVELS`, a `fails` na 0…999 (`level_path.gd:120-128`).
- **JSON:**
  - `parse_second_wind_steps` preskače red koji nije `Dictionary` i red koji krši poredak (`fails` strogo raste, `cut` ne pada i ≤ 0,95, `pairs` ne raste i ≥ 0);
  - prazna lista vraća ugrađene stepenice;
  - `with_second_wind` još jednom ograniči `cut` i `pairs`.
- **#413, kapija GUT-a (`f33fced`):**
  - skripta testa koja se ne učita (GUT: „Ignoring script … does not extend GutTest") daje exit 5. `release-check.ps1` svaki kod ≠ 0 čita kao pad;
  - lažnih uzbuna nema: GUT čita samo `test_*.gd` u `res://test/unit`, a sve takve skripte na `5140ffd` nasljeđuju `GutTest` ili bazu testova (provjereno za svaki fajl);
  - `exit 5` ide poslije `finally`, pa se privremeni `APPDATA` i dalje briše.
- **Spoj:** `game_state.gd` mijenja samo polja i funkcije Second winda. Te dijelove ne dira nijedna druga grana talasa 2.

**Sitno, bez ID-a:**

- komentar `_note_fail_streak` (`game_state.gd` ~2306) još govori „3 / 6 / 9 padova";
- naslov commita kaže „last step guarantees a pass", a `levels.json` sam navodi ~72–81 % prolaza po pokušaju na zadnjoj stepenici.

Nijedno nije bug. Treba samo uskladiti tekst.

### Spoj talasa 2 — tihi konflikti

- **`ShopSheet` i Back:**
  - sve što nasljeđuje `ShopSheet` (U3a `ShopBoosterSheet`, U1 `SeasonSheet`, U3b `BoostTrackSheet`) je imalo N-44;
  - riješeno je jednom, u baznoj klasi (`b9cfbbc`), pa U1 popravku dobije spajanjem.
- **`shop_screen.gd`:**
  - U3a mijenja `get_booster_card`, a U1 `get_season_card`, uz 2 nepromijenjena reda između, pa git spaja sam;
  - #244 (traženje kartice traka po imenu) je riješen na integraciji (`2b95383`).
- **`game_state.gd`:**
  - U4-b dodaje samo `claim_journal_t3_batch` (~2107);
  - prilagodljiva težina mijenja samo polja i funkcije Second winda (~153, ~2389-2504);
  - popravke reviewa su već u bazi obje grane;
  - nijedno mjesto se ne preklapa.
- **`main_menu.gd`:** U3b i Q-04 se sreću u zatvaranju sheetova. Sve ide kroz `_close_upgrades_sheet()`, a N-45 je riješen (`2b95383`).
- **`FlowerAssets`:** nijedan paket talasa 2 ne mijenja `flower_assets.gd` (provjereno diffom svake grane). U4-b ga koristi blokirajuće odmah poslije prefetcha (sitnica U4).
- **Tri potvrde kupovine:** Shop sada ima tri odvojena mehanizma potvrde:
  - `ShopPurchaseFlow.confirm_id` (U0a);
  - tokeni traka (U3b, N-49 i N-50);
  - pop-up sezone, koji dijeli flow, ali ga ne otkaže pri zatvaranju (N-59).

  Prijedlog je da sve ide kroz `flow.request_confirm(id)`, sa zajedničkom zaštitom od tapa tokom „✓" lica (N-49).
- **Pozadinsko učitavanje:** U3b, U4 i U1 imaju isti obrazac nepreuzetih zahtjeva (N-53). Jedno pravilo (`BackgroundLoad`) ga zatvara za sve.

## 2h. Talas 2, nastavak: U4-c, Collect N, spoj na `8037bd2` i završni status (2026-12-31)

> **Šta:**
>
> - U4-c `claude/hub-warm-tap` @ `dd85bf6` (`4a5a244` samo bench, `dd85bf6` kod; od `7431850`);
> - dublja provjera prilagodljive težine `5140ffd`;
> - Collect N kad se igra ugasi;
> - tihi konflikti na novom vrhu integracije `8037bd2`: U3a + U3b + U4-b + U1 + #242–#245.
>
> **Kako:** samo čitanje, bez Godota. Spajanja su probana sa `git merge-tree` (bez radnog stabla i bez commita).
>
> Novih ID-a nema.

### U4-c — topli tap na detalj cvijeta (`dd85bf6`)

**Provjereno i u redu:**

- **`FlowerAssets.has_file`:**
  - `ResourceLoader.exists` se pamti jednom po putanji, što je ispravno jer se `res://` dok igra radi ne mijenja;
  - mutex štiti samo `_exists`. `exists()` se zove van zaključavanja, pa dva threada mogu izračunati istu vrijednost, ali je rezultat isti;
  - danas sve poziva glavni thread. `_cache` i `_pending` i dalje nisu za druge threadove, kao i prije.
- **`peek_texture` / `is_loading`:**
  - nikad ne čekaju: rezultat iz keša, gotov iz threada (tada ga `get_texture` preuzme tačno jednom kroz `_pending.erase`), ili null uz zahtjev;
  - učitavanje koje ne uspije padne na `load_threaded_get` → null → T3 rezerva. Ponašanje kao prije: null ostaje u kešu.
- **Zamjena T3 → tier:**
  - `_Hero.apply_art` traži tier, a dok on stiže crta T3 (hub ga ima za svaki roster);
  - `_process` prati masku `art_loading` i na promjenu ponovo pozove `apply_art` i `queue_redraw` sva tri bunara. Prazan frejm ne postoji, a nema ni tweena (i pod Reduce motion).
- **Red prefetcha Albuma:**
  - jednom po stranici (`_art_sid`), najviše 2 zahtjeva po frejmu, samo kad je `UiActivity.busy()` false;
  - zaključani cvjetovi, neigrive sezone i telefoni s malo RAM-a (`LowRamMode.on()`) se preskaču;
  - gradnja sljedeće stranice ide po starom pravilu (`IDLE_BUILD_MS`).
- **`wait_for_art`:** postavlja ga samo `scripts/dev/redesign_real_journal_bench.gd`, a u igri je uvijek false.
- **Memorija:**
  - neuzeti zahtjevi Albuma ostaju u ResourceLoaderu dok se cvijet ne otvori ili dok igra ne izađe. Za razliku od N-53, ovdje su vođeni u `_pending` i `BackgroundLoad` ih zna;
  - commit to mjeri: +4,0 MB kad se pregledaju sve stranice bez tapa, a na telefonu s malo RAM-a se ne traže.

**Važno za N-55:**

- U4-c prepisuje isti `_Hero._process`, ali grešku ne popravlja. Uslov je i dalje `_scene_wait and not tex_pending(...)`, a `tex_pending` ostaje true dok niko ne pozove `tex()`;
- scena heroja i dalje ne stiže pri prvom otvaranju, a `_process` sad radi do zatvaranja sheeta;
- popravku N-55 treba raditi **na U4-c verziji** `_process`. Inače se U4-c i popravka sudaraju u istoj funkciji.

### Prilagodljiva težina — dublje (`5140ffd`)

- **Revive:**
  - `_apply_revive_clawback` postavi `resume_pending`, pa `run_controller` ide u `_resume_run()` bez `begin_fresh_run()`. Stepenica i rez ostaju isti za cijeli run;
  - pad poslije Revivea se ne broji drugi put (`after_revive`);
  - `test_revive_keeps_the_run_and_counts_one_fail`.
- **Save:**
  - čuva se samo `season_fail_streak` (provjera tipa, `level` 1…`LEVELS`, `fails` 0…999);
  - `run_second_wind_step` je stanje runa i ne snima se. Run prekinut gašenjem ionako ne nastavlja;
  - `test_streak_is_per_season_level_and_saved`.
- **`second_wind_step_of_run()`** je 0 u Endlessu. Danas ga ništa van testova ne čita (komentar: build 25).
- **JSON:**
  - `test_steps_parse_skips_bad_rows` pokriva null, string, praznu listu, nulu i red koji nije rječnik;
  - jedini nepokriven slučaj je vrijednost koja je niz ili rječnik (npr. `"fails": [2]`). `int()` tada daje grešku skripte;
  - to su podaci iz paketa (`levels.json`), ne save, pa je sitnica bez ID-a.
- **Ekonomija:**
  - nijedna nagrada se ne mijenja: rez dira samo `obstacle_scale` i `pair_chance`, a coini, plijen, put i dnevni ciljevi idu istim putem;
  - `test_shipped_second_wind_is_free_and_needs_no_ad`.
- **Analitika:**
  - događaj `second_wind` ide samo na novu stepenicu (`level`, `fails`, `step`, `on`, `gentle`), i broji i kad je prekidač isključen;
  - `run.second_wind` je tačno kad run na kamenu na kojem Pip stoji ima rez;
  - `test_game_notes_a_new_step_only`, `test_events_tally_and_send_second_wind`.

### Collect N kad se igra ugasi (`7431850`, na `8037bd2`)

- **Jedan poziv, jedan save:**
  - `collection_journal.gd:467` zove `claim_journal_t3_batch(ids)` jednom, pri tapu;
  - funkcija u jednom sinhronom pozivu postavi zastavice, doda coine i na kraju jednom pozove `save_player_save()`.
- **Gašenje:**
  - igra ugašena prije kraja tog poziva ne snimi ništa. Tada nije upisana ni zastavica ni coini, pa se nagrada uzme ponovo;
  - ugašena poslije, sve je u saveu;
  - pola stanja ne postoji.
- **Let coina** (`_fly_collect`, tajmeri od 0,09 s) je samo prikaz. Tajmeri ne pozivaju GameState, a gašenje usred leta ne mijenja ništa.
- Dvostruke nagrade nema: ponovljen id se preskače, a zastavica se postavi prije `_add_coins` (§ 2g).

### Tihi konflikti na `8037bd2`

- **Probna spajanja** (`git merge-tree --write-tree`): `8037bd2` + prilagodljiva težina `5140ffd` i `8037bd2` + U4-c `dd85bf6` prolaze bez konflikta.
- **`shop_screen.gd`:** na `8037bd2` su obje izmjene. `get_booster_card` vraća `Control` (U3a), a `get_season_card` kroz `season_card_for_sku` (U1).
- **`season_stage.gd`:** U1 priprema (`WARM_PREP_SEC`) i Back iz Q-02 (`is_back_handled`, `_is_hub_on_home`) stoje zajedno.
- **`game_state.gd`:** U4-b (`claim_journal_t3_batch`) je na `8037bd2`. Second wind prilagodljive težine je u drugom dijelu fajla.
- **Bez izmjena od `ba65ddf`:** `FlowerAssets`, prefetch huba i `GlyphCacheTrim` nijedan spojeni paket ne mijenja. Isto vrijedi za `meta_hub_controller.gd`, `scene_router.gd`, `background_load.gd`, `glyph_cache_trim.gd` i `flower_assets.gd`;
  - `flower_assets.gd` mijenja samo U4-c, koji nije spojen.
- **Semantika:**
  - **FPS krug 8 × U4:** pri startu se u threadu učitava i Journal, koji je sa U4 teži (knjiga, shader okreta stranice). Zato mjerenje kruga 8 na telefonu (hladni start i D4) raditi na vrhu sa spojenim U4, a ne na `ba65ddf`;
  - **`GlyphCacheTrim` × U4-c:** mjereno je (`4a5a244`): na novom cvijetu trim dodaje ~1,8–3 ms rasporedu imena i bilješke. To je ispod pravila od 2 ms za cijeli tap, pa je samo zapisano. Prihvatljivo;
  - **#245** (`104b580`): atlas Starter Pack skina ostaje van Homea na telefonu s malo RAM-a. Mijenja samo `shop_support_card.gd`, bez sudara.
- Nalazi N-49–N-62 su na `8037bd2` i dalje otvoreni, provjereno po kodu.

### Završni status faze 1f i talasa 2 (vrh integracije `8037bd2`)

| ID | Ozbiljnost | Paket | Ukratko | Status |
|---|---|---|---|---|
| N-17 | sitno · izgled | integracija | bedž „This week" preko zalijepljenog zaglavlja | **riješeno** · U4-b `7431850` (red uklonjen), na integraciji |
| N-25 | sitno · tekst | U1 | „Cosmetic only" na plaćenim temama | **riješeno** · U1 `1a3a7f3`, na integraciji `8037bd2` |
| N-44 | **važno** · Back | Q-02 × U0a | Back na Shop sheetu ode i na Home | **riješeno na integraciji** · `b9cfbbc` (#242) |
| N-45 | sitno · Back | U3b × Q-02 | Back na pregledu trake zatvori i Boosts sheet | **riješeno na integraciji** · `2b95383` (#243) |
| N-46 | sitno · dnevne nagrade | review-fixes | skok sata unaprijed zamrzne dnevne nagrade | otvoreno · odluka vlasnika |
| N-47 | sitno · proces | testovi | ručni smoke piše pravi save | otvoreno |
| N-48 | sitno · dodir | hub (krug 8) | tap na splashu pogodi dugme Homea | otvoreno · **vjerovatno** |
| N-49 | **važno** · ekonomija u igri | U3b | brzi tapovi kupe sljedeći nivo traka bez viđene potvrde | otvoreno |
| N-50 | sitno · UX | U3b | potvrda traka mimo zajedničke potvrde Shopa | otvoreno |
| N-51 | sitno · tekst | U3a | „not available in your country yet" | otvoreno |
| N-52 | sitno · uspavano | U3a | Free coins red po imenu funkcije (U2) | otvoreno · uspavano |
| N-53 | sitno · thread/memorija | U3b, U4, U1 | nepreuzeti `load_threaded_request` | otvoreno · **vjerovatno** |
| N-54 | sitno · performanse | U3b | pregled traka van budžeta huba, 2 kopije | otvoreno · **vjerovatno**, mjeriti |
| N-55 | **važno** · izgled | U4-b (i U4-c) | hero i portret detalja cvijeta ne stignu pri prvom otvaranju | otvoreno · popraviti na U4-c verziji |
| N-56 | **važno** · UX | U4-a | knjiga Journala skoči na ulaznu stranicu | otvoreno |
| N-57 | sitno · Back | U4-b | „Not found yet" ostaje otvoren, Back se izgubi | otvoreno |
| N-58 | sitno · dodir | U1 | dugme kupovine u pop-upu sezone na dodir | otvoreno |
| N-59 | sitno · UX | U1 | zatvaranje pop-upa ne otkaže potvrdu | otvoreno |
| N-60 | sitno · **važno uz IAP** | U1 | poruke kupovine se u pop-upu ne crtaju | otvoreno |
| N-61 | sitno · izgled | U1 | pregled u pop-upu uzme Pipov nalaz | otvoreno |
| N-62 | sitno · performanse | U1 | priprema pop-upa zaglavi između dvije sezone | otvoreno · **vjerovatno** |

Ukupno: od faze 1f i talasa 2 otvorena su **3 važna (N-49, N-55, N-56)** i 14 sitnih. Ova 3 važna su prije builda. N-60 postaje važan čim se IAP uključi.

## 2i. Krug četiri grane: Mochi, U2 Looks, tap po defaultu i popravke N-46–N-48 (2027-01-01)

> **Šta:** statički review, bez Godota i smokeova (RAM je tijesan, Godot ide jedan po jedan). Pregledane su četiri pushane grane:
>
> - `claude/remove-mochi` @ `0e9cecc` (od `bd2049a`);
> - `claude/u2-looks-finish` @ `78a7434` (od `bd2049a`, sa spojenim `e3a55ae`);
> - `claude/run-tap-default` @ `7706e19` (stvarna baza `2bd8bff` + `10364b2`; zato je diff rađen po commitu `0b716ae`, a ne prema `11f2f39`);
> - `claude/fix-review-small` @ `b51ee21` (od `11f2f39`; na integraciji je kao `66f77d8`).
>
> **Kako:** `git show`, `git grep` i probni spoj `git merge-tree` na vrh integracije `66f77d8`. U2 (~5 400 novih redova) je prvo pročitao pomoćni agent. Svaki njegov nalaz je ovdje ponovo potvrđen čitanjem koda, a ozbiljnost je usklađena s ranijim nalazima (N-49, N-59).
>
> **Ishod:** 1 važan nalaz (N-63) i 5 sitnih (N-64–N-68), svi u U2. Mochi i tap su čisti. N-46, N-47 i N-48 su riješeni na `claude/fix-review-small`.

### N-63 — U2: s filterom „Not yours yet" brzi tapovi kupe i drugu stvar (**važno** · ekonomija u igri)

- **Gdje (`78a7434`):**
  - `ui/shop/shop_page_looks.gd:251-257` (`buy_confirmed`), `:544-551` (`_apply_filter`);
  - `visual/ui_shop_looks.gd:274-279` (`passes_filter`);
  - `ui/shop_screen.gd:136` (`_flow.changed` → `refresh_shop`);
  - `ui/shop/shop_look_card.gd:149-163` (`_on_buy`).
- **Kvar:** `flow.buy_cosmetic` emituje `changed` u istom frejmu. `refresh_shop` → `refresh()` → `_apply_filter()` sakrije upravo kupljenu karticu, jer filter 1 pušta samo nekupljeno. `GridContainer` preskače skrivenu djecu, pa sljedeća kartica (B) upadne na njeno mjesto, pod prst. B je u stanju `COINS_BUY`.
- **Scenarij:** filter je „Not yours yet", a coina ima za dvije stvari.
  1. Tap 1 naoruža A, tap 2 kupi A.
  2. A nestane i B je pod prstom.
  3. Tap 3 naoruža B, tap 4 kupi B.
  - „✓ Yours" za A se ne vidi, jer je kartica skrivena. Potvrda za B je na ekranu samo između tapova 3 i 4.
  - Coini odu na stvar koju igrač nije birao, a povrata nema.
- **Isto kao N-49, u drugom obliku.** Popravka N-49 (`882209e`, `BoostBuyButton.is_tap_blocked`) je samo u dugmetu traka. Looks koristi `ShopCard` / `ShopBuyButton` bez nje.
- **Prijedlog (jedno od dva):**
  - kupljenu karticu ostaviti vidljivu (s „✓ Yours", pa „Wear") do sljedeće promjene filtera ili kategorije, ili do `on_hidden`;
  - ili na stranici Looks 0,6 s poslije kupovine (`UiCoinPrice.T_BUYING`) ignorisati `request_confirm` i `buy_confirmed`.
  - Uz popravku smoke: kupovina s filterom 1 i četiri brza tapa na isto mjesto → kupljena je samo A.
- **Potvrđeno** čitanjem. Smoke koji kupuje s uključenim filterom ne postoji.

### N-64 — U2: zatvaranje pop-upa Looksa ne otkaže naoružanu potvrdu (sitno · UX)

- **Gdje:**
  - `ui/shop/look_sheet.gd:103, 221-223`: `_on_closing` samo zove `stage.park()`;
  - `shop_page_looks.gd:206-220`: `_add_sheet` nema vezu na `closing`;
  - uzor popravke je `shop_page_seasons.gd:442-452` (N-59 na Seasons).
- **Scenarij:**
  1. U pop-upu tap na cijenu → `flow.request_confirm(id)`; `refresh()` naoruža i karticu u listi ispod.
  2. Igrač zatvori pop-up (X, veo, Back ili swipe dolje).
  3. `confirm_id` ostaje do 3 s, pa jedan tap na dugme kartice kupi (`shop_look_card.gd:159-163`).
  - Isto vrijedi za Sir Pipa preko SKU-a (`flow.connect_coin_card(_sheet.holder)`).
- Kartica pokazuje lice potvrde, pa je ovo sitno, kao N-59.
- **Prijedlog:** u `_add_sheet` spojiti `_sheet.closing` na handler kao kod Seasons. Ako je `confirm_id` stavka ili SKU pop-upa, obrisati ga i osvježiti tu karticu i red pop-upa; inače zvati `flow.cancel_confirm()`.

### N-65 — U2: pop-up prenese „✓ Yours" na sljedeću stvar (sitno · UX)

- **Gdje:**
  - `look_sheet.gd:169-176` (`step` → `show_item`);
  - `look_sheet_buttons.gd:46-60`: `configure` ponovo koristi isto dugme;
  - `ui/shop_buy_button.gd:73-95, 132-150, 161-163`: `_buying` se ne resetuje kad se promijeni stavka, a `coin_face()` dok traje `_buying` crta „✓ Yours" bez obzira na stanje.
- **Scenarij:** igrač kupi A u pop-upu i u roku od 0,6 s tapne › na B. B tada crta „✓ Yours", a stanje je `COINS_BUY`, pa je dugme dodirljivo. Ako u istih 0,6 s padnu i tap na cijenu i još jedan tap, B se kupi, a potvrda se nije vidjela (iza „✓"). To su tri tapa za 0,6 s, pa je malo vjerovatno.
- Na kartici u listi tap tokom „✓ Yours" (stanje `WEAR`) samo obuče stvar. To ne košta ništa i može se vratiti, pa nije nalaz.
- **Prijedlog:**
  - u `LookSheetButtons.configure`, kad se `item_id` promijeni, ugasiti `_buy_tween` i postaviti `_buying = false` (npr. nova metoda `ShopBuyButton.reset_buying()`);
  - bolje: blokadu tapa iz popravke N-49 (`is_tap_blocked`) premjestiti iz `BoostBuyButton` u `ShopBuyButton`, pa vrijedi za sva dugmad Shopa.

### N-66 — U2: Back s otvorenim menijem filtera izađe iz Shopa (sitno · Back)

- **Gdje:** `ui/shop/looks_filter_menu.gd` (117 redova) nema ni `NOTIFICATION_WM_GO_BACK_REQUEST` ni `note_back_handled()`. `autoload/back_nav.gd:158` (`page_idle`) ne zna za ovaj meni.
- **Scenarij:** dok je otvoren meni „All / Not yours yet / Yours", Back vrati hub na Home. Meni se zatvori kroz `on_left` / `on_hidden`, pa ništa ne ostaje zaglavljeno; igrač samo izađe korak dalje nego što očekuje.
- **Prijedlog:** u meniju, na Back dok je vidljiv, pozvati `SceneRouter.note_back_handled()`, pa `close()`.

### N-67 — U2: zalijepljeni meni kategorija i meni filtera crtaju se ispod slika kartica (sitno · izgled)

- **Gdje:**
  - `shop_page_looks.gd:184-199`: `_rail_host` ima z 0, a `_filter_menu.z_index = 2`;
  - `shop_look_window.gd:14-15, 40, 46, 213` i `shop_look_card.gd:24, 65, 142`: z od `UiPip.HOST_LIFT` (4) do `TAG_Z` (18).
- **Scenarij:**
  - kad je meni zalijepljen iznad skrolanih kartica, Pip, okvir luka i bedževi NEW / nošeno crtaju se preko menija;
  - otvoren meni filtera je ispod prozora prvog reda i ispod Spotlighta;
  - tap i dalje stiže meniju (redoslijed u stablu), pa je ovo samo izgled. `shop_screen.gd:120-123` je baš zbog toga podigao traku tabova na z 20.
- **Prijedlog:** `_rail_host.z_index = ShopLookCard.TAG_Z + 1` (19), ispod `TAB_BAR_Z` (20) i `SHEET_Z` (21). Na ekranu nije gledano, pa provjeriti snimkom (`ui-redesign-capture`).

### N-68 — U2: kategorija ostane poluprozirna (sitno · izgled)

- **Gdje:**
  - `shop_page_looks.gd:487-502`: `_fade_in_category` ugasi `_cat_tween`, a alfa prethodne grupe ostane gdje je stala;
  - `:608-615` (`on_visit_begin`) i `:663-669` (`scroll_to_slot`) biraju kategoriju bez animacije.
- **Scenarij:**
  1. Tap na pilulu X, pa za manje od 0,2 s na Y: grupa X ostane npr. na alfi 0,4 i sakrije se.
  2. Kasnije Ormar „More in Shop" otvori X (`scroll_to_slot` → `_set_category(X, false)`): kartice X su blijede.
  3. Tap na već aktivnu pilulu X ne pomaže (`changed` je false). Pomaže tek prelazak na drugu kategoriju i nazad.
- **Prijedlog:** u `_apply_category` vratiti `modulate.a = 1` svim grupama i Spotlightu, ili prije `kill()` vratiti alfu dijelovima starog tweena.

### Provjereno i u redu

**`claude/remove-mochi` (`0e9cecc`):**

- **Save:**
  - stari save s `"active_companion_id": "mochi"` učita se kao Pip (`economy/companions.gd:23-27`: nepoznat id postaje Pip);
  - `mochi_unlock_seen` se više ne čita i nestaje sa sljedećim saveom (`:29-32` snima `get_active_id()`);
  - ostali ključevi savea nisu dirani. GUT `test_game_state_save_migration.gd` (+16) to pokriva.
- **Pillar 2:** Mochi se otključavao besplatno, nivoom kampa (`get_camp_progress_level() >= 2`), nikad za coine ni novac. Ništa plaćeno ne nestaje; kozmetika i coini nisu dirani.
- **Ostaci koji bi pukli na null:**
  - u `game/` van komentara i testa migracije nema više `mochi`, `COMPANION_MOCHI`, `ID_MOCHI`, `MochiDraw`, `try_set_active_companion`, `poll_mochi_unlock_toast`, `format_mochi_unlock_hint`, `get_camp_progress_level`, `runner_pill`, `draw_portrait` ni `wardrobe_mochi`;
  - `merge_arena.tscn` više ne postavlja uklonjena svojstva `companion_id` i `follow_active_companion`, a nijedna druga scena ni `.tres` ih ne koristi;
  - `CompanionAssets.draw_run` ima jednog pozivaoca (`pip_visual.gd:140`), s novim potpisom;
  - `pip_visual.gd` ima istu logiku stvaranja Pipa, samo bez grane za mačku; `_pip_spawning` se vraća na false na sva tri izlaza.
- **Spoj:** na `66f77d8` bez konflikta. S U2 isto bez konflikta: `item_preview.gd` diraju obje, ali na različitim mjestima. Ni U2 ni integracija od `bd2049a` ne dodaju nove pozive uklonjenih funkcija.

**`claude/run-tap-default` (`7706e19`):**

- **settings.cfg:**
  - `tap_to_move_of` (`visual/ui_settings.gd:259-262`): bez zastavice `tap_to_move_chosen` tap je uključen. Zastavicu postavlja samo prekidač u Settingsu (`settings_screen.gd:578-580`);
  - oba pisača settings.cfg (`settings_screen._save`, `reminders._save`) idu kroz `load_settings`, pa se zastavica ne gubi;
  - igrač koji je u b22 tap uključio pa isključio jednom dobije uključeno. To je svjesna odluka (2026-12-29), nije nalaz.
- **Lekcije u runu:** `_tap_allowed` (`run/run_controller.gd`) u `_STATE_GUIDE` pušta tap samo kad lekcija čeka potez (`wait: action`) i tap nije na njenoj kartici (Skip, +16 px). Pojas HUD-a i dalje odbija tap. Lekcije s dugmetom pauziraju stablo ili ne čekaju potez. U runu nema drugih dugmadi osim pauze, a ona je u listi HUD-a.
- **Spoj na `66f77d8`:** konflikt u `game/scripts/visual/ui_settings.gd` (`save_settings`) i u dva doc fajla (§ 3). `run_controller.gd`, `settings_screen.gd` i `game_state.gd` se spajaju sami i rezultat je ispravan (provjereno na probnom stablu).

**`claude/fix-review-small` (`b51ee21`, na integraciji `66f77d8`):**

- **N-46 riješen** (`cbb8f6c`):
  - kod: `game_state.gd:2701` `game_day()`, `:2765` `_unfreeze_game_day`, `:2786` `_reuse_day`, `:2805` `_set_day_marks`, `:2819` `_load_day_clock`. Sat koji je više od 2 dana iza dana igre znači da dan igre postane današnji;
  - pravilo „svaki dan igre daje nagrade najviše jednom" drži u svim scenarijima koje sam prošao ručno: skok naprijed pa nazad; nazad, pa korak po korak naprijed; više puta isti krivi dan; sat vraćen prije prvog igranog dana (svi dani su „uzeti"); stari save;
  - `_set_day_marks` pokriva sve korisnike `game_day()`: sanduk, Pipov poklon, viđen dan, dnevne ciljeve i njihovo otvaranje, Arena combo / daily / claimed, Free coins i poruku vreće. Sjeme polja ide kroz `clamp_seed_days_after` i `is_game_day_reused`, a weekly bloom kroz listu sedmica;
  - pošten igrač gubi najviše jedan dan (svjesno, odluka 2026-12-31);
  - analitika `err_clock` šalje samo grubi raspon, bez datuma, i samo iza `ERROR_EVENTS_ENABLED`;
  - 12 GUT testova;
  - **napomena (nije nalaz):** svjež dan iz razmaka ne dira `last_seen_day`. Zato poklon povratka (150 C + 6 rijetkog sjemena, `daily_gift.gd:133`) dođe na svaki svjež dan udaljen 3+ dana od dana na koji je sat vraćen. To nije više nego što već daje skok unaprijed za 3+ dana, koji se bez servera ne može zaustaviti. Pošten igrač ga ne dobije lažno: poslije popravke sata `_reuse_day` vrati `last_seen_day` na danas.
- **N-47 riješen** (`68822de`):
  - `autoload/real_save_guard.gd`: dev skripta (`res://scripts/dev/…`) na pravom folderu ne piše ništa: save, karantin, reset, settings.cfg, analitiku, marker sesije, review, telemetriju, dev prekidače, AdMob debug ni `CampSmokeUtil.restore_save`;
  - `game_state.gd:850` skida skriptu s glavne petlje i gasi proces s izlazom 3 („MM SMOKE REFUSED"). Prije toga se izvrši samo `_initialize` dev skripte. Pregledao sam `_initialize` svih dev skripti: nijedna ne piše u `user://` (tu su samo `call_deferred`, kopija savea u memoriju, a `make_app_icons.gd` piše u projekat);
  - GUT (`test/save_guard.gd`) sad koristi isto pravilo;
  - svi alati koji pokreću dev skripte postavljaju scratch APPDATA: `smoke-all`, `phone-like-run`, `screen-matrix`, `redesign-bench`, `redesign-bake`, `ui-redesign-capture`, `package-analysis/run_bench`;
  - igra (`godot-run.ps1`, telefon) nije dev skripta, pa piše kao i prije. Mjerna scena na telefonu (`redesign_phone_bench.tscn`) nije `--script`, pa se ne blokira;
  - **napomena:** `make_app_icons.gd` ručno pokrenut s pravim APPDATA i dalje napravi ikone (to radi u `_initialize`), ali završi s izlazom 3 i porukom „would write the real save folder". Bezopasno; pokretati ga sa `MM_ALLOW_REAL_SAVE=1` ili scratch APPDATA.
- **N-48 riješen** (`2e76e41`):
  - `autoload/scene_router.gd:111-139` `guard_boot_touches()`: na hladnom startu (`boot_prefetch_wanted`, dakle bez `-s`, pa i na telefonu) root ne prima GUI ulaz do procesnog frejma poslije prvog frejma;
  - dodir sa splasha stigne na početku drugog frejma, dok je ulaz još isključen, a puštanje bez pritiska ne okine dugme;
  - dugmad Homea su GUI. Play ne pita `is_input_blocked()`, pa blok od 400 ms ne bi pomogao;
  - `_input` / `_unhandled_input` handleri huba ne okidaju akciju na pritisak: `hub_pressable` prati samo GUI pritisak, a `season_stage` samo Back;
  - root koji je isključio neko drugi se ne dira, a oslobođen router vrati ulaz;
  - 3 GUT testa i `splash_tap_smoke` (pravi `InputEventScreenTouch`).

**`claude/u2-looks-finish` (`78a7434`):**

- **Dupla kupovina ili naplata:** nema.
  - `Cosmetics.buy_with_coins` provjeri vlasništvo prije naplate (kupljeno se samo obuče);
  - `IAPManager.buy_with_coins` odbije SKU koji je već tvoj;
  - pop-up i kartica nikad nisu naoružani zajedno (`open_sheet` otkaže potvrdu, `shop_screen.gd:374`), a promjena taba je isto otkaže (`:216`).
- **Coini ispod nule:** `_try_spend_coins` provjeri novčanik prije oduzimanja. Cijena se čita iz kataloga u trenutku kupovine, ne s dugmeta.
- **Prvi tap nikad ne kupuje** (coini i Sir Pip idu kroz `request_confirm`). Izuzeci su N-63–N-65.
- **Stanje poslije kupovine, oblačenja i skidanja:**
  - stranica vrati Pipu ono što je nosio (`_apply` → `apply_wardrobe`);
  - čipovi, tačke menija, Spotlight i NEW se osvježe;
  - skroleri se nastave pri zatvaranju i u `_exit_tree`, a `hub_page_left` zatvori sve sheetove.
- **`FileAccess`:** samo na `data/cosmetics/look_stages.json` i `assets/ui/redesign/looks/_bake.json`, koji nemaju `.import` (isti obrazac kao Journal i karte sezona). Sve slike idu kroz `ResourceLoader.exists` / `load()` s provjerom null.
- **Back:** `LookSheet` nasljeđuje `ShopSheet` i ne prepisuje `_notification`, pa `note_back_handled()` radi (obrazac N-44). Izuzetak je meni filtera (N-66).
- **`453ff2d` (širina stranice):**
  - `_set_page_x` pomjera oba offseta, pa širina uvijek prati roditelja;
  - svaki prikaz vrati offset na 0;
  - stranica prekinuta usred klizanja se sakrije na djelimičnom offsetu i resetuje pri sljedećem prikazu;
  - niko drugi ne piše poziciju ni veličinu stranice.
- **Save i JSON:** U2 ne dodaje polja savea; `_read_json` provjeri da je vrh rječnik; `new_since: null` je obrađen.
- **Pillar 2:**
  - bez IAP-a Sir Pip se prikazuje samo kad se prodaje za coine ili je već tvoj, a `MONEY_BUY` postoji samo s IAP-om;
  - kupljene plaćene stvari ostaju vidljive, a Take off ih samo skida;
  - Spotlight nema odbrojavanje;
  - Free coins red ima jednog vlasnika (Support, `e3a55ae`).
- **Spoj na `66f77d8`:** jedan konflikt, u dev smokeu (§ 3).

### Popravke talasa 2 na integraciji, van ovog kruga

Od § 2h su na `66f77d8` stigle ove popravke:

- U3b `882209e`: N-49, N-50, N-53, N-54;
- U1 `0b18571`: N-53, N-58–N-62;
- U4 `8e05b99`: N-55, N-56, N-57;
- U3a `e3a55ae`: N-51, N-52.

Ovaj krug ih nije provjeravao, jer su zadatak bile četiri grane iznad. U tabeli ispod imaju status „popravka na integraciji, čeka provjeru". Jedno se ipak vidi usput: blokada tapa iz popravke N-49 je u `BoostBuyButton`, a ne u zajedničkom `ShopBuyButton`. Zato N-63 i N-65 postoje u Looksu.

### Status poslije kruga četiri grane (vrh integracije `66f77d8`)

| ID | Ozbiljnost | Paket | Ukratko | Status |
|---|---|---|---|---|
| N-46 | sitno · dnevne nagrade | review-fixes | skok sata unaprijed zamrzne dnevne nagrade | **riješeno** · `cbb8f6c` (`claude/fix-review-small`), na integraciji `66f77d8` |
| N-47 | sitno · proces | testovi | ručni smoke piše pravi save | **riješeno** · `68822de`, na integraciji `66f77d8` |
| N-48 | sitno · dodir | hub | tap na splashu pogodi dugme Homea | **riješeno** · `2e76e41`, na integraciji `66f77d8` |
| N-49, N-50, N-53, N-54 | — | U3b | vidi § 2g | popravka `882209e` na integraciji · čeka provjeru |
| N-53, N-58–N-62 | — | U1 | vidi § 2g | popravka `0b18571` na integraciji · čeka provjeru |
| N-55, N-56, N-57 | — | U4 | vidi § 2g | popravka `8e05b99` na integraciji · čeka provjeru |
| N-51, N-52 | — | U3a | vidi § 2g | popravka `e3a55ae` na integraciji · čeka provjeru |
| N-63 | **važno** · ekonomija u igri | U2 | s filterom brzi tapovi kupe drugu stvar | otvoreno |
| N-64 | sitno · UX | U2 | zatvaranje pop-upa ne otkaže potvrdu | otvoreno |
| N-65 | sitno · UX | U2 | „✓ Yours" pređe na sljedeću stvar u pop-upu | otvoreno |
| N-66 | sitno · Back | U2 | Back s menijem filtera izađe iz Shopa | otvoreno |
| N-67 | sitno · izgled | U2 | meniji ispod slika kartica | otvoreno · nije gledano na ekranu |
| N-68 | sitno · izgled | U2 | kategorija ostane poluprozirna | otvoreno |

Ukupno iz ovog kruga: otvoren je **1 važan (N-63)** i 5 sitnih, svi u U2. N-63 je prije builda, jer je Looks na običnom putu kupovine.

## 2j. Provjera popravki talasa 2 na integraciji (2027-01-01)

> **Šta:** statički, bez Godota. Popravke na `claude/next-build-integration-88396f` @ `66f77d8`:
>
> - U3b `882209e` (N-49, N-50, N-53, N-54);
> - U1 `0b18571` (N-53, N-58–N-62);
> - U4 `8e05b99` (N-55, N-56, N-57; grana od U4-c `dd85bf6`);
> - U3a `e3a55ae` (N-51, N-52);
> - U0b `d2c664c` (#362, brojač novčića huba);
> - `11e9730` (#247, `ads_only_design_smoke` za 4 taba).
>
> Uz to `claude/trail-decor-v2`, koji je preskočen jer još nema kod.
>
> **Ishod:** svih 14 nalaza je riješeno (N-54 svjesno samo djelimično). Novih nalaza nema.

### Po popravci

**U3b `882209e`:**

- **N-49 riješen:**
  - `BoostBuyButton.is_tap_blocked()` (kraj `boost_buy_button.gd`): dok traje „✓ Lv N", i za pritisak koji je počeo u to vrijeme, dugme ne daje pritisak, zvuk ni signal (`_emit_clicked`);
  - `_on_buy` kartice i sheeta to provjeri još jednom;
  - četiri brza tapa sada kupe jedan nivo (novi `boost_fast_tap_smoke`, pravi dodir, A/B).
- **N-50 riješen u Shopu:**
  - kartica (`boost_track:<track>`) i pregled (`boost_preview:<track>`) se naoružavaju kroz `flow.request_confirm`;
  - promjena taba, otvaranje sheeta, druga potvrda i istek od 3 s je otkažu, pa je naoružana najviše jedna;
  - potvrda koju flow više ne drži ne kupuje: tap se opet računa kao prvi. Pregled sluša `flow.changed` (`_on_flow_changed`);
  - na Homeu ostaje lokalni token. Tamo nema tabova, pa to nije dio N-50.
- **N-53 riješen (dio U3b):**
  - `stage_script` (`boost_track_sheet.gd`) i `_job_art` / `_job_season` (`boost_stage_run.gd`) prvo gledaju status zahtjeva, pa tek keš, i svaki zahtjev preuzmu;
  - novi zahtjevi idu kroz `BackgroundLoad.request`, čiji `_drain` preskače već preuzete putanje;
  - atlas pickupa traži samo pozornica traka (jedan zahtjev za sve pozornice), pa se ne može uzeti tuđi zahtjev.
- **N-54 riješen za frejm, memorija svjesno ostavljena:**
  - sheet pregleda se gradi u 7 komada (izmjereno ≤ 0,9 ms);
  - kartica koja se sama priprema slijedi pravila prewarma huba: ne radi dok se dira, čeka 350 ms da se smiri, čeka hub do 4 s i pauzira poslije skupog komada;
  - memorija od 5,2 MB po pripremljenom sheetu je ostavljena; odluka je u izvještaju U3b.

**U1 `0b18571`:**

- **N-58:** `buy.action_on_release = true` (`season_sheet_buy.gd`).
- **N-59:**
  - `_on_sheet_closing` (`shop_page_seasons.gd`) otkaže potvrdu sezone u pop-upu i osvježi samo tu karticu i red (+0,3 ms umjesto ~11 ms za `refresh_shop`);
  - potvrda za drugu stvar ide kroz `flow.cancel_confirm()`;
  - dok je pop-up otvoren, potvrda može biti samo za njegovu sezonu, jer otvaranje i promjena taba otkažu ostale. Zato tihi `confirm_id = ""` ne ostavlja drugu karticu naoružanu.
- **N-60:** status kupovine se crta na mjestu napomene i briše na sljedeći tap ili na drugu sezonu.
- **N-61:** u `season_field.gd` pregled (`preview_tier > 0`) nikad ne uzme Pipov nalaz.
- **N-62:**
  - jedan izvor pripreme: `_prep_id` prati fokus i kad je pop-up otvoren, a `prewarm_step` priprema isti id;
  - `_process` stranice se gasi kad nema posla (`_needs_process`). Pali ga svaki okidač: skrol (`_settle_left`), fokus, ulaz, `on_shown`, zatvaranje pop-upa i prewarm.
- **N-53 (dio U1):**
  - zahtjeve pozadina koje prekinuta priprema ostavi drži red (`_bg_orphans`); preuzimaju se najviše 6 po koraku, bez čekanja threada;
  - kad se priprema vrati na istu sezonu, ona te zahtjeve opet uzima kao svoje;
  - putanje `flower_bg` traži samo pop-up sezone, pa red ne uzima tuđe zahtjeve;
  - na `PREDELETE` se gotovi zahtjevi puste odmah, a one još u threadu preuzme `BackgroundLoad._drain`.

**U4 `8e05b99` (na U4-c verziji):**

- **N-55:**
  - `_Hero._process` pita `tex()` svaki frejm dok scena i portret ne stignu (`tex()` nikad ne čeka);
  - `_draw` uzima scenu kroz `tex()`;
  - uglovi fotografije i amblem sezone idu kroz `tex_for_draw`, koji zakaže ponovno crtanje.
- **N-56:**
  - dok je posjeta aktivna, `set_meta_hub_mode` samo osvježi na mjestu (`_refresh_visit`): knjiga ostaje na stranici, NEW ostaje do odlaska, a discover se ne ponavlja;
  - `on_meta_page_left` gasi posjetu i briše skup NEW te posjete.
- **N-57:** `close_flower_detail` zatvara i „Not found yet", a sheet obrađuje Back samo dok je posjeta Journala aktivna (`shell_active`).
- **N-53 (dio U4):**
  - zahtjeve koje `begin()` ili oslobođena stranica napuste drži statički red. `process_frame` ih preuzme kad stignu (bez čekanja), a ostatak preuzme izlaz iz igre;
  - zaglavlje eventa traže i stranica i hero detalja (preko `UiJournal.tex`). Godot broji zahtjeve iste putanje (`user_rc`), pa red preuzme samo svoj zahtjev. `UiJournal.tex` ionako ima rezervu (keš ili `load`) kad je zahtjev već preuzet.

**U3a `e3a55ae`:**

- **N-51:** tekst je sada „Store purchases aren’t available yet. Everything else in the game can be earned by playing.", a oblačić „Not available yet". Smoke provjeri da tekst ne pominje zemlju.
- **N-52:**
  - red ima jednog vlasnika: `UiShopV2.FREE_COINS_PAGE` i `builds_free_coins_row(tab)` (prekidač Free coins i vlasnik). Support više ne učitava skriptu Looksa;
  - na integraciji je vlasnik `looks`; U2 (`78a7434`) ga u istom commitu prebaci na `support` (§ 2i);
  - GUT `test_free_coins_owner` broji redove u pravoj sceni: jedan red i jedna isplata po reklami.
- Usput: stranica Boosters i sheet Merge Hinta na `PREDELETE` oslobode dijelove koji nisu u stablu (u GUT-u je bilo 8 siročadi).

**U0b `d2c664c` (#362):**

- swipe koji se vrati na istu stranicu više ne zove `refresh_top_bar` ni osvježavanje stranice (`_shown_page`);
- `refresh_top_bar` pokazuje novčanik minus novčiće i sjeme u zraku (`_harvest_air`), kao `_sync_harvest_labels`;
- zatvaranje Settingsa osvježi top bar samo ako su se novčanik, sjeme ili cvijeće promijenili;
- provjereno: let se uvijek završi. `ScatterBurst.clear()` niko ne zove, a `play` bez komada odmah javi zadnji komad. Zato `_harvest_air` ne ostaje iznad nule i brojač ne ostaje ispod novčanika.

**`11e9730` (#247):** samo dev smoke. Broj tabova se čita iz `UiShopV2.visible_tabs()`, a raspored za 3 i 4 taba je iz dizajna. Pri spajanju U2 ovaj fajl daje konflikt (§ 3).

### `claude/trail-decor-v2`: preskočeno

- Pushan je samo spec (`4124568`). Lokalno, nepushano, postoje i art i `trail_decor.json` (`a4e1eb5`). Koda u `game/scripts` nema, pa nema ni refunda ni migracije za pregled.
- **Napomena za spajanje:** `4124568` briše SVG-ove Mushroom Rings i Bunting Flags, a `cosmetics.json` (`trail_mushroom_ring`, `trail_bunting`) i `trail_decor.json` ih i dalje koriste. Granu ne spajati prije commita s kodom i refundom.

### Status poslije provjere popravki (vrh integracije `66f77d8`)

| ID | Status |
|---|---|
| N-49 | **riješeno** · `882209e` |
| N-50 | **riješeno** · `882209e` (u Shopu; Home ima svoj token) |
| N-51, N-52 | **riješeno** · `e3a55ae` (vlasnik reda je `support` od U2) |
| N-53 | **riješeno** · `882209e`, `0b18571`, `8e05b99` |
| N-54 | **riješeno za frejm** · `882209e`; memorija pregleda (5,2 MB po sheetu) svjesno ostavljena |
| N-55, N-56, N-57 | **riješeno** · `8e05b99` |
| N-58–N-62 | **riješeno** · `0b18571` |
| N-63–N-68 | otvoreno (U2, § 2i); popravlja ih sesija U0a prije spajanja U2 |

Ukupno, od faze 1f naovamo otvoreni su samo N-63–N-68 u U2 (1 važan, N-63).

## 2k. Trail v2: `claude/trail-decor-v2` @ `7dfce50` (2027-01-01)

> **Šta:** statički, bez Godota. Grana je prepisana: `47962d2` je spec, `a4e1eb5` art, a `7dfce50` kod. Baza je `ff0b5d7` (na integraciji). Stari `4124568` iz § 2j više ne postoji. Upozorenje iz § 2j je riješeno: svih 12 Trail stvari ima svoj crtež (provjereno za svaku stvar iz `cosmetics.json` prema `trail_decor.json` i fajlovima), a izbačene stvari su u `"retired"`, ne u `"items"`.
>
> **Spoj:** `git merge-tree` na integraciju `66f77d8` je čist, a čist je i sa U2 `78a7434`.
>
> **Ishod:** povrat, zaštita od coin exploita, migracija, API i vreća su ispravni. Novi nalazi su N-69 (važan: testovi nisu prilagođeni, kapija izdanja pada), N-70 i N-71 (sitni, Looks).

### Povrat izbačenih ukrasa: ispravan, tačno jednom

Tok: `cosmetics.gd:160` `retire_removed()` se zove na kraju `_apply_save_dict` (`game_state.gd:1218`), pa odmah `save_player_save()`.

- **Jednom.** Stvar izlazi iz `owned`. Coini idu samo ako id nije u `cosmetic_refunds`, pa drugo učitavanje ne vrati ništa. Ako stvar opet završi u `owned` u saveu koji već ima `cosmetic_refunds` (npr. ručna izmjena), samo se skine, bez coina.
- **Isto snimanje.** Brisanje stvari, coini, `cosmetic_refunds` i poruka idu u jedan `_write_save_atomic` (tmp, pa .bak, pa preimenovanje). Ako igra padne prije tog upisa, disk ima stanje prije povrata (stvar, bez coina), pa sljedeće pokretanje vrati tačno jednom. Fajl nikad nema i stvar i coine (T6).
- **`.bak` / `.tmp`:**
  - na putu rezerve, u `load_player_save` povrat upiše stanje poslije povrata, a zatim `_write_save_atomic(text)` vrati tekst rezerve kao živi fajl (stanje prije povrata, a ono poslije povrata ide u `.bak`). Memorija ima povrat, a disk stanje prije njega sve do sljedećeg snimanja;
  - ishod je i dalje jednom: ako igra padne prije sljedećeg snimanja, ponovno pokretanje vrati coine stanju na kojem ih još nije bilo. Isti redoslijed već ima `boosters.migrate_legacy_inventory`. Napomena, ne nalaz;
  - `.bak` u kojem stvar još postoji (prvo snimanje poslije povrata) daje povrat samo tom starom stanju, a coini iz izgubljenog živog fajla ionako nestaju s njim.
- **Cloud / import:** ne postoje. `_apply_save_dict` zove samo `load_player_save`, a od dev skripti `journal_claim_smoke`, koja radi na scratch APPDATA. Ako Android Auto Backup vrati stari fajl, povrat je opet jednom za to stanje.
- **Novija verzija savea** (`save_from_newer`): povrat se desi samo u memoriji, jer je pisanje blokirano. Ništa ne ostaje.
- **Coin exploit:**
  - izbačena stvar se ne može kupiti, jer `buy_with_coins` vrati „Unknown item." kad je nema u `"items"`;
  - nije IAP (nema `sku`), pa je restore ne vraća;
  - jedini drugi upis u `owned` je Starter Pack (`game_state.gd:3857`), a on daje Pip Blossom;
  - povrat (2 500) je jednak cijeni od uvođenja (`d1ff52e`). Ciklus kupi, spusti build, vrati ne daje dobitak;
  - `parse_string_bool_dict` čuva samo `true`, pa `owned.has` ne hvata „false" ključeve.
- **Dev / smoke put:**
  - na samoj grani (baza `ff0b5d7`) `RealSaveGuard` još ne postoji, pa bi dev skripta na pravom folderu upisala povrat (stari N-47);
  - poslije spajanja na `66f77d8`, `_write_save_atomic` odbija pisanje, a `_refuse_dev_run_on_real_save` ugasi skriptu. Povrat tad ostaje samo u memoriji. **Spajati samo na integraciju** (tako i jeste plan).
- **Poruka:** `poll_refund_notice` je potroši i snimi „uskoro". Ako igra padne prije tog snimanja, poruka se pokaže još jednom, ali coini ne. Bezopasno.
- Analitika: izvor `refund` ide u `e_other` (`COIN_SOURCES` ga nema), kako spec kaže.

### Migracija i API

- **Migracija** (`cosmetics.gd:35`): save bez `trail_enabled` pretvori stari `equipped.trail` u jedini uključeni. `_clean_trail` izbaci ono što igrač nema i što više nije Trail (izbačena stvar ispadne prije `retire_removed`, T7). `equipped.trail` ostaje ogledalo zadnjeg uključenog, pa ga stari build čita. Build koji je stariji od savea ga ne prepisuje (`save_from_newer`).
- **Nekupljena stvar se ne može uključiti:**
  - `set_trail_enabled` (`cosmetics.gd:124`), `equip` i `apply_wardrobe` traže `owns()`, a `apply_wardrobe` traži i pravi slot;
  - `grant_iap` je samo za IAP stvari.
- **Sezonski ukras:**
  - kupuje se samo kad je sezona igriva (`locked_reason`, `cosmetics.gd:111`, provjera u `buy_with_coins:232`; `GameState.is_season_playable` postoji);
  - uključen ukras iz druge sezone se može ostaviti uključenim (po dizajnu), ali ga run ne pokazuje (`eligible_ids`).

### Vreća i sezonski filter

- `TrailDecorBag` radi Fisher–Yates, pa svaki ukras dođe jednom po vreći. Zamjena prvog iz nove vreće radi i za 2 ukrasa, pa nikad nema istog dvaput zaredom.
- `run_trail_decor.gd`:
  - `setup` (`:59`) filtrira po sezoni runa (`active_season_id`, isti koji run koristi svuda) i učita teksture odmah;
  - po frejmu je samo `add_scroll`: O(1), bez petlje po ukrasima;
  - `_spawn` (`:139`) uzme jedan id iz vreće i novi ukras postavi tek kad prethodni izađe. Pravilo „jedan na ekranu" i razmak su nepromijenjeni;
  - `spawned_ids` ima gornju granicu od 256.
- Trošak ostaje samo na startu runa: najviše 4 opšta + 1 sezonski ukras, po 2 teksture. FPS A/B iz speca (§ 7) još nije urađen.

### Novi nalazi

**N-69 · važno · proces / testovi · trail `7dfce50`.**
- **Gdje:**
  - GUT: `game/test/unit/test_trail_decor_catalog.gd:5-9, 31-46` i `game/test/unit/test_trail_decor_spawn.gd:62-65`;
  - smokeovi: `game/scripts/dev/wardrobe_smoke.gd:32-34, 120-127`, `game/scripts/dev/shop_looks_v2_smoke.gd:23-26, 175-178`, `game/scripts/dev/run_trail_decor_smoke.gd:49-57, 165-169` i `game/scripts/dev/left_handed_smoke.gd:93, 170`.
- **Kvar:** commit ne dira nijedan test ni smoke (`git diff ff0b5d7 7dfce50 -- game/test game/scripts/dev` je prazan). Na novom katalogu i novoj semantici padaju:
  - `test_trail_decor_catalog`: očekuje `catalog_version` 3 (sada 4), paket od 6 stvari s Mushroom Rings i Bunting Flags, zbir 14 500 i crtež za izbačene;
  - `test_trail_decor_spawn.test_never_two_on_screen`: radi s `trail_bunting`, koji `eligible_ids` izbaci, pa nema nijedne pojave (`assert_gt(marks.size(), 3)`);
  - `wardrobe_smoke`: broj stvari u katalogu i cijene izbačenih;
  - `shop_looks_v2_smoke`: „card trail_mushroom_ring missing on Looks";
  - `run_trail_decor_smoke` i `left_handed_smoke` (provjera N-14 za ljevake): ukras uključuju pisanjem `equipped["trail"]`, a run sada čita `trail_on` (`get_enabled_trail_ids`). Run je bez ukrasa, pa padaju „run should set up the equipped Trail decor" i „a trail decor is equipped".
- **Posljedica:**
  - `release-check.ps1` pušta GUT, pa build s ovom granom ne prolazi kapiju (RELEASE FAIL);
  - testovi koje spec traži u § 7 ne postoje: `test_trail_decor_v2.gd` (migracija, povrat tačno jednom i poslije snimanja i učitavanja, prekidač i signal, vreća, filter) i novi `run_trail_decor_smoke`. Najrizičniji dio, povrat coina, nema nijedan automatski test.
- **Prijedlog:**
  - prilagoditi dva GUT testa (4 opšta + 8 sezonskih, katalog 4) i četiri smokea (`GameState.set_trail_enabled` ili `cosmetics.trail_on` umjesto `equipped`);
  - dodati `test_trail_decor_v2.gd` iz speca, uz ove slučajeve: učitavanje dva puta zaredom, restore iz `.tmp` i `.bak`, stvar u `owned` kad je id već u `cosmetic_refunds` (bez coina), `save_from_newer` (ništa na disku);
  - tek onda pustiti GUT i smokeove, pa spajati.

**N-70 · sitno · UX (Pillar 2 iskrenost) · trail `7dfce50`, Looks na integraciji i U2 `78a7434`.**
- **Gdje:** `game/scripts/economy/cosmetics.gd:232`; `game/scripts/ui/shop/shop_purchase_flow.gd:92-110`; `GameState.trail_locked_reason` (`game_state.gd:3816`) nema nijednog pozivaoca u UI.
- **Kvar:**
  - Looks pravi karticu za svaku stvar iz kataloga, pa i za 8 sezonskih ukrasa zaključanih sezona, s cijenom 2 000 i dugmetom kupovine. Igrač s manje coina dobije „Need N more coins" i skuplja coine za stvar koju ne može kupiti;
  - s dovoljno coina, drugi tap vrati „Unlock X first.". `buy_cosmetic` svaki drugi rezultat osim „Purchased" i „Need" pokaže kao „Didn't go through", bez razloga. Coini se ne troše.
- **Prijedlog:** kartica sezonskog ukrasa zaključane sezone pokaže stanje zaključano s tekstom iz `trail_locked_reason`, bez dugmeta kupovine i bez potvrde (ili ga filter „Not yours yet" ne nudi), uz smoke.

**N-71 · sitno · UX / spajanje · trail `7dfce50` × U2 `78a7434`.**
- **Gdje:** `game/scripts/visual/ui_shop_looks.gd:141` (U2: `MULTI_WEAR_SLOTS = []`); `game/scripts/ui/shop/shop_page_looks.gd:300-306` (U2 `set_worn`); `game/scripts/economy/cosmetics.gd:330-339` (`apply_wardrobe`, T5).
- **Kvar:** spoj je čist, pa ga ništa ne zaustavi, ali šav iz speca § 4 ostaje isključen:
  - U2 `is_worn` za Trail pita `get_equipped_cosmetic`, koji daje samo zadnji uključeni;
  - kupovina uključuje ukras uz ostale (T4). Poslije kupovine dva ukrasa oba su u runu, ali samo drugi pokazuje „Wearing", a prvi „Wear";
  - tap na „Wear" ili „Take off" ide kroz `_apply` i `apply_wardrobe`, koji zamijeni sve uključene jednim ili ugasi sve. Više ukrasa se iz UI ne može ni namjestiti ni vidjeti.
- **Prijedlog:** u istom spajanju postaviti `MULTI_WEAR_SLOTS = ["trail"]`, ili da `is_multi_wear` pita `CosmeticCatalog.is_multi_slot`. Smoke: kupi dva, oba „Wearing", Off na jednom ostavi drugi.

### Status (grana `7dfce50`)

| ID | Status |
|---|---|
| N-69 | otvoreno · blokira spajanje (kapija) |
| N-70 | otvoreno · može s UI Trail koraka |
| N-71 | otvoreno · u istom spajanju kao U2 |

## 2l. Krug 4: popravke N-63–N-68 na U2 (2027-01-01)

> **Šta:** statički, bez Godota. `claude/u2-looks-finish` `78a7434..a9e79f6`: smoke `9989233` i `d9faea8`, popravke `42554d7` (N-63), `930bfcb` (N-64), `1708fe2` (N-65), `58b58c7` (N-66), `3fd38de` (N-67), `5a0efcd` (N-68), plus docs.
>
> **Spoj:** na `66f77d8` je isti kao prije, s jednim konfliktom u `ads_only_design_smoke.gd` (§ 3). Sa Trail `7dfce50` je čist, ali `MULTI_WEAR_SLOTS` je i dalje `[]` (N-71).
>
> **Ishod:** svih 6 nalaza je riješeno. Popravka N-63 ne otvara novu rupu. Nađen je jedan novi sitan nalaz (N-72), koji ne troši coine.

### N-63 riješen (`42554d7`)

- **Kako:** `shop_page_looks.gd` pamti kartice koje su se vidjele kad je izbor napravljen (`_filter_view`). `_apply_filter` pokaže karticu ako je filter pušta ili ako je u tom snimku. Kupljena kartica zato ostaje na mjestu i mreža se ne pomjeri.
- Snimak se pravi samo na novi izbor igrača: `set_filter`, `_set_category` (pilula, posjeta, Ormar „More in Shop" kroz `scroll_to_slot`, koji vraća i filter na All) i `on_hidden` (tab, stranica huba). `refresh()` poslije kupovine zove samo `_apply_filter`, pa snimak ostaje.
- **Četiri brza tapa:** tap 3 i 4 pogode kupljenu A, čije je stanje sada Wear ili Wearing. Kupovine nema: `Cosmetics.buy_with_coins` za stvar koju igrač ima samo obuče, a to je besplatno i može se vratiti.
- **Drugi putevi:**
  - **Pop-up:** lista za ‹ › se pravi pri otvaranju (`_open_sheet` → `section_list`), a kupovina ne mijenja `item_id` pop-upa (`sync_state`), pa pop-up ostaje na A;
  - **Prelaz kategorije:** to je tap na pilulu (traka), ne na karticu. Nova kategorija pravi novi snimak, bez kupovine u letu;
  - **Sir Pip (premium):** `get_card` vraća i premium karticu, pa je i ona u snimku. `IAPManager.buy_with_coins` odbija SKU koji igrač već ima;
  - **Pretraga:** Looks je nema.
- **Nova rupa?** Nema. Kartica koja ostaje vidljiva je kupljena, a kupljeno se ne naplaćuje ponovo. Negativni coini nisu mogući, jer `_try_spend_coins` provjeri novčanik, a cijena se čita iz kataloga.

### N-64–N-68 riješeni

- **N-64 (`930bfcb`):**
  - `_sheet.closing` poziva `_on_sheet_closing`, koji zove `flow.cancel_confirm()`;
  - dok je pop-up otvoren, potvrda može biti samo njegova (otvaranje otkaže staru), pa se ne otkaže ništa tuđe;
  - **napomena (nije nalaz):** `cancel_confirm` pusti cijeli `refresh_shop` u frejmu tapa X. Na Seasons je to bilo ~11 ms, pa je U1 (`0b18571`) tamo osvježio samo karticu i red pop-upa. Ako Looks u FPS mjerenju pokaže skok na X, isto uraditi i ovdje.
- **N-65 (`1708fe2`):** `LookSheetButtons.configure` zove `ShopBuyButton.reset_buying()` kad se stvar promijeni: gasi tween i `_buying`, pa B crta svoje pravo lice (cijenu) i potvrda se vidi. Za istu stvar (`sync_state`) nema resetovanja.
- **N-66 (`58b58c7`):** meni filtera na Back javi `SceneRouter.note_back_handled()` i zatvori se. To je isti obrazac kao `ShopSheet` (BackNav odlučuje na kraju frejma). Meni i pop-up nikad nisu otvoreni zajedno (`_open_sheet` zatvara meni).
- **N-67 (`3fd38de`):** z-redoslijed je sad ispravan:
  - traka kategorija (`_rail_host`) je na z 19, iznad slika kartica (`TAG_Z` 18);
  - meni filtera je njeno dijete s relativnim z 1, dakle 20. To je isto kao traka tabova, ali meni se otvara ispod trake kategorija, koja je zalijepljena ispod tabova, pa se ne preklapaju;
  - pop-up (21), oblačić (23) i toast (24) ostaju iznad.
- **N-68 (`5a0efcd`):** `_apply_category` ugasi `_cat_tween` i vrati alfu 1 svim grupama i Spotlightu. Izbor bez animacije (posjeta, Ormar) i tap na aktivnu pilulu sada ispravljaju poluprozirnu grupu.

### Smoke `looks_review_fixes_smoke`

- Tapovi idu kroz `TouchDrive.tap`, koji šalje pravi `InputEventScreenTouch` kroz `root.push_input` (koordinate kanvasa). To je isti put kao prst na ekranu; s `phone = true` ide kroz `Input.parse_input_event`.
- **N-63:** filter „Not yours yet" se bira tapom u meniju. Slijede 4 tapa na isto mjesto (dugme A), s 2 frejma držanja i 0,04 s razmaka. Smoke provjeri:
  - kupljena je samo A i coini su pali tačno za cijenu A;
  - A je i dalje vidljiva;
  - pop-up koji tapovi otvore je pop-up A;
  - poslije promjene filtera A je skrivena.
- **N-64 i N-65:** tapovi na prozor kartice, dugme u pop-upu, X i ›.
- **N-66:** Back nije dodir: smoke šalje `NOTIFICATION_WM_GO_BACK_REQUEST` i `go_back_requested`.
- **N-67 i N-68:** provjerava z i alfu.
- Smoke radi na scratch APPDATA (`CampSmokeUtil.backup_save` / `restore_save`).

### Novi nalaz

**N-72 · sitno · UX · U2 (`a9e79f6`, postojalo i na `78a7434`).**
- **Gdje:** `game/scripts/ui/shop/shop_page_looks.gd`:
  - `:106-111` (`_add_spotlight`: Spotlight je u istom `VBoxContainer` iznad grupe kategorije);
  - `:255` (`refresh` → `_sync_spotlight`);
  - `:603-632` (`_spotlight_items`, `_sync_spotlight`: Spotlight pokazuje najnovije nekupljene stvari i vidi se samo u njihovoj kategoriji).
- **Kvar:**
  - kad igrač iz mreže kupi **zadnju** od najnovijih stvari kategorije u kojoj stoji, Spotlight nestane. Cijela grupa tada skoči gore za 342 px (`SPOT_H` 288 + sjena 10 + razmak 44);
  - `_filter_view` iz N-63 to ne pokriva.
- **Ishod brzih tapova:** računom sam provjerio da kupovine nema.
  - Dugme kartice je 610–738 px od njenog vrha, a red je visok ≥ 798 px (`CARD_H` 756 + 10 + 32). Tap 3 zato uvijek padne na prozor kartice ispod A (156–280 px od njenog vrha) i otvori pop-up stvari koju igrač nije birao;
  - tap 4 u pop-upu najviše naoruža potvrdu, jer prvi tap ne kupuje. Coini se ne troše.
- **Prijedlog:** Spotlight (ili njegovu visinu) ostaviti do sljedećeg izbora, kao `_filter_view`. Npr. pri `_reset_filter_view` zapamtiti vidljivost Spotlighta, pa ga poslije kupovine samo osvježiti, bez skrivanja. Uz to korak u smokeu: kupovina zadnje nove stvari kategorije sa Spotlightom, četiri brza tapa, pop-up se ne otvori.

### Status poslije kruga 4

| ID | Status |
|---|---|
| N-63 | **riješeno** · `42554d7` |
| N-64 | **riješeno** · `930bfcb` |
| N-65 | **riješeno** · `1708fe2` |
| N-66 | **riješeno** · `58b58c7` |
| N-67 | **riješeno** · `3fd38de` (snimkom nije gledano) |
| N-68 | **riješeno** · `5a0efcd` |
| N-72 | otvoreno · sitno, bez troška coina |

## 2m. Krug 5: Trail v2 popravke `7dfce50..fcadea8` (2027-01-01)

> **Šta:** statički, bez Godota. Commiti:
>
> - `1b6085d`: #486 (restore iz rezerve) i API za N-70;
> - `cbb89bf`: testovi i smokeovi;
> - `fcadea8`: docs.
>
> **Spoj:** `git merge-tree` na integraciju `66f77d8` i sa U2 `a9e79f6` je čist.
>
> **Ishod:**
>
> - N-69 je riješen, a #486 je ispravan i potpun;
> - N-70 je riješen samo u API-ju: Looks ga još ne koristi;
> - N-71 ostaje za spajanje s U2;
> - novih nalaza nema.

### #486: restore iz `.tmp` / `.bak` ne gazi snimanje iz učitavanja

- **Popravka** (`game_state.gd:487-496`):
  - prije `_apply_save_dict` se zapamti `_save_disk_hash`;
  - ako se hash promijeni, učitavanje je već snimilo (povrat izbačenih stvari ili `boosters.migrate_legacy_inventory`), pa se tekst rezerve više ne upisuje preko toga;
  - `_save_disk_hash` mijenja samo uspješan upis (`save_player_save`, odgođeni save) ili reset i karantin, a nijedno od toga se ne dešava unutar `_apply_save_dict`. Zato je promjena hasha pouzdan znak da je učitavanje snimilo.
- **Svi putevi rezerve:**
  - **`.tmp`, živi fajl nedostaje:** snimanje iz učitavanja napiše novi `.tmp` i preimenuje ga u živi. Rezerva je potrošena, a živi fajl ima povrat;
  - **`.bak`, živi fajl nedostaje ili je pokvaren:** `_write_save_atomic` ne prepisuje `.bak`, jer prethodni živi fajl nije čitljiv JSON. `.bak` ostaje kakav je bio, a živi fajl (i pokvaren) dobije stanje s povratom;
  - **ništa nije snimljeno pri učitavanju** (nema izbačenih stvari ni migracije): isto kao prije, rezerva postaje živi fajl. **Restore i dalje spašava pokvaren glavni save**;
  - **pisanje ne uspije ili je blokirano** (`save_from_newer`, `RealSaveGuard`, greška diska): hash ostaje isti, pa ide stari put, koji je blokiran na isti način;
  - **hash poslije snimanja** odgovara fajlu na disku, pa odgođeni i pozadinski save (`_save_thread_body`, provjera `expect_hash`) rade normalno.
- **Nije novo, nije nalaz:** pokvaren živi fajl na putu rezerve se prepiše bez karantina (isto prije i poslije popravke).
- **Veza sa § 2k:** § 2k je ovaj redoslijed zabilježio kao napomenu („disk ima stanje prije povrata do sljedećeg snimanja"). Nije bilo dvostruke isplate u coinima koji ostaju na disku: prva isplata je bila samo u memoriji. Ali ako igra padne prije sljedećeg snimanja, povrat (i migracija boostera) se ponovi, a poruka se pokaže još jednom. Popravka to zatvara.

### N-69 riješen (`cbb89bf`)

- **`test_trail_decor_refund_load.gd`** (6 testova, pravi fajl → `load_player_save`) pokriva sve što je N-69 tražio:
  - dva učitavanja zaredom: 5 100 coina, drugo učitavanje ne isplati ništa, a disk ima coine, zapis povrata i stvar bez izbačenih u istom upisu;
  - id već u `cosmetic_refunds`: nema coina, stvar ipak izlazi;
  - restore iz `.tmp` i iz `.bak`: povrat je na disku i drugo učitavanje ne isplati ništa. Bez #486 ovi testovi padaju (disk ima stare coine);
  - `save_from_newer`: povrat je samo u memoriji, a fajl ostaje bajt za bajt isti i `.bak` ne nastaje;
  - migracija s diska: stari `equipped.trail` postaje jedini uključeni, a upiše se i nova lista i stari ključ.
- **`test_trail_decor_v2.gd`** (21 test) pokriva:
  - vreću: jednom po krugu, nikad dvaput zaredom, ponovljiva sa sjemenom, nasumična, 0 i 1 ukras;
  - sezonski filter, razmak s više ukrasa, ljevak i Reduce motion;
  - migraciju, prekidač i signal, kupovinu (T4), zaključan sezonski (N-70 API: bez troška coina) i staru Garderobu (T5);
  - povrat jednom (i kad se stvar vrati u `owned`), poruku jednom i širinu poruke.
- **Stari testovi i smokeovi** su prilagođeni:
  - GUT: `test_trail_decor_catalog` (izbačene stvari su u `RETIRED`) i `test_trail_decor_spawn`;
  - smokeovi: `wardrobe`, `shop_looks_v2`, `run_trail_decor` (novo: 5 uključenih u Country Bloom, Icebergs se ne pojavi), `left_handed`, `review_left_handed_capture`, `shop_open`, `meta_hub_flow` i `cosmetics_3_*` koriste `set_trail_enabled`;
  - novi `trail_refund_notice_smoke`.
- **Sigurnost testova:** `test_trail_decor_refund_load` nasljeđuje `game_state_test_base`, koji radi samo na scratch APPDATA (`save_guard`), a na pravom folderu se preskače. Živi fajl vrati baza, `.tmp` i `.bak` obriše `after_each`, pa se GameState ponovo učita.
- **FPS** (`trail_decor_v2_bench`, headless): po frejmu nema razlike (C − B = −0,16 ms, šum). `setup()` s 5 ukrasa traje 17–44 ms, u frejmu učitavanja scene runa.

### N-70: API riješen, Looks još nije

- `1b6085d` dodaje `GameState.cosmetic_locked_reason(id)`, `is_cosmetic_for_sale(id)` i `locked` u `get_cosmetic_shop_entries()`. GUT ih provjerava, a kupovina zaključane stvari ne troši coine.
- **Nijedan UI ih ne zove.** `git grep` na `fcadea8` i na probnom spoju sa U2 `a9e79f6` nema nijednog pozivaoca van `game_state.gd` i `cosmetics.gd`. Kartica sezonskog ukrasa zaključane sezone zato i dalje pokazuje cijenu i „Need N more coins", a kupovina završi s „Didn't go through".
- **N-70 ostaje otvoren** do spajanja s U2: `ShopLookCard` i pop-up trebaju za `cosmetic_locked_reason(id) != ""` pokazati taj tekst umjesto cijene, bez dugmeta kupovine. Radi se u istom koraku kao N-71.

### Status poslije kruga 5

| ID | Status |
|---|---|
| N-69 | **riješeno** · `cbb89bf` (testovi), `1b6085d` (#486) |
| N-70 | djelimično · API `1b6085d`; Looks ga ne koristi, radi se pri spajanju s U2 |
| N-71 | otvoreno · pri spajanju s U2 (`MULTI_WEAR_SLOTS`) |
| N-72 | otvoreno · sitno (Spotlight) |

## 2n. Krug 6: U2 dopuna `a9e79f6..4dc97b3` (2027-01-01)

> **Šta:** statički, bez Godota. U2 commiti:
>
> - `272d5c5` i `49b94c9`: N-72;
> - `7e22b34`: N-64, tiho zatvaranje pop-upa;
> - `6ce9f8f`: spoj Trail v2 `fcadea8`, bez konflikata;
> - `461d262`, `c0af3f0`, `228a6c2` i `9fe8176`: N-71;
> - `5c0ee2b`: `HOME_SEASONS`;
> - `21dadee` i `4dc97b3`: N-70.
>
> **Ishod:** N-70, N-71 i N-72 su riješeni, a tiho zatvaranje (N-64) je ispravno. Novih nalaza nema. Spoj na integraciju `5b3470a` ima jedan konflikt, i to samo u tekstu (`greske-katalog.md`).

### N-72: Spotlight ostaje do sljedećeg izbora

- `_spot_hold` se puni u `_reset_filter_view` (filter, kategorija, početak posjete, napušten tab), kao `_filter_view` iz N-63. `_sync_spotlight` ga koristi dok je kategorija ista. Zato kupovina zadnje nove stvari ne mijenja visinu Spotlighta i mreža ostaje pod prstom.
- Kad su sve zapamćene stvari kupljene, Spotlight i dalje stoji. „Take a look ›" otvori pop-up kupljene stvari s „Wear", pa tap nije mrtav.
- Promjena kategorije: `_apply_category` prvo pokaže živu listu nove kategorije, a onda `_reset_filter_view` zapamti novu. Nema skoka.
- **Napomena, nije nalaz:** samostalni Shop (scena bez huba) zove `on_visit_begin` prije `queue_build` (`shop_screen.gd:109-116`). Tu je `_spot_hold` prazan do prvog izbora, pa N-72 i dalje vrijedi. U igri se to ne dešava: glavna scena je hub, a `SCENE_SHOP` se otvara samo kad huba nema (`main_menu.gd:2191`).
- Smoke: korak N-72 u `looks_review_fixes_smoke` (`272d5c5`). Po izvještaju U2 pada na `a9e79f6`, a prolazi poslije popravke. Ovdje nije pokretan.

### N-64: tiho zatvaranje pop-upa

- `_on_sheet_closing`: ako je potvrda za stvar pop-upa (id ili SKU Sir Pipa), obriše se `confirm_id`, a osvježe se samo njena kartica i red pop-upa. Inače, npr. kad je potvrda ostala na stvari prije ‹ ›, ide puni `cancel_confirm`.
- Tajmer potvrde ostaje, ali ne radi ništa: `_on_confirm_timeout` traži isti tajmer i isti `confirm_id`. Nova potvrda iste stvari pravi novi tajmer, pa stari ne gasi novu.
- Sir Pip je samo u Looksu (`get_card` nađe premium karticu po SKU), pa nijedna druga stranica ne ostaje s naoružanim dugmetom.

### N-71: prekidač On/Off za Trail

- `is_multi_wear` pita `CosmeticCatalog.is_multi_slot` (`"multi": true` u katalogu). `MULTI_WEAR_SLOTS` je obrisan.
- **Nekupljen ili izbačen ukras se ne može uključiti:**
  - prekidač (`SWITCH_OFF` / `SWITCH_ON`) postoji samo za stvar koju igrač ima (`item_state`, osnova `OWNED`);
  - `wear()` provjeri `owns_cosmetic`, a `cosmetics.set_trail_enabled` odbije stvar koju igrač nema ili koja nije u slotu Trail;
  - izbačeni ukrasi nisu u katalogu (nema kartice, `get_slot` je prazan), a na učitavanju su skinuti iz `owned` i `trail_on`.
- **„Wearing" je tačan:** `is_worn` za Trail čita `is_trail_enabled` (lista `trail_on`), a ne ogledalo `equipped.trail`.
  - Poslije povrata izbačenog ukrasa nema u listi, a ostali ukrasi zadržavaju stanje.
  - Poslije migracije je uključen samo stari `equipped.trail` (GUT `test_trail_decor_refund_load`).
- Kupovina (T4) uključi novi ukras uz ostale. `buy_confirmed` za Trail ne vraća stari izbor kroz `apply_wardrobe`, jer bi to ugasilo sve ostale.
- Wear ili Take off u drugom slotu (`_apply`) šalje `pending` sa zadnjim uključenim ukrasom. `apply_wardrobe` tu vidi isti izbor i ne dira Trail (smoke, korak 5).
- Na kartici je `take_off_pressed` spojen na `take_off` (`shop_page_looks.gd:157`), a pop-up je to već imao. Oba stanja prekidača su u `_TAPPABLE_V2`.
- Smoke `looks_trail_switch_smoke` šalje pravi `InputEventScreenTouch` kroz `TouchDrive`. Pokriva:
  - dva uključena ukrasa i jedan isključen;
  - kupovinu uz ostale;
  - prekidač u pop-upu;
  - promjenu u drugom slotu;
  - save.

### N-70: zaključan sezonski ukras

- `item_state` vrati `LOCKED` prije cijene i potvrde, pa zaključana stvar nikad ne dobije `COINS_BUY` ni `COINS_CONFIRM`. Kartica pokaže katanac i ime sezone, a pop-up cijeli razlog.
- **Kupovina nije moguća ni kroz ‹ ›:** pop-up pri ‹ › zove isti `configure` (`LookSheet.show_item` → `sync_state`), pa i tamo stoji `LOCKED`. I kad bi UI pogriješio, `buy_with_coins` vrati razlog bez troška coina (GUT `test_seasonal_decor_needs_its_season`).
- **Tap na zaključano nije mrtav:**
  - `LOCKED` je u `_DENIED`, pa dugme drhti i pusti zvuk;
  - kartica pokaže razlog u oblačiću;
  - pop-up samo drhti, jer razlog već piše na dugmetu;
  - potvrda druge stvari se otkaže.
- `looks_no_dead_tap_smoke` sada provjerava i zaključanu stvar (razlog umjesto „Need N more coins") i oba stanja prekidača. `looks_trail_switch_smoke` u koraku 7 otvara zaključan pop-up tapom na karticu. Put kroz ‹ › nije posebno testiran, ali ide kroz isti kod.
- `HOME_SEASONS` (`5c0ee2b`):
  - izbačeni ukrasi su izbrisani;
  - 8 sezonskih ukrasa pokazuje svoju sezonu;
  - `home_season` za sezonsku stvar koje nema u tabeli pita katalog.

### Spoj `4dc97b3` na integraciju `5b3470a`

- **Konflikt:** `git merge-tree` daje jedan, u `docs/05-technical/godot/greske-katalog.md`. Obje strane dodaju na kraj (integracija do #480, Trail #485–#486). Brojevi se ne sudaraju, pa treba zadržati oba bloka.
- Konflikt iz ranijih krugova u `ads_only_design_smoke.gd` više ne postoji; riješen je pri spajanju `78a7434`.
- **Pažnja:** `4dc97b3` sadrži i cijeli Trail v2 (`fcadea8`, spoj `6ce9f8f`). Spajanjem U2 ulazi i Trail, pa Trail ne treba spajati posebno. Spoj ima dvije zajedničke baze (`78a7434` i `ff0b5d7`), što `git merge` sam riješi.
- **Auto-spojen kod:**
  - `game_state.gd` ima i #486 (`saved_on_load`) i `RealSaveGuard` integracije. Blokirano pisanje ne mijenja hash, pa ide stari put, koji je blokiran na isti način;
  - `run_controller.gd`: samo `trail_decor.setup(get_enabled_trail_ids(), -1, active_season_id)`, uz izmjene za tap kao default.
- **Smokeovi integracije:**
  - nijedan ne koristi izbačene ukrase niti direktno piše `equipped["trail"]` (pretraga spojenog stabla);
  - smokeovi koje U2 nije dirao poslije Trail v2 (`low_ram_atlas_smoke`, `reduce_motion_*`) ne gledaju stanje Trail dugmeta.

### Status poslije kruga 6

| ID | Status |
|---|---|
| N-64 | **riješeno** · `930bfcb`; tiho zatvaranje `7e22b34` |
| N-70 | **riješeno** · API `1b6085d`, Looks `21dadee` i `4dc97b3` |
| N-71 | **riješeno** · `461d262`, smoke `228a6c2` |
| N-72 | **riješeno** · `49b94c9`, smoke `272d5c5` |

Sljedeći slobodni ID: N-73.

## 2o. Krug 7: Garderoba `claude/wardrobe-redesign` @ `6cf438e` (2027-01-02)

> **Šta:** statički, bez Godota. Pregledano:
>
> - `afaa16b`: kod, varijanta A;
> - `ccbb1b0`: smokeovi;
> - `6efafcb`: bina na niskim ekranima i cijena tapa;
> - spojevi U2 `a9e79f6` i Trail `fcadea8`.
>
> Sesija još dodaje Trail prekidač i testove, pa će novi vrh dobiti svoj krug.
>
> **Ishod:** novih nalaza nema. Probni spoj na integraciju `5b3470a` i sa U2 `4dc97b3` je čist u oba slučaja.

### Tap odmah obuče: snimanje i brzi tapovi

- `pick()` zove `apply_wardrobe` sa svim slotovima (isto kao `ShopPageLooks._apply`). `apply_wardrobe` snima „uskoro" (`save_player_save_soon`, jedan tajmer od 0,5 s), pa deset brzih tapova daju jedno pisanje.
  - Skrol, prewarm, bina i ciklus ukrasa na bini ne pišu save.
  - Zatvaranje zove samo `mark_wardrobe_seen`, koji piše samo kad se verzija promijeni.
  - Pauza aplikacije sa promjenom snima odmah.
- **Nema nekonzistentnog stanja:**
  - svaki tap je sinhron i cijeli, bez „pending" izbora;
  - jedan slot nosi jednu stvar, jer `equipped[slot]` je jedna vrijednost, a „Wearing" na karticama se postavlja poređenjem (`_sync_cards`);
  - nekupljeno se ne može obući: mreža pokazuje samo tvoje stvari, a `apply_wardrobe` i `set_trail_enabled` ionako odbijaju stvar koju igrač nema;
  - tap na ono što se već nosi samo skoči na bini.
- **Trail:** red zove `WardrobeTrail.set_on`, koji provjeri `owns_cosmetic`. Sa spojenim Trail v2 ide kroz `GameState.set_trail_enabled`, koji odbija stvar van slota Trail i izbačene ukrase.
  - Tap na drugi slot šalje Trail kao zadnji uključeni ukras. `apply_wardrobe` tu vidi isti izbor, pa ne gasi ostale (T5 se ne okida).
  - `_applying` guši vlastiti `cosmetics_changed` i `trail_enabled_changed`, pa se bina ne gradi dvaput. Promjena iz Shopa dok je Ormar otvoren ipak stigne (Q-04).
- **Cijena tapa (`6efafcb`):**
  - Shop u hubu se ne osvježava dok nije trenutna stranica (`_current`); ulaz ga osvježi, a kupovina u Shopu ide kroz `flow.changed`;
  - skriven `UiPip` gradi novi skin tek kad se opet vidi (`NOTIFICATION_VISIBILITY_CHANGED` → `_apply_stale_skin`);
  - vidljiv Pip čeka atlas na niti. Petlja čekanja ima izlaz: `atlas_ready` poslije 1,2 s rasterizuje na glavnom threadu, a van stabla se vrati u stanje „stale";
  - Pip na polju koristi isti atlas kao bina (`LookStagePip` čeka `UiPip.atlas_ready`), pa tap ne pravi drugi raster.

### Zatvaranje usred animacije, Back i tapovi

- X, veo, povlačenje i Back idu kroz `ShopSheet.close` (U0a). Zatvaranje usred ulaza ide iz trenutnog položaja, a dvostruko zatvaranje se ignoriše.
  - `_on_sheet_closing` zaustavi ciklus ukrasa, parkira binu Pipa i obriše poruku.
  - `pick` i `toggle_trail` za vrijeme zatvaranja ne rade ništa.
  - Stranica huba napuštena: `_close_wardrobe_quietly` zatvori Ormar sinhrono, bez ApplyMomenta.
- **Back:** unutrašnji `ShopSheet` potroši Back (`note_back_handled`), a `SeasonStage` ne zatvara polje dok postoji grupa `wardrobe_sheet_open`. Back zato zatvara samo Ormar.
  - Ormar nema svoj meni: Filter je isključen (`show_filter = false`), pa nema ničeg otvorenog iznad Ormara što bi Back trebao zatvoriti prvo.
  - Bazen i Boosts se zatvore pri otvaranju Ormara.
- **Mrtvih tapova nema:**
  - kartica obuče ili skoči;
  - red prebaci prekidač;
  - „+N more" vodi u Shop;
  - pilula mijenja kategoriju (aktivna pilula pusti `ui_tap`);
  - Pip na bini daje potpis;
  - „Hold to compare" drži dok je prst dolje i pusti se pri skrivanju.
- Dodir je na puštanje (`HubPressable`), a `TouchScroller` mreže nije pauziran jer je unutar sheeta. Swipe huba je blokiran (`BLOCK_HUB_SWIPE_GROUP`).
- `wardrobe_touch_smoke` šalje pravi `InputEventScreenTouch`. Pokriva:
  - skrol koji ne oblači;
  - tap koji obuče;
  - pilulu i „Hold to compare";
  - Trail red;
  - zatvaranje povlačenjem i tapom na veo;
  - swipe huba.

### Link „+N more in the Shop"

- `shop_requested(slot, "")` → `main_menu._on_wardrobe_shop` zatvori Ormar, hub ide na Shop, a `show_cosmetic_slot` otvori Looks na toj kategoriji (filter nazad na All) i bljesne zaglavlje.
- Obrnuto, „Wardrobe" iz Looksa sada šalje kategoriju Looksa. `open_wardrobe_from_shop` čeka da polje stane (najviše ~2 s) umjesto fiksna 4 frejma.
- Ormar nema kartice nekupljenih stvari, pa link uvijek vodi na kategoriju, ne na karticu. Broj uključuje i zaključane sezonske ukrase; oni su u Shopu, s katancem (N-70).

### Mochi, `res://` + `FileAccess`, 1633 / 1920

- **Mochi:** u kodu Ormara i u smokeovima grane nema ničega. Jedini spomen je migracija starog savea (`companions.gd`, `test_game_state_save_migration`), i to je namjerno.
- **`FileAccess`:** nijedan novi poziv u kodu igre. Stari su na `user://` i na JSON-u bez `.import` (`cosmetics.json`, `trail_decor.json`, UiPip `data`).
- **1633 / 1920:** visina sheeta je `size.y - TOP_GAP` (iz stranice), a bina iz `stage_height(sheet_h, body_h)`. Brojevi se pojavljuju samo u komentarima i kao veličine domaćina u testovima (`test_wardrobe_layout` ide kroz 1633, 1840, 2113 i 2400).

### Spajanje

- `git merge-tree`: Garderoba na integraciju `5b3470a` je čista, a Garderoba sa U2 `4dc97b3` je isto čista.
- **Redoslijed:** Garderobu spojiti poslije U2 `4dc97b3` (ili prvo spojiti `4dc97b3` u Garderobu). Na vrhu `6cf438e` je U2 `a9e79f6`:
  - `shop_looks_v3_smoke` očekuje 21 karticu i 6 u Spotlightu, a sa Trail v2 ih je 27 i 8;
  - `looks_no_dead_tap_smoke` traži kartice izbačenih ukrasa;
  - nema N-70–N-72.

  U spoju sa `4dc97b3` Garderoba ne dira te fajlove, pa ulaze verzije iz U2.
- Nijedan simbol koji je Garderoba obrisala (`ItemCard`, `WardrobePressable`, `test_wardrobe_tabs`) ne koristi se u spojenom stablu. `MULTI_WEAR_SLOTS` (obrisan u U2) Garderoba ne koristi; ima svoj šav `WardrobeTrail`.
- `test_wardrobe_trail_toggle` radi s lažnim API-jem (`WardrobeTrail.api`). Pravi `set_trail_enabled` za sada pokriva samo `wardrobe_smoke` (korak 9). Kad sesija doda Trail prekidač i testove, provjeriti ih na novom vrhu.

Sljedeći slobodni ID: N-73.

## 2p. Krug 8: UZ (zvukovi, čišćenje), U0a `is_fully_open` i Trail API u Garderobi (2027-01-02)

> **Šta:** statički, bez Godota. Pregledano:
>
> - UZ `claude/redesign-uz` `d370cae..8798938`: `2834c13` zvukovi i katalog, `d6b16f3` obrisane capture skripte, `8798938` izvještaj;
> - U0a `claude/u2-looks-finish` `ea1dd5e..d9f4f74`: `9166e9f` `ShopSheet.is_fully_open()` i 6 smokeova;
> - Garderoba `claude/wardrobe-redesign` `6cf438e..57e9bbf`: `5de836b` (pravi Trail v2 API umjesto šava, ostatak iz kruga 7) i spoj integracije `d370cae`.
>
> Popravka bine Garderobe (`priority_load.gd`, `look_stage_pip.gd`) još nije na grani; dobiće svoj krug kad stigne hash.
>
> **Ishod:** novih nalaza nema. Jedan spoj ima konflikt (UZ × Garderoba, `ui_redesign_capture.gd`, modify/delete), a rješenje je jasno: fajl ostaje obrisan.

### UZ: zvukovi i katalog (`2834c13`)

- **Ništa ne puni obrisani zvuk:** `amb_shop_seasons` i `shop_seasons.ogg` se u `game/` i `scripts/` više ne pominju. Izuzetak je lažni JSON u `release-gate-test.ps1`, koji provjerava samo pravilo N-07 i nije iz kataloga.
  - Igra sekciju `"ambience"` nikad nije čitala (`AudioManager` nema ambijent), pa nestanak sekcije ništa ne ruši.
  - `.ogg` i `.import` su obrisani zajedno, pa nema osamljenog `.import`.
  - `export_presets.cfg` i `project.godot` ne pominju ambijent.
  - Kit dizajna (`design/ui-redesign/kit`) je van `game/` i ne ide u AAB.
- **4 zvuka bez `"pending"` se stvarno puštaju:**
  - `journal_page` (`journal_album.gd:244`, `:258`, `:613`);
  - `journal_season` (`collection_journal.gd:462`, `journal_album.gd:244`);
  - `collect_all` (`collection_journal.gd:508`);
  - `bloom_step` (`season_sheet.gd:869` → `Sfx.bloom_step`, tih za T1, ručni tap i Reduce motion).

  `audio_smoke` ih sada traži u kodu kao svaki drugi efekat, a u katalogu više nema nijednog `"pending"`. Kapija N-07 zato prolazi bez `-AllowPendingSounds`.
- **Budžet zvuka je konzistentan:** `audio_smoke` broji 7 927 / 8 192 KB na `d370cae` i na UZ-u. OGG ambijenta test nikad nije brojao, a iz AAB-a izlazi ~103 KB. Ostalih 60 efekata i 24 teme su netaknuti, a WAV-ovi su isti bajt po bajt.
- **Generatori:** `sfx_gen.py` je usklađen s katalogom. `ambience_gen.py` izbaci unos s `"off"` i praznu sekciju, a `--with-off` ga pravi s `"pending"`, pa ga kapija tada zaustavi.
- `FileAccess` i `res://`: nijedan novi poziv. Katalog je JSON bez `.import`.

### UZ: obrisane capture skripte (`d6b16f3`)

- U kodu igre, smokeovima, GUT-u, `smoke-all`, `release-check` i ostalim `.ps1` nema nijedne reference na `ui_redesign_capture.gd`, `premium_motif_capture.gd`, `boost_stage_arena_capture.gd` ni `ui-redesign-capture.ps1`. Pominju ih samo istorijski dokumenti.
  - `.uid` dva fajla su obrisani s njima; `ui_redesign_capture.gd` nije imao `.uid`.
  - `shop_look_card.gd` mijenja samo komentar.
- **Spoj s Garderobom:** Garderoba je u `ccbb1b0` promijenila `ui_redesign_capture.gd` (Trail u listi slotova), a UZ ga briše. `git merge-tree 8798938 57e9bbf` zato javlja **CONFLICT (modify/delete)**.
  - **Rješenje:** `git rm game/scripts/dev/ui_redesign_capture.gd`. Skripta snima stare ekrane prije redizajna i puca od U4; ništa je ne pokreće.
  - `garderoba.md:163` je tada spominje kao prilagođenu. To je istorija, bez posljedica.

### U0a: `ShopSheet.is_fully_open()` (`9166e9f`)

- **Ponašanje igre se ne mijenja:** nova funkcija vraća tačno isti izraz (`_open and not _closing and _tween == null and _slide == null and not _drag_on`) koji je `NOTIFICATION_RESIZED` već koristio. Jedini poziv u kodu igre je taj, sada kroz funkciju.
- **Stanje se postavi ispravno**, pa funkcija postane true kad panel stane:
  - `_on_open_done` očisti `_slide` i `_tween`;
  - `_reopen` se završi kroz `_on_open_done`;
  - snap-back poslije povlačenja postavi `_tween = null` u callbacku;
  - `_kill()` čisti oba.
- **Smokeovi:**
  - `_wait_fully_open` se zove tek kad je pop-up već otvoren (poslije provjere `is_open` ili čekanja bine), pa rani izlaz „nije otvoren" ne daje lažni pad;
  - `_wait_sheet(false)` i dalje traži `not is_open()`, pa izlaz ne prolazi dok se panel još otvara;
  - granica je 4 s (ranije 3 s).

### Garderoba: pravi Trail v2 API (`5de836b`)

- `WardrobeTrail` zove `GameState.set_trail_enabled`, `get_enabled_trail_ids`, `is_trail_enabled` i `trail_season_of` direktno. Sve četiri postoje u `game_state.gd:3959-3973`.
- `set_on` više ne provjerava vlasništvo sam. `Cosmetics.set_trail_enabled` (`cosmetics.gd:132`) odbija stvar koju igrač nema, stvar van slota Trail i prekidač koji je već u tom stanju (vraća `false`).
  - U tom slučaju `toggle_trail` izađe tiho: nema zvuka, poruke ni snimanja.
  - Inače snima „uskoro" i emituje `cosmetics_changed(["trail"])`, pa `trail_enabled_changed`.
- Drugi slušalac (`connect_changed`, `_on_trail_changed`) je uklonjen. `_emit_changed` uvijek šalje `cosmetics_changed` prvo, pa promjena iz drugog mjesta i dalje stiže, a ne osvježava se dvaput.
  - Vlastiti prekidač guši `_applying`, kao i prije.
  - Ni `WardrobeTrail.api`, `multi()` ni `connect_changed` se više nigdje ne koriste.
- **„+N more":** zaključani sezonski ukrasi se sada broje namjerno (Looks ih pokazuje s katancem, N-70), i to je u komentaru. Izbačeni ukrasi nisu u `items_in_slot`, pa provjera `retired` po stvari nije trebala.
- `test_wardrobe_trail_toggle` radi na pravom GameStateu (`game_state_test_base`). Vraća `owned`, `equipped` i `trail_on`, a `_save_soon_pending` gasi u `after_each`.
- Vrh `57e9bbf` sadrži integraciju `d370cae`, pa i U2 `4dc97b3`. Napomena iz § 2o o redoslijedu spajanja (stari smokeovi Looksa na vrhu Garderobe) je time riješena.

### Spajanje (`git merge-tree`, integracija `eb5b45b`)

| spoj | ishod |
|---|---|
| UZ `8798938` na `eb5b45b` | čisto |
| U0a `d9f4f74` na `eb5b45b` | čisto |
| Garderoba `57e9bbf` na `eb5b45b` | čisto |
| UZ × U0a | čisto |
| Garderoba × U0a | čisto |
| UZ × Garderoba | **konflikt** `game/scripts/dev/ui_redesign_capture.gd` (modify/delete) → obrisati |

Sljedeći slobodni ID: N-73.

## 2q. Krug 9: bina Garderobe (`PriorityLoad`), Collect N (#374) i meni filtera (#522) (2027-01-02)

> **Šta:** statički, bez Godota. Pregledano:
>
> - Garderoba `claude/wardrobe-redesign` `57e9bbf..12d4101`: `priority_load.gd` (novo), `look_stage_pip.gd`, `test_priority_load.gd`;
> - UZ `claude/redesign-uz` `8798938..043fc3e`: `meta_hub_controller.gd`, `collection_journal.gd`, `journal_collect_hold_smoke`;
> - U0a `claude/u2-looks-finish` `d9f4f74..46b8714`: `shop_page_looks.gd`, `looks_review_fixes_smoke`.
>
> **Ishod:** jedan nov nalaz, **N-73** (sitno): posao bine koji je druga bina već „pokupila" nikad ne javi da je gotov. Collect N i meni filtera su ispravni. Sva tri vrha se čisto spajaju na integraciju `e0909d4`.

### N-73 · `PriorityLoad`: tuđi `start()` sačeka posao koji vlasnik još drži, pa vlasnikova bina ostane prazna

- **Gdje:**
  - `game/scripts/visual/priority_load.gd:28-29` (`start` → `_reap_done`), `:50-58` (`is_done`) i `:81-87` (`_reap_done`);
  - `game/scripts/ui/shop/look_stage_pip.gd:379` (petlja čekanja) i `:155` (`prepare` izađe za isti `_prep_key`).
- **Šta se desi:** `_reap_done()` na svakom `start()` sačeka (`wait_for_task_completion`) **sve** gotove poslove iz `_running`, ne samo one čiji je vlasnik odustao. Posao je u tom trenutku možda gotov, a vlasnik ga još nije provjerio; on provjerava jednom po frejmu.
  - Vlasnik u sljedećem frejmu zove `is_done()`. Ta funkcija prvo pita `WorkerThreadPool.is_task_completed(_task)`, a tek onda `_running.has(_task)`.
  - Sačekan posao je za WorkerThreadPool nepoznat ID (dokumentacija: „only call this method between adding the task and awaiting its completion"). Godot zato ispiše „Invalid Task ID" i vrati `false`.
  - `is_done()` tako vraća `false` zauvijek. `_run_prep` se vrti u `while not art.is_done()` svaki frejm, s greškom u logu svaki frejm, dok se token ne promijeni.
- **Kad:** postoje dvije `LookStagePip` (pop-up Looksa i Ormar), a obje ne otkazuju pripremu pri zatvaranju (`park()` ne mijenja token). Primjer:
  1. tap na skin u Ormaru (posao W);
  2. „+N more in the Shop";
  3. pritisak na karticu u Looksu (`prepare` na pritisak, `shop_page_looks.gd:414` → novi `start` → `_reap_done`).
  - Ako je W završio u frejmu prije pritiska, a Ormar ga još nije provjerio, W je „pokupljen".
  - Isto važi obrnuto: pritisak na karticu u Looksu, pa „Wardrobe".
  - Prozor je jedan frejm, pa je rijetko, ali posljedica ostaje.
- **Posljedica:**
  - za taj skin bina ostaje prazna: nema pozadine ni Pipa, a `prepared` se nikad ne emituje;
  - svako sljedeće otvaranje istog skina ne pomaže, jer `prepare(key)` izađe (`key == _prep_key`). Pomaže tek drugi skin na istoj bini;
  - „Invalid Task ID" ide u log (logcat na telefonu) svaki frejm, i dok je sheet skriven.
- **Prijedlog:**
  - u `is_done()` prvo provjeriti `_running.has(_task)`. Ako ga nema, posao je već sačekan i rezultati su u `_out` (`_outs.erase` ne dira `_out` posla), pa treba postaviti `_task = -1` i vratiti `true`. Tek ako je u `_running`, pitati `is_task_completed` i zvati `_join`;
  - test u `test_priority_load`: dva posla koja se drže. Prazan `start()` u petlji dok `running_count()` nije 0, pa `job.is_done()` mora biti `true` i `take(SKY)` mora biti `Texture2D`.

### Garderoba `12d4101`: ostali fokus

- **Thread-safety:**
  - posao piše samo u svoj `out` (isti Dictionary kao `_out` posla), a glavni thread ga čita tek kad je posao gotov i sačekan;
  - `_running` i `_outs` mijenja samo glavni thread (`start`, `is_done`, `_drain`);
  - lambda ne hvata sam `PriorityLoad` (RefCounted), pa se ne oslobađa iz threada;
  - slike bine (`stages/<skin>/…`) ne traži niko drugi kroz BackgroundLoad: kartice Looksa traže `cards/<skin>/…`. Posao visokog prioriteta zato ne čeka posao niskog prioriteta za istu putanju;
  - `_pack_layer` provjeri token poslije svakog `await`, pa prekinuta priprema ne zove `_take` na tuđem `_art` (i sinhroni `load()` u fallbacku).
- **Curenje teksture:**
  - završena priprema pusti `_art`, pa dijelovi odu poslije pakovanja;
  - otkazana priprema (novi skin ili izlazak iz stabla) ostaje u `_outs` do sljedećeg `start()` ili izlaza iz igre. To je namjerno, zbog #518 („Parameter t is null"). Ograničeno je: za stage Froste oko 2,4 Mpx VRAM-komprimirano (~2,4 MB) plus male dijelove po skinu.
  - Ako igrač iz Ormara odmah krene u run, taj komad ostaje u memoriji tokom runa. Nije nalaz, ali je vrijedno znati za LowRamMode: prijedlog je `_reap_done()` i pri `LowRamMode` ulasku u run.
- **Zatvaranje prije kraja:** `park()` pripremu ne prekida. Skriven sheet je završi, pa je sljedeće otvaranje odmah spremno. Izlazak iz stabla (run) je prekida tokenom.
- **Dva brza otvaranja:** isti skin → `prepare` izađe i čeka postojeću pripremu; drugi skin → novi token, pa stari posao ostane samo u `_outs`. Sve je ispravno osim ukrštanja dvije bine (N-73).
- **Prewarm runa:**
  - posao bine je jedan zadatak visokog prioriteta (~0,2–0,4 s). Ne prekida zadatke niskog prioriteta koji već rade, pa run i loot scena i dalje idu na svom threadu;
  - run ne čeka posao bine (niko ga ne čeka pri promjeni scene);
  - kašnjenje je moguće samo kad brzi tapovi po skinovima napune sve threadove poslovima visokog prioriteta, i to najviše za njihovo trajanje. To je prihvatljivo.
- `RenderingServer.force_sync()` se zove samo s glavnog threada (`_join`). Sa sigurnim modelom threadova isprazni red komandi, tj. isti posao koji bi crtanje ionako uradilo u tom frejmu.

### UZ `043fc3e`: Journal „Collect N" (#374)

- `show_harvest_series` odmah na tap stavi cijeli zbir u zrak (`_harvest_air["coin"]`). Brojač zato pokazuje `wallet − zrak`, tj. stanje prije claima.
  - Svaki cvijet leti sa svojim iznosom, a kad sleti zadnji komad tog rasipanja, skine se tačno njegov iznos (`_on_harvest_piece`, `last`).
  - Zbir iznosa je jednak zbiru dodanom u zrak, pa je kraj tačno na novčaniku, a nikad ispod stanja prije claima ni iznad novčanika.
- **Bez gubitka iznosa:**
  - `ScatterBurst.play` uvijek javi `piece_arrived(…, last=true)`, i kad je budžet `MAX_LIVE` pun (n ≤ 0). Reduce motion daje jedan komad;
  - cvijet s 0 coina ne smeta (leti 1 komad, skida 0);
  - `total <= 0` ili prazna lista → ništa ne ide u zrak.
- **Journal zatvoren usred leta:** razmak vode tajmeri stabla (`create_timer`) vezani za metodu huba (`_harvest_shot.bind`), a `ScatterBurst` je dijete huba. Zatvaranje Journala ne prekida niz, pa se zrak isprazni.
  - Ako bi hub bio oslobođen, veza tajmera nestaje s njim, a s njom i stanje.
- Claim je sinhron (`claim_journal_t3_batch` → `_fly_collect`, bez `await`), pa ni jedan frejm ne pokaže pun novčanik prije zraka.
- `journal_collect_hold_smoke` koristi `CampSmokeUtil.backup_save` / `restore_save`.

### U0a `46b8714`: meni filtera (#522)

- Meni filtera nema svoj `z_index` (ranije +1, tj. 20 = traka tabova). Crta se na z 19 `_rail_host`-a, iznad trake kategorija jer je dodan poslije nje, a ispod trake tabova (20) i pop-upa (21). Pokazuje ga `looks_review_fixes_smoke`.
- GUI ulaz u Godotu 4 ne ide po `z_index`, pa se redoslijed pogađanja ne mijenja.

### Spajanje (`git merge-tree`)

- Na integraciju `e0909d4`: Garderoba `12d4101`, UZ `043fc3e` i U0a `46b8714` su čisti.
- Međusobno je čisto, osim poznatog `ui_redesign_capture.gd` (Garderoba × UZ, modify/delete, § 2p). Integracija ga je već riješila brisanjem: na `e0909d4` fajla nema.

Sljedeći slobodni ID: N-74.

## 2r. Faza 2: cijela integracija `bd2049a..e0909d4` (2027-01-02)

> **Šta:** statički, bez Godota. Obuhvaćeno je sve što je ušlo u `claude/next-build-integration-wip` od `bd2049a` do `e0909d4`:
>
> - U3a i U0b popravke;
> - `fix-review-small` (N-46, N-47, N-48);
> - `run-tap-default`;
> - `remove-mochi`;
> - U2 Looks (`78a7434`, `ea1dd5e` s Trail v2, `d9f4f74`);
> - UZ `8798938`;
> - Garderoba `57e9bbf`.
>
> Fokus su interakcije između grana: redoslijed migracija savea, `RealSaveGuard` na svim pisačima i stanje koje dijele Shop, Looks i Garderoba. Dopune na čekanju (Garderoba `12d4101`, UZ `043fc3e`, U0a `46b8714`) su u § 2q.
>
> **Ishod:** jedan nov nalaz, **N-74** (sitno · izgled): statički keš atlasa bine dijele bina Looksa i bina Ormara, a svaka pamti „spremno" samo za sebe. Druga bina izbaci atlas, pa se skin pokaže bez animiranih dijelova. Uz to ide jedna napomena o dev alatu. Migracije i `RealSaveGuard` su ispravni.

### N-74 · bina Looksa i bina Ormara izbacuju jedna drugoj atlas dijelova, a `_ready_key` ostaje

- **Gdje:** `game/scripts/ui/shop/look_stage_pip.gd`:
  - `:50-51`: `static var _atlas_cache`, `_cache_order`;
  - `:153`: `prepare` izađe kad je `key == _ready_key`;
  - `:325-341`: `park` → `release_cache_except([skin_key])`, a uz LowRamMode `[]`;
  - `:385-393`: LRU od 2 skina, uz LowRamMode samo zadnji;
  - `:514`: `_apply_ready` čita `_atlas_cache.get(key, {})`.

  Pozivi `park()`: `wardrobe_sheet.gd:131` i `look_sheet.gd:223`.
- **Šta se desi:** keš atlasa dijelova (nebo, pozadina, fx: oblaci, latice, pahulje) je statički, pa ga dijele sve `LookStagePip`. `_ready_key` je po instanci i nikad se ne poništi kad keš izbaci taj skin.
  - Od Garderobe (`afaa16b`) postoje dvije bine: pop-up Looksa i Ormar.
  - `park()` jedne bine pri zatvaranju zadrži samo svoj skin, a LRU od 2 izbaci najstariji, bez obzira čiji je.
  - Druga bina i dalje misli da je skin spreman: `prepare` izađe, a `show_skin` odmah zove `_apply_ready` s praznim kešom. `_setup_pm` tada sakrije sve `PartMotion` (`pm.visible = false`).
  - Isto se desi i na `NOTIFICATION_RESIZED` (`_layout`, `:590-603` → `_apply_ready`) dok se skin već vidi.
- **Tok (čest):**
  1. Looks → pop-up skina X (Frost) → zatvori;
  2. „Wardrobe" → Ormar pokaže nošeni skin W → zatvori (`park` zadrži W, pa X ispadne);
  3. Shop › Looks → ponovo pop-up X.
  - Bina X ima pozadinu i Pipa, ali nema pahulja ni oblaka, sve dok ta bina ne pripremi drugi skin.
  - Obrnuto važi isto: dva skina u Looksu izbace W, pa Ormar pokaže W bez dijelova.
- **Uz LowRamMode i bez Ormara** (postojeće od U2 `8e1e2b7`): `park()` izbaci sve, pa i svoj `_ready_key`. Ponovno otvaranje istog skina u Looksu je već bez dijelova.
- **Posljedica:** samo izgled. Bina je bez animiranih dijelova; slike, Pip, kupovina i oblačenje rade. Nijedan smoke ne otvara isti skin ponovo poslije druge bine ili uz LowRamMode (`look_sheet_smoke` i `shop_looks_v3_smoke` gledaju samo veličinu keša).
- **Prijedlog:**
  - u `prepare()` tretirati skin kao spreman samo ako je i u kešu: kad je `key == _ready_key`, a `_atlas_cache` ga nema, postaviti `_ready_key = ""` i pokrenuti pripremu (`need_parts` je tada true). Isto u `_layout`: ne zvati `_apply_ready` za skin bez keša (ili tada pozvati `prepare`);
  - alternativa: `release_cache_except` i LRU čuvaju `_ready_key` svih bina u stablu (grupa), kao `UiPip.release_unused_atlases`;
  - smoke: pop-up X → Ormar (drugi skin) → pop-up X, pa `part_count() > 0`. Isto uz prisilni LowRamMode.

### Migracije savea: redoslijed i međusobni uticaj

- **Redoslijed u `_apply_save_dict`** (`game_state.gd:1184-1271`):
  1. `cosmetics.apply_from_save`: stari opremljeni Trail postaje jedini uključeni;
  2. `boosters.apply_from_save`;
  3. `companions.apply_from_save` (**Mochi** → Pip, samo u memoriji: nepoznat id se učita kao Pip, a `mochi_unlock_seen` se ne čita, pa ga sljedeće snimanje izbaci);
  4. `_load_day_clock` (N-46), pa ostale popravke u memoriji;
  5. `boosters.migrate_legacy_inventory()` → `save_player_save()`;
  6. `cosmetics.retire_removed()` (**Trail povrat**) → `save_player_save()`.

  Dakle Mochi → boosteri → Trail povrat, ne Mochi → Trail → boosteri.
- **Redoslijed ovdje ne mijenja ishod:**
  - tri migracije diraju različito stanje (pratilac, inventar boostera, kozmetika plus coini povrata);
  - Mochi nema kupovina ni stvari u `cosmetics.json`, pa nema šta da se vrati (Pillar 2 je u redu);
  - povrat je idempotentan preko `refunds[iid]`, a stvar izlazi iz `owned`;
  - ako igra padne između dva snimanja, prvo (boosteri) je na disku, a povrat se uradi pri sljedećem učitavanju, tačno jednom.
- **Dva snimanja u učitavanju i rezerva (#486):** na putu `.tmp` / `.bak` `saved_on_load` vidi bilo koje od njih, pa se tekst rezerve ne piše preko (krug 5).
  - Save iz novije verzije: `_note_save_origin` postavi `save_from_newer` **prije** `_apply_save_dict`, pa `_build_save_text` vrati "" i oba snimanja u učitavanju ne pišu ništa.
  - Nečitljiv save (`_save_unreadable`) isto blokira.
- N-46 (`_unfreeze_game_day`, `_reuse_day`) snima samo „uskoro", ne u učitavanju.

### `RealSaveGuard` na pisačima

- Na `e0909d4` u kodu igre (bez `scripts/dev`) postoji 10 mjesta koja pišu u `user://`, i svako prvo pita `RealSaveGuard.writes_blocked()`:
  - `GameState._write_save_atomic` (save, `.tmp`, `.bak`, rename);
  - `_wipe_save_for_reset`;
  - `_quarantine_unreadable_saves`;
  - `UiSettings.save_settings`;
  - `Analytics._save_state`;
  - `SessionMarker.write`;
  - `InAppReview._save_state`;
  - `RunTelemetry` (`balance_log.csv`);
  - `GameStateDebug.set_test_bag_enabled`;
  - `AdManager.set_debug_eea` (uz `OS.is_debug_build`).

  `tutorial_flags.json` se samo čita.
- Grane poslije N-47 (U2, Trail v2, Garderoba, UZ, Mochi) ne dodaju nijedan nov pisač.
  - Dopune na čekanju također ne. `46b8714` u diffu prema `e0909d4` pokazuje `ui_settings.gd` bez čuvara samo zato što je na starijoj bazi; u spoju (`merge-tree`) čuvar ostaje.
- `_refuse_dev_run_on_real_save` ugasi dev skriptu na pravom folderu poslije prvog frejma (izlaz 3), a svi pisači do tada šute.

### Stanje koje dijele Shop, Looks i Garderoba

- **Kozmetika:** Looks (`_apply`, prekidač Traila, kupovina) i Ormar (`pick`, `toggle_trail`) idu kroz iste metode GameStatea (`apply_wardrobe`, `set_trail_enabled`). Obje strane šalju Trail kao zadnji uključeni, pa oblačenje drugog slota ne gasi ukrase.
  - Signali su `cosmetics_changed`, pa `trail_enabled_changed`.
  - Skriven Shop u hubu se ne osvježava dok nije trenutna stranica (`_current`), ali ga ulaz osvježi.
  - Skriven, zagrijan Ormar ne sluša promjene dok je zatvoren, ali pri otvaranju poredi potpis mreže i gradi je ponovo.
- **NEW oznake:** `looks_seen` i `wardrobe_seen` su odvojeni brojači (Looks pri posjeti, Ormar pri zatvaranju). Oba se porede s `new_since` iz kataloga, ne s kupovinom, i ove grane ih ne mijenjaju.
- **Sheetovi:** Looks pop-up, Boosters sheet i Ormar su `ShopSheet` (isti `OPEN_GROUP` i `BLOCK_HUB_SWIPE_GROUP`).
  - Odlazak sa stranice tiho zatvori Looks pop-up (N-64) i Ormar (`_close_wardrobe_quietly`), pa dva nikad nisu otvorena odjednom.
  - BackNav čeka dok je bilo koja grupa prisutna.
- **Bina:** dvije `LookStagePip` dijele statički keš dijelova (N-74). Posao učitavanja iz dopune `12d4101` ima isti obrazac ukrštanja (N-73).
- **Obrisano i dalje pozivano:**
  - u kodu igre, testovima i scenama nema reference na obrisane fajlove (14, bez `.import` / `.uid`) ni na njihove klase (`ItemCard`, `ShopCosmeticCard`, `ShopPremiumLookCard`, `WardrobePressable`, `MochiDraw`);
  - nema ni poziva Mochi funkcija (`try_set_active_companion`, `poll_mochi_unlock_toast`, `format_mochi_unlock_hint`, `get_camp_progress_level`).

### Napomena (dev alat, bez ID-a)

- `game/scripts/dev/fps_spike_probe.gd:289` i `:294` zovu `ward.call("_visible_slot_ids")` i `ward.call("_rebuild_tabs")`, a Garderoba (`afaa16b`) ih je obrisala. Dio probe „WARD_TAB" pada s „Nonexistent function".
  - Probe nije u `smoke-all` ni u kapiji, pa igra i testovi nisu pogođeni.
  - Prijedlog: petlja preko `_category_ids()` i `select_slot()` novog Ormara, ili izbaciti taj dio. Garderoba kaže da je probe prilagođen, ali ovaj dio nije.

### Spajanje dopuna

- `git merge-tree` na `e0909d4` je čist za `12d4101`, `043fc3e` i `46b8714` (§ 2q).
- Poslije njih na integraciji pokrenuti:
  - `test_priority_load`;
  - `journal_collect_hold_smoke`;
  - `looks_review_fixes_smoke`;
  - ciljani krug Looks + Ormar.

  Idealno dodati i smoke za N-74 (pop-up X → Ormar → pop-up X) i test za N-73.

Sljedeći slobodni ID: N-75.

## 2s. Krug 10: Garderoba `12d4101..9109b96`, PriorityLoad bez `force_sync`, N-73 i N-74 (2027-01-02)

> **Šta:** statički, bez Godota. Pregledani commiti:
>
> - `8354726`: jedan posao odjednom (mutex), headless kroz BackgroundLoad, bez `force_sync`;
> - `b2a643c`: N-73 i N-74;
> - `47550ae` i `9109b96`: dokumentacija.
>
> Uz to je pročitan izvorni kod Godota `4.7-stable` za put teksture iz niti. Integracija je `9109b96` već spojila (`292922b`).
>
> **Ishod:** N-73 i N-74 su zatvoreni, i za RESIZED i za LowRamMode. Tekstura iz posla je na GL Compatibility sigurna i bez `force_sync` (izvor Godota, niže). Dva nova sitna nalaza:
>
> - **N-75:** otkazane pripreme bine se ne prekidaju, a uz mutex čekaju u nizu i drže niti poola;
> - **N-76:** pod LowRamMode `park()` stvarno ne oslobađa ništa, a `b2a643c` zato pri svakom ponovnom otvaranju istog skina gradi atlas iznova.
>
> Ništa ne blokira kapiju.

### 1. Zatvara li `b2a643c` N-73 i N-74

- **N-73 je zatvoren.**
  - `is_done()` (`priority_load.gd:65-77`) prvo gleda `_running`. Posao koji je drugi `start()` (ili `release_finished()`) već sačekao vraća „gotovo", a rezultati su u `_out`.
  - Pool se pita samo za ID koji je još u `_running`. `_reap_done`, `_drain` i `is_done` svi idu kroz `_running`, pa se svaki ID čeka tačno jednom.
  - Glavni thread čita `_out` tek poslije `wait_for_task_completion`, pa vidi sve što je nit upisala.
  - Test `test_a_job_joined_by_another_start_is_still_done` pada na starom kodu.
- **N-74 je zatvoren.**
  - Bina drži `_ready_cache`, isti Dictionary kao u statičkom kešu. `prepare` (`:158-170`) izađe za spreman skin samo kad ga bina drži, a `_apply_ready` za `_ready_key` čita `_ready_cache`. Izbacivanje iz statičkog keša (`park` druge bine, LRU) je više ne dira.
  - **RESIZED:** `_layout` zove `_apply_ready` samo kad `_ready_cache` postoji, a `_apply_ready` čita baš njega, pa dijelovi ostaju. Test provjerava promjenu veličine poslije zatvaranja druge bine.
  - **LowRamMode:** `park()` isprazni `_ready_cache`. `prepare` istog skina zatim poništi `_ready_key` i sprema ga iznova, a `show_skin` čeka novo „spremno". `is_prepared()` to prati.
  - **Rubni slučajevi:**
    - `park()` pod LowRam dok priprema još radi: priprema ne staje (`park` ne mijenja token). Na kraju opet postavi `_ready_cache`, pa statički keš drži taj skin i dok je pop-up zatvoren (≤0,33 MB, isti obrazac kao prije);
    - kad je `need_parts = false`, priprema uzme `have` na početku, pa joj ni LRU druge bine tokom čekanja ne smeta;
    - skin bez dijelova ima `cache` s tri ključa (`parts: []`), pa se ne računa kao prazan.
  - Pokrivaju ga GUT `test_look_stage_shared_cache` i smoke `looks_wardrobe_stage_parts_smoke` (headless, i 3 puta u prozoru).
- Napomena iz § 2r (`fps_spike_probe` zove obrisane metode Ormara) je riješena u ovoj grani: sada koristi `_category_ids()` i `select_slot()`.

### 2. Tekstura iz niti bez `force_sync` (GL Compatibility)

Provjereno u izvornom kodu Godota `4.7-stable`:

- **Nastanak teksture:** `CompressedTexture2D` iz posla zove `RenderingServer.texture_2d_create` na niti posla.
  - Makro `FUNCRIDTEX1` (`servers/rendering/rendering_server_default.h`) tu odmah dodijeli RID (`texture_allocate`), a `texture_2d_initialize` stavi u red komandi.
  - Razlog: GLES3 `can_create_resources_async()` vraća `false` (`drivers/gles3/rasterizer_gles3.h`).
  - Spremište tekstura GLES3 je za to pravljeno: `mutable RID_Owner<Texture, true> texture_owner` je thread-safe, a komentar u kodu kaže da se teksture prave iz niti.
- **Prva upotreba:** svaki poziv RenderingServera s glavnog threada prvo izvrši komande na čekanju (`command_queue.flush_if_pending()` u makroima `FUNC*`, `servers/server_wrap_mt_common.h`). U načinu renderovanja „Safe" glavni thread je server thread.
  - `texture_2d_get`, koji stoji iza `get_image()` u `_pack_layer`, je `FUNC1RC`. Dodavanje teksture na canvas ide istim putem.
  - Tekstura zato ne može stići do crtanja neinicijalizovana: na canvas dolazi samo kroz poziv s glavnog threada, koji prvo izvrši njenu inicijalizaciju.
  - Nema crne ni nevidljive teksture u prvom frejmu. `draw()` u tom načinu sam ne prazni red, ali i ne mora.
- **`force_sync`:** `RenderingServer.force_sync()` (`sync()` → `flush_all()`) je samo ranije radio isto. Izbacivanje je ispravno i skida jednu blokadu glavnog threada.
- **Šta posao pravi:** u poslu nema `ImageTexture.create_from_image`, nego samo `ResourceLoader.load`. Atlas dijelova (`PartMotion.pack_atlas`) pravi glavni thread.
- **Nije novi put:** svaki `load_threaded_request` (BackgroundLoad, Shop, atlasi) na telefonu već pravi teksture u niti. `ResourceLoader` u niti ne sinhronizuje RenderingServer (prazni samo svoj red poruka). PriorityLoad se razlikuje samo po prioritetu.
- **„t is null" je samo headless**, sada potvrđeno i iz izvora:
  - dummy renderer ima `RID_PtrOwner<DummyTexture>` bez argumenta za thread-safe (podrazumijevano `false`);
  - njegov `texture_allocate` pravi RID na niti posla.

  Katalog #518 i `garderoba.md` („nije potvrđeno iz izvornog koda") to sada mogu navesti.

### 3. Headless i pravi renderer: šta testovi ne vrte

- **`test_priority_load`** (7 testova, `use_threads = true`) pokriva ugovor loadera: rezultate, keš iste putanje, napušten posao, dva posla, N-73 i headless put. Za sam loader je dovoljan.
  - Ti testovi vrte nit na dummy rendereru, koji nije thread-safe (vidi gore).
  - Rizik je mali, jer radi jedan posao, a glavni thread samo čeka frejmove. Ipak, ako se „t is null" ikad pojavi u GUT-u kapije, odavde je.
- **Put s niti koji ne vrti nijedan automatski test** (GUT, `smoke-all`, kapija):
  - bina s teksturama iz niti: `_run_prep` → `_take` → `_pack_layer` (`get_image()` na teksturi iz niti). Vrti se samo u prozoru: 3 smokea po 3 puta, ručno;
  - `release_finished()` iz `park` ili EXIT_TREE dok posao još radi, i `_drain` na izlazu dok poslovi čekaju na mutexu;
  - N-75 (niz otkazanih poslova): headless ga ne može vidjeti, jer ide kroz BackgroundLoad.
- **Samo na telefonu:** GLES `texture_2d_get` pravi sliku čitanjem iz framebuffera, a desktop GL koristi `glGetTexImage`. Zato `get_image()` dijelova u `_pack_layer` na PC-u ne ide istim putem kao na telefonu. To postoji od U2, ne od ove grane, ali pokriva ga samo telefon.
- **Prijedlog:**
  - tri smokea bine u prozoru upisati u kontrolnu listu builda, kao matricu;
  - u testu vlasnika na telefonu: pop-up skina s dijelovima (Frost, pahulje), pa Ormar, pa isti pop-up, pa brzo listanje ‹ ›.

### 4. VRAM

- **Po skinu** (mjereno iz PNG-ova na `9109b96`):
  - slike bine (VRAM-kompresija, najviše ~1 B/px na ETC2 ili ASTC): Frost 568×552 + 1132×740 + 1136×1104 ≈ 2,3 MB; ostali 0,9–2,1 MB;
  - atlas dijelova (RGBA8): 0,01–0,33 MB za 5–18 dijelova (Sky 0,33, Classic 0,23, Knight 0,20).
- **Ko šta drži:**
  - svaka bina drži `_sky/_back/_front` prikazanog skina, četiri `PartMotion` (njihov `texture` je atlas) i `_ready_cache`. `_ready_cache` je isti objekat koji `PartMotion` već drži, pa `b2a643c` ne dodaje VRAM;
  - statički keš drži ≤2 atlasa (LowRam ≤1, a poslije `park` 0);
  - PriorityLoad drži `_out` pripreme u toku (slike bine i izvorne slike dijelova) i `out` svakog napuštenog posla dok se ne sačeka.
- **Obje bine žive cijelu sesiju huba:** LookSheet se gradi jednom (`shop_page_looks.gd:218`), a Ormar je zagrijan. Poslije prvog otvaranja svaka drži svoj skin i kad je zatvorena.
- **Najviše odjednom** (hub, obje bine korištene): 2 × ~2,6 MB za bine + ≤2 × 0,33 MB za keš + ~2,6 MB za pripremu u toku + napušteni poslovi (N-75). To je tipično ~8 MB, a više kod brzog listanja. Pod LowRam je isto, jer `park` ne oslobađa (N-76).
- **Curenje:** trajnog nema. Kad bina izađe iz stabla, `_art = null` i `release_finished()`, a `PartMotion` i slike odu s čvorom.
  - Ali `release_finished()` sačeka samo gotove poslove. Posao koji još radi pri izlasku (Ormar ili pop-up otvoren, pa Play) drži rezultate (~2,6 MB) do sljedećeg `start()` ili `park()`, dakle kroz cijeli run.
  - UiPip za isti slučaj ima `_reap_abandoned` na `process_frame` (`ui_pip.gd:483`). Isto bi riješilo i ovo (dio prijedloga za N-75).

### N-75 · otkazane pripreme bine se ne prekidaju: uz mutex idu u nizu i drže niti poola

- **Gdje:**
  - `visual/priority_load.gd:26, 52-57`;
  - `ui/shop/look_stage_pip.gd:395-396`;
  - pozivi: `look_sheet.gd:147` (‹ ›), `:165` (pritisak kartice), `wardrobe_sheet.gd:650` (tap u Ormaru).
- **Šta se desi:**
  - Svaka nova priprema (drugi skin) pokrene novi posao, a stari se ne otkazuje. `_art` se samo prepiše, a stari posao učita sve svoje putanje do kraja.
  - Od `8354726` poslovi dijele `_lock`. Prvi učitava, a ostali **blokiraju nit poola** u `lock.lock()`, pa ta nit ne radi ništa drugo. Mutex nije FIFO.
  - Posao za skin na kojem je igrač stao čeka sve ranije poslove ili dio njih. Na `12d4101` su išli paralelno.
- **Tok:** pop-up Looksa, pa brzo › › › (ili nekoliko tapova u Ormaru), što napravi 3–4 posla.
  - Na 4 jezgre pool ima 4 niti. Prewarm run scene drži 1 nit niskog prioriteta, pa 3 posla popune pool.
- **Posljedice** (telefon; headless ide kroz BackgroundLoad, pa ovo nijedan test ne vidi):
  - bina zadnjeg skina kasni za zbir učitavanja napuštenih skinova. Na PC-u je bina spremna za 0,23–0,42 s, a dio toga je učitavanje;
  - posao atlasa Pipa („pip atlas", visok prioritet, `ui_pip.gd:514`) čeka slobodnu nit iza njih. Poslije 1,2 s (`ATLAS_WAIT_MSEC`, `ui_pip.gd:430`) `UiPip.atlas_ready` rasterizuje atlas na glavnom threadu, što je zastoj frejma. `atlas_for` ga čeka sinhrono;
  - async snimanje (`player save`, nizak prioritet) i prewarm čekaju, a `_join_save_task` na glavnom threadu čeka s njima;
  - svaki napušteni posao nepotrebno učitava i drži ~2,6 MB dok se ne sačeka.
  - Nije izmjereno na telefonu; mehanizam je pročitan iz koda.
- **Prijedlog:**
  - umjesto mutexa red na glavnom threadu: `start()` stavi posao u statički red, a poolu ga preda tek kad prethodni završi (kao `UiPip._job_queue` / `_pump_jobs`). Tako nijedna nit ne čeka;
  - `cancel()` na poslu, koji bina zove kad kreće druga priprema (novi token) i na EXIT_TREE. Otkazan posao se izbaci iz reda, a onaj u toku preskoči preostale putanje (zastavica koju lambda provjeri prije svake);
  - dok ima poslova u `_running`, svaki frejm sačekati gotove (`process_frame`, kao `UiPip._reap_abandoned`). Tako rezultati ne ostaju poslije izlaska bine sve do sljedećeg `start()`;
  - test s uključenim nitima: tri `start()` zaredom, prva dva otkazana. Treći mora biti gotov, prva dva „gotova" bez rezultata, a u poolu najviše jedan posao.

### N-76 · pod LowRamMode `park()` ne oslobađa ništa, a ponovno otvaranje istog skina gradi atlas iznova

- **Gdje:**
  - `ui/shop/look_stage_pip.gd`: `:338-353` (`park`), `:346` (`_ready_cache = {}`), `:158-170` (`prepare`), `:439-441` (`_sky/_back/_front`), `:581-622` (`_setup_pm` sakrije dio, ali `texture` ostaje);
  - `visual/part_motion.gd:73-74` (`texture = atlas`).
- **Šta se desi:**
  - Pod LowRam `park()` pusti `_ready_cache` i statički keš, ali atlas i dalje drže četiri `PartMotion` (`texture`), a slike bine (0,9–2,3 MB) drže `_sky/_back/_front`. Obje bine žive cijelu sesiju huba, pa se VRAM ne oslobađa. Tako je od U2 `8e1e2b7`.
  - Od `b2a643c` prazan `_ready_cache` znači „spremi iznova". Svako ponovno otvaranje istog skina zato:
    - ponovo učita slike i dijelove;
    - za svaki dio pozove `get_image()` (na GLES to je čitanje iz framebuffera);
    - spakuje atlas, dok stari još drži `PartMotion`, pa su na kratko dva.

    Bina je zato sporija baš na slabijim telefonima.
- **Posljedica:** sitno. Ušteda je nula, a posla na LowRam telefonu je više. Vizuelno je ispravno, jer je N-74 riješen.
- **Prijedlog** (jedno od dva):
  - (a) `park()` pod LowRam stvarno pusti sve: `_sky`, `_back` i `_front` na `null`, `PartMotion` bez teksture (`texture = null`, skriven) i `_ready_key = ""`. Tada je ponovna priprema opravdana, a bina je prazna dok se ne pripremi, kao za novi skin;
  - (b) pod LowRam ne prazniti `_ready_cache`. Memorija je ista, a ponovne pripreme nema.
  - Preporuka je (a), jer je to namjera LowRamModea. Test: poslije `park()` pod LowRam bina ne drži ni slike ni atlas, a ponovno otvaranje ima sve dijelove (drugi dio postojeći test već provjerava).

### Spajanje

- `9109b96` je već u integraciji (`292922b`), a `merge-tree` je čist.

Sljedeći slobodni ID: N-77.

## 2t. Krug 11: Garderoba `claude/wardrobe-n75-n76` `9109b96..f8afef8`, N-75 i N-76 (2027-01-02, build 1.1.1)

> **Šta:** statički, bez Godota. Pregledan je jedan commit, `f8afef8`:
>
> - N-75: red poslova na glavnom threadu umjesto mutexa, `cancel()` i pumpa svaki frejm;
> - N-76: pod LowRamMode skrivena bina pušta sve;
> - povratak ‹ na spreman skin;
> - headless učitava odmah, na glavnom threadu.
>
> **Ishod:** N-75 i N-76 su zatvoreni. Otkazivanje je sigurno, a pumpa radi samo dok posao postoji. Headless promjena ne dira telefon ni prozor. Atlas Pipa više ne čeka nit.
>
> Jedan nov sitan nalaz, **N-77**: popravka povratka ‹ na spreman skin pokriva samo rani prozor. U zadnja ~3 frejma pripreme susjeda bina ostane sa slikama i Pipom susjeda. Uz to ide napomena o brojevima u katalogu. Spoj na integraciju (`cfc5dfb`) je čist.

### 1. Otkazivanje (`priority_load.gd:83-89`, pumpa `:92-118`)

- **Posao u redu:** `cancel()` ga izbaci iz `_queue`, a pumpa dodatno preskače svaki posao koji nije `QUEUED`. Takav posao nikad ne dobije nit.
- **Posao koji već radi u niti:**
  - `cancel()` postavi `CANCELLED` i zamijeni `_out` novim praznim rječnikom;
  - nit i dalje piše u stari rječnik, koji drži samo lambda u poolu. Glavni thread ga nikad ne čita, pa nema utrke;
  - kad pumpa sačeka posao, pool pusti lambdu i s njom rezultate. Stanje ostaje `CANCELLED` (pumpa u `DONE` prebacuje samo `RUNNING`), a `take()` za otkazan posao vraća `null`;
  - rezultat koji stigne poslije `cancel` zato ne dođe do bine.
- **Dva brza `prepare`:**
  - prvi posao radi, a `_stop_prep()` ga otkaže;
  - drugi čeka u redu dok prvi ne završi svoje putanje, jer posao koji radi se ne prekida;
  - treći `prepare` izbaci drugi iz reda.

  Tako zadnji skin čeka najviše jedan započet posao.
- **ID posla:** svaki se čeka tačno jednom (`_active_task` se vrati na −1 odmah poslije `wait_for_task_completion`), pa „Invalid Task ID" (N-73) više nije moguć. Rezultati se čitaju tek u stanju `DONE`, tj. poslije čekanja.
- **Bina:** svaka nova priprema i EXIT_TREE zovu `_stop_prep()`. Stara priprema provjeri token poslije svakog stvarnog čekanja frejma, pa ne može uzeti sliku iz posla nove pripreme. Nema više poziva obrisanog `release_finished()`.
- **Moguće poboljšanje (nije nalaz):** zastavica koju lambda pogleda prije svake putanje bi prekinula i posao koji radi. Zadnji skin ne bi čekao ni ostatak prvog posla (~17 slika).

### 2. Pumpa svaki frejm

- `_hook(true)` se zove samo kad postoji `_active_task`. Na kraju svakog `_pump()` je `_hook(_active_task >= 0)`, a `_drain` gasi pumpu. Bez posla pumpa ne ostaje spojena.
- Isključivanje tokom emitovanja `process_frame` je dozvoljeno; UiPip `_reap_abandoned` radi isto.
- Dok posao radi, pumpa košta jedan `is_task_completed` po frejmu.
- **Nema vremenskog ograničenja:** posao koji nikad ne završi bi zadržao red i pumpu zauvijek. To je isti rizik kao ranije kroz `BackgroundLoad`, a UiPip ima rezervu od 1,2 s samo za SVG raster (ThorVG). Slike bine su `.ctex`, pa ovo nije nalaz. Vrijedi znati ako se na telefonu ikad pojavi prazna bina bez kraja.

### 3. LowRam: puštanje i ponovno otvaranje

- **Kad se pušta:** `park()` pod LowRam postavi `_release_pending`. `_release_art()` se izvrši kad se bina sakrije:
  - `ShopSheet._finish_close` (`visible = false`) za pop-up Looksa;
  - `WardrobeSheet._on_sheet_closed` za Ormar.

  VISIBILITY_CHANGED stigne do bine u oba slučaja, a tokom animacije zatvaranja bina je još nacrtana.
- **Šta se pušta:** `_sky`, `_back` i `_front`, `_rows`, `_ready_cache` i `_ready_key`, teksture i mreže `PartMotion` te priprema u toku. Statički keš je isprazno već `park()`. Test potvrđuje preko `WeakRef` da teksture stvarno nestanu.
- **Ponovno otvaranje:**
  - dok se priprema, bina nije crna: `_draw` sa `_back == null` crta svijetlu mint podlogu, a Pip i dijelovi su skriveni do `_apply_ready` i `_enter`. Isto je kao prvo otvaranje novog skina;
  - u pop-upu Looksa priprema kreće već na pritisak kartice, pa se podloga rijetko vidi. U Ormaru se vidi tokom pripreme.
- **Dvostrukog učitavanja nema:**
  - pritisak kartice pa otvaranje: drugi `prepare` izađe za isti `_prep_key`;
  - `prepare` tokom animacije zatvaranja poništi `_release_pending`;
  - druga bina s istim skinom dobije iste teksture iz keša ResourceLoadera i atlas iz `have`.
- **Napomena (bezopasno):** ako se pop-up pod LowRam zatvori prije nego je skin spreman, `_release_art()` zaustavi pripremu, a petlja `show_skin` (`:208`) ostaje da čeka dok je bina skrivena. Ponovno otvaranje istog skina pokrene drugu petlju. Kad skin bude spreman, obje pozovu `_apply_ready`, `_enter` i `_begin_try`. `_enter` ubije prethodni tween, a `try_on` drugi put samo poveća `_seq`, pa se ništa ne vidi. Ranije se ovo nije dešavalo, jer `park` nije zaustavljao pripremu.

### 4. Headless (`start()` bez niti)

- Samo grana `if not use_threads` je promijenjena: sve putanje se učitaju odmah u `start()` i posao je odmah `DONE`.
- `use_threads = DisplayServer.get_name() != "headless"` je isto kao prije. Na telefonu je `Android`, a u prozoru `Windows`, pa oba idu putem s niti.
- Van `scripts/dev` i testova niko ne mijenja `use_threads`.
- Na telefonu i u prozoru se mijenja samo ono što je namjera N-75 (red umjesto mutexa); promjena za headless ih ne dira.
- `test_priority_load` i dalje pali niti na dummy rendereru. Svaki test čeka `running_count() == 0`, pa nijedan posao ne radi dok sljedeći test pravi teksture. Rizik „t is null" iz tih testova je mali.

### 5. Interakcija s atlasom Pipa (UiPip)

- U poolu je sada najviše jedan PriorityLoad posao, a UiPip pušta jedan posao „pip atlas" odjednom.
- Na 4 jezgre to su najviše 2 niti visokog prioriteta uz jednu nit niskog prioriteta za prewarm, pa atlas Pipa ne čeka nit.
- Rezerva od 1,2 s na glavnom threadu (N-75) se zato više ne okida zbog bine.
- Tek na poolu s 2 niti atlas bi mogao čekati jedan posao bine, i to ograničeno.

### N-77 · povratak ‹ na spreman skin u zadnja ~3 frejma pripreme susjeda ostavi slike i Pipa susjeda

- **Gdje:** `game/scripts/ui/shop/look_stage_pip.gd`:
  - `:166-173`: povratak na spreman skin samo zove `_stop_prep()` i izlazi;
  - `:486-494`: priprema piše `_rows`, `_sky`, `_back` i `_front` i zove `_ensure_actor(key)` → `actor.set_skin(key)`;
  - `:495-503`: još 2–3 čekanja frejma (`_ensure_actor` i `prebuild_view` za „front" i „side");
  - `:506`: `_ready_key = key`;
  - `:603-615`: `_apply_ready`.
- **Šta se desi:**
  1. Priprema susjeda (B) upiše slike bine i skin Pipa za B **prije** nego postane spremna.
  2. Ako igrač u tom prozoru tapne ‹ nazad na A, `prepare(A)` vidi spreman A (`_ready_cache` postoji), zaustavi pripremu B i izađe.
  3. `show_skin(A)` odmah zove `_apply_ready(A)`. Dijelovi dođu iz `_ready_cache` za A, ali `queue_redraw()` nacrta `_sky`, `_back` i `_front` skina B, a Pip nosi skin B.
  4. Stanje ostaje takvo, jer je `_ready_key` i dalje A, pa ga sljedeći `prepare(A)` ne popravlja. Ispravi se tek kad igrač pređe na drugi skin.
- **Prozor:** zadnja ~3 frejma pripreme (uz LowRam 2), tj. ~50 ms na 60 fps, i duže na sporom telefonu, jer `prebuild_view` traje 5–9 ms. Rijetko je, ali se lako pogodi kod brzog › ‹.
- **Zašto testovi to ne vide:** `test_back_to_the_ready_skin_stops_the_neighbours_prep` ide nazad poslije jednog frejma, prije nego priprema B dođe do `:486`.
- **Isti uzrok, sitnije:** i bez povratka, Pip na bini A već u tim frejmovima nosi skin B, prije `_enter` (od U2).
- **Prijedlog:**
  - bina pamti čije su slike i Pip na njoj (`_display_key`, postavlja se na `:486-494`);
  - kad je na povratku `_display_key != key`, ne izlaziti nego vratiti prikaz spremnog skina. Najjednostavnije: `_ready_key = ""` i priprema iznova (atlas je u `_ready_cache` ili kešu, a slike u kešu ResourceLoadera, pa je kratka). Alternativa: čuvati slike i `_rows` spremnog skina uz `_ready_cache` i vratiti ih, uz `_ensure_actor(key)`;
  - test: › pa čekati dok `actor.skin == b` (ili dok se `_back` ne promijeni), pa ‹; očekivati slike i skin Pipa od A.

### Napomena: brojevi u katalogu

- Komentari i testovi u `f8afef8` se pozivaju na katalog #525 (N-75), #526 (N-76), #527 (povratak ‹) i #528 (headless):
  - `priority_load.gd:13, 23`;
  - `look_stage_pip.gd:87, 89, 170, 182, 364, 374`;
  - `test_priority_load.gd:83, 127`;
  - `test_look_stage_release.gd:2, 4`;
  - `looks_wardrobe_stage_parts_smoke.gd:7`;
  - `stage_quick_steps_probe.gd:3`.
- Grana ne dodaje te unose u `greske-katalog.md`, a na integraciji je #525 već drugi unos (`cfc5dfb`: PowerShell spljošti niz). Koordinator ih zove #529 i #530.
- Pri upisu u katalog treba uskladiti brojeve u komentarima, inače #525 u kodu vodi na pogrešan unos.

### Spajanje

- `f8afef8` se čisto spaja na vrh integracije `cfc5dfb` (`merge-tree`). Integracija od `9109b96` ne dira fajlove bine.

Sljedeći slobodni ID: N-78.

## 2u. Krug 12: Garderoba `claude/wardrobe-n75-n76` `f8afef8..184ca1f`, N-77 (2027-01-02, build 1.1)

> **Šta:** statički, kratko. Pregledani commiti:
>
> - `6a115bd` i `a99b49a`: `_ready_art` i `_restore_ready()`;
> - `166c2ee`, `fe384c5` i `184ca1f`: dokumentacija i katalog #527–#531.
>
> **Ishod:** N-77 je zatvoren, i slučaj iz § 2t (povratak poslije `actor.skin == b`) i prekid izlaskom iz stabla. `_ready_art` ne smeta N-76. Nema novih nalaza. Spoj na integraciju ima samo tekstualni sukob u `greske-katalog.md`.

### N-77 je zatvoren

- **Povratak na spreman skin:** `prepare()` (`look_stage_pip.gd:170-179`) sada uvijek zove `_restore_ready()` (`:190-208`). Ona vrati `_sky`, `_back`, `_front`, `_rows` i skin Pipa iz `_ready_art`, koji se postavlja zajedno s `_ready_key` na kraju pripreme (`:538`).
- **Kad je na bini već spreman skin,** `_restore_ready()` izađe bez ikakve promjene. Poredi reference tekstura, `is_same` za `_rows` i `actor.skin`.
- **Slučaj iz § 2t je pokriven:** `test_back_to_the_ready_skin_after_the_neighbour_dressed_the_pip` ide nazad tek kad priprema susjeda obuče Pipa (`actor.skin == b`). Provjerava skin Pipa, pozadinu i `_shown_key`.
- **Prekid izlaskom iz stabla:** EXIT_TREE zove `_stop_prep()`, a sljedeći `show_skin` spremnog skina vrati slike i Pipa (test `…_after_a_prep_stopped_by_leaving_the_tree`).
- **Priprema na pritisak kartice** (`shop_page_looks.gd:414`) je jedini drugi pozivalac `prepare`:
  - pritisak B, pa otvaranje spremnog A: `prepare(A)` zaustavi B i vrati A;
  - pritisak B bez otvaranja: B se pripremi do kraja, pa je prikaz opet usklađen.
- **RESIZED:** `_layout` primijeni dijelove samo za `skin_key == _ready_key`. Poslije `_restore_ready` slike i dijelovi su od istog skina.
- **Cijena povratka u kasnom prozoru:** `actor.set_skin(A)` ponovo gradi rig Pipa na glavnom threadu (5–9 ms, jednom). Atlas Pipa za A je i dalje u kešu, jer ga UiPip pušta tek pri ulasku u run (`run_controller.gd:252`).
- **Ostaje (od U2, bez ID-a):** u zadnja 2–3 frejma pripreme susjeda, prije `_enter`, bina već nosi njegove slike i Pipa. Ako u tom prozoru stigne RESIZED, nacrta se pozadina susjeda s dijelovima starog skina, do prikaza. Ovo je kozmetika od nekoliko frejmova.

### `_ready_art` i N-76

- Pod LowRam `_release_art()` prazni i `_ready_art` (`:411`), a `holds_art()` ga broji. Test s `WeakRef` zato i dalje potvrđuje da teksture stvarno nestanu. Nema curenja ni sukoba s puštanjem.
- Bez LowRama `_ready_art` drži iste teksture kao `_sky`, `_back` i `_front`, pa ne dodaje memoriju.
  - Jedini dodatak je u kasnom prozoru pripreme susjeda: tada se drže slike dva skina (najviše ~2,3 MB više, nekoliko frejmova).
  - Ako se ta priprema prekine novom (C), slike susjeda se puste kad C upiše svoje ili kad povratak vrati spremni skin.

### Katalog i spajanje

- Brojevi su sada usklađeni: #527 (N-75), #528 (N-76), #529 (povratak ‹), #530 (headless) i #531 (N-77). Komentari u kodu i testovima ih prate, a #525–#526 su ostavljeni integraciji.
- `git merge-tree` na vrh integracije `e25a47d` ima **sukob u `docs/05-technical/godot/greske-katalog.md`**. Obje strane dodaju unose poslije #524: integracija #525 i #526, a grana #527–#531.
  - Rješenje je zadržati obje strane, redom #525–#531.
  - Kod nema sukoba.

Sljedeći slobodni ID: N-78.

## 3. Spajanje: fajlovi koje dira više grana

Ovo nisu greške, nego mjesta gdje treba paziti pri spajanju u fazi 2.

| Fajl | Grane |
|---|---|
| `game/scripts/visual/ui_pip.gd` | FPS (skriven rig, `_kept_views`, prioritet), opt-mem (`_reap_abandoned`), D4 (`release_atlases_except`) |
| `game/scripts/meta/meta_hub_controller.gd` | FPS (`_prefetch_home_field`, `_prewarm_field*`), opt-mem (`_request_neighbor_pages`, `GlyphTrim.remember_hub`) |
| `game/scripts/ui/item_preview.gd` | D4 (`_may_request_atlas`), reduce motion (`hop`) |
| `game/data/audio/sounds.json`, `scripts/audio/sfx_gen.py`, `game/scripts/dev/audio_burst_bench.gd` | `audio-z3-z4` (`stack_db`), `redesign-sfx` (4 efekta, ambijent) |
| `game/export_presets.cfg` | opt-mem (`exclude_filter` AAB-a), godot-perf (preset 4) |
| `docs/05-technical/godot/greske-katalog.md` | sve (N-06) |
| `redesign-godot-perf` | sadrži merge FPS grane (`f4a6a90`); spajanjem ulazi i FPS kod do `6af541f` |
| `game/scripts/visual/ui_settings.gd` (`save_settings`) | **pravi konflikt:** `run-tap-default` (parametar `path`, `tap_to_move_of`) × integracija N-47 (`RealSaveGuard.writes_blocked()` na vrhu funkcije). Zadržati oba. Ako se uzme strana tap grane, dev smokeovi opet pišu pravi settings.cfg (N-47 djelimično nazad) |
| `game/scripts/dev/ads_only_design_smoke.gd` | U2 `0f3fe5b` × integracija `11e9730` (#247): obje popravljaju provjeru 4 taba. Uzeti jednu verziju, ne obje |
| `docs/05-technical/godot/greske-katalog.md`, `docs/07-meta/changelog.md` | `run-tap-default` × integracija: konflikti u tekstu |
| `game/scripts/ui/item_preview.gd` | `remove-mochi` × U2: spajaju se sami (različita mjesta) |
| `game/scripts/visual/ui_shop_looks.gd` (`MULTI_WEAR_SLOTS`) | U2 × `trail-decor-v2`: riješeno u U2 `461d262` (`is_multi_wear` pita katalog; N-71, § 2n) |
| `docs/05-technical/godot/greske-katalog.md` | U2 `4dc97b3` (sa Trail #485–#486) × integracija `5b3470a` (do #480): jedini konflikt, obje strane dodaju na kraj. Zadržati oba bloka |
| `game/scripts/dev/shop_looks_v3_smoke.gd`, `looks_no_dead_tap_smoke.gd` | Garderoba `6cf438e` (sa U2 `a9e79f6`) × U2 `4dc97b3`: spoj je čist i uzima verzije iz U2. Na samom vrhu Garderobe ovi smokeovi padaju (Trail v2 bez N-71 izmjena). Riješeno: vrh `57e9bbf` sadrži integraciju `d370cae` (§ 2p) |
| `game/scripts/dev/ui_redesign_capture.gd` | UZ `8798938` (briše) × Garderoba `57e9bbf` (mijenja, `ccbb1b0`): modify/delete. Riješiti s `git rm`, jer skripta puca od U4 i ništa je ne pokreće |
| `game/scripts/visual/priority_load.gd` (novo), `ui/shop/look_stage_pip.gd` | Garderoba `12d4101`: spoj na `e0909d4` je čist. Prije spajanja riješiti N-73 (`is_done()` prvo gleda `_running`) |
| `game/scripts/ui/shop/look_stage_pip.gd` (statički `_atlas_cache`) | U2 `8e1e2b7` × Garderoba `afaa16b` (spoj `c7a50ec`): tekstualno čist, ali druga bina izbacuje keš prve (N-74) |
| `game/scripts/visual/priority_load.gd`, `ui/shop/look_stage_pip.gd` (krug 10) | Garderoba `12d4101..9109b96`: već spojeno u integraciju (`292922b`), spoj čist. N-73 i N-74 riješeni; otvoreni N-75 i N-76 (sitno) |
| `game/scripts/visual/priority_load.gd`, `ui/shop/look_stage_pip.gd` (krug 11) | Garderoba `claude/wardrobe-n75-n76` `f8afef8` (build 1.1.1): spoj na `cfc5dfb` čist. N-75 i N-76 riješeni; otvoren N-77 (sitno) i usklađivanje brojeva u katalogu |
| `docs/05-technical/godot/greske-katalog.md` (krug 12) | Garderoba `184ca1f` (#527–#531) × integracija `e25a47d` (#525–#526): obje dodaju poslije #524. Zadržati obje strane, redom #525–#531; kod je bez sukoba |

Interakcije provjerene čitanjem, bez nalaza:
- D4 `release_unused_atlases` i FPS `_kept_views`: čuvan pogled je uvijek istog skina kao rig, a `_kept_fits` poredi identitet atlasa.
- `_cover_below` (Settings) i FPS pauza skrivenog Pipa: rig ispod Settingsa stoji preko `PROCESS_MODE_DISABLED` roditelja; vidljivost se mijenja samo u RenderingServeru.
- Prioritet posla Pip atlasa i `_reap_abandoned` ne smetaju jedno drugom.

## 4. Provjereno i u redu

| Oblast | Šta | Rezultat |
|---|---|---|
| **Tajne** | diff svih 8 grana (`password`, `keystore`, `token`, `api key`, `ca-app-pub`, privatni ključevi, e-mail); praćeni fajlovi `*.local.*`, `.env`, `*.jks`, `*.keystore`, `export_credentials` | ništa; `.gitignore` pokriva sve |
| **Kapija AAB-a** | `android-export.ps1` (`6180ac9`): `-Preset Aab` bez `MM_RELEASE_GATE` → odbija; `PhonePerf` je `Release = $false`, `.apk`; AAB s `redesign_phone_bench.tscn` → odbija | zaključana (izuzetak: N-05) |
| **Perf APK** | paket `com.mergemeadow.game.perf`, ime „MM Perf", debug potpis; `phone-perf-run.ps1` deinstalira samo taj paket, nikad igru; reklame u debugu idu na test ID-eve (`monetization_config.gd:77-81`) | u redu (analitika: N-08) |
| **Export AAB-a** | `assets/branding/*` u `exclude_filter`: ikone i splash Android exporter čita iz projekta, a Godot ikonu i boot splash izvozi posebno, mimo filtera; sesija je to provjerila UNCHECKED AAB-om | u redu |
| **Android pluginovi** | `MeadowNotify`: samo `POST_NOTIFICATIONS`, nema izvezenih komponenti, `PendingIntent.FLAG_IMMUTABLE`, launch intent vlastitog paketa, greške se samo logiraju; WorkManager 2.7.0 je isti koji donosi AdMob | u redu (kapija: N-02) |
| **Analitika** | nove grane ne dodaju događaje; build 24 `look_buy` / `weekly_bloom` već pregledani u oblaku (N2) | u redu |
| **Save i ekonomija** | F3: Ormar samo mijenja opremu, coini se ne diraju; save ide u pozadinsku nit i prazni se na pauzi, izlazu i promjeni scene; F2 (`open_home_season_field`) odgađa save samo kad se aktivna sezona ne mijenja; nijedna grana ne dira nagrade ni rewarded | u redu |
| **`FileAccess` i putanje** | nijedna grana ne dodaje `FileAccess` / `DirAccess` u kod igre; `OS.get_environment` samo za `MM_LOW_RAM` i `MM_GLYPH_TRIM` (na telefonu ih nema) | u redu (N-04) |
| **Skripte s putanjama** | Python skripte zovu `ffmpeg` / `ffprobe` listom argumenata (bez `shell=True`), pišu samo u zadane izlaze; `redesign-bench.ps1`, `redesign-first-draw.ps1` i `phone-perf-run.ps1` vraćaju okolinu u `finally` i gase samo svoje procese | u redu (`run_bench.ps1`: N-04) |
| **FPS: skriven Pip** | pauza na kraju frejma, jednokratni klip se odradi (`advance`), zvuk klipa je ionako uslovljen `is_visible_in_tree()`; povratak čuvanog pogleda resetuje sva svojstva koja klipovi animiraju (position, rotation, scale, visible, `modulate:a`, okvir) | u redu |
| **FPS: slojevi crteža** | cvijet (`Art`, interni prvi child, `use_parent_material`), oblačić, kartica poklona: isti redoslijed crtanja; `self_modulate` se nigdje ne koristi | u redu |
| **FPS: druga gradnja cvijeća** | preskače se samo uz istu sezonu, granice, stash i 0 novih mjesta; `clear_flowers` briše oznaku | u redu |
| **Memorija** | `GlyphCacheTrim` radi samo na ekranu ≠ 1080 px; zadrška dok je loot otvoren (max 60 s); nema teksta u SubViewportu (Arena bake, traka runa) koji bi crtao iz obrisanog keša; susjedne stranice: `load_threaded_get` neuspjeh → `SceneRouter.packed` učita sinhrono | u redu |
| **D4** | `LowRamMode`: nepoznat RAM (-1) = isključeno; D2 čuva nošeni skin i skinove živih Pipova | u redu; **na telefonu** provjeriti da `OS.get_memory_info().physical` stvarno dolazi (inače D4 nikad ne radi) |
| **Reduce motion** | `_cover_below`: vraća se u `close()` i u `NOTIFICATION_EXIT_TREE`, preskače nevažeće čvorove, autoloade i fiziku; Level Path RM put zove isti `_hop_land` | u redu |
| **Zvuk Z3 / Z4** | `KEEP_CATS` = `reward` (10), `big` (4) postoje u katalogu; `stack_db` broji samo druge glasove istog zvuka | u redu |
| **WIP `a483b75`** | vijenac ispod taglinea: `-INF` kad sezona nema tagline → stara pozicija; smoke provjerava preklapanje | u redu |

### 4b. Faza 1b — provjereno i u redu

| Oblast | Šta | Rezultat |
|---|---|---|
| **J2 je stvarno isključen** | `data/ads/rewarded_spots.json`: oba `false`, čita se sa `== true`. `AdManager.placement_open` (`ad_manager.gd:398`) odbije isključeno mjesto. `grant_free_coins` i ×2 u `claim_level_reward` provjeravaju prekidač ponovo. `set_switches` zovu samo dev smokeovi (`scripts/dev/*` nije u AAB-u). GUT `test_switches_are_off_in_the_data` čuva data fajl. | u redu, besplatnih coina nema (Pillar 2) |
| **AdManager** | dupli tap → `busy`; serijski broj blokira drugi `closed` / `earned`; rano zatvorena reklama → bez nagrade, Claim radi; kasno učitavanje poslije timeouta se ignoriše; signali se ne spajaju dvaput | u redu (osim N-13) |
| **×2 na sanduku** | samo jednom: `level_path.claim` poslije prvog claima vraća `{}`, a `claim()` je blokiran dok reklama traje | u redu |
| **Brojač Free coins** | preživi novi dan i restart, snima se odmah poslije nagrade; star save bez ključa = 0. **Proba:** pokvaren red (`count: {}`) baci `SCRIPT ERROR` samo u `apply_from_save`; pozivač nastavlja, a brojač ostaje 0, što je dokumentovano ponašanje („pokvaren red = kao da danas nije gledano") | u redu (odbačen nalaz pregledača da prekida učitavanje savea) |
| **Kozmetika 3** | cijene 1500–4000 coina, `source: shop`; kupovina i oprema idu kroz postojeći `Cosmetics`; ukras je Node2D bez Area2D i sudara, ispod World, staze završavaju na x 910; `_process` samo dok je animiran ukras na ekranu; Reduce motion u runu; SVG kroz `load()`, `.import` commitani | u redu (N-14, N-19) |
| **Brisk (#18)** | nudi se tek uz rekord ≥ 240 s, provjera ponovo u `begin_endless_run`; level i Calm vraćaju sat na 0, Retry ga zadržava; petlja plana zlatnog grma uvijek završi; modal izbora: drugi tap ništa ne radi, modal se oslobodi na oba puta | u redu (osim N-12) |
| **Korpa (#14), let nadogradnje (#17)** | korpa preživi zamjenu pogleda i skina; tekstura se učita kroz `ResourceLoader.exists` + `load`; let se preskače uz Reduce motion, rezervni tajmer upali tačku | u redu |
| **Nagib sjemena (C7), ljevak (K11)** | nagib se isključuje uz Reduce motion i rotira samo crtež (pogodak, magnet i zone ostaju); pauza i čipovi su pravi Controli (zona dodira ide s njima); `Guide.rect_of` popravljen za negativnu skalu; oba člana grupe imaju `on_left_handed_changed` | u redu (N-14, N-15, N-21) |
| **Pip drži nalaz (#15), motivi (#16)** | `pip_best_find` se namjerno ne snima; bez uticaja na ekonomiju; Reduce motion obrađen; motivi nisu uključeni (`moon.svg` ima `.import` i `svgsrc`). Provjera poklona po frejmu dok nalaz čeka radi samo na Home stranici (stranice van ekrana su `PROCESS_MODE_DISABLED`, `meta_hub_controller.gd:465`), pa je zanemariva | u redu (N-18) |
| **Popravke oblaka** | #3 `c93b5eb` (save sedmice), #4 `9c8c147`, #5 `325e969` (Quit više nije pad: niz, analitika; `_end_reason` se resetuje), #7 `d219cc8`, #8 `a068d9b` (`self_modulate`), #9 `9c00f07`, #11a `f16910a`, #12 `d50caea`, #13 `c8a8885` | u redu (#2, #6, #10, #11b: N-17, N-20, N-22) |
| **„Integration: …" i b23-test-hardening** | `763eec9`: čekanja su ograničena, a provjere ostale; `10fb9bf`: isključen G4 poklon je izolacija testa (prioritet poklona i dalje testira korak 5); `1c97f9b`: sva čekanja ograničena i glasno padaju, `set_process(false)` zamijenjen determinističkim `tick(1/60)`, dodane nove provjere | u redu (testovi nisu oslabljeni) |

**Napomene (nisu nalazi ovih grana):**
- Pregled ukrasa u Shopu/Ormaru na tap pusti pokret i uz Reduce motion. Kod kaže da je namjerno, ali skinovi Pipa imaju svoje mirne verzije, pa je ponašanje nedosljedno. Odluka je vlasnikova.
- `cosmetics.gd:61` `buy_with_coins` ne provjerava `source`: IAP stvar s cijenom 0 coina (`pip_knight`) bila bi besplatna kad bi je išta pozvalo. Danas je zovu samo kartice za kupovinu coinima. Postoji od ranije. Sada je to nalaz N-27 (§ 2c).

### 4c. Faza 1c — provjereno i u redu

- **Dupli tap na claim:** svaka isplata ima zastavicu u domeni, a novčanik i zastavica idu u isti save:
  - dnevni sanduk: `last_daily_chest_day`;
  - Pip: `pip_day`;
  - dnevni ciljevi: zastavica „c";
  - staza levela: `claimed`;
  - Journal ★3: zastavica po sezoni (`claim_journal_t3`, `game_state.gd:2074`);
  - trofej polja (`claim_meadow_trophy`, `:2745`);
  - Endless ciljevi i weekly bloom (`week == current_week_key()`).

  Drugi tap ne daje ništa, a gašenje igre između isplate i snimanja ne duplira.
- **Prekid usred isplate coina:** u `finish_run` coini runa i Endless ciljevi idu u novčanik i odmah u save (`game_state.gd:2227, 2251`). Gubi se samo sjeme (N-24).
- **Revive:** `_apply_revive_clawback` (`:2505`) skine pola coina runa prije nastavka. Revive se ne nudi poslije Double (`loot_doubled`), pa se ne mogu zbrojiti.
- **Arena:** nema ulaznu cijenu. Combo coini imaju dnevni strop 30 C (`arena.gd:69`). Pomjeranje sata ga resetuje (N-23), a drugih rupa nema.
- **Brisk:** N-12 (u popravci; vlasnik je odlučio da se 5:00 broji samo iz stvarne igre). Calm nema svoje rupe.
- **Reklama koja kasni:** N-13 važi i za Double. Ako se igra ugasi dok reklama traje, udvostručeno sjeme nestaje (N-24).
- **Save između sezona:**
  - nadogradnje (`season_upgrades`) i staza levela vezani su za sezonu;
  - otključavanje teme ne vraća ni ne briše stanje druge sezone;
  - Loot Burst se nudi samo dok je sljedeća besplatna sezona zaključana.

  Rupa nije nađena. Pregled je bio letimičan, samo čitanjem.
- **Berba polja** koristi unix vrijeme (`field_harvest.gd`, korak 7 200 s). Sat unaprijed daje samo zrela mjesta, a to je 2–5 C po mjestu, bez dnevnog stropa.
- **Nema energije, rekorda ni razmjene.** Ništa u ekonomiji ne zavisi od drugih igrača, pa varanje satom šteti samo varalici (N-23).

## 5. Za fazu 2

1. Spojiti `claude/b23-review-fixes` (N-01) i renumerisati katalog (N-06). To radi integraciona sesija ili koordinator.
2. Ponoviti review na `master...claude/next-build-integration` (redizajn Shopa i Journala uključen).
3. N-02 i N-05 su gotovi ovdje, a N-03 na perf grani (§ 2a). U integraciji provjeriti da su sve tri grane spojene, pa pustiti `scripts\release\release-gate-test.ps1` i `scripts\release\android-presets-test.ps1`. Ostali nalazi su kod sesija iz § 2a; u fazi 2 provjeriti njihove popravke. Svaki nalaz dobija test i svoj commit.
4. N-11: pokrenuti smoke na bazi i na integraciji, pa odlučiti.
5. Faza 1b:
   - **N-12** popraviti prije builda (ekonomija), s GUT testom iz § 2b;
   - **N-13** i **N-16** prije nego što se J2 uključi. N-13 dira i Double/Revive koji su već na Playu;
   - **N-20** provjeriti na telefonu ili emulatoru (`dumpsys jobscheduler`) prije nego što se #10 smatra zatvorenim;
   - **N-14, N-15, N-17, N-18, N-19, N-21, N-22**: svaki svoj commit i test. N-17 ponovo pogledati kad redizajn Journala uđe.
6. Faza 1c:
   - **N-24** popraviti u ovom buildu, s GUT testom iz § 2c. Gubi se plijen koji je igrač zaradio ili za koji je gledao reklamu;
   - **N-28** je odluka vlasnika prije javnog izdanja (prijedlog: barem `second_wind`);
   - **N-23** riješiti jednim „danom igre" koji ne ide unazad. To je obavezno prije povratka IAP-a, zajedno s **N-25, N-26 i N-27** (lista u § 2c, Pillar 2);
   - model iz § 5a ponoviti kad se N-28 odluči. `b24_economy_sim.py` ne čita `assist` iz `levels.json`, pa pomoći prvo treba dodati u model.
7. Faza 1d: redoslijed je u § 6 („Šta mora prije uploada”). N-29 radi vlasnik, a ostalo sesija za popravke.
8. Faza 1e:
   - N-34–N-39 i zastoj #302 su riješeni (§ 2e „Provjera popravki");
   - **N-40** riješiti kad se U0a i U0b spoje u integraciju (jedan uslov), pa izmjeriti `hub_switch_bench`;
   - **N-41** popraviti prije prvog paketa koji stavi traku u listu, a **N-42** prije prvog paketa čiji `hub_page_left` / `on_left` radi više od `pass`;
   - **N-43** popraviti prije nego što paketi talasa 2 dodaju svoje manifeste;
   - jedan red u `ui_settings.gd` (`u0b-shared.md` § Za UZ, tačka 1) mora ući zajedno s U1 i U4. Inače prekidač Reduce motion u Settingsu ne zaustavi nove pokrete na ekranu koji je već otvoren;
   - u U3a posebno pogledati izmjenu `support_probe.gd` (zaštita „bez IAP-a se ništa ne prodaje za novac").
9. Faza 1f:
   - **N-44** i **N-45** su već riješeni na integraciji (`b9cfbbc`, `2b95383`); `back_button_smoke` je u `smoke-all` (svi `*_smoke.gd`);
   - **N-46** je odluka vlasnika: ostaviti i dodati red u FAQ, ili dan daleko u budućnosti računati kao grešku sata. U oba slučaja dodati GUT test;
   - **N-47** i **N-48** su sitni i mogu u isti krug popravki procesa i dodira;
   - FPS krug 8 izmjeriti na telefonu prije uploada: 5 hladnih startova (logcat `[cold]`) i D4 s malim RAM-om. Ako se pojavi pad ili zastoj, `BackgroundLoad.request` premjestiti iz `_init` u `_ready` `SceneRoutera` i ponovo izmjeriti.
10. Talas 2:
   - **N-49, N-55 i N-56** popraviti prije builda. Igrač ih vidi na običnom putu: kupovina nivoa, otvaranje cvijeta, Journal. Svaki uz test koji danas pada;
   - **N-57, N-58 i N-59** su mali i mogu u isti krug (Back, dodir, potvrda);
   - potvrde Shopa spojiti u jedan mehanizam (`flow.request_confirm`), čime se zatvaraju i N-50 i N-59;
   - **N-53** riješiti jednim pravilom za pozadinsko učitavanje (`BackgroundLoad`), pa izmjeriti memoriju s `MM_LOW_RAM=1` (D4);
   - **N-54 i N-62** izmjeriti (`hub_switch_bench`, prvi ulaz u Shop i Seasons) prije odluke;
   - **N-60** je obavezan prije uključivanja IAP-a, a **N-52** prije U2 ili J2;
   - **N-51** je jedan red teksta;
   - poslije spajanja U1 pustiti `back_button_smoke` s otvorenim `SeasonSheet`-om (N-44 u baznoj klasi). U1 je spojen u `8037bd2`;
   - **N-55** popraviti na U4-c verziji `_Hero._process` (`dd85bf6`), da se popravka i U4-c ne sudare;
   - mjerenje FPS kruga 8 na telefonu (hladni start, D4) raditi na vrhu sa spojenim U4. Journal koji se učitava pri startu je sad teži.
11. Krug četiri grane (§ 2i):
   - **N-63** popraviti prije builda (Looks je na običnom putu kupovine), uz smoke s uključenim filterom. Najjednostavnije: kupljena kartica ostaje vidljiva do promjene filtera ili kategorije;
   - **N-64 i N-65** u istom krugu s N-63. Za N-65 blokadu tapa iz N-49 premjestiti u `ShopBuyButton`, pa vrijedi za cijeli Shop;
   - **N-66, N-67 i N-68** su mali (Back, z, alfa). N-67 prvo pogledati snimkom;
   - pri spajanju `run-tap-default` u `ui_settings.gd` zadržati i `path` i `RealSaveGuard.writes_blocked()` (§ 3), pa iz `smoke-all` pustiti `settings_screen_smoke` i `run_lane_swipe_smoke`;
   - `remove-mochi` se spaja bez konflikta; poslije spajanja pustiti GUT `test_game_state_save_migration` i `test_game_state_companions`;
   - u sljedećem krugu reviewa provjeriti popravke talasa 2 na integraciji (`882209e`, `0b18571`, `8e05b99`, `e3a55ae`).
12. Provjera popravki (§ 2j):
   - N-49–N-62 su riješeni. Ostaje samo odluka o memoriji pregleda traka (N-54, 5,2 MB po sheetu): ako bude tijesno, izmjeriti s `MM_LOW_RAM=1` i D4 savem (`fps-optimizacija-b24.md`) prije builda;
   - `trail-decor-v2` pregledati kad stigne commit s kodom (refund tačno jednom, coini, migracija savea). `4124568` ne spajati bez tog commita.
13. Trail v2 (§ 2k):
   - prije spajanja `trail-decor-v2` prilagoditi testove i dodati test povrata (N-69), pa pustiti GUT i smokeove;
   - spajati samo na integraciju (`RealSaveGuard` štiti pravi save od dev skripti tek tamo);
   - pri spajanju s U2 postaviti `MULTI_WEAR_SLOTS = ["trail"]` (N-71), a u UI Trail koraku pokazati zaključane sezonske ukrase (N-70);
   - FPS A/B iz speca (1 uključen naspram svih) još nije urađen.
14. Krug 4 (§ 2l):
   - U2 se može spajati za N-63–N-68 (konflikt samo u `ads_only_design_smoke.gd`, § 3);
   - N-72 je sitan, može i poslije builda;
   - pri spajanju sa Trail v2 i dalje vrijedi N-71 (`MULTI_WEAR_SLOTS`).
15. Krug 5 (§ 2m):
   - `trail-decor-v2` (`fcadea8`) se može spajati na integraciju, bez konflikata;
   - pri spajanju s U2 u istom commitu uraditi N-70 (Looks pokaže `cosmetic_locked_reason` umjesto cijene) i N-71 (`MULTI_WEAR_SLOTS = ["trail"]`), uz smoke.
16. Krug 6 (§ 2n):
   - U2 `4dc97b3` se može spajati na integraciju. Treba riješiti konflikt u tekstu `greske-katalog.md` (zadržati oba bloka); Trail v2 ulazi istim spajanjem;
   - poslije spajanja na integraciji pokrenuti `looks_trail_switch_smoke`, `looks_no_dead_tap_smoke`, `looks_review_fixes_smoke` i GUT testove Trail v2.
17. Krug 7 (§ 2o):
   - Garderobu (`claude/wardrobe-redesign`) spojiti na integraciju poslije U2 `4dc97b3`;
   - kad sesija doda Trail prekidač, provjeriti pravi `set_trail_enabled` u Ormaru i nove testove na novom vrhu.
18. Krug 8 (§ 2p):
   - pri spajanju UZ-a i Garderobe riješiti `ui_redesign_capture.gd` s `git rm`;
   - popravku bine Garderobe (`priority_load.gd`, `look_stage_pip.gd`, `RenderingServer.force_sync`) pregledati kad stigne hash.
19. Krug 9 (§ 2q):
   - N-73: u `PriorityLoad.is_done()` prvo provjeriti `_running.has(_task)`, pa tek onda `is_task_completed`; dodati test s poslom koji je pokupio tuđi `start()`;
   - po želji: `_reap_done()` pri ulasku u run uz LowRamMode, da otkazana bina ne ostane u memoriji tokom runa.
20. Faza 2 (§ 2r):
   - N-74: `prepare()` ne smatra skin spremnim bez unosa u `_atlas_cache` (ili keš čuva `_ready_key` svih bina); smoke pop-up X → Ormar → pop-up X s `part_count() > 0`, i uz LowRamMode;
   - `fps_spike_probe.gd:289-294` prilagoditi novom Ormaru (dev, nije blokirajuće).
21. Krug 10 (§ 2s):
   - N-75: red poslova na glavnom threadu umjesto mutexa, `cancel()` napuštene pripreme i čekanje gotovih poslova svaki frejm dok ih ima; test s uključenim nitima;
   - N-76: pod LowRam `park()` stvarno pusti slike bine i teksture `PartMotion` (ili ne prazni `_ready_cache`);
   - tri smokea bine u prozoru upisati u kontrolnu listu builda. Na telefonu: pop-up s dijelovima → Ormar → isti pop-up, pa brzo listanje ‹ ›;
   - katalog #518: dodati potvrdu iz izvora (dummy `RID_PtrOwner` nije thread-safe, GLES3 ima `RID_Owner<Texture, true>`).
22. Krug 11 (§ 2t):
   - N-77: na povratku ‹ provjeriti čije su slike i Pip na bini (`_display_key`), a ako nisu spremnog skina, pripremiti ga iznova (ili vratiti sačuvane slike); test s povratkom poslije `actor.skin == b`;
   - katalog: upisati unose za N-75, N-76, povratak ‹ i headless i uskladiti brojeve u komentarima (`#525`–`#528` u kodu; `#525` je na integraciji PowerShell);
   - po želji: zastavica za prekid posla koji radi (lambda je gleda prije svake putanje).
23. Krug 12 (§ 2u):
   - pri spajanju `184ca1f` riješiti sukob u `greske-katalog.md` (obje strane, redom #525–#531).

### 5a. Model prihoda po danu (faza 1c, kod na `6b9a851`)

> **Kako je rađeno:**
> - `scripts/analytics/b24_economy_sim.py` je Python model koji čita prave podatke igre: `levels.json`, `seasons.json`, cijene i nagrade. Pušten je na privremenom checkoutu `6b9a851`, bez Godota;
> - varijanta odgovara kodu: zlatni grm, combo ×1,5, seme sedmice ×1,5, weekly bloom 150 C jednom sedmično, dnevne nagrade builda 23, Ember Fen, paket ukrasa 3;
> - pomoći za levele su isključene, kao u igri;
> - po 10 putovanja za svaki profil, uzeta je medijana;
> - omotač je u scratchu (`sim1c_wrap.py`); u repou ništa nije mijenjano.
>
> **Profili:**
>
> | Profil | Model | Runova dnevno (cilj → model) | Dnevni ciljevi |
> |---|---|---|---|
> | lagani | casual: skuplja 55 %, rizik od prepreke ×4 u odnosu na jakog | 2 → 2,3 | 40 % |
> | srednji | average: 70 %, ×2 | 8 → 8,3 | 70 % |
> | jaki | skilled: 85 % | 20 → 20,0 | 100 %, uz Arenu combo |
>
> Svi profili dolaze svaki dan; to je gornja granica za dnevne nagrade. Model kupuje redom: nadogradnje i otključavanje, stari izgledi, teme 10 000 C, Sir Pip i Merge Hint, paket 2, paket 3.
>
> **Model ne broji:**
> - jednokratne nagrade sezone: Endless ciljeve (950 C), Journal ★3 (330 C) i trofej polja (300 C). To je do 1 580 C po sezoni, 12 640 C za svih 8 sezona;
> - Loot Burst;
> - reklame (Double, Revive).
>
> Zato su dani u tabeli 2 malo pesimistični: lagani igrač je oko 8 % brži (~40 dana na kraju puta), srednji ~20 dana, jaki ~4 dana.

**Tabela 1 — coini po danu, prosjek cijelog puta (medijana)**

| Izvor | Lagani | Srednji | Jaki |
|---|---:|---:|---:|
| Coini iz runova (s Loot Boostom) | 31 | 147 | 1 006 |
| Prodaja viška cvijeća | 46 | 164 | 940 |
| Sanduci staze levela | 19 | 76 | 620 |
| Dnevni sanduk niza G2 (75–150) | 98 | 98 | 97 |
| Dnevni ciljevi G1 (3 × 20 + 40) | 40 | 70 | 99 |
| Pipov poklon G4 | 20 | 20 | 20 |
| Arena combo | 15 | 15 | 15 |
| Berba polja | 20 | 25 | 59 |
| Weekly bloom (150 C sedmično) | 21 | 22 | 22 |
| **Ukupno** | **310** | **637** | **2 878** |
| prva sedmica | 241 | 613 | 2 317 |
| udio dnevnih sistema (G1, G2, G4, Arena, weekly) | **63 %** | 35 % | 9 % |
| Double poslije svakog runa, gornja granica (nije u modelu) | do +25 % | do +50 % | do +65 % |

Jednokratno po sezoni: staza levela 4 200 C, Endless ciljevi 950, Journal ★3 330, trofej 300; ukupno 5 780 C. To skoro pokriva sve 4 nadogradnje sezone (6 600 C i cvijeće). Lagani igrač sa staze dobije samo 1 200 C (L5–L15), a srednji 2 200 C (do L20) (N-28).

**Tabela 2 — dan kad profil stigne do cilja (medijana; „nikad" = 0/10 putovanja)**

| Cilj | Cijena | Lagani | Srednji | Jaki |
|---|---|---:|---:|---:|
| Country Bloom: sve nadogradnje | 6 600 C + cvijeće | 39 | 13 | 4 |
| Frost Orchard otključan | 40 ★3 (+2 500 C) | 64 | 23 | 5 |
| Lantern Meadow otključan | 45 ★3 (+4 500 C) | 141 | 45 | 11 |
| Amber Canopy otključan | 50 ★3 (+6 500 C) | 225 | 67 | 16 |
| Country Bloom L20 pređen | — | **nikad** | 13 | 2 |
| Country Bloom L25 pređen | — | **nikad** | **nikad** | 5 |
| Sve 4 besplatne sezone do L25 | — | **nikad** | **nikad** | 21 |
| Stari izgledi (5 stvari iz Shopa) | 7 500 C | 47 | 28 | 9 |
| Prva plaćena tema (u redu kupovine) | 10 000 C | 256 | 91 | 22 |
| 10 000 C od nule, samo prihod | 10 000 C | ~32 | ~16 | ~4 |
| Sve 4 plaćene teme | 40 000 C + nadogradnje | 362 | 166 | 40 |
| Sve kupljeno: sezone, nadogradnje 8 sezona, teme, izgledi, paketi 2 i 3 | 155 900 C | 503 | 245 | 54 |

**Gdje je zid:**
- **Lagani igrač (L20):** za 500 dana ne pređe L20 ni u jednoj sezoni. Sezone otključava tek svakih 2–3 mjeseca, a 63 % njegovih coina su dnevne nagrade (N-28).
- **Srednji igrač (L25):** gubi 2 000 C i 10 ★3 po sezoni, ali ostalo teče: nova sezona svakih ~3–4 sedmice.
- **Cvijeće ★3** je drugi spori resurs: 40–50 ★3 po sezoni. Lagani igrač nema dovoljno ★3 sa staze, pa čeka merge.

**Gdje postaje prelako:**
- **Jaki igrač** (20 runova, ~32 min dnevno) završi sav besplatni sadržaj za ~3 sedmice, a sve u Shopu za ~8 sedmica.
- Poslije toga ima ~2 900 C dnevno, a coini više nemaju na šta da se potroše. Dnevne nagrade su mu 9 % prihoda, pa ga ne vuku nazad.
- To nije greška nego granica sadržaja: sljedeća sezona ili ponovljiv izdatak za coine. Odluka vlasnika.

**Šta ovo znači za ekonomiju:**
- **Lagani igrač** živi od dnevnih nagrada (63 %). Zato je N-23 (pomjeranje sata) za njega najjeftinije varanje: jedna promjena datuma (sanduk, Pip, novi ciljevi, strop Arene) vrijedi skoro cijeli njegov dan.
- **Kazne za propušten dan nema**, pa dnevne nagrade ostaju poziv, ne obaveza (Pillar 2 ✅).
- **Najveća poluga** za lagani i srednji profil nije u coinima, nego u stazi: N-28.

## 6. Spremnost za izdanje (faza 1d, `6b9a851`)

Oznake: ✅ = u redu, ⚠️ = radi, ali nešto treba uraditi ili provjeriti, ❌ = blokira javno izdanje dok se ne uradi.

### Privatnost i analitika

| Stavka | Stanje | Šta fali |
|---|---|---|
| Politika privatnosti naspram analitike | ❌ objavljena je 2026-12-21, bez analitike v2 | objaviti tekst iz `analitika-v2.md` § 5 + podatke builda 24 prije uploada (N-29) |
| Data safety formular | ✅ novi podaci su *App interactions* / *Diagnostics*, već prijavljeno | ništa dok je `ERROR_EVENTS_ENABLED := false`. Ako se uključi, dodati *Crash logs* (`analitika-v2.md` § 6) |
| Parametri analitike | ✅ samo brojevi i kategorije iz fiksnih lista: izvori coina, mjesta reklama, razlozi grešaka (`http_N`, `no_fill`, `code_N`, bez teksta SDK-a), `category()` za sezone i lekcije | sitnica: `goal_done.k` ide bez `category()`, ali dolazi iz koda, ne od igrača |
| ID-jevi u analitici | ✅ nema advertising ID-a ni ID-a uređaja; sesija je slučajan broj (vrijeme + `randi`), nova poslije 5 min pauze; model, OS, jezik i verzija su u politici | — |
| Perf APK (N-08) | ✅ `should_enable` gasi analitiku za `phone_perf`, a `android-export.ps1:181` odbija perf APK bez tog featurea. Perf je debug export, pa ima testne AdMob jedinice | — |
| Release APK na emulatoru | ⚠️ šalje kao prava igra | N-33 |

### AdMob

| Stavka | Stanje | Šta fali |
|---|---|---|
| ID-jevi | ✅ `pick_ad_unit` daje testne jedinice u debug buildu i prave samo u release (`monetization_config.gd:70-81`); App ID u `project.godot` je pravi | — |
| Uzrast i sadržaj reklama | ✅ `MAX_AD_CONTENT_RATING_PG`, `tag_for_under_age_of_consent = FALSE` (`admob_backend.gd:130-131`); ciljna publika 13+ (odluka vlasnika 2026-12-18, politika § 3) | ako se ciljna publika ikad spusti ispod 13, vratiti G i Families pravila |
| Pristanak (UMP / GDPR) | ✅ `MobileAds.initialize` i sve reklame tek kad `can_request_ads()` vrati `NOT_REQUIRED` ili `OBTAINED` (`admob_backend.gd:33-72, 119-137`); forma se pokaže prije prve reklame; bez mreže važi ranije dat pristanak; Settings → Privacy choices otvara formu (`ad_manager.gd:573`); „UMP as EEA" radi samo u debug buildu (`:601`) | na telefonu u EU vidjeti formu (N-30) |
| Free coins i ×2 sanduka (J2) | ✅ `rewarded_spots.json`: `free_coins: false`, `chest_double: false`; `placement_open` odbija isključeno mjesto (`ad_manager.gd:398-404`) | prije uključivanja N-13 i N-16 |
| Interstitial | ✅ samo poslije Retryja, ne prije tutorijala ni u prvoj sesiji, 1 na 3 Retryja, 3 min razmaka | — |

### Android

| Stavka | Stanje | Šta fali |
|---|---|---|
| Target / min SDK | ✅ 36 / 24 na sva četiri Android preseta. Play od 31. 8. 2026. traži API 36 za nove aplikacije i ažuriranja | sljedeći prag je vjerovatno API 37 do kraja avgusta 2027. Tada treba Godot koji ga podržava |
| Dozvole | ✅ preseti: `INTERNET`, `ACCESS_NETWORK_STATE`, `VIBRATE`; `POST_NOTIFICATIONS` iz MeadowNotify manifesta; AD_ID i WorkManager stižu sa SDK-ovima | — |
| Kad se traži `POST_NOTIFICATIONS` | ✅ nikad na startu:<br>• pitanje „Little reminders?" jednom, poslije dnevnog poklona, ne prvog dana;<br>• dozvola tek na „Yes, please";<br>• odbijanje se pamti i igra više sama ne pita;<br>• prekidač u Settingsu poslije odbijanja otvara Androidove postavke (`reminders.gd:128-192`) | provjera na telefonu (N-20, N-30) |
| Podsjetnici | ✅ najviše 1 dnevno, ne na dan igranja, bez FOMO teksta (`build-24/notifikacije.md`) | N-20 (telefon) |
| In-App Review | ✅ samo poslije Claima na stazi, ne prvi dan ni poslije poraza, 60 dana razmaka, bez pitanja prije Googleovog prozora i bez nagrade; dugme „Rate" je link na Play | — |
| Ažuriranje (P15) | ✅ immediate flow samo na hubu. Igrač koji odbije igra normalno prva 3 dana, a onda dobije ekran „Update needed". Bez interneta i Playa igra ne zaključava | napomena: loš build u produkciji za 3 dana zaključa sve koji ga odbijaju. Kod hitne greške pauzirati izdanje u Playu |
| Debug stvari u release presetu | ✅ AAB preset isključuje `test/*`, `addons/gut/*`, `scripts/dev/*`, `tools/*`; kapija to provjerava (`release-check.ps1:176-179`); Developer sekcija Settingsa postoji samo u debug buildu (`settings_screen.gd:195`); AAB je `--export-release` | — |
| Pluginovi u AAB-u | ✅ kapija traži PlayAppUpdate, PlayInAppReview i MeadowNotify u manifestu i dexu (N-02) | — |
| 16 KB stranice | ✅ vjerovatno: Play je primio build 21 s istim Godotom 4.7 i AdMob 5.1.0; novi pluginovi su Java AAR-ovi bez nativnog koda | Play bi upozorio pri uploadu |

### Tajne

| Stavka | Stanje | Šta fali |
|---|---|---|
| Istorija `master..15f2def` (304 commita) | ✅ nema privatnih ključeva, Google / GitHub / AWS ključeva, tokena ni lozinki. Jedine „lozinke" su lažne vrijednosti iz selftesta kapije (`3c2a3a3`); nijedan `.jks`, `.keystore`, `*.local.*` ni `export_credentials` fajl | — |
| `.gitignore` | ✅ `game/export_credentials/`, `game/.godot/` (export_credentials.cfg), `**/credentials.local.md`, `docs/00-personal/*.local.md`, `*.jks`, `*.keystore` (provjereno sa `git check-ignore`) | — |
| Logovi exporta | ✅ `game/export/android/export_aab.log`, `export_apk.log`, `export_debug.log` u glavnom checkoutu: 0 redova s lozinkom ili keystoreom (samo brojano) | — |
| Ispis kapije | ✅ `release-check.ps1` ne ispisuje env ni keystore; `android-export.ps1` drži keystore u env samo dok traje export (N-05) | — |
| Javni ključevi u kodu | ✅ Aptabase `A-EU-…` i AdMob ID-jevi su javni po prirodi (idu u svaki build) | — |

### Kapija (`release-check.ps1`)

| Stavka | Stanje | Šta fali |
|---|---|---|
| Zvukovi s `"pending"` | ❌ N-07 (faza 1) je i dalje otvoren:<br>• 4 efekta (`journal_page`, `journal_season`, `collect_all`, `bloom_step`) i ambijent `amb_shop_seasons` imaju `"pending": "ui-redesign"` (`sounds.json:782-829, 1131`);<br>• nijedan se ne pušta iz koda, a `audio_smoke` ih preskače (`audio_smoke.gd:142-151`);<br>• ~365 KB ide u AAB nekorišteno | kapija neka pada ako u izdanju ostane `pending`, ili te fajlove isključiti iz AAB-a dok redizajn ne uđe. Kad redizajn uđe, obrisati `pending` da smoke traži pozive |
| Veličina AAB-a | ⚠️ samo ispis | N-32 |
| Version code / ime | ⚠️ 22 / „1.0.3", a kapija bi pustila | podići na 23 / 1.1 (N-31) |
| D4 mali RAM | ⚠️ GUT (`test_low_ram_mode.gd`) i `low_ram_atlas_smoke` prolaze samo na PC-u. Na telefonu niko nije vidio da `OS.get_memory_info().physical` stiže | red u Your stats + stavka u ručnoj listi (N-30) |
| Ručna lista za telefon | ❌ nema ništa iz buildova 23 i 24 | N-30 |
| Politika naspram događaja analitike | ❌ ne provjerava se | N-29 (prijedlog provjere u kapiji) |

### Šta mora prije uploada

1. **N-29:** vlasnik objavi politiku. To je jedini blokator koji ne rješava kod.
2. **N-31:** verzija 23 / 1.1 u integraciji.
3. **N-30:** dopunjena ručna lista, pa proba na telefonu s njom.
4. **N-07:** odluka o zvukovima s `pending`.
5. Popravke iz faza 1b i 1c koje su kod sesije za popravke (N-12, N-23, N-24, N-27) i `second_wind` (N-28), provjera u fazi 2. Faza 1f (2026-12-31): provjereno, riješeno je (§ 2f). Novo prije uploada: mjerenje FPS kruga 8 na telefonu. Talas 2: **N-49, N-55 i N-56** (§ 2g).
6. Poslije uploada, kao i do sada: simboli za nativni kod i red u `play-uploads.md` (sa veličinom AAB-a, N-32).

## Povezano

- [[06-production/build-23/pregled-koda|Pregled builda 23]] (na grani `claude/b23-review-fixes`) · `build-24/pregled-koda-oblak.md` (grana `origin/cloud/b24-review`)
- [[05-technical/godot/greske-katalog|Katalog grešaka]] · [[06-production/CHECKPOINT|CHECKPOINT]]
- [[06-production/_index|← Produkcija]]
