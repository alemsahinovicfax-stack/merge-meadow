---
type: iskustvo
status: draft
milestone: M8
tags: [ui, redizajn, zvuk, sfx, slusanje, odluke]
povezano:
  - novi-zvukovi
  - pitanja-zvuk-pokret-fps
  - zvuk-izvjestaj
  - audio-direction
ai_sažetak: "Šest MP3 fajlova za slušanje odluka o zvuku redizajna (Z1, Z2, S2, L1, J3, B1): opcije jedna za drugom sa 1 s tišine, miks offline po pravilima igre (katalog db, AudioManager glasovi/lanac/duck, Music 80 / SFX 100, limiter −1 dB), redoslijed iz logova mockupa; tabela sekundi i šta slušati, mjerenja LUFS / true peak, provjera da se opcije razlikuju samo u zvuku iz pitanja."
---

# Slušanje: zvukovi redizajna (Z1, Z2, S2, L1, J3, B1)

Za pitanja iz `docs/04-experience/ui-redesign/pitanja-zvuk-pokret-fps.md` (grana `claude/ui-kit-f5144a`) na koja se odgovara tek kad se čuje. Svaki fajl je jedno pitanje: opcije idu jedna za drugom (A, 1 s tišine, B …). Opcije sa muzikom počinju s 0,8 s same muzike, da se čuje nivo podloge.

- **Kako slušati:** na telefonu (zvučnik i slušalice), glasnoćom kojom igraš. Fajlovi su miksani kao igra, bez normalizacije: tihi zvuk je tih i ovdje.
- **Muzika ispod:** home tema Country Bloom (`country_bloom_home`, Music bus 80 kao default u Settings). Shop i Journal su u hubu, pa ovu muziku i čuješ.
- **Provjereno:** u Z2 i L1 razlika A − B je tačno zvuk iz pitanja (ostatak 10⁻¹⁷). U J3 se opcije razlikuju tek od 1,5 s. U B1 je prvi krug opcije C tačno −10,00 dB od B. Isti zvuk u istom trenutku ima isti pitch u svakoj opciji.
- **Slika:** ![Talasi svih fajlova: siva = miks, zelena = muzika, crvena crta = početak opcije](slusanje-talasi.png)

## Fajlovi

„Od" je sekunda u fajlu gdje opcija počinje; u zagradi je prvi zvuk opcije.

