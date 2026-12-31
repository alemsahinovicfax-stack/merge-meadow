---
type: mehanika
status: draft
milestone: M8
tags: [mehanika, run, prepreke, formacije, build-25, tezina, fair]
povezano:
  - dizajn-build-25
  - tezina-levela
  - dizajn-sljedeci-talas
  - design-pillars
  - scope-i-granice
ai_sažetak: "Spec B6 formacija prepreka za build 25 (bez koda): 12 formacija × 3 težine (lako / normalno / teško), svaka provjerena skriptom b25_formations_check.py (uvijek siguran put, nijedna zamka, na svakoj brzini); formacija svakih 14–35 s pa predah, isti broj redova u minuti; težina po levelu, Second wind (GameState.second_wind_step_of_run, #411) spušta težinu do nule formacija na mreži, a igrač „u formi“ dobija teško; plijen isti kao danas; nalaz: današnji nasumični tok na L25 ~4 puta po runu traži reakciju bržu od 0,10 s, pa i on dobija fer čuvar; effort ~5–6 dana, bez arta."
---

# Formacije prepreka (B6) — spec za build 25

> **2026-12-31, lokalna sesija `design-b25`.** Samo dizajn, bez koda igre. Godot nije pokretan.
> **Zahtjev vlasnika** (preko koordinatora): „svaki određeni period dođe niz precizno i isplanirano postavljenih prepreka i nagrada … ako igrač previše gine, da se olakša i da dobije lakše nizove prepreka … ne želimo nikoga zarobiti“.
> **Kod je čitan na** `claude/adaptive-difficulty` @ `5140ffd` (build 24, popravke reviewa i nova adaptivna težina #411). Sve linije su s tog commita.
> Ovaj dokument zamjenjuje kratki § 4.7 u [[dizajn-build-25]] (grana `cloud/design-b25`). Tamošnjih 5 formacija je ovdje: `gate`, `zigzag` = `slalom`, `stairs`, `double_gate` ≈ `checker`, `funnel`.
> Nije u scopeu dok vlasnik ne odobri build 25. Prije koda: red u [[scope-i-granice]] i plan builda.

**Alati uz ovaj dokument** (Python, nisu dio igre):
- `scripts/analytics/b25_formations_draft.json` — nacrt podataka svih formacija (isti format kao budući `game/data/run/formations.json`);
- `scripts/analytics/b25_formations_check.py` — provjera fer pravila, ritam, crteži (`--draw`) i mjerenje današnjeg nasumičnog toka (`--random N`).

---

## 0. Ukratko

- **12 formacija × 3 težine = 36 nizova.** Formacija je kratak, unaprijed nacrtan niz redova prepreka i nagrada (2–5 s). Svaki niz je provjeren skriptom: uvijek postoji siguran put, nema zamke, i na najmanjoj i na najvećoj brzini (§ 2).
- **Ritam:** formacija dolazi svakih 14–35 s, zavisno od levela, pa ide predah od najmanje 1,5 s. Ostatak runa je današnji nasumični tok. Broj redova u minuti ostaje isti kao u tabeli levela (§ 4).
- **Težina se prilagođava** (§ 5):
  - level bira osnovu (L3–9 lako, L10+ normalno);
  - Second wind spušta težinu. Stepenicu daje `GameState.second_wind_step_of_run()` (#411). Na mreži (stepenica 4) formacija nema uopšte;
  - igrač „u formi“ (6 čistih formacija zaredom i bez pada na ovom levelu) od L15 ponekad dobije teško.
- **Nagrade:**
  - novčići pokazuju siguran put;
  - sjeme je na kraju niza ili kao izazov po izboru;
  - grm iz rasporeda stoji na kraju niza.
  - Ukupan plijen je isti kao danas, kroz pravilo „duga“ (§ 6).
- **Nalaz:** današnji nasumični tok na L25 (bez pomoći) u prosjeku **4 puta po runu** traži reakciju bržu od 0,10 s. **~1 od 6 runova** ima prelaz koji se ne može proći ni savršeno. Zato i nasumični tok dobija isti fer čuvar (§ 2.4).
- **Effort:** ~5–6 dana (M+). Art ne treba, jer se koriste postojeće prepreke, novčići, sjeme i grm.

### 0.1 Odluke (koordinator: „odlučuj sam“)

| # | Odluka | Zašto | Vlasnik može promijeniti |
|---|---|---|---|
| F1 | 12 formacija × 3 težine u buildu 25 | dovoljno raznolikosti za L3–25 i Endless; više je posao za podešavanje | broj formacija (JSON) |
| F2 | Fer čuvar važi i za nasumični tok (prag 0,15 s), u posebnom commitu poslije formacija | danas L25 ima prelaze koji se ne mogu proći (§ 2.4) | prag u JSON-u |
| F3 | Plijen isti kao bez formacija (dva „duga“: pickupi i sjeme) | ekonomija builda 23–25 je kalibrisana; formacije ne smiju dati više | — |
| F4 | Teško samo igraču „u formi“ (6 čistih formacija zaredom, bez pada na ovom levelu, stepenica 0) | dobar igrač dobija izazov, a niko ne zapne zbog težeg niza | broj 6 i udio teškog (JSON) |
| F5 | Bez najave i bez nove naljepnice u v1 | formacija treba da djeluje prirodno; put pokazuju novčići | dodati poslije, ako analitika pokaže da igrači ne prepoznaju formacije |
| F6 | Prvi susret s formacijom je uvijek lako | igrač uči obrazac bez kazne | — |
| F7 | Formacije prate isti prekidač kao Second wind (`assist.second_wind`) | jedno mjesto za pomoć; isključen prekidač → stepenica 0 | — |
| F8 | Svaka formacija se zrcali lijevo ↔ desno u pola slučajeva | ljevaci i dešnjaci dobijaju jednako poteza na svaku stranu | — |

---

## 1. Šta igrač vidi

1. Run ide kao i danas.
2. Svakih ~15–35 s naiđe kratak niz koji izgleda „složeno“, na primjer cik-cak, hodnik, kapija ili stepenice. Novčići stoje tačno na sigurnom putu.
3. Na kraju niza je ponekad sjeme ili grm.
4. Poslije niza dolazi kratak mir (predah), pa opet nasumični tok.
5. Ako igrač padne u nizu, sve je kao i danas: pad, Revive ponuda, kraj runa.
6. Ako padne više puta zaredom na istom levelu, nizovi postaju lakši i rjeđi. Na mreži (7 padova) ih nema.

Nema teksta, odbrojavanja ni zvuka najave. Pillar 2 nije dotaknut: sve je besplatno, bez reklame, bez kupovine.

---

## 2. Fer pravila: siguran put

### 2.1 Model (iz koda)

| Činjenica | Vrijednost | Gdje |
|---|---|---|
| staze | 25 / 50 / 75 % širine (270 / 540 / 810 na 1080) | `ui_run.gd:396` `lane_x` |
| prelaz jedne staze | 0,12 s (tween, ease-out); dvije staze ~0,24 s | `player.gd:36` `LANE_TWEEN_DURATION` |
| Pip / prepreka (sudar) | 56 × 92 / 64 × 92 | `run_scene.tscn` (Player), `obstacle.tscn` |
| koliko red „drži“ Pipa | 184 px puta = 184 / v sekundi | iz visina sudara |
| brzina | 400 × `scroll_speed_mult` × (1 + `speed_ramp`)^(t / 15) | `run_controller.gd:631-638` |
| najmanji razmak redova danas | max(0,35 s, 366 px / v) | `run_controller.gd:1357` `_next_row_gap` |
| nalet (gust) | staza skoči 50 px × jačina (do 2,5) na svakoj stepenici brzine | `run_gust_fx.gd`, `ui_levels.gd:68-69` |

**Slobodno vrijeme** između dva reda = razmak − 184 / v. U njemu Pip mora preći d staza i još imati rezervu R:

| Težina | rezerva R | dvostruki potez (d = 2) |
|---|---|---|
| lako | 0,50 s | + 0,15 s |
| normalno | 0,35 s | + 0,15 s |
| teško | 0,25 s | + 0,15 s |

Ostati u istoj stazi ne traži reakciju.

### 2.2 Pravila (sva provjerava skripta, a u igri GUT)

1. **Red nikad ne zatvara sve 3 staze.** Jedna ili dvije prepreke po redu.
2. **Siguran put:** iz bilo koje sigurne staze prvog reda postoji put do kraja, s rezervom R za svaki prelaz.
3. **Nema zamke:** svaka sigurna staza do koje igrač može stići vodi dalje do kraja. Igrač ne može „izabrati pogrešno“ pa tek kasnije vidjeti da nema izlaza.
4. **Na svakoj brzini:** provjera ide na najmanjoj i najvećoj brzini gdje se ta težina pojavljuje i na Endlessu 10:00. Najgori slučaj je **najmanja** brzina, jer tamo red najduže „drži“ Pipa.
5. **Čuvar u igri:** razmak se u igri nikad ne skraćuje. Ako na trenutnoj brzini ne stigne, produži se: `gap_eff = max(gap, 184 / v + potez(d) + R)`. Tako je formacija fer i na brzini koju dizajn nije predvidio.
6. **Plijen:** novčić i sjeme nikad bliže od 170 px prepreci u istoj stazi (`CLEAR_PX`, `run_controller.gd:52`). Novčići i `*` sjeme su na sigurnom putu. Sjeme izazova (`?`) nije obavezno, a put po njega ima rezervu teškog niza (0,25 s).
7. **Grm:** najmanje 300 px od prepreke u susjednim stazama (`BUSH_FAIR_PX`).
8. **Ljevaci i dešnjaci:** svaka formacija se zrcali u pola slučajeva (F8). Mod za ljevake (`GameState.left_handed`, `game_state.gd:285`) mijenja samo HUD, ne staze. Formacija ne traži dodir u pojasu HUD-a (Pip je dole, `PLAYER_Y_RATIO 0,82`, `ui_run.gd:62`).
9. **Ne u:** prvom runu (tutorijal, `calm_start`, `run_controller.gd:1347`), vodiču, 5 s poslije Revivea (2,5 s ubrzanja + 2,5 s), zadnjih `D + predah + 3 s` levela (cilj), i preko trenutka naleta (§ 4.3).

### 2.3 Rezultat provjere (`b25_formations_check.py`, levels.json s `5140ffd`)

Najmanja rezerva najgoreg izbora igrača (adversarno), u sekundama. „∞“ = niz se prolazi bez ijednog poteza.

| Formacija | lako | normalno | teško |
|---|---|---|---|
| Kapija | ∞ | ∞ | ∞ |
| Talas | 0,68 | 0,41 | 0,28 |
| Staza novčića | 0,68 | 0,41 | 0,28 |
| Hodnik | ∞ | ∞ | ∞ |
| Grm na kraju | ∞ | 0,41 | 0,28 |
| Slalom | 0,68 | 0,41 | 0,28 |
| Šahovnica | 0,68 | 0,41 | 0,28 |
| Stepenice | 0,78 | 0,46 | 0,33 |
| Izazov sjemena | ∞ (izazov ≥ 0,25) | ∞ (izazov ≥ 0,25) | ∞ (izazov ≥ 0,25) |
| Lijevak | 0,68 | 0,42 | 0,28 |
| Račvanje | ∞ | ∞ | 0,28 |
| Prebacivanje | 0,81 | 0,40 | 0,26 |
| **Najmanje** | **0,68** | **0,40** | **0,26** |

Sve 36 prolaze sva pravila iz § 2.2. Skripta ima i samotest: hvata red od 3 prepreke, pretijesan dvostruki potez i zamku.

### 2.4 Nalaz: današnji nasumični tok nije uvijek fer

`b25_formations_check.py --random 3000` je imitacija `_spawn_obstacle_row` + `_next_row_gap` (`run_controller.gd:1357-1392`). Igra je **optimistično** modelirana: igrač je uvijek u najboljoj stazi, a pickupi, grmovi i nalet nisu uračunati, pa je stvarno stanje gore.

| Level | stepenica Second winda | prelaza po runu | nemoguće | rezerva < 0,10 s | < 0,20 s | po runu: nemoguće / < 0,10 s |
|---|---|---|---|---|---|---|
| L10 | 0 | 43 | 0 % | 0 % | 0 % | 0 / 0 |
| L15 | 0 | 71 | 0 % | 0 % | 0 % | 0 / 0 |
| L20 | 0 | 122 | 0 % | 0,24 % | 1,4 % | 0 / 0,29 |
| L20 | 1 (−25 %) | 91 | 0 % | 0 % | 0 % | 0 / 0 |
| L25 | 0 | 173 | 0,10 % | 2,3 % | 13,6 % | **0,17 / 3,9** |
| L25 | 1 (−25 %) | 134 | 0 % | 0,68 % | 4,1 % | 0 / 0,91 |
| L25 | 2 (−45 %) | 98 | 0 % | 0 % | 0,05 % | 0 / 0 |
| L25 | 3–4 (bez parova) | 53 / 8 | 0 % | 0 % | 0 % | 0 / 0 |

- Uzrok: dva para zaredom ostave suprotne staze slobodne (lijevo, pa desno), a razmak je na L25 samo 0,47 s (366 px / 776 px/s). Pip mora preći 2 staze dok red još „drži“ 0,24 s.
- Second wind #411 ovo već rješava od stepenice 2 (3 pada). Ali igrač bez pomoći na L25 i dalje gine na prelazu koji se ne može proći, i to broji kao „svoj“ pad.
- **Fer čuvar za nasumični tok (F2):** u `_spawn_obstacle_row` (`run_controller.gd:1375`) poslije izbora staza provjeri prelaz od prošlog reda istom formulom (`RunFairGuard`, § 8):
  1. ako je rezerva < 0,15 s, prvo izbaci drugu prepreku para;
  2. ako i to ne pomaže, odgodi red za razliku do 0,15 s.
- **Efekat:** dira samo ~2–4 % redova na L25 (< 0,10–0,15 s) i ~0,3 % na L20. Malo olakša L20–25 bez pomoći. Poslije uključivanja ponovo pokrenuti `b24_level_calib.py --n 1000 --levels 15-25` i po potrebi pomjeriti `second_wind_steps`.

---

## 3. Biblioteka: 12 formacija × 3 težine

**Legenda crteža:** ekran kako ga igrač vidi. Gore je daleko, dole je Pip. Kolone su lijevo / sredina / desno. Desno je vrijeme u sekundama od prvog reda, za takt te težine.

- `[#]` kamen ili panj (par se crta kao jedan predmet, kao danas: `_decorate_pair`, `run_controller.gd:1281`)
- `o` običan pickup (najčešće novčić, sjeme po istoj šansi kao danas)
- `*` sjeme na sigurnom putu · `?` sjeme izazova (po izboru) · `(grm)` grm iz rasporeda (obični ili zlatni)
- `·` prazno

| # | Id | Ime | Od levela | Uči | Redova (L / N / T) | Traje (L / N / T) | Nagrade |
|---|---|---|---|---|---|---|---|
| 1 | `gate` | Kapija | 3 | kroz sredinu | 1 / 2 / 3 | 1,8 / 2,2 / 2,2 s | novčići u sredini, sjeme (N, T) |
| 2 | `wave` | Talas | 4 | prepreka putuje, ti bježiš | 3 / 5 / 5 | 3,0 / 4,0 / 3,4 s | novčići na drugoj strani, sjeme (T) |
| 3 | `coin_trail` | Staza novčića | 4 | prati novčiće | 3 / 4 / 5 | 3,0 / 3,1 / 3,4 s | 3–5 novčića u nizu |
| 4 | `corridor` | Hodnik | 6 | ostani mirno | 2 / 3 / 4 | 1,8 / 2,2 / 2,6 s | novčići u stazi, sjeme (T) |
| 5 | `bush_finale` | Grm na kraju | 7 | čist prolaz → nagrada | 1 / 2 / 3 | 1,8 / 2,2 / 2,6 s | grm iz rasporeda (zlatni ako je na redu) |
| 6 | `slalom` | Slalom | 8 | ritam lijevo-desno | 3 / 4 / 6 | 3,0 / 3,1 / 4,1 s | novčić pokazuje sljedeću stazu, sjeme (T) |
| 7 | `checker` | Šahovnica | 9 | sam biraš stranu | 3 / 4 / 5 | 3,0 / 3,1 / 3,4 s | novčići na obje strane, sjeme (T) |
| 8 | `stairs` | Stepenice | 10 | kreni na vrijeme, u istom smjeru | 3 / 4 / 5 | 3,2 / 3,3 / 3,6 s | novčići na stepenicama, sjeme (T) |
| 9 | `seed_dare` | Izazov sjemena | 11 | rizik za nagradu, po izboru | 2 / 3 / 4 | 2,6 / 4,0 / 5,0 s | 1–3 sjemena izazova |
| 10 | `funnel` | Lijevak | 12 | široko pa usko | 2 / 4 / 5 | 3,0 / 3,1 / 3,4 s | novčići, sjeme (N) |
| 11 | `split` | Račvanje | 13 | izbor puta: novčići ili sjeme | 2 / 3 / 4 | 1,8 / 2,2 / 2,6 s | lijevo novčići, desno sjeme |
| 12 | `switch` | Prebacivanje | 14 | dvostruki potez s kraja na kraj | 2 / 3 / 4 | 2,4 / 2,9 / 3,5 s | novčići na krajevima, sjeme (T) |

Takt (sekunde između dva reda prepreka): lako 1,2–1,6 · normalno 0,9–1,15 · teško 0,75–1,1. Crteži ispod su napravljeni iz `b25_formations_draft.json` (`b25_formations_check.py --draw`), pa su tačno ono što je provjereno.

#### Kapija (`gate`) — kroz sredinu
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | ·  *  ·   |  2.2
                     | ·  *  ·   |  2.2   | ·  ·  ·   |  1.9
                     | ·  ·  ·   |  1.8   |[#] · [#]  |  1.5
| ·  o  ·   |  1.8   | ·  o  ·   |  1.4   | ·  o  ·   |  1.1
| ·  ·  ·   |  1.2   |[#] · [#]  |  0.9   |[#] · [#]  |  0.8
| ·  o  ·   |  0.6   | ·  o  ·   |  0.5   | ·  o  ·   |  0.4
|[#] · [#]  |  0.0   |[#] · [#]  |  0.0   |[#] · [#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Talas (`wave`) — prepreka putuje preko staza, ti bježiš na drugu stranu
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                     | ·  ·  o   |  4.0   | ·  *  ·   |  3.4
                     |[#] ·  ·   |  3.6   |[#] ·  ·   |  3.0
                     | o  ·  ·   |  3.1   | o  ·  ·   |  2.6
                     | · [#] ·   |  2.7   | · [#][#]  |  2.2
| o  ·  ·   |  3.0   | o  ·  ·   |  2.2   | ·  o  ·   |  1.9
| ·  · [#]  |  2.4   | ·  · [#]  |  1.8   | ·  · [#]  |  1.5
| ·  ·  o   |  1.8   | ·  ·  o   |  1.4   | ·  ·  o   |  1.1
| · [#] ·   |  1.2   | · [#] ·   |  0.9   |[#][#] ·   |  0.8
| ·  ·  o   |  0.6   | ·  ·  o   |  0.5   | ·  ·  o   |  0.4
|[#] ·  ·   |  0.0   |[#] ·  ·   |  0.0   |[#] ·  ·   |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Staza novčića (`coin_trail`) — prati novčiće, oni pokazuju siguran put
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | ·  ·  o   |  3.4
                                          |[#][#] ·   |  3.0
                     | ·  o  ·   |  3.1   | ·  o  ·   |  2.6
                     |[#] ·  ·   |  2.7   |[#] · [#]  |  2.2
| ·  o  ·   |  3.0   | o  ·  ·   |  2.2   | o  ·  ·   |  1.9
|[#] ·  ·   |  2.4   | · [#][#]  |  1.8   | · [#][#]  |  1.5
| ·  o  ·   |  1.8   | o  ·  ·   |  1.4   | o  ·  ·   |  1.1
| ·  · [#]  |  1.2   | ·  · [#]  |  0.9   | ·  · [#]  |  0.8
| ·  o  ·   |  0.6   | ·  o  ·   |  0.5   | ·  o  ·   |  0.4
|[#] ·  ·   |  0.0   |[#] ·  ·   |  0.0   |[#] · [#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Hodnik (`corridor`) — ostani mirno u svojoj stazi dok se oko tebe sve mijenja
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | *  ·  ·   |  2.6
                                          | · [#] ·   |  2.2
                     | o  ·  ·   |  2.2   | o  ·  ·   |  1.9
                     | · [#][#]  |  1.8   | · [#][#]  |  1.5
| o  ·  ·   |  1.8   | o  ·  ·   |  1.4   | o  ·  ·   |  1.1
| · [#] ·   |  1.2   | · [#] ·   |  0.9   | · [#] ·   |  0.8
| o  ·  ·   |  0.6   | o  ·  ·   |  0.5   | o  ·  ·   |  0.4
| · [#][#]  |  0.0   | · [#][#]  |  0.0   | · [#][#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Grm na kraju (`bush_finale`) — čist prolaz vodi do nagrade
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | (grm)     |  2.6
                                          | ·  ·  ·   |  2.2
                     | (grm)     |  2.2   | ·  o  ·   |  1.9
                     | ·  ·  ·   |  1.8   |[#] · [#]  |  1.5
| (grm)     |  1.8   | o  ·  ·   |  1.4   | o  ·  ·   |  1.1
| ·  ·  ·   |  1.2   | · [#][#]  |  0.9   | · [#][#]  |  0.8
| ·  o  ·   |  0.6   | ·  o  ·   |  0.5   | ·  o  ·   |  0.4
|[#] · [#]  |  0.0   |[#] · [#]  |  0.0   |[#] · [#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Slalom (`slalom`) — ritam lijevo-desno, jedna staza po potezu
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | *  ·  ·   |  4.1
                                          | · [#][#]  |  3.8
                                          | o  ·  ·   |  3.4
                                          |[#] · [#]  |  3.0
                     | ·  ·  o   |  3.1   | ·  o  ·   |  2.6
                     |[#][#] ·   |  2.7   |[#][#] ·   |  2.2
| ·  o  ·   |  3.0   | ·  ·  o   |  2.2   | ·  ·  o   |  1.9
|[#] · [#]  |  2.4   |[#] · [#]  |  1.8   |[#] · [#]  |  1.5
| ·  o  ·   |  1.8   | ·  o  ·   |  1.4   | ·  o  ·   |  1.1
| · [#][#]  |  1.2   | · [#][#]  |  0.9   | · [#][#]  |  0.8
| o  ·  ·   |  0.6   | o  ·  ·   |  0.5   | o  ·  ·   |  0.4
|[#] · [#]  |  0.0   |[#] · [#]  |  0.0   |[#] · [#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Šahovnica (`checker`) — sam biraš stranu, obje su sigurne
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | ·  *  ·   |  3.4
                                          |[#] · [#]  |  3.0
                     | o  ·  o   |  3.1   | o  ·  o   |  2.6
                     | · [#] ·   |  2.7   | · [#] ·   |  2.2
| ·  o  ·   |  3.0   | ·  ·  ·   |  2.2   | ·  ·  ·   |  1.9
|[#] · [#]  |  2.4   |[#] · [#]  |  1.8   |[#] · [#]  |  1.5
| o  ·  o   |  1.8   | o  ·  o   |  1.4   | o  ·  o   |  1.1
| · [#] ·   |  1.2   | · [#] ·   |  0.9   | · [#] ·   |  0.8
| ·  ·  ·   |  0.6   | ·  ·  ·   |  0.5   | ·  ·  ·   |  0.4
|[#] · [#]  |  0.0   |[#] · [#]  |  0.0   |[#] · [#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Stepenice (`stairs`) — kreni na vrijeme, uvijek u istom smjeru
```
lako, takt 1.30 s    normalno, takt 0.95 s   teško, takt 0.80 s
                                          | ·  ·  *   |  3.6
                                          |[#][#] ·   |  3.2
                     | ·  ·  o   |  3.3   | ·  ·  o   |  2.8
                     |[#][#] ·   |  2.8   |[#][#] ·   |  2.4
| ·  ·  o   |  3.2   | ·  ·  o   |  2.4   | ·  o  ·   |  2.0
|[#][#] ·   |  2.6   |[#][#] ·   |  1.9   |[#] · [#]  |  1.6
| ·  o  ·   |  2.0   | ·  o  ·   |  1.4   | ·  ·  ·   |  1.2
|[#] · [#]  |  1.3   |[#] · [#]  |  0.9   | · [#][#]  |  0.8
| o  ·  ·   |  0.7   | o  ·  ·   |  0.5   | o  ·  ·   |  0.4
| · [#][#]  |  0.0   | · [#][#]  |  0.0   | · [#][#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Izazov sjemena (`seed_dare`) — rizik za nagradu, po izboru: sredina je uvijek sigurna
```
lako, takt 1.30 s    normalno, takt 1.15 s   teško, takt 1.10 s
                                          |[#] · [#]  |  5.0
                                          | ?  ·  ·   |  4.4
                     | ·  o  ·   |  4.0   | ·  o  ·   |  3.9
                     |[#] · [#]  |  3.4   |[#] · [#]  |  3.3
                     | ·  ·  ?   |  2.9   | ·  ·  ?   |  2.8
| ·  o  ·   |  2.6   | ·  o  ·   |  2.3   | ·  o  ·   |  2.2
|[#] · [#]  |  2.0   |[#] · [#]  |  1.7   |[#] · [#]  |  1.7
| ?  ·  ·   |  1.3   | ?  ·  ·   |  1.1   | ?  ·  ·   |  1.1
| ·  o  ·   |  0.7   | ·  o  ·   |  0.6   | ·  o  ·   |  0.6
|[#] · [#]  |  0.0   |[#] · [#]  |  0.0   |[#] · [#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Lijevak (`funnel`) — široko pa usko: na vrijeme u sredinu
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | o  ·  ·   |  3.4
                                          | · [#][#]  |  3.0
                     | ·  *  ·   |  3.1   | ·  o  ·   |  2.6
                     |[#] · [#]  |  2.7   |[#] · [#]  |  2.2
| ·  o  ·   |  3.0   | ·  o  ·   |  2.2   | ·  o  ·   |  1.9
| ·  ·  ·   |  2.4   |[#] · [#]  |  1.8   |[#] · [#]  |  1.5
| ·  o  ·   |  1.8   | ·  ·  ·   |  1.4   | ·  ·  ·   |  1.1
|[#] · [#]  |  1.2   | ·  · [#]  |  0.9   | ·  · [#]  |  0.8
| ·  ·  ·   |  0.6   | ·  ·  ·   |  0.5   | ·  ·  ·   |  0.4
|[#] ·  ·   |  0.0   |[#] ·  ·   |  0.0   |[#] ·  ·   |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Račvanje (`split`) — izbor puta: lijevo novčići, desno sjeme, oba sigurna
```
lako, takt 1.20 s    normalno, takt 0.90 s   teško, takt 0.75 s
                                          | ·  o  ·   |  2.6
                                          |[#] · [#]  |  2.2
                     | o  ·  *   |  2.2   | o  ·  *   |  1.9
                     | · [#] ·   |  1.8   | · [#] ·   |  1.5
| o  ·  ·   |  1.8   | o  ·  o   |  1.4   | o  ·  o   |  1.1
| · [#] ·   |  1.2   | · [#] ·   |  0.9   | · [#] ·   |  0.8
| o  ·  *   |  0.6   | o  ·  *   |  0.5   | o  ·  *   |  0.4
| · [#] ·   |  0.0   | · [#] ·   |  0.0   | · [#] ·   |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```
#### Prebacivanje (`switch`) — dvostruki potez s kraja na kraj
```
lako, takt 1.60 s    normalno, takt 1.15 s   teško, takt 1.00 s
                                          | ·  ·  *   |  3.5
                                          |[#][#] ·   |  3.0
                     | o  ·  ·   |  2.9   | o  ·  ·   |  2.5
                     | · [#][#]  |  2.3   | · [#][#]  |  2.0
| ·  ·  o   |  2.4   | ·  ·  o   |  1.7   | ·  ·  o   |  1.5
|[#][#] ·   |  1.6   |[#][#] ·   |  1.1   |[#][#] ·   |  1.0
| o  ·  ·   |  0.8   | o  ·  ·   |  0.6   | o  ·  ·   |  0.5
| · [#][#]  |  0.0   | · [#][#]  |  0.0   | · [#][#]  |  0.0
|~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip    |~~~~~~~~~~~| Pip 
```

---

## 4. Ritam

### 4.1 Koliko često

| Dio igre | prva formacija | razmak (od kraja predaha do sljedeće) | formacija + predah u vremenu runa | formacija po runu |
|---|---|---|---|---|
| L1–2 | nema | — | 0 % | 0 |
| L3–7 | od 12. s | 25–35 s | ~7 % (+ predah ~11 %) | 1–2 |
| L8–14 | od 10. s | 18–26 s | ~11 % (+ predah ~12 %) | 2–4 |
| L15–25 | od 8. s | 14–20 s | ~15 % (+ predah 7–11 %) | 4–6 |
| Endless | od 0:45 | 16–24 s; od 4:00 12–18 s | ~15–25 % | — |

Procjena za tipičan level raspona (L5, L11, L15 / L20), uz prosječno trajanje formacije te težine.

Brojevi su u `formations.json` → `"rhythm"` (po rasponu levela i za Endless), ne u kodu.

### 4.2 Miješanje s nasumičnim tokom (stanja)

1. **RANDOM** — današnji tok. Tajmer do sljedeće formacije teče.
2. **LEAD** (ulaz) — tajmer je istekao. Novi nasumični redovi se više ne prave. Formacija kreće kad su ispunjeni svi uslovi:
   - prošlo je ≥ 1,2 s od zadnjeg nasumičnog reda;
   - nema grma u 300 px od linije spawna;
   - nalet ne pada u formaciju (§ 4.3);
   - ima dovoljno vremena do cilja.
   Ako uslovi nisu ispunjeni za 3 s, formacija se preskoči i tajmer kreće ponovo.
3. **FORMATION** — redovi i plijen niza izlaze po svom vremenu, iz unaprijed napravljenog plana. Nasumični redovi i pickup tickovi su ugašeni (§ 6).
4. **BREATHER** (predah) — nema prepreka: `B = max(1,5 s, redova / (redova u s levela) − D)`. Tako je broj redova u minuti isti kao u tabeli, i s Second windom, jer redova u s već nosi `obstacle_scale`. Pickup tickovi se vraćaju, uz „dug“ (§ 6).
5. Nazad na **RANDOM**: `_obstacle_wait = _next_row_gap()`.

Primjeri predaha (normalno, `b25_formations_check.py`):

| Level | redova / s | pickupa / s | Slalom: redova · traje · predah |
|---|---|---|---|
| L10 | 0,51 | 0,50 | 4 · 3,1 s · 4,7 s |
| L15 | 0,70 | 0,54 | 4 · 3,1 s · 2,6 s |
| L20 | 1,03 | 0,57 | 4 · 3,1 s · 1,5 s |
| L25 | 1,51 | 0,62 | 4 · 3,1 s · 1,5 s |

Na L20–25 predah je najmanje 1,5 s, pa formacija + predah imaju malo manje redova u minuti od tabele (L25: 4 reda u 4,6 s umjesto ~7). Svaki red formacije zato nosi potez, a ne slučajnu prepreku pored Pipa. Efekat na prolaz levela mjeri `b24_level_calib.py` s formacijama (§ 7.4) prije uključivanja.

### 4.3 Izbor formacije

1. Kandidati: `min_level ≤ level` (Endless: sve).
2. Izbaci zadnje 2 formacije iz ovog runa (nema ponavljanja).
3. Filter stepenice Second winda (§ 5.2).
4. `bush_finale` samo kad je grm na redu: `_next_bush_at − elapsed ≤ D + 4 s` ili `golden_plan.is_due`.
5. Težinski slučajan izbor: težina 1, a formacija koju igrač još nikad nije vidio težina 2 (`formations_seen`). Prvi susret je uvijek lako (F6).
6. Ogledalo 50 % (F8).

**Nalet:** u levelima brzina skoči svakih 15 s (`run_controller.gd:631-638`), a u Endlessu svakih 10 s (`_update_endless_tier`, `:1412`). Formacija ne kreće ako sljedeći nalet pada u `[start, start + D + 0,5 s]`. Formacije traju ≤ 5 s, pa uvijek stanu između dva naleta.

**Kraj levela:** ne kreće ako je do kraja manje od `D + predah + 3 s` (prije zone cilja, `_spawn_reaches_pip`, `:1488`).

---

## 5. Prilagođavanje težine

### 5.1 Osnova po levelu i Endlessu

| Dio | lako | normalno | teško |
|---|---|---|---|
| L3–9 | uvijek | — | — |
| L10–14 | prvi susret, Second wind | osnova | — |
| L15–19 | prvi susret, Second wind | osnova | u formi: 35 % |
| L20–25 | prvi susret, Second wind | osnova | u formi: 50 % |
| Endless do 2:00 | uvijek | — | — |
| Endless 2:00–4:00 | prvi susret | osnova | — |
| Endless od 4:00 | prvi susret | osnova | u formi: 50 % |

- Endless gleda sat runa. Brisk kreće od 2:00, pa odmah dobija normalno.
- Ponavljanje pređenog levela: ista tabela, bez Second winda (stepenica 0, kao danas).

### 5.2 Second wind (adaptivna težina #411)

Stepenica se čita jednom na startu runa: `GameState.second_wind_step_of_run()` (`game_state.gd:2416`). Revive je drži, a u Endlessu je 0. Formacije ne broje padove same. Zato prate svaku buduću izmjenu `assist.second_wind_steps` u `levels.json` bez izmjene koda. Stepenice danas ([[tezina-levela]] § 10.2): 2 / 3 / 5 / 7 padova → 25 / 45 / 70 / 95 % manje redova, bez parova od 5 padova.

| Stepenica | padova zaredom | nasumični tok (#411) | formacije |
|---|---|---|---|
| 0 | 0–1 | tabela | po § 5.1 |
| 1 | 2 | ×0,75 | jedna težina niže (teško → normalno, normalno → lako); razmak × 1,25 |
| 2 | 3 | ×0,55 | uvijek lako; razmak × 1,5 |
| 3 | 5 | ×0,30, bez parova | lako i samo formacije bez parova (`wave`, `coin_trail`, `split`); razmak × 2 |
| 4 (mreža) | 7 | ×0,05, bez parova | **nema formacija** |

- Filter „bez parova“ čita `RunLevelLibrary.second_wind_step_pairs(step) == 0`, a mrežu `step == RunLevelLibrary.second_wind_max_step()`. Ako vlasnik doda ili pomjeri stepenice, pravilo i dalje važi.
- Prekidač: kad je `assist.second_wind` isključen, stepenica je 0 i formacije idu po § 5.1 (F7).
- Model iz [[tezina-levela]] § 10.3 (casual L15–25 za 4,3–7,7 pokušaja, `weak` 5,6–8,1) ostaje osnova. Formacije na stepenici ≥ 1 su lakše od nasumičnog toka iste stepenice, pa ga ne kvare.

### 5.3 „U formi“ (dobar igrač)

- Brojač `formation_form` u saveu: +1 za svaku čistu formaciju (bez udarca od prvog reda do 0,5 s poslije zadnjeg), a 0 poslije udarca u formaciji.
- **Teško** se smije birati samo kad je sve ovo tačno:
  - `formation_form ≥ 6`;
  - stepenica 0;
  - nema nijednog pada na ovom levelu (`level_path_domain.fail_streak_of(...) == 0`).
  Teško tada ide u 35 % (L15–19) ili 50 % (L20–25, Endless od 4:00) slučajeva.
- Udarac u teškoj formaciji vraća brojač na 0, pa igrač idući put dobija normalno.

---

## 6. Nagrade i ekonomija

- `o` je običan pickup: novčić ili sjeme po istoj šansi kao danas (`_spawn_pickup` `run_controller.gd:1582`, `_effective_seed_spawn_chance` `:1610`, korpa važi). `*` i `?` su uvijek sjeme, a vrsta se bira isto kao danas (`_pick_seed_type_id`).
- **Grm** je onaj iz rasporeda (`_next_bush_at`), nikad dodatni. Formacija ga ili pomjeri na svoj kraj (`bush_finale`), ili odgodi do predaha. **Zlatni grm** iz `golden_plan` se ne pravi dodatno. Ako je na redu u formaciji, izlazi u predahu, ili na kraju `bush_finale`.
- **Dug (F3):** za vrijeme formacije pickup tickovi (`_try_spawn`, `:1537`) ne prave pickup. Na kraju formacije:
  - `dug_pickupa = pickupa u formaciji − pickupa_u_s × D`; dok je > 0, tick ne pravi pickup i dug pada za 1;
  - `dug_sjemena = sjemena u formaciji (*, ?, i o koji je ispao sjeme) − pickupa_u_s × D × šansa_sjemena`; dok je > 0, tick koji bi napravio sjeme pravi novčić i dug pada za 1.
  Tako su broj pickupa i broj sjemenki u runu isti kao bez formacija. Ostaje samo bolji raspored.
- Novčići na putu se skupe lakše nego nasumični, pa igrač realno skupi malo više. To je nagrada za čist prolaz. U modelu je to < +3 % coina po danu. Mjeri se u analitici (`e_run` po danu) prije i poslije.
- Nijedna formacija ne daje coine za „čist prolaz“ i ne traži reklamu.

---

## 7. Mjerenje

### 7.1 Analitika v2 (dnevni zbir)

| Ključ | Šta |
|---|---|
| `fo_<id>` | formacija viđena (počela) |
| `fh_<id>` | pad u formaciji |
| `fv_e`, `fv_n`, `fv_h` | viđeno po težini |
| `fx_e`, `fx_n`, `fx_h` | pad po težini |

- Najviše 12 × 2 + 6 = 30 ključeva po danu.
- `summary_key_ok` (`analytics_events.gd:518`) dobija pravilo za `fo_` / `fh_` s listom `RunFormations.IDS` i za 6 ključeva težine.
- Upis ide kroz novi `note_formation(id, variant, hit, day)` → `_tally_add` (`:685`).
- Data safety se ne mijenja (App interactions je već prijavljen).
- **Koja formacija ubija:** `fh_<id> / fo_<id>`, po težini `fx / fv`. Uz postojeće `f<L>` / `p<L>` i `second_wind` se vidi i da li formacije pomjeraju zid.
- **Pravilo podešavanja:**
  - ako normalna težina jedne formacije ima > 2× prosjek padova normalnih formacija → takt + 10 % ili `min_level` + 2;
  - ako teško ima < 50 % prolaza → takt + 10 %.
  Mijenja se samo JSON.

### 7.2 Telemetrija (debug CSV)

`RunTelemetry.FIELDS` (`run_telemetry.gd:13`) dobija na kraju `formations`, `formation_hits` i `formation_hit_id`. Stari logovi i `--calibrate` i dalje rade, jer se čita po imenu.

### 7.3 Provjera i bot

1. **Dizajn:** `b25_formations_check.py` (gotovo). Kod kodiranja ide u `scripts/analytics/test_b25_formations.py` (pytest), pored `test_b24_level_calib.py`, i to:
   - svaki niz prolazi;
   - samotest hvata loše nizove;
   - `formations.json` u igri = isti format.
2. **GUT `test_run_formations.gd`:** ista fer provjera prepisana u GDScript (`RunFairGuard`) nad pravim `formations.json`. Pokriva svaku formaciju × težinu × ogledalo, na najmanjoj i najvećoj brzini raspona. Podaci igre se tako provjeravaju i u igri, ne samo u Pythonu.
3. **Bot smoke `formation_bot_smoke.gd`** (prava run scena, headless, fiksni seed, formacija zadana kroz dev hook):
   - **spori fer bot:** miče se u **zadnjem** fer trenutku (kad prođe red + rezerva R). Mora proći svih 36 × 2 ogledala, uz mod za ljevake uključen i isključen;
   - **lijeni bot:** miče se samo kad mora;
   - **nervozni bot:** miče se čim može.
   Sva tri moraju proći. Potezi idu pravim `InputEventScreenTouch` (pravilo projekta).
4. **Model prolaza:** `b24_level_calib.py` dobija varijantu „formacije“. Rizik po potezu u formaciji je `hazard profila × (0,25 / rezerva)`, i to je procjena. Kalibriše se iz `fh/fo` poslije 2 sedmice. Prije uključivanja treba provjeriti da casual i `weak` iz § 10.3 [[tezina-levela]] i dalje prolaze L15–25 u 10 pokušaja.

---

## 8. Tehnički dio

### 8.1 Novi fajlovi

| Fajl | Šta |
|---|---|
| `game/data/run/formations.json` | podaci (format kao `scripts/analytics/b25_formations_draft.json`) + `"rhythm"` + `"guard"` |
| `game/scripts/run/run_fair_guard.gd` | `class_name RunFairGuard`, statičke funkcije: `overlap_sec(v)`, `slack(dt, d, v)`, `needed_gap(d, v, margin)`, `transition_ok(prev_safe, next_safe, dt, v, margin)`. Koriste ga formacije i nasumični tok (F2). |
| `game/scripts/run/run_formations.gd` | `class_name RunFormations` (RefCounted): učita i provjeri JSON (`push_error` + formacija ispada ako nije fer), `pick(ctx)` → {id, variant, mirror}, `build_plan(...)` → lista događaja {t, kind, lane / seam}, i unutrašnja klasa `Runner` (stanja RANDOM / LEAD / FORMATION / BREATHER, `tick(delta, ctx)` → događaji). Bez čvorova, pa se testira u GUT-u. |

### 8.2 Format `formations.json` (skraćeno)

```json
{
  "version": 1,
  "rules": {"overlap_px": 184, "move_sec": [0.0, 0.12, 0.24],
            "margin_sec": {"easy": 0.5, "normal": 0.35, "hard": 0.25}, "double_move_extra_sec": 0.15,
            "pickup_clear_px": 170, "bush_fair_px": 300, "breather_min_sec": 1.5, "lead_in_min_sec": 1.2},
  "rhythm": {"levels": [{"from": 3, "to": 7, "first_sec": 12, "every_sec": [25, 35]},
                        {"from": 8, "to": 14, "first_sec": 10, "every_sec": [18, 26]},
                        {"from": 15, "to": 25, "first_sec": 8, "every_sec": [14, 20]}],
             "endless": {"first_sec": 45, "every_sec": [16, 24], "late_from_sec": 240, "late_every_sec": [12, 18]},
             "second_wind_every_mult": [1.0, 1.25, 1.5, 2.0], "form_for_hard": 6, "hard_share": {"15": 0.35, "20": 0.5}},
  "guard": {"random_stream": true, "random_min_slack_sec": 0.15},
  "formations": [
    {"id": "slalom", "min_level": 8, "mirror": true,
     "variants": {"easy":   {"gap": 1.2,  "lines": ["X.X", "o..", ".XX", ".o.", "X.X", ".o."]},
                  "normal": {"gap": 0.9,  "lines": ["X.X", "o..", ".XX", ".o.", "X.X", "..o", "XX.", "..o"]},
                  "hard":   {"gap": 0.75, "lines": ["…"]}}}
  ]
}
```

- `lines` su u vremenskom redu: prvi red stiže prvi. Svaki red je pola takta iza prethodnog.
- Znakovi: `X` prepreka, `o` pickup, `*` sjeme, `?` sjeme izazova, `.` prazno, a `b0` / `b1` je grm na lijevom / desnom šavu.
- Novi save ključevi, svi opcioni (stari save bez njih = početno stanje), `SAVE_VERSION` bez izmjene:
  - `formations_seen` {id: true};
  - `formation_form` (int).

### 8.3 Mjesta u kodu (`5140ffd`)

| Šta | Gdje |
|---|---|
| učitavanje uz levele (`RunLevelLibrary.formations()`, keš; `reload_assist` učita ponovo) | `scripts/run/run_level_library.gd` `_ensure_loaded` (`:209`) |
| stanje runa (Runner) na startu, reset | `run_controller.gd:530` `_reset_common` |
| glavna petlja: `_update_formation(delta)` prije toka prepreka; dok formacija ili predah traju, `_update_obstacle_stream` ne radi | `run_controller.gd:641-650` (`_process`) |
| nasumični tok i fer čuvar (F2) | `run_controller.gd:1365` `_update_obstacle_stream`, `:1375` `_spawn_obstacle_row`, `:1357` `_next_row_gap` |
| redovi formacije kroz postojeće prepreke i parove | `run_controller.gd:1269` `_spawn_obstacle_at_lane`, `:1281` `_decorate_pair` |
| pickup tickovi i dug | `run_controller.gd:1537` `_try_spawn` |
| novčić / sjeme u zadanoj stazi (podjela `_spawn_pickup` na `_spawn_coin_at(lane)` i `_spawn_seed_at(lane, type)`) | `run_controller.gd:1582` |
| grm i zlatni grm (pomjeranje `_next_bush_at`, `bush_finale`) | `run_controller.gd:1749` `_update_bush_spawn`, `:1951` `_spawn_bush`, `:1975` `_obstacle_near_seam`, `:1943` `golden_reward` |
| pad u formaciji (analitika, forma, prekid niza) | `run_controller.gd:2091` `_on_player_hit_obstacle` |
| Revive: formacija se prekine, 5 s bez nove | `run_controller.gd:413` `_begin_revive`, `:453` / `:496` snimak svijeta |
| prvi run, cilj, nalet, Endless stepenica | `:1347` `calm_start`, `:1488` `_spawn_reaches_pip`, `:634` nalet, `:1412` `_update_endless_tier` |
| stepenica Second winda (samo čitanje) | `game_state.gd:2416` `second_wind_step_of_run`, `:2404` `second_wind_step_for_next_run`, `:2498` `begin_fresh_run` |
| save ključevi `formations_seen`, `formation_form` | `game_state.gd` save (`:781` blok) i load (pored `endless_brisk_seasons`) |
| analitika | `analytics_events.gd:518` `summary_key_ok`, `:685` `_tally_add`, novi `note_formation` |
| debug telemetrija | `run_telemetry.gd:13` `FIELDS` |
| dev hook za bot i snimke (`force_formation(id, variant, mirror)`) | `run_controller.gd`, samo u debug buildu |

### 8.4 FPS

- **Nema novih vrsta čvorova.** Redovi formacije su iste scene kao danas (`obstacle.tscn`, novčić, sjeme, `RewardBush`), a u minuti ih je isto ili manje (predah).
- **Ništa po frejmu:**
  - plan formacije (≤ 20 malih rječnika) se pravi jednom, na startu formacije;
  - `Runner.tick` je O(1): pokazivač u planu i jedno poređenje vremena;
  - nema alokacija po frejmu;
  - `_group_near` (O(djece)) se zove kao i danas, ne po redu formacije.
- **JSON** se učita i provjeri jednom (36 nizova × ≤ 12 redova; procjena < 1 ms).
- **Fer čuvar** u nasumičnom toku je par poređenja po redu, ne po frejmu.
- **A/B** po pravilu projekta: `second_wind_cpu_bench.gd` / `run_fps_bench`, L20, 60 s, s formacijama i bez njih. Medijan frejma ≤ +0,3 ms, memorija ista. Headless, jer se Godot pali samo tako.

---

## 9. Testovi (kad se kodira)

- **GUT `test_run_formations.gd`:** učitavanje i loš JSON (formacija ispada, igra radi); fer provjera svakog niza × ogledalo × brzine; čuvar produži takt na brzini ispod dizajnirane; izbor (min_level, bez ponavljanja, prvi susret lako, `bush_finale` samo kad je grm na redu); stepenice 0–4 → težina, razmak, filter bez parova, mreža bez formacija; forma (6 čistih → teško smije, udarac → 0, pad na levelu → nema teškog); dug pickupa i sjemena (1000 runova, isti broj kao bez formacija ± šum); predah (redova u minuti = tabela, osim donje granice 1,5 s).
- **GUT `test_fair_guard.gd`:** formula; nasumični tok s čuvarom nikad ne pravi prelaz ispod praga (10 000 redova na L25).
- **Smoke:** `formation_bot_smoke` (§ 7.3), `formation_touch_smoke` (pravi swipe i tap kroz `slalom` i `switch`), `level_assist_smoke` i `levels25_smoke` zeleni, `economy_balance_smoke`, `left_handed_smoke`, `run_revive_resume` (formacija prekinuta, 5 s mira), `analytics_v2_smoke` (novi ključevi prolaze `summary_key_ok`).
- **Python:** `test_b25_formations.py`, `test_b24_level_calib.py` s varijantom formacija.
- **FPS A/B** (§ 8.4).

---

## 10. Effort i redoslijed

| Korak | Šta | Effort |
|---|---|---|
| 1 | `RunFairGuard` + `RunFormations` + `formations.json` + GUT | 1,5 d |
| 2 | ugradnja u `run_controller` (stanja, plijen, grm, zlatni grm, Revive, cilj, nalet) | 1,5 d |
| 3 | prilagođavanje (stepenica, forma, prvi susret, save) | 0,5 d |
| 4 | analitika + telemetrija | 0,5 d |
| 5 | bot i touch smoke, ljevaci, FPS A/B, `screen-matrix` | 1 d |
| 6 | fer čuvar u nasumičnom toku (F2) + ponovo `b24_level_calib` | 0,5–1 d |
| | **ukupno** | **~5–6 dana (M+)**, art 0 |

Može ići bez podataka analitike: formacije na L3–14 ne dižu težinu, a teško dobija samo igrač u formi. Podaci (`f<L>`, `fh/fo`) služe za podešavanje poslije.

---

## 11. Izvještaj za vlasnika

**Šta je urađeno:**
- Napravljena je biblioteka od 12 formacija, svaka u 3 težine.
- Skripta je provjerila svih 36 nizova. U svakom uvijek postoji siguran put, nema zamke, na svakoj brzini.
- Formacije se same olakšavaju kad igrač gine, preko iste pomoći koja je upravo urađena (Second wind od 2 pada). Na zadnjoj stepenici formacija nema.
- Dobar igrač ponekad dobije težu verziju.
- Plijen ostaje isti kao danas, samo je bolje raspoređen.

**Usput nađeno:** današnji nasumični raspored na levelu 25 u ~1 od 6 runova napravi prelaz koji se ne može proći ni savršeno. Predlog je da isti „fer čuvar“ to spriječi.

**Tri primjera.** Ekran kako ga igrač vidi: gore je daleko, Pip trči odozdo. `##` je kamen ili panj, `o` novčić, `*` sjeme, `?` sjeme za hrabre, `.` prazno.

**1. Slalom (normalno, od levela 8)** — Pip vijuga lijevo-desno, novčić uvijek pokazuje sljedeću stazu.

```
            lijevo  sredina  desno
  3,1 s       .       .       o
  2,7 s      ##      ##       .      <- prolaz: DESNO
  2,2 s       .       .       o
  1,8 s      ##       .      ##      <- prolaz: SREDINA
  1,4 s       .       o       .
  0,9 s       .      ##      ##      <- prolaz: LIJEVO
  0,5 s       o       .       .
  0,0 s      ##       .      ##      <- prolaz: SREDINA
           ~~~~~~~~~ Pip trči gore ~~~~~~~~~
  Put: sredina -> lijevo -> sredina -> desno. Svaki put samo jedan potez,
  a između dva reda ima najmanje 0,4 s viška vremena.
```

**2. Račvanje (normalno, od levela 13)** — sredina je zatvorena, igrač bira stranu: lijevo novčići, desno sjeme. Obje strane su sigurne do kraja.

```
            lijevo  sredina  desno
  2,2 s       o       .       *
  1,8 s       .      ##       .      <- sredina zatvorena
  1,4 s       o       .       o
  0,9 s       .      ##       .      <- sredina zatvorena
  0,5 s       o       .       *
  0,0 s       .      ##       .      <- sredina zatvorena
           ~~~~~~~~~ Pip trči gore ~~~~~~~~~
  Lijevo: 3 novčića. Desno: 2 sjemena i novčić. Nema pogrešnog izbora.
```

**3. Izazov sjemena (lako, od levela 11)** — sredina je uvijek sigurna. Sjeme lijevo je za one koji žele rizik: treba skrenuti po njega i vratiti se u sredinu prije sljedeće kapije.

```
            lijevo  sredina  desno
  2,6 s       .       o       .
  2,0 s      ##       .      ##      <- kapija: prolaz SREDINA
  1,3 s       ?       .       .      <- sjeme za hrabre (nije obavezno)
  0,7 s       .       o       .
  0,0 s      ##       .      ##      <- kapija: prolaz SREDINA
           ~~~~~~~~~ Pip trči gore ~~~~~~~~~
  Ko ostane u sredini, prolazi bez ijednog poteza. Ko ode po sjeme,
  ima 0,3 s viška da se vrati - malo teže, ali uvijek izvodljivo.
```

---

## Povezano

- [[dizajn-build-25]] (§ 4.7, grana `cloud/design-b25`) · [[tezina-levela]] (§ 10, adaptivna težina #411) · [[dizajn-sljedeci-talas]] (B6)
- [[design-pillars]] · [[scope-i-granice]] · [[CHECKPOINT]]
- [[06-production/_index|← Produkcija]]
