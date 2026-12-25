---
type: produkcija
status: draft
milestone: M8
tags: [build-25, liveops, eventi, play-console, istrazivanje, fomo]
povezano:
  - dizajn-sljedeci-talas
  - design-pillars
  - play-console-sutra
  - privacy-policy-draft
  - aso-google-play
  - scope-i-granice
ai_sažetak: "Istraživanje za E5 „Bloom festival“ (build 25): Play promotivni sadržaj je otvoren svim igrama, ali nama samo kao kartica na vlastitom listingu (isticanje traži pragove od 800k+ MAU ili $20k+ mjesečno); event bez FOMO-a = bez odbrojavanja, ništa se ne gubi, vraća se svake godine; remote config: kalendar u buildu, opcija JSON na GitHub Pages, ne Firebase; prijedlog 2027: 18. 3. – 7. 4. (21 dan); koraci za vlasnika u Play Consoleu."
---

# Istraživanje: sezonski eventi i Play promotivni sadržaj bez FOMO-a

> Gore: [[06-production/_index|Produkcija]] · Prijedlog E5 je u [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 4 (grana `claude/design-b25-01be43`) · Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2)

Istraženo 2026-12-25. Samo istraživanje i preporuke, bez koda. Nigdje se nismo prijavljivali niti popunjavali formulare.

Oznake izvora: **(Google)** = zvanična Google stranica. **(sekundarno)** = pravna firma, novinar ili fan wiki. Gdje izvor nije pročitan cijeli, piše u § 7.

## Sažetak

