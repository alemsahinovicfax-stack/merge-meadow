---
type: produkcija
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, uz, zvuk, pending, kapija, ciscenje, journal, collect-n, brojac-coina]
povezano:
  - plan-ugradnje
  - novi-zvukovi
  - u0b-shared
  - u4-journal
  - u1-seasons
ai_sažetak: "UZ · završni korak redizajna, dio zvuk + čišćenje: 4 nova efekta (journal_page, journal_season, collect_all, bloom_step) ostaju kakvi su i postaju konačni, skinut im je pending; ambijent Shopa (amb_shop_seasons) izbačen iz igre i kataloga (P3); kapija više ne javlja pending zvukove; obrisane 4 mrtve dev skripte redizajna; testovi i A/B. Dodatak #374: Collect N javlja hubu cijeli zbir na tap (show_harvest_series), brojač coina više ne skoči na novčanik pa nazad; novi journal_collect_hold_smoke."
---

# UZ · Završni korak — zvuk i čišćenje

Paket **UZ** iz [[04-experience/ui-redesign/plan-ugradnje|plana ugradnje]] (§ 6.8), dio koji je koordinator
dao ovoj sesiji: zvukovi s `"pending"`, čišćenje dev skripti redizajna i provjere. Grana `claude/redesign-uz`
od integracije `d370cae` (`claude/next-build-integration-wip`). Nije pushano.
Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · zvuk: [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]].

| commit | šta |
|---|---|
| `2834c13` | Zvukovi: 4 efekta bez `"pending"`, ambijent izbačen (katalog, generatori, OGG) |
| `d6b16f3` | Čišćenje: 4 mrtve dev skripte redizajna + `ui-redesign-capture.ps1` |
| `8798938` | Izvještaj, stanje u `novi-zvukovi.md` i § 6.8 plana |
| `043fc3e` | #374: brojač coina tokom „Collect N" (hub drži zbir od prvog cvijeta) + `journal_collect_hold_smoke` |
| commit s ovim dodatkom | Dodatak #374 u ovom izvještaju, review nota riješena |

## Zašto

Na `d370cae` je 5 zvukova redizajna imalo `"pending": "ui-redesign"`. Kapija (`release-check.ps1`, review
N-07) zato pada, osim s `-AllowPendingSounds`, a to je samo **probni** build. Takav build ne smije u produkciju.

## Urađeno

### 1. Zvukovi

| id | odluka | zašto |
|---|---|---|
| `journal_page` | **konačan**, ovaj fajl | Uvezan (U4: okret stranice, tab jahača). Kategorija `ui`, st150 −24,0 = cilj (−23, TRIM −1) |
| `journal_season` | **konačan**, ovaj fajl | Uvezan (U4: skok na poglavlje sezone). Vlasnikovo pitanje 5 → zadržan. `soft`, st150 −22,0 = cilj |
| `collect_all` | **konačan**, ovaj fajl | Uvezan (U4: „Collect N"). `reward`, st150 −16,0 = cilj, duck −6 dB / 1 s |
| `bloom_step` | **konačan**, ovaj fajl | Uvezan (U1: bina cvijeta T2 / T3, ne uz Reduce motion). Pitanje 6 → zadržan kao tih `ui` |
| `amb_shop_seasons` | **izbačen** iz igre i kataloga | Vlasnik je isključio ambijent Shopa (P3). Kod ga nikad nije puštao (`AudioManager` nema ambijent) |

- **Zašto bez novog zvuka:** svi su iz istog generatora (`sfx_gen.py`) i istih gradivnih blokova kao ostali
  efekti. Vlasnik je rekao „dobro je sve što tiče zvukova, ti izaberi po svom". Mjerenje je ponovljeno
  (`sfx_measure.py`, tabela niže): svaki je tačno na cilju kategorije i uz sestre, isti stil i dužina kao srodni.
- **Ponovo generisano** (`sfx_gen.py --only …`): isti `db` i dužina. WAV-ovi su isti bajt po bajt (nisu u diffu).
  Katalog: samo 4× `"pending"` manje i sekcija `"ambience"` manje. Ostalih 60 efekata i 24 teme nisu dirnuti.
- **Generatori:**
  - `sfx_gen.py`: 4 unosa bez `pending`, komentar kaže kad novi efekat dobija `pending` (dio koji još nije u
    igri) i da ga N-07 tada ne pušta u produkciju;
  - `ambience_gen.py`: unos s `"off"` (razlog) se ne pravi i izbaci se iz kataloga, a prazna sekcija
    `"ambience"` se briše. `--with-off` ga ipak napravi, s `"pending"` (za slušanje ili mockup `?amb=1`).
    Fajl tada treba vratiti u `game/` ručno i ne commitati.
- **Obrisano:** `game/assets/audio/ambience/shop_seasons.ogg` + `.import` (103 KB manje u AAB-u).
- **Dizajn kit ostaje kakav je:** `design/ui-redesign/kit/gen/audio_data.js`, `audio.js` i
  `shop-seasons/app.js` (`?amb=1`) i dalje pominju ambijent. To je istorija mockupa, igra ga ne čita.

**Odgovori na vlasnikova pitanja iz [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]]** (po preporuci
spec-a; vlasnik je prepustio izbor):

