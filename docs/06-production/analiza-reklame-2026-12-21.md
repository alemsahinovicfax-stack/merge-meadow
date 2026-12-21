---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, reklame, admob, analiza, build-21]
povezano:
  - plan-fix-tel-10
  - admob-setup
  - greske-katalog
  - analiza-poslije-builda-21
ai_sažetak: "Zašto build 20 nema nijednu reklamu: obje AdMob jedinice (Nagrađeni 7270218917, Međuprostorni 1774736691) napravljene su s uključenim „Partnersko licitiranje“ — služe samo za tuđe platforme za medijaciju, pa Google svaki zahtjev iz igre odbije s HTTP 403 i ne broji ga (0 zahtjeva). Kod igre radi. Popravka: 2 nove jedinice bez te kvačice + novi ID-evi u buildu 21 + provjera na emulatoru (200 umjesto 403)."
---

# Zašto nema reklama — analiza 2026-12-21

> Roditelj: [[06-production/_index|06-production]] · Plan popravke: [[plan-fix-tel-10#10d — reklame: ponovni pokušaj i dijagnostika|plan-fix-tel-10 § 10d]] · Tehnika: [[admob-setup]]
> Zahtjev vlasnika 2026-12-21: „detaljno mi to istraži … već je prošlo 4–5 dana od objave … mi nemamo ni te testne reklame“.

## Ukratko

**Uzrok je pronađen i dokazan.** Obje naše oglasne jedinice u AdMobu napravljene su (2026-11-03) s uključenom kvačicom **„Partnersko licitiranje“**. Kvačica glasi: „Ovu oglasnu jedinicu upotrebljavam za licitiranje u stvarnom vremenu na drugoj platformi za medijaciju (a ne u AdMobu)“. Takva jedinica radi samo preko tuđe platforme (AppLovin MAX, Unity LevelPlay …), a mi reklame tražimo direktno od AdMoba. Zato Googleov server **svaki** zahtjev iz igre odbije greškom **HTTP 403** i **ne upiše ga nigdje**. Odatle 0 zahtjeva u AdMobu od prvog dana.

- **Kod igre radi.** Plugin, pristanak (UMP), pokretanje SDK-a i slanje zahtjeva prolaze. Zahtjev stigne do Googlea s pravim ID-em aplikacije i jedinice, i tek ga onda Google odbije.
- **Čekanje ne pomaže.** Kvačica se ne može skinuti; Google piše: „You won't be able to change this setting after you create the ad unit.“
- **Popravka:** (1) u AdMobu napraviti **2 nove jedinice bez te kvačice** (2 minute), (2) **build 21** s novim ID-evima, (3) prije uploada provjeriti na emulatoru da Google vraća **200** (testna reklama) umjesto **403**. Build 20 se ne može popraviti bez novog builda, jer su ID-evi jedinica u kodu.

## Šta je provjereno

| # | Provjera | Rezultat |
|---|---|---|
| 1 | AdMob račun `pub-5130939300662754` (drugi Google nalog) — početna | „Vaš je račun odobren … posluživanje oglasa omogućeno“ |
| 2 | Aplikacija u AdMobu | „Merge Meadow: Cozy Flower Run“, `~6507142440`, **Spremno · Posluživanje oglasa omogućeno**, Google Play `com.mergemeadow.game`, 2 aktivne jedinice |
| 3 | Izvještaj „AdMob mreža“, **cijelo vrijeme** | **Nema nikakvih podataka** — nijedan zahtjev nikad nije upisan |
| 4 | Centar za pravila | „Trenutačno nema problema“ |
| 5 | Privatnost i poruke | GDPR (EGP/UK/CH): aktivno 1 · Države SAD-a: aktivno 1 |
| 6 | `app-ads.txt` | Na `https://alemsahinovicfax-stack.github.io/app-ads.txt` je ispravan (`google.com, pub-5130939300662754, DIRECT, f08c47fec0942fa0`, HTTP 200). AdMob piše „Još nema zahtjeva za oglase s datotekom app-ads.txt“ — potvrdit će ga sam kad krenu pravi zahtjevi. **Ništa ne treba mijenjati.** |
| 7 | Jedinica **Nagrađeni** `…/7270218917` → Uređivanje | **Partnersko licitiranje: označeno** (sivo, ne može se mijenjati) |
| 8 | Jedinica **Međuprostorni** `…/1774736691` → Uređivanje | **Partnersko licitiranje: označeno** (sivo, ne može se mijenjati) |
| 9 | Build 20 paket (manifest) | ID aplikacije tačan, dozvole `INTERNET`, `ACCESS_NETWORK_STATE`, `AD_ID`; svih 10 Poing dijelova registrovano; bez R8/minify (ništa se ne briše iz SDK-a) |
| 10 | Build 20 (release APK, versionCode 20) na emulatoru, logcat | vidi ispod — **403 na svaki zahtjev** |
| 11 | Kontrolni test: debug build (Googleove **testne** jedinice) na **istom** emulatoru | `mads/gma` → **200**, u odgovoru reklama (98 KB i 181 KB) — Google prima zahtjev. Naše jedinice: **403, 0 bajta**. Odbija se samo naše dvije jedinice. |

### Emulator: šta igra stvarno radi (build 20, Pixel 4 API 33)

Redom, iz logcata:

1. `GodotPluginRegistry: Initializing Godot plugin PoingGodotAdMob…` — plugin se učita (nije „stub“).
2. `UserMessagingPlatform … "IABTCF_gdprApplies":0` — pristanak riješen, reklame se smiju tražiti.
3. `GoogleMobileAds: This RequestConfiguration is configured as a test device.` — SDK pokrenut (emulator je za Google automatski testni uređaj).
4. `poing-godot-admob: loading rewarded ad` / `loading interstitial ad` — igra traži obje reklame odmah pri pokretanju (unaprijed).
5. `getconfig/pubsetting … client=ca-app-pub-5130939300662754` → **200**, odgovor potvrđuje `"app_id":"ca-app-pub-5130939300662754~6507142440"`. Google prepoznaje aplikaciju.
6. Pravi zahtjev za reklamom: `https://googleads.g.doubleclick.net/mads/gma?… client=ca-app-pub-5130939300662754 & slotname=7270218917 …` (i `slotname=1774736691`).
7. Odgovor: **`{"code":403}`**, prazno tijelo, zaglavlje `x-afma-test-request: true`.
8. Igra: `WARNING: AdMob rewarded load failed: HttpError(responseCode=403, responseMessage=)`, isto za interstitial. Ponavlja svakih 30 s, svaki put 403.

Na emulatoru se Google ponaša kao prema testnom uređaju: ispravna jedinica bi vratila **testnu reklamu (200)**. Naše jedinice ni tu ne prolaze. Isti zahtjev s telefona igrača ide na iste jedinice i dobije isti 403.

**Kontrolni test (12:41–12:44):** isti emulator, isti SDK, isti kod, samo Googleove testne jedinice (`ca-app-pub-3940256099942544`, `slotname=5224354917` / `1033173712`) → oba zahtjeva **200** s reklamom u odgovoru. Razlika je jedino u jedinicama.
Na ovom starom emulatoru se ni testna reklama poslije ne prikaže do kraja (WebView 109: `ssl_client_socket_impl … handshake failed`, pa SDK javi „No fill“). To je ograničenje emulatora, ne igre. Za provjeru je bitan odgovor servera (200 ili 403), a on je jasan.

**Šum emulatora (nije uzrok):** prvih ~6 minuta emulator je javljao `ERR_INTERNET_DISCONNECTED` i `Timed out waiting on /jsLoaded gmsg`. Uzrok je to što mu se Wi-Fi digao kasno (11:40), a ima 2 GB RAM-a i stari WebView 109 / Play services 23.18. Čim se mreža digla, SDK se učitao (`The jsLoaded GMSG has been sent`) i stigao do pravog zahtjeva → 403.

### Šta kaže Google

- **O partnerskom licitiranju** (AdMob pomoć, answer 12374519 / 12374122 / 12374993):
  - takve jedinice služe da Google učestvuje u aukcijama **drugih** platformi za medijaciju;
  - „You can only use partner bidding ad units in supported third-party mediation platforms as a bidding source“;
  - jedinica „won't show ads until“ se ne poveže u toj platformi;
  - „You won't be able to change this setting after you create the ad unit.“
- **Greške pri učitavanju** (developers.google.com/admob/android/ad-load-errors): HTTP 403 = „AdMob servers rejected the request.“
- **AdMob zajednica** (nit 479133156, 26.–29. 11. 2026) ima isti slučaj kao naš: aplikacija „Ready“, svaki zahtjev 403, u izvještajima 0 zahtjeva, testne jedinice rade, isto na telefonu i na emulatoru. Odgovor Product Experta, koji je autor označio kao rješenje: „If your app requests ads directly from AdMob, leave Partner bidding unchecked … If it was enabled by mistake, create a new ad unit with it unchecked, replace the ad unit ID in your app, and release an update.“

## Zašto prijatelj ima „Test Ad“, a mi ništa

- Prijateljeva aplikacija koristi **Googleove testne jedinice** (`ca-app-pub-3940256099942544/…`), ili mu je tvoj telefon upisan kao testni uređaj. Na testne jedinice Google **uvijek** vrati reklamu s natpisom „Test Ad“.
- Naš **release** build (Play) koristi **prave** jedinice, a njih Google zbog kvačice odbija. Zato nema ni prave ni testne reklame.
- Naš **debug** build koristi Googleove testne jedinice (`pick_ad_unit`) i u njemu „Test Ad“ radi. Kad stignu nove jedinice, tvoj telefon upisujemo kao testni uređaj, pa ćeš i na Play verziji vidjeti „Test Ad“ (sigurno za klik, bez kršenja pravila).

## Ispravka ranije procjene

U [[plan-fix-tel-10]] § 10d (2026-12-18) piše da je „No ad now“ poslije tapa vjerovatno **no fill** (malo oglašivača u BiH, filter „G“, „prvih 1–2 dana“). **To je bilo pogrešno.** No fill bi se u AdMobu vidio kao *zahtjevi > 0, pojavljivanja 0*. Tek je izvještaj s **0 zahtjeva** pokazao da zahtjev uopšte ne prolazi. Pouka je upisana u [[greske-katalog]] #93: kad AdMob pokazuje 0 zahtjeva, prvo pogledati odgovor servera u logcatu (emulator je dovoljan), ne nagađati fill.

## Isključeni uzroci

| Sumnja | Zašto nije |
|---|---|
| Plugin se ne učita u exportu (igra pala na „stub“) | Log: svih 10 Poing dijelova inicijalizovano, `loading rewarded ad` |
| Pristanak (GDPR/UMP) blokira | `gdprApplies 0`, a GDPR poruka je aktivna u AdMobu; dugme „Double“ je bilo aktivno |
| Pogrešan ID aplikacije / jedinice u kodu | Zahtjev nosi tačne `client`, `slotname` i app ID; Google ih prepoznaje (`pubsetting` 200) |
| Račun nije odobren / plaćanja / pravila | Račun odobren, serviranje omogućeno, Centar za pravila čist |
| `app-ads.txt` | Objavljen i tačan; nepotvrđen samo zato što nije bilo zahtjeva |
| Nema oglašivača (no fill) | Bilo bi *zahtjeva > 0*; mi imamo 403 prije aukcije |
| Filter „G“ | Smanjuje broj reklama, ali ne daje 403 (ide na PG po odluci 2026-12-18) |
| R8 / minify briše dijelove SDK-a | Minify isključen |
| Nova aplikacija „treba par dana“ | Prošlo 4–5 dana; uz 403 ne bi pomoglo ni 30 dana |

## Šta treba uraditi

### A. U AdMobu — odmah (ne zavisi od builda)

> ✅ **Urađeno 2026-12-21 (agent u browseru, uz dozvolu vlasnika „Napravi ih ti“):** obje nove jedinice su *Standardno* (provjereno na stranici uređivanja i u listi po vrsti posluživanja), sve vrste oglasa, donji prag eCPM-a „Optimizirao Google · Sve cijene“, bez ograničenja učestalosti. AdMob: „Može proteći do sat vremena prije nego što se oglasi počnu prikazivati u novim oglasnim jedinicama.“ ID-evi su upisani u `monetization_config.gd`.
>
> | Jedinica | Novi ID | Stari ID (partnersko licitiranje) |
> |---|---|---|
> | Rewarded direct (Nagrađeni) | `ca-app-pub-5130939300662754/7206790065` | `…/7270218917` |
> | Interstitial direct (Međuprostorni) | `ca-app-pub-5130939300662754/7733403673` | `…/1774736691` |

1. AdMob → **Aplikacije** → Merge Meadow → **Oglasne jedinice** → **Dodaj oglasnu jedinicu**.
2. **Nagrađeni** (Rewarded) → naziv npr. `Rewarded direct` → **Partnersko licitiranje: NE označavati** → Izradi.
3. Isto za **Međuprostorni** (Interstitial) → `Interstitial direct` → bez kvačice.
4. Zapisati 2 nova ID-a (`ca-app-pub-5130939300662754/…`) i dati ih agentu (nisu tajna).
5. Stare jedinice za sada **ostaviti** (ne smetaju). Mogu se ukloniti kad build 21 bude na Playu.
6. Nova jedinica obično počne raditi u roku od sat vremena (rijetko kasnije), pa je bolje da se napravi **prije** builda 21.

### B. Build 21 (dopuna § 10d)

1. `game/scripts/monetization/monetization_config.gd`: nova `ADMOB_REWARDED_ANDROID_PROD` i `ADMOB_INTERSTITIAL_ANDROID_PROD`.
2. **Provjera na emulatoru prije uploada:** release APK → logcat → `mads/gma` za obje prave jedinice mora vratiti **200 s reklamom u odgovoru** (emulator je testni uređaj, pa dobije testnu reklamu i na pravim jedinicama). Skripta `scripts/ads-emulator-check.ps1` (novo) ispisuje `ADS OK` / `ADS 403` / `ADS EMPTY`; ulazi u release proces kao ručni korak. Ova provjera bi ovaj problem uhvatila 2026-11-03.
   - Ne tražiti `onAdLoaded`: na `Pixel_4_API33` (WebView 109) ni Googleova testna reklama se ne učita do kraja (SSL greška u starom WebViewu). Ako zatreba puno učitavanje: novija slika emulatora s Play Storeom.
   - Cijeli krug na ovom laptopu (6 GB RAM) traje ~30 min: build ~15 min, instalacija ~5 min, start SDK-a ~5 min. Emulator ne pokretati dok radi Gradle.
3. **Razlog greške u Aptabase:** `ad_fail` s `r` = `http_403` / `no_fill` / `network` / `timeout` / `no_consent` (već planirano u 10d; dodati HTTP kod). Da je ovo postojalo, 403 bi se vidio u dashboardu prvog dana.
4. **Ponovni pokušaj s razmakom:** sad igra ponavlja zahtjev svakih 30 s zauvijek. Novo: 30 s → 1 min → 2 min → 5 min (gornja granica), a na povratku u igru ispočetka. Kod `403` isto, samo bez ponovnog „spama“.
5. **Testni uređaj:** tvoj telefon u AdMob → Postavke → Testni uređaji (ID oglašavanja s telefona). Tada build 21 iz interne grupe pokazuje „Test Ad“ na pravim jedinicama i vidimo da sve radi i na telefonu.
6. Ostatak 10d ostaje kako je planiran: živo dugme „No ad now“, ponovni pokušaj pristanka, `G → PG` + politika privatnosti, dijagnostika u „Your stats“.

### C. Poslije objave builda 21

- AdMob → Izvješća → AdMob mreža: **Zahtjevi > 0** u roku od par sati od prvih igrača na buildu 21.
- `app-ads.txt` status prelazi u „Potvrđeno“ (do 7 dana, piše AdMob).
- Dok igrači ne ažuriraju, build 20 i dalje dobija 403 (bezopasno, samo bez reklama). Play obično sam ažurira u par dana.

## Ostalo usput uočeno

- **Prvo učitavanje SDK-a** (Next-Gen 1.4.0) skida ~750 KB (`sdk-core-android.html`). Na sporom internetu to može trajati duže od našeg 8 s čekanja na tap. Zato je važno da reklama bude učitana unaprijed (već jeste) i da dugme oživi kad stigne (10d).
- SDK javlja `Google Play services out of date … Requires 243300000`, tj. želi Play services 24.33+. Na pravim telefonima se Play services ažuriraju sami, pa je to bitno samo za emulator.
- Poing 5.1.0 je zadnja stabilna verzija; postoji tek `5.2.0-nightly` (2026-12-18). Nadogradnja **nije potrebna** za ovaj problem.

## Izvori

- AdMob konzola (račun `pub-5130939300662754`), 2026-12-21: Početna, Aplikacije, Oglasne jedinice (uređivanje obje), Izvješća (AdMob mreža, cijelo vrijeme), Centar za pravila, Privatnost i poruke, app-ads.txt.
- Logcat emulatora, build 20 release APK, 2026-12-21 11:31–11:50.
- [About partner bidding](https://support.google.com/admob/answer/12374519) · [Create partner bidding ad units](https://support.google.com/admob/answer/12374122) · [Partner bidding FAQs](https://support.google.com/admob/answer/12374993)
- [Ad load errors (Android)](https://developers.google.com/admob/android/ad-load-errors)
- [AdMob Community: Approved Android app gets HTTP 403 on every ad request, test ads work](https://support.google.com/admob/thread/479133156/approved-android-app-gets-http-403-on-every-ad-request-test-ads-work?hl=en)
