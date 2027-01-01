---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, run, input, tap, settings, testovi]
povezano:
  - CHECKPOINT
  - integracija
  - input-touch
  - greske-katalog
  - P03-swipe-tap
  - mod-za-ljevake
ai_sažetak: "„Tap to move“ u runu je po defaultu uključen (vlasnik: tap lijevo / desno = Pip skoči lijevo / desno, dva palca naizmjenično), i za postojeće igrače koji prekidač nisu dirali; ručno isključeno ostaje isključeno (zastavica `tap_to_move_chosen`, katalog #430). Lekcije kretanja spominju tap i primaju ga van kartice (#431). Dva palca L-D-L-D do 60 ms između tapova = korak po tapu. Grana `claude/run-tap-default`."
---

# Sljedeći build — „Tap to move“ po defaultu

> **Grana:** `claude/run-tap-default`, napravljena od integracije `2bd8bff` (worktree `small-polish-0d1dcf`). Commitovi: `10364b2` (popravka #241 iz integracije, za smoke krug), `0b716ae` (kod + testovi), `4acb416` (bench), pa dokumentacija. Lokalna, nije pushana, master nije diran. Version code / name nisu dirani, `release-check.ps1` nije pokrenut, AAB nije pravljen. Pravi save vlasnika nije diran (svi testovi u scratch APPDATA).
>
> **Vlasnik (doslovno):** „kad kliknem na lijevu stranu ekrana (klik, ne povlačenje) da Pip skoči lijevo, a na desnu da skoči desno, tako da mogu klikati prstima lijevo-desno“.

## Ukratko

- Tap na lijevu / desnu polovinu polja u runu = jedna staza lijevo / desno, **bez uključivanja u Settings**. Swipe radi tačno kao prije (bench: iste staze i ista vremena).
- **Postojeći igrači:** tap se uključi svima koji prekidač nisu dirali. Ko ga je u Settings sam isključio, ostaje isključen.
- **Dva palca naizmjenično** (L-D-L-D): svaki tap je jedan korak, nijedan se ne gubi i nijedan ne duplira, i kad se dodiri preklapaju (dva prsta na staklu u isto vrijeme).
- **Lekcija prvog runa:** „Swipe left or right to change lanes, or tap either side. Try both ways!“ (i „Dodge!“: „Swipe or tap to a free lane.“). Bez novog prozora; tekst spominje tap samo kad je uključen.
- Pillar 2: nema veze s novcem, reklamama ni nagradama.

## 1. Default i migracija (katalog #430)

| Igrač | settings.cfg | Tap poslije ovog builda |
|---|---|---|
| Novi | nema fajla | **uključen** |
| Stari, nikad nije otvarao Settings | nema fajla | **uključen** |
| Stari, mijenjao muziku / vibraciju (build 22–24) | `tap_to_move = false`, bez zastavice | **uključen** — `_save` snima cijeli rječnik, pa ovo `false` nije njegov izbor |
| Stari, uključio tap ručno | `tap_to_move = true`, bez zastavice | uključen |
| Isključi ga u Settings poslije ovog builda | `tap_to_move = false`, `tap_to_move_chosen = true` | **isključen, zauvijek** (dok ga sam ne uključi) |

- Zastavica `tap_to_move_chosen` se postavlja **samo** dodirom prekidača „Tap to move“ (`settings_screen._on_toggle`). `UiSettings.tap_to_move_of` uzima snimljenu vrijednost samo uz nju; bez nje vraća uključeno. Migracija po vrijednosti ne bi radila (vidi #430).
- Na Playu je build 20 (produkcija) i 21 (interni test); prekidač je uveden u buildu 22, koji nikad nije otišao na Play. **Nijedan pravi igrač nema ručno isključen tap.** Jedini „stari izbor“ koji se gubi je vlasnikov na test buildu 22–24, ako ga je sam isključio — tad ga treba isključiti još jednom.
- `GameState.tap_to_move` je `true` od starta (prije nego što se settings.cfg učita).

## 2. Dva palca, brzo

Na Androidu prvi prst na staklu ima index 0, drugi index 1; pušten index se opet koristi. `Player` ima poseban potez po indexu, tap se okida na **puštanje**, a svaki korak kreće tween s trenutne x — pa novi tap usred skoka odmah ide dalje. Logika `player.gd` nije mijenjana (samo komentar).

Smoke §13 (`run_lane_swipe_smoke`, pravi `InputEventScreenTouch`, dva indexa, raspored u stvarnom vremenu):

| Ritam (period / dodir) | Dodiri | Očekivano | Rezultat |
|---|---|---|---|
| 170 / 80 ms, L-D × 4 | bez preklapanja | staze 0,1,0,1,0,1,0,1 | ✓ |
| 150 / 100 ms, L-D × 4 | bez preklapanja | 0,1,0,1,… | ✓ |
| 100 / 150 ms, L-D × 4 | **preklopljeni** (index 0 i 1 istovremeno) | 0,1,0,1,… | ✓ |
| 60 / 40 ms, L-D × 3 (brže od skoka) | bez preklapanja | 0,1,0,1,0,1 | ✓ |
| isti palac D × 3 sa staze 0 | — | 1, 2, pa zid | ✓ |

Svaki slučaj provjerava i da se korak desio baš na puštanju (faza „upL“ / „upR“) i da Pip na kraju stoji na x svoje staze.

## 3. Šta tap ne pomjera (tap_gate)

`run_controller._tap_allowed` (provjereno u smokeu §12 / §13):

- **HUD:** pojas do dna čipova (Level, Coin, Seed), pauze i Endless + 40 px. U modu za ljevake (#19, build 24 K11) pauza je lijevo — tap na nju ne pomjera Pipa, tap ispod pojasa radi.
- **Pauza, odbrojavanje poslije „Keep running“, kraj runa i Revive ponuda, ekran plijena:** ništa (stanja PAUSED / COUNTDOWN / ENDED, stablo pauzirano).
- **Vodič:** lekcije s dugmetom (tip, OK) pauziraju stablo → ništa. Lekcije koje čekaju potez (`run_swipe`, `run_obstacle`) primaju tap **van svoje kartice** (kartica + 16 px, tu je Skip) — katalog #431.
- **Pickupi** (grm, coin, sjeme) se kupe sudarom na stazi, tap ih ne dira; tap je samo drugi način promjene staze.
- **Q-14** (nagib sjemena s dva prsta) je u Areni (`merge_arena_controller`), ne u runu — `Player` tamo ne postoji, nema dodira između njih.
- Emulirani miš (`DEVICE_ID_EMULATION`) Android šalje uz prst 0 — ignoriše se, pa nema duplog koraka.

## 4. Lekcija

- „Swipe to move“: tekst kaže „…, or tap either side. Try both ways!“. Kartica stoji iznad Pipa (na 1080 px širine: y 1010–1370), pa tap iznad nje i ispod nje (palčevi, y ~1450) radi. Lekcija se završi kad Pip ode i lijevo i desno — swipeom, tapom ili mješovito. Tap na karticu ne radi ništa (smoke: lekcija ostaje, Pip stoji), Skip radi kao prije.
- „Dodge!“: „Logs and hay end the run. Swipe or tap to a free lane.“
- Isključen tap → stari tekstovi (bez „tap“). Naslovi isti. `text_clip_audit` i smoke-all pokrivaju dužinu teksta na kartici.

## 5. Analitika

- Postavka `tap_to_move` se **ne šalje** (nema je u `analytics_events.gd` ni u telemetriji runa), pa default ne mijenja nijedan broj direktno.
- **Ponašanje se mijenja:** s tapom je run lakši za neke igrače, pa zbirovi prolaza / padova po levelu (`p<n>` / `f<n>`), `first_fail` i `guide_skip` za lekciju „Swipe to move“ (tap sad završava lekciju) neće biti uporedivi s buildom 20 jedan na jedan. Kod poređenja dijeli po verziji aplikacije (`sys` u stampu).
- **Prijedlog za kasnije (nije urađeno):** brojač tap / swipe poteza po runu u dnevnom zbiru — da se vidi koliko igrača tap stvarno koristi i da li ga gase.

## 6. Testovi

Sve headless, `--audio-driver Dummy`, APPDATA = prazan scratch folder (pravi save nije diran), samo uz zeleni čuvar.

- **GUT `test_tap_to_move_default`** (novi, 11 testova / 29 provjera, pravi ConfigFile): 11 / 11. Pokriva default, novog igrača bez fajla, stari settings.cfg s `false` bez zastavice, zastavicu `false`, ručno isključeno / uključeno, snimanje + ponovno učitavanje (i kasniji pun save drugog snimača), `tap_to_move_of`, default u `GameState` i tekstove lekcija.
- **`run_lane_swipe_smoke`** (pravi `InputEventScreenTouch`, uz prst 0 i emulirani miš kao na Androidu): OK. Novo §13: default na startu, dva palca (tabela u § 2), mod za ljevake, lekcija (tap na karticu ništa; swipe desno + tap lijevo završi lekciju, ne kao Skip). §12: tap ne radi ni u stanju kraja runa / Revive i odbrojavanja.
- **`settings_screen_smoke`**: OK — čist settings.cfg → uključeno i nije „birano“; dodir prekidača → isključeno i birano; snimljeni settings.cfg ima `tap_to_move = false`, `tap_to_move_chosen = true`.
- **Mutacije** (svaka vraća jedan dio na staro ponašanje; test mora pasti — svih 5 pada):

| Mutacija | Šta vraća | Pao |
|---|---|---|
| `by_value` | migracija po vrijednosti (bez zastavice) | GUT 3 testa: stari fajl, zastavica false, `tap_to_move_of` |
| `default_off` | `DEFAULTS` tap isključen | GUT „on by default“ |
| `old_gate` | stari `tap_gate` (ništa za vrijeme lekcije) | smoke: tap lijevo u lekciji, lekcija ne završi |
| `no_card` | gate bez kartice | smoke: tap na karticu pomjeri Pipa |
| `no_chosen` | prekidač ne pamti izbor | `settings_screen_smoke`: isključeno se ne snimi |

- **Bench A/B** `run_lane_swipe_bench -- --old=<player.gd iz 2bd8bff>`:
  - 19 swipe gesta: stari = novi = novi s uključenim tapom — iste staze i isti 1. potez; `run_lane_swipe_bench OK`. Vrijeme druge staze (čeka Pipovo slijetanje u stvarnom vremenu) šeta 1–4 frejma i između starog i novog koda s istom logikom (dug potez 0 → 2: 200 / 267 ms), pa se ne poredi. Prva dva kruga su zbog toga lažno javila „RAZLIKA“ (tačno poređenje, pa tolerancija kašnjenja rasporeda); ispravljeno u `_same_moves`.
  - 8 tap gesta: stari = novi, sve staze i vremena ista; svaki korak u frejmu puštanja svog prsta (8 / 8, 6 / 6). Tap s pomakom 12 / 20 px radi, 30 px ništa (granica 24 px).
  - Trošak `_input`: 58–168 µs po tapu (pritisak + puštanje + emulirani miš), swipe 113–258 µs, u dva kruga; razlika stari / novi i između krugova je šum laptopa (logika `player.gd` ista). Ispod 0,2 ms po dodiru — ne vidi se u frejmu.
- **Puni GUT:** 755 / 755 (79 skripti; 2 orphana su od ranije, `test_ad_placements`).
- **Ciljani smokeovi (20, 1. 1. 2027): 20 / 20 OK.** Svi koji diraju run, vodič, postavke ili ljevake, plus run smokeovi koji šalju pravi dodir: `left_handed`, `reminders`, `run_pause_sound`, `rarity_marks`, `guide`, `guide_tap_through`, `guide_touch`, `run_revive_resume`, `run_near_miss`, `run_basket_back`, `run_golden_bush`, `run`, `run_pickups`, `run_hud_v2`, `run_redesign`, `run_head_contact`, `reduce_motion`, `notify_dots`, `settings_slider_touch`, `analytics_v2`. Prije toga po abecedi 4 / 4 OK (`activity_stats`, `ads_only_design`, `album_window`, `analytics_send`). Ukupno s dva tap smokea gore: 26 smokeova, 0 pada.
- **Ostala ~152 smokea nisu pokrenuta:** kapija čuvara je bila zatvorena skoro cijelu noć (slobodan RAM 1,1–1,75 GB, 2–4 Godota drugih sesija). Petlja ide jedan po jedan, s praznim saveom i ispisom u fajl s granicom 50 MB (`smoke-all.ps1` drži ispis u memoriji). Puni krug ostaje za integraciju prije `release-check`.

## 7. Odluke za vlasnika

1. **Prag tapa** `TAP_MAX_PX` = 24 px (~1,6 mm). Bench „tap s pomakom“ pokazuje da tap s pomakom 24–50 px nije ni tap ni swipe (ništa se ne desi). Ako na telefonu brzi tapovi palcem „ponekad ne rade“, sljedeći korak je 36 px (~2,4 mm) — swipe prag je 50 px, pa se ne bi sudarali.
2. **Vlasnikov test build:** ako je ranije sam isključio tap, poslije ovog builda je opet uključen (ne postoji zapis da je birao) — jednom ga isključiti ako mu ne treba.

## Povezano

- [[05-technical/godot/input-touch|input-touch]] § Tap to move
- [[05-technical/godot/greske-katalog|greske-katalog]] #430, #431
- [[06-production/build-22/P03-swipe-tap|P03-swipe-tap]] (uvođenje prekidača u buildu 22)
- [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]]
- [[06-production/sljedeci-build/integracija|integracija]]