| pitanje | odluka | gdje je u igri |
|---|---|---|
| 1 Ambijent liste sezona | ne (P3) | izbačen (ovaj korak) |
| 2 Kupovina sezone za coine | `coins_spend` na potvrdu (+ `unlock` 0,3 s kasnije, U0b S2 B) | `shop_purchase_flow.gd:101`; besplatna `unlock` (`shop_page_seasons.gd:369`) |
| 3 Demo petlje (Merge Hint, Auto Merge) | tiho | pozornice (`merge_hint_stage.gd`, `ui/boosts/boost_stage*.gd`) nemaju `Sfx` |
| 4 Pečat „Complete" | tiho (claim ga pokriva) | `journal_page.gd` nema zvuk za pečat |
| 5 `journal_season` | zadržan | `journal_album.gd`, `collection_journal.gd` |
| 6 `bloom_step` | zadržan, tih (`ui`) | `season_sheet.gd:869`, `Sfx.bloom_step` |

### 2. Čišćenje dev skripti redizajna

Mapa svih 144 dev skripti koje nisu smoke: datum, reference u kodu, `scripts/`, docs i `design/`. Plus
provjera mrtvih `res://` putanja i poziva funkcija kojih više nema. Obrisano je samo ono što **ništa ne
koristi** (nijedan smoke, GUT, `smoke-all`, `release-check` ni runner u `scripts/`) **i** pokvareno je ili
jednokratno:

| fajl | zašto |
|---|---|
| `scripts/dev/ui_redesign_capture.gd` + `scripts/ui-redesign-capture.ps1` | Snimci starih ekrana prije redizajna (2026-12-25). Journal dio puca od U4 (`list_scroll`, `UiJournal.order_seasons` obrisan u U4-b; review-bug-security, u4-journal) |
| `scripts/dev/premium_motif_capture.gd` (+ `.uid`) | Čita stari kostur liste Journala (`_groups`, `_add_season`, `list_scroll`); puca od U4-a |
| `scripts/dev/boost_stage_arena_capture.gd` (+ `.uid`) | Jednokratno poređenje s mockupom (U3b); pokretao ga je `u3b-godot.ps1`, koji nije u repou. Nula referenci igdje |

- U `ui-redesign/_index.md` piše kako su stari snimci napravljeni i odakle se skripte vrate (`f658c73`).
  Komentar u `shop_look_card.gd` više ne pominje obrisanu skriptu.