| Pitanje | Fajl | Opcija | Od (s) | Šta slušati |
|---------|------|--------|--------|-------------|
| **Z1** · nova 4 zvuka | `z1_novi_zvukovi.mp3` (34 s) | 1 · okret stranice (`journal_page`), sam | 0 (0,25) | Mekan papir. Navigacija, pa namjerno najtiši od četiri |
| | | 2 · Journal: 4 okreta (swipe) uz muziku | 2,05 (2,85) | Okreti na 2,85 / 4,25 / 5,75 / 7,25 s. Čuje li se okret iznad muzike, a da ne smeta kad se lista brzo? |
| | | 3 · poglavlje sezone (`journal_season`), samo | 8,85 (9,1) | Harfa + papir. Puniji od okreta, kratak |
| | | 4 · segment Seasons (`ui_tab`) → poglavlje → jedan okret | 11,3 (12,1) | Poglavlje na 13,6 s, okret na 15,2 s. Razlikuju li se dovoljno? |
| | | 5 · „Collect N” (`collect_all`), sam | 17,1 (17,35) | Najveći od novih: brza kaskada trzaja, pa dva zvona; muzika se utiša 1 s |
| | | 6 · jedan claim (`seed_pick` + `gift`, 6 × `reward_tick`), pa Collect N (`collect_all`, 6 × `reward_tick`) | 19,65 (20,45) | Collect N na 22,65 s. Zvuči li „sve odjednom” veće od jednog claima, a da coini ne pojedu akord? |
| | | 7 · rast cvijeta (`bloom_step`), T2 pa T3, sam | 25,75 (26,0) | Dva tiha zvona, drugo za ton više |
| | | 8 · pop-up sezone: otvaranje, T2/T3, tap na Pipa, tap na čip cvijeta, T2/T3 | 28,0 (28,8) | Rast na 29,8 / 30,3 i 32,9 / 33,3 s. Čuje li se uopšte poslije otvaranja i tapa? |
| **Z2** · `bloom_step` na bini | `z2_bina_bloom_step.mp3` (17,8 s) | A · zadržati: `bloom_step` na T2 i T3 | 0 (0,8) | Otvaranje 0,8 s; rast 1,8 / 2,3 s; tap na Pipa 3,2 s; tap na čip 4,4 s → rast 4,9 / 5,3 s; ručni tap na tier 5,9 s (tih, kao u specu); tap na cvijet 6,7 s → rast 7,2 / 7,6 s |
| | | B · bina tiha (isti tapovi) | 9,4 (10,2) | Isto bez zvona. Fali li nešto, ili je B čišće? |
| **S2** · sezona postane tvoja | `s2_sezona_postane_tvoja.mp3` (15,8 s) | A · kupovina kao danas: tap na cijenu, potvrda → `coins_spend`, Pip sleti | 0 (0,8) | Coini na 1,7 s, Pip sleti na 2,4 s |
| | | B · isto + `unlock` fanfara 0,3 s poslije coina | 5,6 (6,4) | Coini 7,3 s, fanfara 7,6 s (muzika −9 dB 1,4 s). Je li to jedan trenutak ili dva? |
| | | R · poređenje: besplatno otključavanje, isto u A i B | 11,2 (12,0) | Fanfara na 12,9 s. Uporedi A s R: zvuči li plaćena sezona skromnije od besplatne? |
| **L1** · tap na Pipa u pop-upu izgleda | `l1_tap_na_pipa.mp3` (15 s) | A · „pop” (`pip_pop`, isti kao na polju sezone) | 0 (0,8) | Pop-up 0,8 s, Pip proba izgled (`wear`) 1,1 s, tapovi na Pipa 2,4 / 4,0 / 5,6 s |
| | | B · tiho (danas) | 8,0 (8,8) | Tapovi na 10,4 / 12,0 / 13,6 s bez zvuka. Djeluje li tap „neuhvaćen”? |
| **J3** · zvuk za skok na poglavlje | `j3_poglavlje_ili_okret.mp3` (14,2 s) | A · oba zvuka: poglavlje = harfa, okret = papir | 0 (0,8) | Seasons 0,8 s; poglavlje 2,3 s; swipe 3,9 s; tab preko 2+ stranice 5,4 s (opet harfa) |
| | | B · samo okret stranice, uvijek | 7,6 (8,4) | Isti tapovi na 9,9 / 11,5 / 13,0 s, svuda papir |
| **B1** · zvuk u pregledu boostera | `b1_pregled_boostera.mp3` (65,6 s) | A · tiho: samo tap na karticu i otvaranje sheeta | 0 (0,8) | Dva kruga petlje (0,8 i 10,8 s) bez zvuka |
| | | B · prva dva kruga sa zvucima Arene | 22,2 (23,0) | Sipanje, slijetanje, spajanja, T3 (27,2 i 37,2 s, muzika −7 dB), Muncher, usisavanje. Je li glasnije od onoga što si sam uradio (tap)? Misliš li da se nešto desilo? |
| | | C · samo prvi krug, −10 dB, muzika se ne utiša | 44,4 (45,2) | Isti krug kao B, tiše (T3 na 49,4 s); od 55,2 s tišina. Smeta li i ovako, ili je dovoljno u pozadini? |

## Glasnoća

Mjereno iz MP3 fajlova (ffmpeg `ebur128`, dual mono, isto kao snimak Master busa iz igre u [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]]). „Fokus” je samo zvuk iz pitanja, na istom mjestu i istom glasnoćom, bez ostalih efekata i muzike.

