---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, monetizacija, reklame, rewarded, j2, build-24]
povezano:
  - dizajn-sljedeci-talas
  - analitika-v2
  - scope-i-granice
  - design-pillars
  - ekonomija-brojevi
ai_sažetak: "Build 24 (J2): „Free coins“ u Shopu (40 C po reklami, dnevni limit) i „×2 coins“ na sanducima Level Patha — u kodu, oba prekidača u data/ads/rewarded_spots.json ISKLJUČENA. Uključuje se kad igračeve rewarded reklame stižu u ≥ 70 % zahtjeva (nova mjerenja q_/x_ u summary). Model: spec kako je pisan ubrzava besplatne sezone 24–28 % ako igrač gleda sve — preporuka: Free coins 2 × 40 i ×2 samo na sanducima 5–15 (lista u data fajlu)."
---

# Dva nova rewarded mjesta (J2, build 24)

> **Zahtjev (2026-12-25, glavna sesija; vlasnik traži više zarade od reklama):** pripremiti § 8.3 iz [[../build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] ugašeno, kao kod [[tezina-levela|težine levela]]. Uključuje se kad [[../build-23/analitika-v2|analitika v2]] pokaže da reklame stižu.
>
> Roditelj: [[../_index|06-production]] · Povezano: [[../scope-i-granice|scope-i-granice]], [[../../01-vision/design-pillars|design-pillars]] (Pillar 2), [[../../02-design/ekonomija-brojevi|ekonomija-brojevi]].

## 0. Ukratko

- **„Free coins" u Shopu:** red na vrhu taba Looks. Igrač gleda reklamu i dobije 40 coina, najviše 3 puta po lokalnom danu (podesivo).
- **„×2 coins" na sanduku Level Patha:** sekundarno dugme ispod Claim. Poslije reklame se coini sanduka udvoje, a cvijeće ostaje isto.
- Oba prekidača su u `game/data/ads/rewarded_spots.json` i **isključena**. Dok su isključena, igrač ne vidi ništa novo, a AdManager odbija ta mjesta.
- **Prag za uključivanje** (§ 6): igračeve rewarded reklame stižu u **≥ 70 %** zahtjeva, na bar 300 zahtjeva. Mjeri se novim brojačima `q_` / `x_`, koje build 24 šalje i dok su mjesta isključena.
- **Model ekonomije** (§ 4): spec kako je napisan (3 × 40 i ×2 na svim sanducima) ubrzava besplatne sezone za 24–28 % ako igrač gleda svaku reklamu. **Preporuka pri uključivanju:** Free coins **2 × 40**, a ×2 samo na sanducima **5, 10 i 15**. Odluka 1 u § 8.

## 1. Pravila (Pillar 2)

| Pravilo | Kako je urađeno |
|---|---|
| Nagrada samo kad je reklama odgledana | coini se daju samo na `AdManager.rewarded_completed`. Kad igrač zatvori reklamu ranije (`not_earned`), nema ničega. |
| Reklama ne stigne → bez nagrade, ali s porukom | Red i dugme pokažu `No ad · Retry` (isti obrazac kao plijen, build 21). Tap traži ponovo. Kad reklama stigne unaprijed (`rewarded_ready`), dugme se vrati. Claim radi kao prije. |
| Bez pritiska i odbrojavanja | Nema tačke obavijesti, pulsa ni sata. Iskorišteno danas = siv red `Come back tomorrow`. ×2 je sekundarno dugme, mirnije od Claim. |
| Opciono, na prirodnoj pauzi | Shop i trenutak claima. Ništa se ne nudi prije kraja vodiča. Bez reklame igra daje isto što i danas. |
| Dupli tap | Dugme odmah pređe u „čeka" (dodir ne radi). Ako drugi zahtjev ipak stigne do AdManagera, dobije `busy`, a ekran zna da njegova reklama i dalje traje (`busy_placement`). |
| Nagrada se ne gubi | Dok reklama „×2" traje, Claim čeka. Bez toga bi Claim usred reklame potrošio sanduk, a odgledana reklama ostala bez nagrade. |
| Analitika po mjestu | `q_` zahtjevi, `x_` reklama nije stigla, `w_` nagrada, `o_` ponuda na ekranu, uz postojeće `r_` / `n_` (zarada), `ad_fail` {r, p}. |
| Remove Ads | ne dira rewarded (kao i do sada); u v1 se ionako ne prodaje |
| AdMob ID-evi | **Nepromijenjeni.** Isti rewarded ad unit kao Revive i dupli plijen; mjesto se razlikuje u igri (paid event nosi mjesto). Testovi koriste samo lažni backend i desktop stub. |

## 2. Kako radi u kodu

| Dio | Gdje |
|---|---|
| Prekidači i brojevi (`free_coins`, `chest_double`, `free_coins_amount`, `free_coins_daily`) | `game/data/ads/rewarded_spots.json` |
| Čitanje prekidača, dnevni brojač po lokalnom danu, save `free_coins` {day, count} | `RewardedSpots` (`scripts/monetization/rewarded_spots.gd`) |
| `free_coins_shown()`, `free_coins_left()`, `grant_free_coins()`, `chest_double_shown()`, `claim_level_reward(…, doubled)` (dodatni coini s izvorom `ad`), `note_ad_offer()` | `GameState` |
| Mjesta `free_coins`, `chest_double` i `REWARDED_PLACEMENTS` | `MonetizationConfig` |
| `placement_open()`: novo mjesto prolazi samo kad mu je prekidač uključen. Signal `rewarded_requested`, `busy_placement()` | `AdManager` |
| Red „Free coins" (ready · loading · none · done) | `ShopFreeCoinsRow` + `shop_screen.gd` |
| „×2 coins" ispod Claim, precrtan i dupli broj na čipu | `LevelPathRewardPopup` |
| Brojači `q_` `x_` `w_` `o_` po mjestu u `summary` | `AnalyticsEvents.note_rewarded`, `Analytics` |

- **Red „Free coins":** prvi u Looks, širok kao kartice, visok 140 px. Krem ploča, video oznaka, `Free coins` i `Watch a short video`, desno pilula `+40` s novčićem i ispod nje `3 / 3 today` (koliko je **ostalo** danas).
  - Nagrada leti postojećim letom novčića do coin čipa u headeru (kao berba), a pilula kratko pozeleni.
  - S Reduce motion ostaje samo promjena boje.
- **Sanduk:** `×2 coins` je bijelo sekundarno dugme s video oznakom. Poslije reklame:
  - dugme pokaže kvačicu;
  - coin čip pokaže stari broj precrtan i novi dupli, sa zlatnim `×2` (isti obrazac kao plijen);
  - poslije 0,55 s (Reduce motion 0,25 s) ide isti let u header.
- **Lokalni dan** je isti kao za dnevni sanduk (`GameState.today_key`). Pomjeranje sata na telefonu daje novi dan i kod dnevnog sanduka, pa se ovdje ne brani posebno: 40 coina nije vrijedno složenije zaštite.
- **Bez novog ad unita:** sva rewarded mjesta idu kroz isti AdMob unit, a mjesto se razlikuje u igri.
  - Za odvojen eCPM po mjestu u AdMob konzoli trebali bi novi unitovi (posao vlasnika, § 8 odluka 4).
  - Igra i bez toga šalje zaradu po mjestu (`r_` / `n_`).

## 3. Analitika

| Ključ u `summary` | Značenje | Kad |
|---|---|---|
| `q_<mjesto>` | igrač je tapnuo i zahtjev je krenuo | svako rewarded mjesto, **i staro** (double_loot, revive) |
| `x_<mjesto>` | reklama nije stigla ili nije prikazana (no_fill, network, timeout, http_*, no_consent, show_failed). Igračevo zatvaranje prije kraja se ne broji. | isto |
| `w_<mjesto>` | nagrada data (odgledano do kraja) | isto |
| `o_<mjesto>` | ponuda je bila na ekranu: red spreman u Looks (jednom po ulasku u Shop), ×2 na sanduku | samo nova mjesta |
| `r_` / `n_<mjesto>` | zarada i prikazi iz AdMob paid eventa (postoji od builda 23) | i za nova mjesta |

- **Dolazak reklame** = 1 − x / q. **Prihvat ponude** = w / o.
- Nema novih događaja: sve ide u postojeći `summary`, pa Aptabase budžet ostaje isti. `ad_fail` {r, p} ostaje kakav je i nosi i nova mjesta.
- Brojači `q_` / `x_` / `w_` idu i dok su nova mjesta isključena. Zato build 24 mjeri dolazak reklame na Revive i duplom plijenu prije nego što se išta uključi.

## 4. Ekonomija (model)

**Model:** `b24_economy_sim.py` iz dizajn grane, uz omotač koji dodaje Free coins dnevno i ×2 na sanducima. Pretpostavka je da igrač gleda **svaku** reklamu, što je gornja granica. Mjera je promjena dana do otključavanja Frost / Lantern / Amber, kao u dizajnu § 11.6, sa istim seedovima i 40 putovanja po profilu. ± je 95 % interval.

| Varijanta | casual | average | skilled | coini dnevno, dani 1–14 (casual / average) |
|---|---|---|---|---|
| bez reklama (osnova) | 22 / 43 / 62 dana | 16 / 31 / 44 dana | 7,5 / 15 / 23 dana | 566 / 866 |
| Free coins 3 × 40 (spec) | −15 % | −12 % | −1…−3 % | 716 / 1008 |
| Free coins 2 × 40 | −10…−11 % | −7…−8 % | −2…−3 % | 664 / 953 |
| ×2 na svim sanducima (spec) | −9…−10 % | −16…−18 % | −5…−16 % | 662 / 1083 |
| **oboje kao u specu** | **−23…−24 %** | **−27…−28 %** | −9…−19 % | 827 / 1310 |
| oboje, Free coins 2 × 40 | −19…−20 % | −24…−25 % | −11…−19 % | 776 / 1274 |
| Free coins 1 × 40 | −6…−7 % | −4…−5 % | ~0 % | 617 / 920 |
| ×2 samo na sanducima 5–15 | −7…−9 % | −7…−9 % | −6…−7 % | 650 / 955 |
| ×1,5 na svim sanducima | −5…−8 % | −7…−9 % | −8…−13 % | 629 / 971 |
| **Free coins 2 × 40 + ×2 na 5–15 (preporuka)** | **−18…−19 %** | **−15…−17 %** | −3…−9 % | 760 / 1063 |
| Free coins 1 × 40 + ×2 na 5–15 | −13…−14 % | −12…−13 % | −3…−9 % | 703 / 1009 |

- **Kriterij iz specа (§ 8.3):** besplatne sezone najviše −10 % dana za casual igrača koji gleda sve, inače 2 × 40. **3 × 40 ne prolazi (−15 %), 2 × 40 je na granici (−10…−11 %).** Svako mjesto posebno (2 × 40, ili ×2 na 5–15) prolazi; zajedno nijedna kombinacija ne ostaje u −10 % za igrača koji gleda **sve**.
- **×2 na sanducima** je veći zahvat nego što izgleda. Sanduci nose 4200 coina po putu (200 / 400 / 600 / 1000 / 2000), a average i skilled dolaze do velikih sanduka 20 i 25.
- **Paket builda 24** (zlatni grm, kombo, sjemenka sedmice) već troši budžet −10…−12 % (dizajn § 11.6). J2 ide **preko** toga.
- **U stvarnosti niko ne gleda svaku reklamu.** Coini iz reklama rastu srazmjerno prihvatu, pa je uz prihvat od 50 % efekat grubo upola manji: preporuka bi bila oko −9…−10 %. Pravi broj se vidi tek iz `w_` / `o_` (§ 6, korak 5).
- **Zašto ×2 samo na 5–15:** sanduci 20 i 25 nose 3000 od 4200 coina, i do njih dolaze baš igrači koji ionako najbrže napreduju. Na 5–15 je ×2 vidljiv svakom igraču koji pređe vodič, a ekonomiju pomjera upola manje.

## 5. Testovi

- **GUT `test_ad_placements.gd`:**
  - prekidači isključeni u podacima;
  - isključeno = nema reda ni dugmeta, AdManager odbije mjesto (`invalid_placement`), nema nagrade ni udvostručenja;
  - prije kraja vodiča ništa;
  - dnevni limit i novi dan; +120 kroz GameState i četvrta nula; save i stari / pokvaren save;
  - nagrada samo na odgledano (`not_earned` = ništa, nije `ad_fail`);
  - ×2: Claim čeka dok reklama traje, čip pokaže dupli broj, coini ×2, cvijeće ×1, jednom po sanduku;
  - igrač zatvori reklamu prije kraja → nema nagrade; sljedeća reklama se učita unaprijed i dugme se vrati na `×2 coins` (kao plijen). `No ad · Retry` se vidi samo ako ni ta ne stigne (katalog #180). Claim kao prije;
  - ×2 samo na sanducima iz `chest_double_levels` (sanduk izvan liste: nema dugmeta, nema udvostručenja);
  - reklama nije stigla → poruka, `ad_fail` s novim mjestom, Claim radi, `rewarded_ready` vraća dugme;
  - dupli tap = jedna reklama, jedna nagrada; `busy` ne gasi reklamu koja traje;
  - analitika `q_` `x_` `w_` `o_` i ključevi u `summary`;
  - AdManager javlja zahtjeve (zauzeto i isključeno se ne broji).
- **Smoke `rewarded_spots_smoke`:** desktop stub (lažna reklama) i **pravi dodir** (`InputEventScreenTouch`):
  - isključeno: nema reda ni ×2;
  - uključeno: red prvi i na ekranu; `No ad · Retry` i nazad; 3 tapa prstom (svaki s duplim tapom usred reklame) → +120 i `2 / 3`, `1 / 3`, pa `Come back tomorrow`; četvrti tap ništa;
  - sanduk: tap prstom na ×2 → coini ×2, cvijeće ×1; reklama nije stigla → `No ad · Retry` i Claim prstom = običan sanduk;
  - svi tekstovi staju (red 1032 px, dugme).
- **`text_clip_audit_smoke`:** u postavci uključuje oba mjesta, pa Shop ima red „Free coins". 92 ekrana i 1114 tekstova na 4 omjera, bez nalaza. Red crta tekst sam, pa audit ne vidi njegova slova; to provjerava `rewarded_spots_smoke` (`needed_width` ≤ 1032 px).

**Rezultati (2026-12-25, `-CleanSave -Workers 1`, jedan Godot proces):**

| Test | Rezultat |
|---|---|
| GUT `test_ad_placements.gd` | 16 / 16 (114 provjera) |
| GUT cijela svita | 326 / 326 (35 skripti, 2717 provjera) |
| `rewarded_spots_smoke` | OK (108 s) |
| `analytics_send`, `analytics_v2`, `economy_balance`, `level_path_swipe`, `loot_ad_retry`, `meta_hub_flow`, `save_persistence`, `shop_booster_guard`, `shop_cosmetic_buy`, `shop_nav`, `shop_open`, `shop`, `touch_scroll` | 13 / 13 OK |
| `level_path_smoke` | pada na provjeri s rokom „path should be open after 0,56 s", i na mirnoj mašini. Ista provjera pada i na osnovnom kodu (A/B u analitici v2). Verzija iz K1 grane (`claude/in-app-review-tech-1e71f2`, čeka stanje umjesto roka) na ovom kodu **prolazi** (42 s). |
| `text_clip_audit_smoke` (mjesta uključena) | OK (113 s) |
| `retention_forecast` unittest | 34 / 34 |
| Model ekonomije (`j2_sim.py`, 40 putovanja po profilu, isti seedovi) | § 4 |

Katalog: #180 (test očekuje `No ad` poslije reklame koju je igrač zatvorio) i #181 (novi smoke ne prevodi, a `smoke-all` javi samo `timeout`).

## 6. Kad i kako uključiti (uputstvo)

**Mjera — dolazak reklame:** 1 − `x` / `q` za **igračeve** zahtjeve na Revive i duplom plijenu (`q_double_loot` + `q_revive`, `x_…`). Ispisuje je čitač:
`python scripts/analytics/retention_forecast.py aptabase --csv export.csv` → sekcija „Rewarded po mjestu", red **Presuda**.

| Presuda | Uslov | Šta uraditi |
|---|---|---|
| `data` | manje od 300 zahtjeva, ili manje od 7 dana builda 24 | čekati |
| `fix` | u `ad_fail` ima `http_403` ili `invalid_request` | greška podešavanja AdMoba (katalog #93): prvo popraviti, pa mjeriti ponovo |
| `off` | dolazak < 50 % | ne uključivati; prvo medijacija (J5) ili drugi ad unit |
| `chest` | 50–70 % | uključiti samo `chest_double` |
| `on` | ≥ 70 % | uključiti oba |

**Zašto 70 %:**
1. To je uslov iz dizajna (§ 8.3), isti kao za medijaciju J5.
2. **Igrač:** kod 70 % igrač koji tri puta dnevno tapne „Free coins" vidi `No ad` u prosjeku 0,9 puta dnevno, i to često prođe na Retry (reklama se učitava unaprijed). Kod 50 % to je 1,5 puta od 3, pa red izgleda pokvareno. Dugme koje obeća nagradu pa je ne da ruši povjerenje (Pillar 2).
3. **Zarada:** novo mjesto zarađuje srazmjerno dolasku reklame. Novo mjesto ne diže dolazak, to radi samo medijacija ili drugi izvor reklama. Ispod 50 % novo mjesto uglavnom proizvodi čekanje (`timeout` do 8 s).
4. **Zašto ×2 već od 50 %:** neuspjeh tu košta malo. Claim je odmah tu, a sanduk se pojavi najviše 5 puta po sezoni. Red „Free coins" je mjesto na koje igrač dođe baš zbog reklame.
5. **Zašto 300 zahtjeva:** 95 % interval oko 70 % je tada otprilike ±5 poena, dovoljno da se 70 i 50 % razlikuju.

Brži, grublji signal odmah: AdMob konzola → izvještaj za rewarded unit → **stopa podudaranja** (match rate) zadnjih 14 dana. AdMob broji i učitavanja unaprijed i ponovne pokušaje, pa je njegov broj niži od onoga što igrač doživi. Ako je i on ≥ 70 %, presuda iz igre će skoro sigurno biti `on`.

**Kako uključiti:**
1. U `game/data/ads/rewarded_spots.json` staviti `"free_coins": true` i / ili `"chest_double": true`. Preporuka iz § 4 / § 8: `"free_coins_daily": 2` i `"chest_double_levels": [5, 10, 15]`.
2. Testovi: GUT (cijela svita) i smokei `rewarded_spots|loot_ad_retry|level_path|shop_smoke|text_clip_audit` (`-Workers 1`).
   - `test_switches_are_off_in_the_data` i prva provjera `rewarded_spots_smoke` tada **namjerno padnu**. U istom commitu promijeniti im očekivanje.
3. `scripts/ads-emulator-check.ps1` za nova mjesta mora završiti s `ADS OK`. Test reklame na emulatoru, **nikad** klik na pravu reklamu.
4. Uobičajen release: verzija, `release-check.ps1`, upload. Red u `play-uploads.md`: „J2 uključen (…)".
5. **Poslije 14 dana:**
   - prihvat `w_` / `o_` po mjestu;
   - `e_ad` u ekonomiji (koliko coina dolazi iz reklama);
   - zarada `r_free_coins` / `r_chest_double`;
   - dani do `season_unlock` u odnosu na build prije.
   Ako se besplatne sezone otvaraju > 10 % brže za igrače koji gledaju, spustiti `free_coins_daily` (3 → 2 → 1). Mijenja se samo data fajl.

## 7. Brojevi u kodu

| Konstanta / podatak | Vrijednost |
|---|---|
| `free_coins_amount` | 40 C po reklami |
| `free_coins_daily` | 3 dnevno (spec). Preporuka pri uključivanju: 2 |
| ×2 sanduka | coini sanduka (200 / 400 / 600 / 1000 / 2000), jednom po sanduku, samo u trenutku claima |
| `chest_double_levels` | sanduci na kojima se nudi ×2: `[5, 10, 15, 20, 25]` (spec). Preporuka pri uključivanju: `[5, 10, 15]` |
| interstitial | bez izmjene (1 na 3 Retry-ja, ≥ 3 min) |
| Claim čeka reklamu | najduže 8 s (`REWARDED_LOAD_TIMEOUT_SEC`) ako reklama nije učitana unaprijed |

## 8. Odluke za vlasnika

1. **Koliko pri uključivanju.** **Preporuka:** Free coins **2 × 40**, a ×2 samo na sanducima **5, 10 i 15**.
   - Spec kako je napisan (3 × 40, ×2 na svim) ubrzava besplatne sezone 24–28 % za igrača koji gleda sve. To je preko kriterija iz specа (−10 %) i iznad budžeta paketa builda 24 (−12 %).
   - Preporučena kombinacija: −18…−19 % za casual i −15…−17 % za average ako se gleda **sve**, grubo −9…−10 % uz realan prihvat od 50 %. Svako mjesto posebno ostaje u kriteriju specа.
   - Strožije: Free coins 1 × 40 + ×2 na 5–15 (−13…−14 % ako se gleda sve).
   - Podešava se u `rewarded_spots.json`: `"free_coins_daily": 2`, `"chest_double_levels": [5, 10, 15]`. Bez izmjene koda, ali ide u novi build.
   - Alternativa: spec kakav jeste, ako je zarada od reklama važnija od trajanja sadržaja.
2. **Prag 70 % / 50 %** (§ 6). **Preporuka: da.**
3. **`3 / 3 today` = koliko je ostalo**, a ne koliko je odgledano. **Preporuka: da.** Broj koji pada do nule je jasniji i ne poziva da se „skupi" do kraja.
4. **Poseban AdMob unit po mjestu** (za eCPM u konzoli). **Preporuka: ne sada.** Igra šalje zaradu po mjestu, a novi unit je novi ID i novi rizik (katalog #93). Posao vlasnika, ako zatreba.
5. **Mjesto reda:** na vrhu Looks, kako je u specu. CD može predložiti mjesto ispod tende za sve tabove (cd-brief-ui-paket § 3.1). **Preporuka:** ostaviti Looks dok ne stigne CD paket.

## 9. Šta ostaje

- **CD paket** (cd-brief-ui-paket § 3.1, komad A) nije stigao. Red i dugme su napravljeni iz postojećih komponenti.
- `ads-emulator-check.ps1` za nova mjesta: tek pri uključivanju (§ 6 korak 3). Ovdje se ne pali emulator.
- Pun `smoke-all` ide na integracionoj grani builda 24.