- **Ostaci (§ 6.8 t. 3):** `SeasonPackCard`, `ShopCosmeticCard`, `ShopPremiumLookCard`, `CollectionJournalRow`
  i njihovi fajlovi se pominju samo u komentaru `shop_look_card.gd` (istorija: „zamjenjuje …"). U kodu igre
  nema `res://` putanje do fajla koji ne postoji. Izuzetak je `data/festival/festival.json` (build 25,
  `ui_journal.gd` ima rezervu). Nema osamljenih `.uid` / `.import` iz redizajna. Jedini je
  `addons/gut/menu_manager.gd.uid` iz 2026-09, GUT-ov.
- **Nije obrisano namjerno:**
  - `redesign_real_boosts_bench.gd` traži `scripts/dev/_u3b_old/` (stari kod za A/B, „ne commitati").
    Bez njega krug `home` samo ispiše „nema" i ide dalje.
  - Stare skripte drugih buildova (b22–b24 capture / bench) i dalje rade ili su dokumentovane u svojim
    izvještajima. Nisu dio redizajna.
- **Necommitani `.uid`** (28 fajlova koje svaki `--import` pravi za skripte bez `.uid` na integraciji, npr.
  `audio_burst_bench.gd.uid`, `test/unit/test_audio_voices.gd.uid`): nisu commitani. Glavni checkout i drugi
  worktreeji ih vjerovatno imaju kao necommitane fajlove s drugim UID-om. Commit bi tamo srušio
  `git pull --ff-only` („untracked working tree files would be overwritten"). Prijedlog: jedan commit na
  masteru, kad se glavni checkout očisti.

## Testovi

Sve headless, `--audio-driver Dummy`, scratch APPDATA, čist save za svaki smoke, ispis u fajl (kap 50 MB),
jedan po jedan, iza mm-watchdog kapije. Laptop je bio pod opterećenjem: 1–3 tuđa Godota, perf 98–125 %.
Kapija je oko 1,5 h bila rezervisana za integraciju (02:00–03:15), pa su testovi čekali.

- **GUT (cijeli):** **930 / 930**, 13 886 provjera (kod `d6b16f3`).
- **Korak kapije za zvukove** (samo on, ne cijeli `release-check`). `Get-PendingSounds` iz
  `scripts/release/release-rules.ps1` na katalogu: `d370cae` daje **5** (4 sfx + ambijent), UZ daje **0**.
  Kapija zato više ne traži `-AllowPendingSounds`. `release-gate-test.ps1 -Only rules`: **GATE TEST OK, 44
  provjere** (N-07: pending obori kapiju, bez njega prolazi).
- **`audio_smoke`, A/B katalog `d370cae` / UZ, po 2×:** sva 4 OK.
  - Prije: „4 pending sfx (not wired yet, call site not required)".
  - Poslije te linije nema, pa test sad traži poziv u kodu i za ova 4 zvuka, i nalazi ga.
  - Budžet **7 927 / 8 192 KB** u oba. OGG ambijenta test nikad nije brojao; iz AAB-a izlazi ~103 KB.
- **`audio_burst_bench`, A/B, po 2×:** bez razlike. Na koracima sa strogim ritmom sve je isto: played,
  najviše glasova, zbir dB i „kept" za fanfare. Gdje broj puštanja zavisi od vremena pod opterećenjem
  (rafal 15–20 ms, oluja), rasponi se preklapaju: npr. coin/20 ms prije 17 i 19 od 30, poslije 15 i 19.
  `Sfx.play` na glavnom threadu: medijan 184–230 µs u oba, p95 skače sa opterećenjem. Očekivano: runtime
  `pending` ne čita, a rafali ne sviraju nijedan od 4 zvuka.
- **Smokeovi zvuka i UI-ja (28, na UZ):** 27 OK iz prve. To su:
  - zvuk: `run_pause_sound`;
  - Journal: `journal_claim`, `journal_collect` (Collect 90, najviše 18 coina u zraku), `journal_detail`,
    `journal_visit`, `journal_book`, `journal_new_snapshot`, `collection_journal`, `touch_scroll_journal`;
  - Seasons: `season_sheet` (`bloom_step` za T2 i T3, bez njega uz Reduce motion), `season_sheet_review`,
    `season_shop_list`;
  - ostatak Shopa: `shop_shell`, `look_sheet`, `shop_looks_v2`, `shop_looks_v3`, `shop_booster_sheet`,
    `shop_support`, `touch_rail`;
  - hub i ostalo: `meta_hub_flow`, `season_home`, `home_layout`, `hub_coin_hold`, `daily_goals`,
    `text_clip_audit`, `coin_offers`, `iap_off`.
- **`boost_track_sheet_smoke`** (Boosts sheet, ne dira nijedan zvuk ni izmijenjen fajl): pada **samo na
  vremenu pripreme** pod opterećenjem.
  - Na UZ je prošao 3 od 5 puta. Padovi su imali 11 i 15 od ~500 koraka preko 12 ms, a dozvoljeno je 10,
    dok su radila 3 tuđa Godota.
  - A/B (katalog `d370cae` / UZ, naizmjenično, po 2×): sva 4 OK.
  - Najgori korak: prije 117 i 24 ms (s upozorenjem o vrhovima), poslije 6,6 i 5,7 ms.
  - Zaključak: treperi zbog opterećenja laptopa, nije od UZ. Vidi katalog niže.

**Mjerenje 4 zvuka uz srodne** (`sfx_measure.py --groups`, kako sviraju u igri: fajl × `db`):

| id | kat. | s | `db` | st150 / cilj | M max | TP | centroid | srodni (M max) |
|---|---|---|---|---|---|---|---|---|
| `journal_page` | ui | 0,53 | −14,8 | −24,0 / −24,0 | −27,5 | −15,8 | 1 624 Hz | `ui_swipe` −28,1 · `ui_tab` −28,2 · `ui_open` −27,6 |
| `journal_season` | soft | 0,94 | −9,0 | −22,0 / −22,0 | −25,0 | −10,0 | 1 792 Hz | `field_open` −25,0 |
| `collect_all` | reward | 1,06 | −7,7 | −16,0 / −16,0 | −18,9 | −8,7 | 2 361 Hz | `gift` −18,6 · `loot_double` −18,5 · `purchase_ok` −18,0 |
| `bloom_step` | ui | 0,41 | −10,8 | −23,0 / −23,0 | −28,1 | −11,8 | 1 338 Hz | `ui_tab` −28,2 · `reward_tick` −28,6 |

Sve je isto kao u [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]] (2026-12-27):
- st150 je tačno na cilju kategorije;
- momentary je unutar 1 LU od srodnih;
- true peak je najviše −8,7 dBTP;
- dužina je u rasponu srodnih.

Niko nije slušao na zvučnike. Mjereno je samo brojkama, kao i ranije.

## Dodatak: #374 · brojač coina tokom „Collect N"

Zadatak koordinatora poslije UZ-a, ista grana. Rupa je opisana u reviewu (`review-bug-security.md`,
„Sitnice bez ID-a (U4)") i u #362 (`u0b-shared.md`).

**Bug:** novčanik se podigne na tap. Prvi cvjetovi su letjeli bez knjigovodstva huba, a zadnji je tek
poslije (N − 1) × 90 ms javio cijeli zbir „u zraku". Svaki `refresh_top_bar` u tom razmaku je pokazao
pun novčanik. To rade promjena stranice, zatvaranje Settingsa i sletanje coina drugog claima. Kad krene
zadnji cvijet, brojač padne za zbir, pa opet raste.

**Popravka (`043fc3e`):**
- `MetaHubController.show_harvest_series(shots, coins, pieces, stagger_sec)`:
  - cijeli zbir ide u zrak odmah, na tap;
  - svaki cvijet nosi svoj iznos (tag komada `["coin", iznos]`), pa brojač raste cvijet po cvijet,
    kako koji sleti;
  - razmak između cvjetova vode **tajmeri huba**: ako Journal ode usred niza, zrak se ipak isprazni.
- Journal (`_fly_collect`) samo preda tačke i iznose. `_collect_piece` je obrisan.
- Komada po cvijetu je najviše onoliko koliko cvijet ima coina. U zraku je najviše N × per ≤ 24
  (stari let: 22 sa 5 cvjetova, 26 sa 6, review „usput").
- **Izgled:** novčići lete isto (isti ScatterBurst, 64 px, „tik" po komadu). Razlika je samo u brojaču:
  raste po cvijetu, a ne jednom na kraju.

**Test `journal_collect_hold_smoke` (novo):**
- 5 cvjetova aktivne sezone, Collect 210, pravi `InputEventScreenTouch` na dugme.
- `refresh_top_bar()` se zove **svaki frejm** dok let traje.
- Dva kruga: normalno i uz Reduce motion. Oba se vrte i kad prvi padne.
- Brojač (prikaz i cilj, `coin_count_state`) nikad ne smije:
  - pasti ispod stanja prije tapa;
  - ići nadolje;
  - preći novčanik.
- Na kraju mora biti tačno novčanik, `_harvest_air` 0 i nijedan komad u letu; najviše 24 novčića u zraku.

**A/B** (stari kod = `8798938`, novi = `043fc3e`; zamjena dva fajla, isti smokeovi, jedan po jedan):

| smoke | stari let | novi let |
|---|---|---|
| `journal_collect_hold_smoke` | **PADA 4 / 4** (normalno 306 → 100, cilj 310 → 100, zrak 210; RM krug, pušten u zadnjem: 310 → 100) | **OK 4 / 4**, brojač 100 … 310 bez pada, najviše 20 u zraku (RM 4) |
| `journal_collect_smoke` (Collect 90, RM krug) | OK 2 / 2 | OK 2 / 2 |
| `journal_visit_smoke` | OK 2 / 2 | OK 2 / 2 |

Na novom kodu prolaze i `hub_coin_hold_smoke`, `journal_claim_smoke`, `journal_detail_smoke`,
`collection_journal_smoke` i `touch_scroll_journal_smoke`. GUT je 930 / 930.

## Za katalog (#370–379, UZ)

Prijedlozi za `greske-katalog.md` (ne upisano: zajednički dokument, prenosi koordinator):

- **#370 — Zvuk za dio koji je otpao ostane „pending" zauvijek.** Ambijent Shopa (`amb_shop_seasons`) je
  vlasnik isključio (P3). Fajl i unos s `"pending"` su ipak ostali u katalogu i u AAB-u, a kapija (N-07) je
  zbog njih tražila probni build. Pravilo:
  - `pending` je samo za dio koji **dolazi**;
  - zvuk za dio koji je otpao izlazi iz kataloga i iz `game/`;
  - `ambience_gen.py` to sada radi sam (`"off": razlog`; `--with-off` ga napravi samo za slušanje).
- **#371 — `boost_track_sheet_smoke` treperi na vremenu pripreme pod opterećenjem.** Sa 3 tuđa headless
  Godota 11–15 od ~500 koraka pripreme pređe 12 ms, a dozvoljeno je 2 % (10). Sam ili uz jedan Godot
  prolazi. A/B pokazuje da nije od izmjene. Prijedlog:
  - kad padne samo ova provjera, ponovi je jednom;
  - ili dozvolu veži za opterećenje (`perf` iz mm-watchdog `state.json`);
  - dok se to ne uradi, pad samo na „prewarm steps over 12 ms" znači: pusti ponovo, kad je laptop miran.
- **#372 — Capture skripte bez smokea istrunu neprimijećeno.**
  - `ui_redesign_capture.gd` i `premium_motif_capture.gd` su pukle s U4 (čitaju stari kostur liste).
    Vidjelo se tek u reviewu, jer ih ništa ne pokreće.
  - Pravilo: paket koji briše funkciju ili node pretraži i `scripts/dev/*_capture.gd` / `*_bench.gd`.
  - Jednokratne capture skripte (poređenje s mockupom) brišu se na kraju paketa, a u izvještaju ostane
    commit iz kog se vraćaju.
- **#373 — Necommitani `.uid` se prave na svaki `--import`.** 28 skripti na integraciji nema `.uid` u gitu,
  pa ih svaki worktree napravi ponovo, svaki sa svojim UID-om. Commit bi srušio `git pull --ff-only` u
  checkoutu koji ih ima kao necommitane. Rješenje: jedan commit na masteru kad je glavni checkout čist
  (ili prvo obrisati necommitane `.uid` tamo).
- **#374 — Niz letova s jednim knjigovodstvom na kraju.** Collect N je prvim cvjetovima slao komade bez
  iznosa u zraku, a zbir je javljao tek zadnji cvijet. Brojač „novčanik minus zrak" je u razmaku
  pokazivao pun novčanik, pa padao.
  - Pravilo: cijeli iznos ide u zrak u istom frejmu u kom se upiše u novčanik, a svaki dio leta nosi
    svoj iznos.
  - Tajmere niza drži onaj ko drži knjigovodstvo (hub), ne ekran koji može nestati.
  - Test: `refresh_top_bar()` svaki frejm usred leta; brojač nikad ne ide nadolje.

## Šta UZ iz § 6.8 nije radio (nije bilo u zadatku ove sesije)

- t. 2: unosi paketa u `greske-katalog.md`, `changelog.md`, `_index` stranice i status plana → `zatvoreno`.
  To su zajednički dokumenti koordinatora.
- t. 4: pun `smoke-all` (ovdje je pušten ciljani skup: zvuk, Shop, Journal, Home, `text_clip_audit`).
- t. 5–6: prozori (FPS na pravim ekranima, 6 omjera, phone-like) i mjerenje veličine paketa.
- `release-check.ps1` u cjelini. Pušten je samo njegov korak za zvukove (`Get-PendingSounds`).