- **Play promotivni sadržaj je otvoren svim igrama.** Merge Meadow smije objaviti karticu eventa. Kartica se po defaultu vidi na našoj stranici u Playu. ([Google, pregled alata](https://google.play/business/guides/premium-growth-tools/), [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en))
- **Isticanje (featuring), deep link i ciljana publika nisu za nas.** Traže velike pragove (npr. ≥ 800k MAU ili ≥ $20k mjesečno) ili developera s ≥ $5M potrošnje. ([Google, pregled alata](https://google.play/business/guides/premium-growth-tools/))
- **Pravila kartice:** event traje najviše 4 sedmice. Šalje se najranije 60 dana prije početka; Google preporučuje najkasnije 4 dana prije. Poslije slanja se ne mijenja. Sadržaj mora biti u igri cijelo vrijeme. Jedna kartica u isto vrijeme. ([Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en), [Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en))
- **FOMO:** EU i UK regulatori sve više gledaju odbrojavanja, vještačku oskudicu i pritisak „samo sada“. Za nas važi: bez odbrojavanja, ništa se ne gubi zauvijek, event se vraća. (izvori u § 2)
- **Remote config:** ne treba nam Firebase. Datumi idu u build (0 mreže, 0 izmjena u Data safety). Opcija za kasnije: mali JSON na postojećem GitHub Pages sajtu. (§ 3)
- **Preporuka E5:** 21 dan, 18. 3. – 7. 4. 2027, nagrade samo kozmetika, datumi kao običan tekst, propušteno se kasnije kupi za coine ili dođe iduće godine. (§ 5)

---

## 1. Google Play promotivni sadržaj (bivši LiveOps)

### 1.1 Ko ga može koristiti

- Igre: **sve igre**, i postojeće i nove. Aplikacije (ne igre) moraju preći pragove. ([Google, pregled alata](https://google.play/business/guides/premium-growth-tools/), [Google, vrste](https://support.google.com/googleplay/android-developer/answer/12929029?hl=en))
- Uslov: igra mora biti izvan testiranja. Igra u testu ne može koristiti ove alate. ([Google, pregled alata — FAQ](https://google.play/business/guides/premium-growth-tools/)) Merge Meadow je u produkciji od 2026-12-17 → uslov ispunjen.
- **Isticanje, deep link i ciljana publika** traže „premium growth tools“ uslove. ([Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en)) Osnovni pragovi su jedno od ovoga ([Google, pregled alata](https://google.play/business/guides/premium-growth-tools/)):
  - ≥ 1,6M MAU kroz 3 mjeseca i ≥ 1,6M aktivnih instalacija, ili ≥ 2M MAU prošli mjesec i ≥ 2M instalacija;
  - ≥ $40.000 potrošnje svaki od zadnja 3 mjeseca, ili ≥ $50.000 prošli mjesec;
  - niži pragovi postoje (npr. ≥ 800k MAU ili ≥ $20.000 mjesečno), ali i oni su daleko od nas.
- „Eligible developer“ za nove igre znači developera s ≥ $5M potrošnje u zadnjih 12 mjeseci. ([Google, pregled alata](https://google.play/business/guides/premium-growth-tools/))
- **Ocjena** se ne spominje kao uslov za promotivni sadržaj. Ocjena ≥ 3,8 je uslov za Indie Games Corner, to je drugi program. ([Google, Indie Corner forma](https://support.google.com/googleplay/contact/indie_corners))
- **Level Up** (Play Games, 2026) je dobrovoljan. Daje nižu proviziju na kupovine. Nismo našli da otključava ili zaključava promotivni sadržaj. ([Google, Level Up](https://google.play/business/levelup/), [Google, smjernice za igre](https://developer.android.com/games/guidelines)) Nama ne treba: nemamo kupovina.

### 1.2 Vrste i rokovi

Vrste ([Google, vrste](https://support.google.com/googleplay/android-developer/answer/12929029?hl=en)):

| Vrsta | Podvrste | Za nas |
|-------|----------|--------|
| Offer (ponuda) | popust, dodatna vrijednost, besplatna nagrada, probni period | **Ne.** Popust mora biti ≥ 10 %, a tekst mora naglasiti da je ponuda ograničena. ([Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en)) To je baš FOMO poruka. Nemamo ni kupovina. |
| Time-limited event | real-time, takmičenje / izazov, **special** | **Da** — Bloom festival kao *Special*. |
| Major update | nove funkcije, **novi sadržaj**, najava predregistracije | **Da** — nova sezona (npr. Ember Fen). |

Rokovi:

| Pravilo | Vrijednost | Izvor |
|---------|-----------|-------|
| Najduži event | 4 sedmice; FAQ iste stranice kaže „mora završiti u 30 dana“ → držati se ≤ 28 dana | [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en) |
| Major update | fiksno 28 dana | isto |
| Najava predregistracije | fiksno 1 sedmica | isto |
| Najranije slanje | 60 dana prije početka | isto |
| Najkasnije slanje | preporuka ≥ 4 dana prije (pregled traje do 4 dana); tvrda granica je samo početak > 24 h od slanja | isto |
| Pregled u praksi | „obično manje od 24 sata“ | [Google, praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en) |
| Početak | više od 24 h u budućnosti | [Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en) |
| Najava (preview) | do 14 dana prije; igrač se može prijaviti za obavijest | [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en) |
| Izmjena poslije slanja | ne može. Ako pregled nađe problem: „Update and resubmit“, nova verzija ide uživo tek ≥ 24 h poslije | [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en), [Google, praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en) |
| Više kartica odjednom | ne slati više od jedne u isto vrijeme | [Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en) |
| Sadržaj u igri | event mora teći u igri u isto vrijeme; igrač ga lako nađe kad otvori igru | isto |
| Za koga | event mora važiti za sve igrače; ako traži npr. minimalni level, to piše u opisu | isto |
| Isticanje (nije za nas) | slanje ≥ 14 dana prije; igre 4 zahtjeva po kvartalu | [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en) |

### 1.3 Slike i tekst

| Polje | Pravilo | Izvor |
|-------|---------|-------|
| Glavna slika | JPG ili 24-bit PNG, 1920 × 1080 (16:9), obavezna i uz video | [Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en) |
| Sigurna zona | 15 % gore, 20 % dolje, 10 % sa strana | isto |
| Zabranjeno na slici | tekst (i logo, slogan, ime eventa), Play bedževi, elementi koji liče na dugmad, okviri, zaobljeni uglovi | isto |
| Kvadratna slika | obavezna (dimenzije nismo pročitali, § 7) | [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en) |
| Animacija (opcija) | Lottie, 16:9, ≤ 200 KB, ≤ 6 s, petlja, bez teksta | [Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en) |
| Video (preporuka) | YouTube, javni ili unlisted, dozvoljeno ugrađivanje, bez monetizacije; auto-play prvih 30 s | isto |
| Tagline | ≤ 80 znakova, jasan, bez „Play now“ | isto, [Google, praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en) |
| Opis | ≤ 500 znakova (preporuka ≥ 100), bez natuknica, prvih 40 znakova ne smije ponavljati tagline | isto |
| Interpunkcija | najviše jedan „!“ ili „?“ zaredom, bez VELIKIH SLOVA osim skraćenica | [Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en) |
| Jedinstvenost | svaka slika, tagline, opis i video moraju biti novi; ne generički („Weekly event“) | isto |
| Jezik | igrač vidi karticu samo ako postoji opis na jeziku njegovog uređaja | [Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en) |

Posljedica za nas: igra je samo na engleskom. Kartica s engleskim opisom ide igračima s engleskim jezikom uređaja. Igrač s bosanskim telefonom je vjerovatno neće vidjeti.

### 1.4 Gdje se prikazuje

- Po defaultu **na našoj stranici u Playu** (app details). ([Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en), [Google, praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en))
- Ako prođe pregled kvaliteta, može se pojaviti i u tabovima Games, Events, Offers i u pretrazi. ([Google, praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en), [Google, vrste](https://support.google.com/googleplay/android-developer/answer/12929029?hl=en))
- Tab **Events** postoji samo u nekim zemljama: među njima US, UK, Indija, Njemačka, Kanada, Brazil. ([Google, vrste](https://support.google.com/googleplay/android-developer/answer/12929029?hl=en))
- Prikaz bira algoritam; ne vide svi isto. ([Google, program](https://google.play/business/programs/promotionalcontent/))

### 1.5 Šta Google tvrdi o efektu

Sve ovo je Googleov marketing, nije nezavisno provjereno.

- Developeri s promotivnim sadržajem: medijan **+40 % za igre**, +25 % za aplikacije. ([Google, studija slučaja](https://google.play/business/case-studies/promocontentgames/))
- S isticanjem: „više nego dvostruko“ explore akvizicija u periodu isticanja; ~6.000 evenata, nešto više od pola s mjerljivim rastom, medijan +106 %. ([Google, program](https://google.play/business/programs/promotionalcontent/)) **Nama nedostupno** (isticanje).
- Pojedinačni primjeri: Erabit Studios +3300 % instalacija, Kooapps +220 % posjeta stranici. ([Google, studija slučaja](https://google.play/business/case-studies/promocontentgames/)) To su najbolji slučajevi, ne prosjek.

Naša realna procjena: bez isticanja kartica najviše pomaže onome ko već otvori našu stranicu (konverzija posjete u instalaciju). Ne očekivati veliki novi saobraćaj. Mjeriti u Play Consoleu poslije eventa.

### 1.6 Šta to znači za Merge Meadow

1. **Tip:** Time-limited event → Special za festival. Major update → New content za novu sezonu.
2. **Nikad Offer.** Pravila traže poruku o ograničenom vremenu i popust — kosi se s Pillarom 2 i nemamo kupovina.
3. **Jedna kartica u isto vrijeme.** Major update kartica (28 dana) i festival se ne smiju preklapati. Planirati kalendar (§ 4).
4. **Svaki festival nove slike i novi tekst.** Isti festival svake godine je OK u igri, ali kartica mora biti nova, ne „rutinska“. ([Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en))
5. **Event mora biti u buildu u produkciji prije početka.** Najlakše: datumi u buildu, build izađe 1–2 sedmice ranije, festival se sam upali (§ 3).
6. **Dostupan svima.** Festival od prvog runa poslije tutorijala; ako ne, opis kartice to kaže.

---

## 2. Eventi bez FOMO-a

### 2.1 Šta kažu smjernice i regulatori

- **UK ICO, Children's code, standard 13:** ne koristiti „nudge“ tehnike da dijete da više podataka ili ugasi zaštitu privatnosti. Preporuka: guranje ka dobrom (pauze) i alati kao pauza i snimanje usred igre. ([ICO, standard 13](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/age-appropriate-design-a-code-of-practice-for-online-services/13-nudge-techniques/))
  - Nacrt koda je izričito spominjao petlje nagrada („likes and streaks“) kao nudge. Nismo potvrdili da je to ostalo u konačnom tekstu. ([IAPP, sekundarno](https://iapp.org/news/a/ico-bans-use-of-nudge-techniques-in-new-draft-guidelines/))
  - ICO savjeti za dizajnere igara (2023): igra ne smije štetiti dobrobiti djeteta. ([ICO, vijest](https://ico.org.uk/about-the-ico/media-centre/news-and-blogs/2023/02/new-guidance-to-industry-issued-for-game-developers-on-protecting-children), [ICO, savjeti](https://ico.org.uk/for-organisations/childrens-code-hub/top-tips-for-games-designers-how-to-comply-with-the-children-s-code))
  - Zašto nas se tiče: PEGI 3, crtani stil, a u Play formi smo sami napisali da igra može privući djecu ([[06-production/play-console-sutra|play-console-sutra]] § 3).
- **EU CPC mreža (potrošačka zaštita), 2025:** principi o virtuelnim valutama u igrama. U zajedničkom stavu o Star Stable Online navodi „kupovinu kroz vremenski ograničene prakse“ kao pritisak koji može štetiti djeci. ([Evropska komisija, CPC](https://commission.europa.eu/topics/consumers/consumer-rights-and-complaints/enforcement-consumer-protection/coordinated-actions/social-media-online-games-and-search-engines_en))
- **EU Digital Fairness Act:**
  - Javna konsultacija 2025 navodi odbrojavanja kao primjer manipulativnog dizajna. ([Bird & Bird, sekundarno](https://www.twobirds.com/en/insights/2025/eu-–-consultation-on-the-digital-fairness-act))
  - Prijedlog zakona objavljen 11. 11. 2026. Pokriva virtuelne valute, loot boxove, pay-to-win i funkcije koje potiču pretjerano korištenje. Zabranjuje stalne poruke o oskudici („još malo ostalo“) radi utiska nestašice. ([Lewis Silkin, sekundarno](https://www.lewissilkin.com/insights/2026/11/12/come-on-now-play-fair-what-the-digital-fairness-act-means-for-video-games-102o9e6), [Pinsent Masons, sekundarno](https://www.pinsentmasons.com/out-law/analysis/digital-fairness-act-proposal-puts-video-game-monetisation-models-in-focus), [Game Developer](https://www.gamedeveloper.com/business/european-union-proposes-digital-fairness-act-which-could-have-major-effects-on-game-development))
  - Status: prijedlog, nije zakon. Službeni tekst nismo čitali (§ 7).
- **vzbv** (njemački savez potrošača, 2025): odbrojavanja i tajmeri iskorištavaju FOMO da igrač ne ode ili se vrati. ([vzbv, PDF](https://www.vzbv.de/sites/default/files/2025-04/25-03-11_Additional_information_vzbv_manipulative_design_online-games.pdf))
- **Google Play Families politika:** zabranjene „emocionalno manipulativne taktike“ za gledanje reklama ili kupovinu; Google može ukloniti aplikaciju zbog „pretjerano agresivnih komercijalnih taktika“. ([Google, Families](https://support.google.com/googleplay/android-developer/answer/9893335)) Važi samo za igre za djecu — mi smo 13+, ali je dobar putokaz.

### 2.2 Istraživanja

- **Zagal, Björk, Lewis (2013)** uveli su „playing by appointment“: igra te tjera da igraš po njenom rasporedu. ([arXiv 2412.05039](https://arxiv.org/pdf/2412.05039))
- **DarkPattern.games** ima vremenske obrasce: *Playing by Appointment* i *Daily Rewards* (nagrade koje kažnjavaju ako ne dođeš). ([Gigazine, sekundarno](https://gigazine.net/gsc_news/en/20251117-dark-pattern-game))
- **Frommel i Mandryk, CHI PLAY 2022** („Daily Quests or Daily Pests?“), 178 igrača: dnevne nagrade nekima motiviraju, drugima su FOMO ili obaveza. Pritisak je vezan za spoljašnju motivaciju, amotivaciju i opsesivnu strast. ([Utrecht, rad](https://research-portal.uu.nl/en/publications/daily-quests-or-daily-pests-the-benefits-and-pitfalls-of-engageme/), [deceptive.design, sažetak](https://deceptive.design/articles/daily-quests-or-daily-pests-the-benefits-and-pitfalls-of-engagement-rewards-in-games))

### 2.3 Primjeri iz igara (obrasci, ne sadržaj)

| Igra | Obrazac | Šta uzimamo | Izvor |
|------|---------|-------------|-------|
| Stardew Valley | Festivali su na isti dan svake godine. Dolazak nije obavezan. Propušten festival se vraća iduće godine. | Godišnji ritam; ništa ne blokira napredak. | [Stardew wiki](https://stardewvalleywiki.com/Festivals), [LootLore, sekundarno](https://lootlore-d2ce2.web.app/en/stardew-valley/guides/stardew-festivals-calendar-guide) |
| Animal Crossing: New Horizons | Sezonski eventi se vraćaju svake godine. Od 2.0 sezonski predmet koji imaš ostaje u katalogu i može se ponovo naručiti, ali samo u sezoni. | Povratak svake godine; „katalog“ pamti. Ali: kupovina samo u sezoni je i dalje blaga oskudica — mi idemo dalje. | [Nookipedia, sezonski eventi](https://nookipedia.com/wiki/Nook_Shopping_seasonal_event), [Nookipedia, lista](https://nookipedia.com/wiki/Event/New_Horizons) |
| Viridi | Besplatna sadnica svake sedmice; ništa se ne gubi ako ne dođeš. | Ritam bez kazne. | [App Store](https://apps.apple.com/us/app/viridi/id1107708818), [Gamezebo](https://www.gamezebo.com/reviews/viridi-review-wait-for-it/) |
| Duolingo | Niz dana, ali „streak freeze“ (do 2 opremljena) čuva niz kad propustiš dan. | Ublažavanje kazne. Za nas bolje: uopšte nema niza u eventu. | [Duolingo blog](https://blog.duolingo.com/how-duolingo-streak-builds-habit) |
| Kontra-primjer | Dnevni zadaci kao obaveza („tedious“). | Ne praviti dnevne zadatke za festival. | [PC Gamer](https://www.pcgamer.com/uk/daily-quests-arent-fun-theyre-tedious) |

### 2.4 Pravila za Merge Meadow (iz 2.1–2.3)

Radi:
- Datumi kao **običan tekst** („Mar 18 – Apr 7“), ne sat koji otkucava.
- **Ništa se ne gubi zauvijek.** Napredak u festivalu ostaje. Šta ne skupiš: iduće godine ili za coine u Shopu poslije festivala.
- Festival se **vraća svake godine**; to se kaže od prvog dana.
- Napredak ide **po runu**, ne po danu. Nema dnevnog limita, nema „dođi sutra“.
- Festival je dostupan **svima** od prvog runa poslije tutorijala.

Ne radi:
- Odbrojavanje („3 days left“), crvene tačke koje rastu pred kraj, „Last chance“.
- Push obavijest za kraj festivala.
- Niz dana (streak) u festivalu.
- Reklama za ubrzanje festivala („watch an ad for 2× festival seeds“).
- Ponude „samo tokom festivala“ u Shopu.

---

## 3. Remote config bez vlastitog servera

### 3.1 Opcije

| Opcija | Cijena | SDK / veličina | Privatnost / Data safety | Posao |
|--------|--------|----------------|--------------------------|-------|
| **A. Kalendar u buildu** (`data/events.json` u AAB-u, datum telefona) | 0 | 0 | Ništa ne ide s telefona → bez izmjene | S |
| **B. Statički JSON na GitHub Pages** + `HTTPRequest` | 0 (limit 100 GB/mj, sajt ≤ 1 GB) ([GitHub](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits)) | 0 — `HTTPRequest` je u Godotu ([Godot](https://docs.godotengine.org/en/stable/classes/class_httprequest.html)) | GitHub bilježi IP posjetioca radi sigurnosti ([GitHub](https://docs.github.com/en/pages/getting-started-with-github-pages/about-github-pages)) → dopuna politike privatnosti | S–M |
| **C. Firebase Remote Config** | do 100.000 fetch-eva dnevno besplatno (od 1. 9. 2026) ([Firebase, cijene](https://firebase.google.com/pricing)) | nativni Android SDK + Gradle + `google-services.json` ([Firebase, Android](https://firebase.google.com/docs/remote-config/android/get-started)); veličinu nismo potvrdili | Firebase installation ID → *Device or other IDs* ([Firebase, disclosure](https://firebase.google.com/docs/android/play-data-disclosure), [Google, Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)) + Firebase u politici | L |
| D. ConfigCat / Cloudflare | ConfigCat: besplatno 10 flagova, 5M preuzimanja/mj ([ConfigCat](https://configcat.com/pricing)); Cloudflare Workers: 100.000 zahtjeva/dan ([Cloudflare](https://developers.cloudflare.com/workers/platform/pricing/)) | ConfigCat: SDK; Cloudflare: samo HTTP | novi obrađivač podataka u politici | M |

Detalji o Firebaseu za Godot:
- **GodotFirebase** (GDScript, REST): auth, baze, storage. Remote Config nije naveden. ([GitHub](https://github.com/GodotNuts/GodotFirebase))
- **godot-firebase-android**: Analytics + Remote Config za Godot 4, ali 1 commit, 0 zvjezdica, stari Firebase BoM 33.7.0. ([GitHub](https://github.com/mrduyanhdao/godot-firebase-android)) Rizično.
- Klijentski REST poziv bez SDK-a nije dokumentovan. Javni REST API je za upravljanje šablonom. ([Firebase REST](https://firebase.google.com/docs/reference/remote-config/rest))
- Vrijednosti u Remote Configu vidi svaki igrač; ne stavljati tajne. ([Firebase](https://firebase.google.com/docs/remote-config))
- Zaključak: za nas bi to bio novi plugin kao `MeadowNotify` (L posao) samo da čitamo dva datuma. Ne isplati se.

### 3.2 Data safety po opciji

Google: „collect“ = podatak napušta telefon, i kad ga šalje SDK. Izuzetak je *ephemeral* obrada (samo u memoriji, samo za taj zahtjev). Približna lokacija iz IP-a se prijavljuje ako se izvodi. ([Google, Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en))

Danas već prijavljujemo: Approximate location, App interactions, Diagnostics, Device or other IDs ([[06-production/play-console-sutra|play-console-sutra]] § 4).

- **A:** nema izmjene.
- **B:** igra šalje samo običan GET (IP i user agent idu uz svaki HTTP zahtjev). Ne šaljemo ID ni podatke o igraču. Naše tumačenje: novi tip podatka ne treba; svi bliski tipovi su već prijavljeni. Google stranica ovaj slučaj izričito ne rješava. **Politiku privatnosti dopuniti** (igra preuzima kalendar eventa s GitHub Pages; GitHub bilježi IP). Vlasnik ponovo pregleda formular.
- **C:** *Device or other IDs* dobija svrhu *App functionality*; Firebase u politici privatnosti; vlasnik pravi Firebase projekat.

### 3.3 Preporuka

1. **Build 25: opcija A.** Datumi festivala su u buildu. Build izađe 1–2 sedmice prije festivala; festival se upali po datumu telefona.
2. **Kasnije, ako zatreba: opcija B** kao zamjena datuma (pomjeri ili otkaži festival bez novog builda). Fajl u `privacy/` folderu, isti GitHub Pages workflow (`privacy-pages.yml`). Timeout 5 s (Godot default je 0 = bez limita ([Godot](https://docs.godotengine.org/en/stable/classes/class_httprequest.html))). Ako nema mreže → kalendar iz builda.
3. **Ne Firebase.**
4. **Pomjeren sat na telefonu:** ne braniti se. Nagrade su samo kozmetika i ništa nije ekskluzivno, pa varanje nikome ne šteti.

---

## 4. Kalendar 2027

### 4.1 Datumi

Ekvinocij i solsticij (UTC; lokalni dan može biti dan ranije ili kasnije):

| Događaj | Datum 2027 (UTC) | Izvor |
|---------|------------------|-------|
| Martovski ekvinocij | 20. 3., 20:25 | [Star Walk](https://starwalk.space/en/news/E8BED818-3F11-23FC-95A5-4F47FBB3782D), [sunrisesunset.io](https://sunrisesunset.io/spring-equinox/) |
| Junski solsticij | 21. 6., 14:11 | [NWS / USNO](https://www.weather.gov/dvn/Climate_Astronomical_Seasons) |
| Septembarski ekvinocij | 23. 9., 06:02 | [Star Walk](https://starwalk.space/en/news/E8BED818-3F11-23FC-95A5-4F47FBB3782D) |
| Decembarski solsticij | 22. 12., 02:42 (u Americi 21. 12.) | [NWS / USNO](https://www.weather.gov/dvn/Climate_Astronomical_Seasons) |

Svjetski dani o prirodi (nisu vjerski):

| Dan | Datum | Izvor |
|-----|-------|-------|
| Međunarodni dan šuma | 21. 3. | [UNEP](https://www.unep.org/international-days) |
| Međunarodni dan Majke Zemlje | 22. 4. | [UN kalendar 2027](https://www.un.org/en/calendar-by-property/month/110558/2027-04) |
| Međunarodni dan zdravlja biljaka | 12. 5. | [UNEP](https://www.unep.org/international-days) |
| Svjetski dan pčela | 20. 5. | [FAO](https://www.fao.org/world-bee-day/home/en) |
| Međunarodni dan biološke raznolikosti | 22. 5. | [UNEP](https://www.unep.org/international-days) |
| Svjetski dan okoliša | 5. 6. | [UNEP](https://www.unep.org/international-days) |
| Pollinator Week (SAD, Pollinator Partnership) | 21.–27. 6. 2027 | [Pollinator Partnership](https://pollinator.org/pollinator-week) |
| Svjetski dan tla | 5. 12. | [UN](https://www.un.org/en/observances/world-soil-day) |

Napomena: na južnoj hemisferi su godišnja doba obrnuta (martovski ekvinocij je tamo jesen). ([Wikipedia, ekvinocij](https://en.wikipedia.org/wiki/Equinox)) Zato festival ne zvati „Spring Festival“, nego po cvijeću („Bloom“, „Sunflower“, „Frost“).

### 4.2 Prijedlog prozora (3 sedmice, četvrtak → srijeda)

| Event | Prozor 2027 | Uporište | Play kartica: slati između |
|-------|-------------|----------|----------------------------|
| **Bloom festival** (E5, prvi) | 18. 3. – 7. 4. | ekvinocij 20. 3., dan šuma 21. 3. | 17. 1. i 14. 3. (preporuka ~4. 3.) |
| Ljetni (pčele / sunce) | 17. 6. – 7. 7. | solsticij 21. 6., Pollinator Week 21.–27. 6. (alternativa: oko 20. 5., dan pčela) | 18. 4. i 13. 6. |
| Jesenji (sjeme / berba) | 16. 9. – 6. 10. | ekvinocij 23. 9. | 18. 7. i 12. 9. |
| Zimski (mraz / svjetlo) | 9. 12. – 29. 12. | solsticij 22. 12., dan tla 5. 12. | 10. 10. i 5. 12. |

Uz kalendar:
- **Jedan developer:** prve godine 1–2 festivala (Bloom + jesen), pa vidjeti podatke. Razmak ≥ 8 sedmica.
- **Jedna Play kartica u isto vrijeme** ([Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en)): Major update kartica za novu sezonu (28 dana) mora završiti prije 18. 3.
- **Featuring i Indie Corner:** paket na grani `claude/featuring-store-ad4e4d` (`build-23/featuring-store-paket.md`) predlaže Featuring nominaciju s željenim datumom **2027-03-18** i Indie Corner ~17. 1. – 17. 2. 2027. Bloom festival na isti dan znači da novi igrači iz isticanja odmah vide festival.

---

## 5. Preporuka za E5 „Bloom festival“

### 5.1 Trajanje

- **21 dan:** 18. 3. – 7. 4. 2027.
- Zašto ne 14 (kako piše u dizajnu): igrač koji igra 2–3 puta sedmično dobije 6–9 sesija umjesto 4–6. Manje pritiska.
- Zašto ne 28: kraće je posebnije, a ostaje više vremena za druge kartice i odmor developera.
- Ispod Play limita od 4 sedmice / 30 dana, pa kartica traje koliko i festival.

### 5.2 Šta nagrađuje — samo kozmetika

- **Strana u Journalu** sa 6 festivalskih cvjetova. Skupljanje je napredak sam po sebi.
- **Kozmetika** iz postojećih slotova (`cosmetics.json`): npr. tema polja / Homea, Pipov šešir, ukras staze (ako E2 stigne). Vlasnik bira 2–3 komada.
- **Bez coina, boostova i snage.** Balans ostaje isti za one koji ne igraju festival.
- **Ništa ekskluzivno:**
  - napredak ostaje zauvijek;
  - poslije festivala nedostajuća kozmetika ide u Shop za coine (coini se zarađuju igrom → Pillar 2 OK);
  - iduće godine isti cvjetovi + 1–2 nova.
- **Cilj težine:** stranica završiva u ~6–8 sesija normalne igre. Provjeriti u `economy_sim` prije builda.

### 5.3 Kako radi (kratko)

- Festivalsko sjeme se pojavljuje u svim runovima (prijedlog iz dizajna). Šansa po runu, ne po danu.
- Spajanje u Areni kao i inače; T3 festivalskog cvijeta upiše cvijet u Journal stranu.
- Nema dnevnog limita, niza dana ni zadataka „dođi sutra“.

### 5.4 Najava bez odbrojavanja

U igri:
- **7 dana prije:** u Journalu jedan red „Bloom Festival — from Mar 18“. Datum, ne odbrojavanje.
- **Prvi dan:** kartica / novost na Homeu, jednom: „The Bloom Festival is here. Festival seeds now bloom in every run.“
- **Strana festivala:** „Mar 18 – Apr 7 · Comes back every year · Nothing is lost“.
- **Zadnji dan:** ništa posebno. Nema „Last chance“, nema crvene tačke, nema push obavijesti.
- **Poslije:** jednom: „The festival flowers rest until next year. Your collection stays.“ + link na Shop kutak.
- Pipovi podsjetnici (G5, grana `claude/notifications`) se ne mijenjaju zbog festivala.

U Playu (kartica, primjer):
- Tagline (≤ 80): „Six festival flowers bloom across every meadow“.
- Opis (≤ 500): šta je novo, datumi kao činjenica, da se festival vraća i da se ništa ne gubi. Bez „hurry“, „limited“, „don't miss“.
- Slika 1920 × 1080 bez teksta: Pip među festivalskim cvijećem.

### 5.5 Tehnika

- Kalendar u buildu (opcija A, § 3.3). Build 25 izađe u produkciju do ~8. 3. 2027.
- Aptabase: dva događaja bez ID-a, npr. „festival viđen“ i „strana završena“. Data safety ostaje isti (App interactions je već prijavljen).
- Kad festival nije aktivan, igra izgleda kao danas.

### 5.6 Provjera Pillara 2

- Festival je besplatan, za sve, od prvog runa poslije tutorijala. ✅
- Nagrade samo kozmetika; ništa ekskluzivno. ✅
- Nema reklama ni ponuda vezanih za festival. ✅
- Nema pritiska vremenom (bez odbrojavanja, bez niza dana, bez push obavijesti za kraj). ✅

### 5.7 Pitanja za vlasnika

1. 21 dan ili 14 (dizajn)?
2. Koja 2–3 kozmetička komada?
3. Shop kutak poslije festivala za coine — da ili ne (ako ne: samo iduće godine)?
4. Datum: 18. 3. (uz Featuring) ili kasnije?
5. Play kartica za festival — da ili ne (treba slika 1920 × 1080 i kvadratna slika)?

Scope: E5 je u dizajnu označen „Kasnije (v2)“. Ako ide u build 25, prvo red u `scope-i-granice.md`.

---

## 6. Koraci u Play Consoleu — vlasnik radi sam

Agent ništa ne šalje i ne popunjava. Redoslijed za Bloom festival 2027:

1. **Do ~8. 3. 2027:** build s festivalom (kalendar u buildu) u produkciji, kroz `release-check.ps1`.
2. **Prije slanja:** provjeri da nijedna druga kartica (npr. Major update) nije aktivna 18. 3. – 7. 4.
3. Play Console → **Promotional content** → **Create**. ([Google, kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en))
4. Tip **Time-limited event → Special**. Početak 18. 3., kraj 7. 4. (≤ 28 dana). Zemlje: sve.
5. **Preview** po želji (do 14 dana prije).
6. Slike: glavna 1920 × 1080 bez teksta, kvadratna, opcioni YouTube video (unlisted, ugrađivanje dozvoljeno, bez monetizacije).
7. Tekst na engleskom: tagline ≤ 80, opis 100–500 znakova, bez natuknica i VELIKIH SLOVA. ([Google, smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en))
8. Opcija isticanja se vjerovatno neće ni pojaviti (nismo eligible) — ništa ne tražiti.
9. **Pošalji oko 4. 3.** (najranije 17. 1.; po Googleovoj preporuci najkasnije 14. 3.). Poslije slanja nema izmjena.
10. Prati status na stranici Promotional content. Ako je označeno: **Update and resubmit** (ide uživo ≥ 24 h poslije). ([Google, praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en))
11. Poslije festivala: pogledaj rezultate kartice u Play Consoleu i upiši ih uz ovaj dokument.
12. Samo ako se kasnije uvede opcija B (JSON na GitHub Pages): dopuniti politiku privatnosti i ponovo pregledati **Data safety**.

---

## 7. Šta nije provjereno

- Googleov PDF s pravilima promotivnog sadržaja nije pročitan (nečitljiv kroz alat).
- Dimenzije kvadratne slike i najduže trajanje ponude (Offer).
- Ista Google stranica kaže i „4 sedmice“ i „30 dana“ → preporuka ≤ 28 dana.
- Kako Play kartica prikazuje datum kraja igraču (to ne kontrolišemo).
- Konačan tekst ICO standarda 13 o nizovima dana (nacrt ih spominje).
- Službeni tekst Digital Fairness Act prijedloga (samo sažeci pravnih firmi).
- Stardew i Animal Crossing detalji su iz fan wikija, ne od izdavača.
- Veličina Firebase Remote Config SDK-a, tačan Remote Config red u Firebase disclosure tabeli, keš zaglavlja GitHub Pages.
- Level Up: nijedna stranica ne veže promotivni sadržaj za Play Games Services; to je odsustvo dokaza, ne izričita izjava.

## Izvori (glavni)

- Google Play: [kreiranje](https://support.google.com/googleplay/android-developer/answer/12932541?hl=en) · [smjernice](https://support.google.com/googleplay/android-developer/answer/12929944?hl=en) · [praćenje](https://support.google.com/googleplay/android-developer/answer/12932123?hl=en) · [vrste](https://support.google.com/googleplay/android-developer/answer/12929029?hl=en) · [deep linkovi](https://support.google.com/googleplay/android-developer/answer/15322603?hl=en) · [program](https://google.play/business/programs/promotionalcontent/) · [premium growth tools](https://google.play/business/guides/premium-growth-tools/) · [studija slučaja](https://google.play/business/case-studies/promocontentgames/) · [Level Up](https://google.play/business/levelup/) · [Families](https://support.google.com/googleplay/android-developer/answer/9893335) · [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
- Etika: [ICO standard 13](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/age-appropriate-design-a-code-of-practice-for-online-services/13-nudge-techniques/) · [EU CPC](https://commission.europa.eu/topics/consumers/consumer-rights-and-complaints/enforcement-consumer-protection/coordinated-actions/social-media-online-games-and-search-engines_en) · [vzbv](https://www.vzbv.de/sites/default/files/2025-04/25-03-11_Additional_information_vzbv_manipulative_design_online-games.pdf) · [Frommel i Mandryk](https://research-portal.uu.nl/en/publications/daily-quests-or-daily-pests-the-benefits-and-pitfalls-of-engageme/)
- Tehnika: [Firebase cijene](https://firebase.google.com/pricing) · [Firebase disclosure](https://firebase.google.com/docs/android/play-data-disclosure) · [GitHub Pages limiti](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits) · [Godot HTTPRequest](https://docs.godotengine.org/en/stable/classes/class_httprequest.html)