| Fajl | Integrisano | M max | True peak | Veličina |
|------|-------------|-------|-----------|----------|
| `z1_novi_zvukovi.mp3` | −23,0 LUFS | −14,8 | −5,4 dBTP | 466 KB |
| `z2_bina_bloom_step.mp3` | −23,9 | −20,9 | −9,1 | 244 KB |
| `s2_sezona_postane_tvoja.mp3` | −20,8 | −13,9 | −3,2 | 217 KB |
| `l1_tap_na_pipa.mp3` | −23,3 | −15,9 | −8,7 | 206 KB |
| `j3_poglavlje_ili_okret.mp3` | −24,2 | −20,5 | −10,8 | 195 KB |
| `b1_pregled_boostera.mp3` | −23,3 | −13,4 | −4,9 | 898 KB |

- **Cilj igre:** vrh ispod −1 dBTP (limiter na Masteru), muzika u hubu −23 … −24 LUFS, cijeli gust snimak iz igre −20,3 LUFS. Ovdje je najviši vrh −2,7 dBFS (fanfara u S2 B), pa limiter nije radio nijednom. Muzika sama je −22,6 … −24,0.
- **Provjera da miks odgovara igri:** fanfara (S2 R) je ovdje −13,5 LUFS M max, u snimku iz igre −14,0. T3 u Areni (B1 B) je ovdje −12,9, u igri −12,7.

Po opciji (M max, LUFS):

| Opcija | Sve | Fokus | Muzika sama |
|--------|-----|-------|-------------|
| Z1-2 okreti | −21,3 | −24,5 `journal_page` | −23,4 |
| Z1-4 poglavlje | −20,1 | −22,0 `journal_season` | −23,4 |
| Z1-6 Collect N | −14,5 | −15,9 `collect_all` | −23,9 |
| Z1-8 / Z2 A bina | −20,4 | −25,4 `bloom_step` | −23,0 … −23,4 |
| Z2 B | −20,4 | — | −23,0 |
| S2 A | −15,9 | −16,6 `coins_spend` | −23,4 |
| S2 B | −13,4 | −13,8 `unlock` | −24,0 |
| S2 R | −13,5 | −13,8 `unlock` | −23,4 |
| L1 A | −15,5 | −24,3 `pip_pop` | −23,0 |
| L1 B | −15,5 | — | −23,0 |
| J3 A | −20,1 | −22,0 `journal_season` | −23,4 |
| J3 B | −21,5 | −24,5 `journal_page` | −23,4 |
| B1 A | −21,2 | — | −22,6 |
| B1 B | −12,9 | −13,1 zvuci Arene | −22,6 |
| B1 C | −20,6 | −23,1 zvuci Arene | −22,6 |

Šta brojevi kažu (sluh odlučuje):

- **Z2:** `bloom_step` je 2–2,4 dB ispod muzike. Najglasniji trenutak u A i B je isti (otvaranje polja), pa zvono samo dodaje boju. Ako ga na zvučniku telefona ne čuješ, B je pošteniji izbor.
- **S2:** u B kupovina i besplatno otključavanje imaju istu fanfaru (−13,8). U A je kupovina 2,8 dB tiša od besplatnog.
- **L1:** „pop” je kratak (0,12 s), pa ga M max (prozor 400 ms) potcjenjuje; vrh mu je −10,3 dBFS, iznad muzike. Najglasniji trenutak u obje opcije je `wear` (1,2–1,6 s i 9,2–9,6 s).
- **J3:** harfa je 2,5 dB punija od okreta.
- **B1:** B je 8,3 dB glasnije od opcije A (samo tap i sheet). C je ispod muzike (−23,1 prema −22,6).

## Kako je napravljeno

Skripta `scripts/audio/listen_mix.py` računa miks offline, bez Godota i bez zvučnika. Fajlovi se ponovo prave ovako:

```powershell
python scripts/audio/listen_mix.py --sheet docs/04-experience/ui-redesign/slusanje/slusanje-talasi.png
```

- **Efekti:** WAV iz kataloga (`game/data/audio/sounds.json`), s pravilima `AudioManager.play`:
  - glasnoća = `db` iz kataloga (+ `volume_db`);
  - pitch = slučajno iz `pitch` × 2^(polutoni/12), sa lancem (`step` izvana ili prozor), npr. `reward_tick` 0…5, `bloom_step` +2/+4;
  - cooldown po grupi ili id-u;
  - pool od 12 glasova; isti zvuk najviše `max` puta, krade se onaj koji najduže svira;
  - `duck` utiša muziku (0,06 s dolje, pola `hold` drži, pola vraća).
- **Busovi:** SFX 100 = 0 dB, Music 80 = −3,9 dB. Na Masteru je hard limiter −1 dB.
- **Redoslijed i vremena** su iz logova rendera mockupa (`*_sfx.json`, `Sfx.log` kita):
  - `journal_sfx.json` i `prijelaz-sezona_sfx.json` / `uzimanje-nagrade_sfx.json` (`claude/mock-journal-b1da3d`);
  - `shop_seasons_demo_sfx.json` i `app.js` stanje `demo` (`claude/mock-shop-seasons-d6f2bf`);
  - `vid-pip_sfx.json` (`claude/mock-shop-looks-5266e5`);
  - `merge-hint_sfx.json` i `arena.js` (`claude/mock-shop-boosters-cf6204`).
- **Šta nije iz loga:**
  - S2 B: fanfara 0,3 s poslije coina, iz pitanja S2.
  - L1: tapovi na Pipa svakih 1,6 s. Potpis `sig_*` traje 1,3–1,5 s.
  - B1 C: krug B −10 dB bez ducka, kako ga opisuje [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]], pitanje 3.
- **Pakovanje (nije igra):** muzika kreće od 4. sekunde teme u svakoj opciji (ista podloga za A i B), uz fade in 0,15 s i fade out 0,35 s. Opcije razdvaja 1 s tišine. MP3 je mono, 44,1 kHz, 112 kb/s, svaki fajl ispod 1 MB.

## Ograničenja

- **B1 C:** AudioManager danas utiša muziku na `merge_t3` bez obzira na `volume_db`. Ako izabereš C, pozivu u pregledu treba zastavica „bez ducka”.
  - `novi-zvukovi` predlaže za C i manji skup zvukova: prst `seed_pick`, spajanje `merge`, T3 `merge` korak 4, led `muncher_freeze`. Ovaj fajl svira isti krug kao B, samo tiše, kako je opcija C opisana u pitanju B1.
- **Resampler:** pitch se ovdje računa linearnom interpolacijom, a Godot ima svoj resampler. Razlika može biti samo u najvišim frekvencijama, ne u glasnoći ni vremenu.
- **Nema vibracije ni slike.** Za sliku su videi mockupa (mjesta su navedena u pitanju Z1).
- **Korak mjerenja:** brojevi po opciji su mjereni prije MP3-a, svaka opcija posebno. ebur128 mjeri prozor od 400 ms svakih 100 ms, pa isti kratki zvuk u cijelom fajlu može izaći do 0,5 dB drugačije (npr. Z2: −20,4 po opciji, −20,9 u fajlu).

## Povezano

- [[04-experience/_index|← 04-experience]]
- [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]]: novi zvukovi, mapa interakcija i pitanja 2, 3, 5 i 6 (izvor S2, B1, J3 i Z2)
- `docs/04-experience/ui-redesign/pitanja-zvuk-pokret-fps.md` (grana `claude/ui-kit-f5144a`): pitanja vlasniku; Z3 i Z4 su u `slusanje-z3-z4.md` na toj grani
- [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]]: snimak miksa iz igre, s kojim su brojevi uporedivi
