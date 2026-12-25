---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, pregled-koda, greske, release]
povezano:
  - integracija
  - greske-katalog
  - G2-G4-dnevni-pokloni
  - daily-goals
  - analitika-v2
  - K1-ocjena-i-tehnika
ai_sažetak: "Pregled koda builda 23 prije puštanja (grana claude/b23-review-fixes od claude/build23-integration): 5 ispravljenih grešaka s testovima (#130–#134: stari save pokaže 7 dana niza, Gift poslije ponoći, Back s otvorenim prozorom, Welcome back preko prozora poklona, nevidljiv vijenac), nijedna dupla nagrada ni izgubljen coin; tabela provjerenog i spisak sumnjivog."
---

# Build 23 — pregled koda prije puštanja

> **Grana:** `claude/b23-review-fixes`, napravljena od `claude/build23-integration` (`37c6ab9`). Nije pushana, master nije diran. Integraciona sesija je spaja.
> **Obim:** `git diff master..claude/build23-integration -- game/` — 49 commitova, 141 fajl (+11 677 / −344). Ušli su Daily Goals, niz dana, Pipov poklon, „Pip te čeka“, Ember Fen, vijenac, In-App Review, newer-save guard, analitika v2, B9, F4, C3 i B15.
> **Kako:** GameState, domene (`daily_gift`, `daily_goals`, `meadow_trophy`, `endless_goals`, `level_path`), save i run sam pročitao red po red. Analitiku s In-App Reviewom i UI su paralelno pregledala dva agenta, samo čitanjem. Svaki njihov nalaz o grešci sam provjerio u kodu prije nego je ušao ovdje; redove „OK“ iz njihovog dijela (analitika, Review, UI) nisam ponovo čitao red po red.
> **Pravilo za grešku:** prvo test koji je hvata i pada bez ispravke, pa ispravka, pa unos u [[05-technical/godot/greske-katalog|katalog grešaka]].

## 1. Ukratko

- **Ispravljeno je 5 grešaka (#130–#134).** Nijedna ne daje duplu nagradu i nijedna ne gubi coine: svaka funkcija koja daje nagradu u GameStateu ima svoju zaštitu, pa drugi tap vrati 0. Greške su u onome što igrač vidi i kad može tapnuti.
- **Najvažnija je #131.** Igra ostavljena u pozadini preko noći ujutro na Gift kaže „Tomorrow“ umjesto da da poklon, a to je najčešći način igranja na telefonu.
- **Blokera nema.** Analitika ne šalje lične podatke ni slobodan tekst. In-App Review ne može zaustaviti igru, nema `await` ni tajmera koji mogu visiti. Newer-save guard ne blokira save iste verzije.
- **Sumnjivo** (§ 4): uglavnom svjesne odluke iz planova (In-App Review troši 60 dana i kad Play ne pokaže karticu) i pomjeranje sata, koje daje sitnu prednost kao i ranije.

## 2. Ispravljeno

| # | Šta igrač vidi | Uzrok | Ispravka | Test |
|---|---|---|---|---|
| **#130** | Otvori sanduk u buildu 22, ažurira isti dan, tapne Gift: „Tomorrow: Day 1“ i traka sa svih 7 dana uzetih | stari save nema ključ niza → korak 0 + današnji datum = „upravo uzet 7. dan“ | stari sanduk (75 C + 5 = dan 1) se računa kao dan 1; sljedeći je dan 2. Bez starog sanduka niz kreće od dana 1 | `test_daily_gift`: `test_old_save_chest_counts_as_day_one`, `test_old_save_opened_today_shows_day_one_taken` |
| **#131** | Poslije ponoći ili noći u pozadini: Home tab ima tačku, Gift nema; tap kaže „Tomorrow: Day N+1“, poklon tek poslije promjene stranice | stanje pločice se računa samo pri promjeni stranice ili polja | tap prvo osvježi pločicu; povratak iz pozadine (`NOTIFICATION_APPLICATION_RESUMED`) upali tačku | `daily_gift_smoke` dio „new day“ |
| **#132** | Back dok je otvoren prozor „Daily goals“ (ili poklon) zatvori polje, a prozor ostane preko kartica sezona | Back na polju nije gledao otvorene prozore | Back zatvori prozor koji se zatvara tapom van; prozor s odlukom ostaje; polje se ne dira | `daily_goals_smoke` korak zatvaranja (Back) |
| **#133** | Tap na Pipa (povratak), pa u 0,6 s tap na Gift: prozor poklona se otvori i odmah ga prebriše „Welcome back!“ | odgođen prozor je koristio isti PopupModal bez provjere; `await` na meniju (greška u logu ako Play oslobodi meni) | „Welcome back!“ čeka da se otvoren prozor zatvori; tajmer s `connect`, bez `await` | `daily_gift_smoke` dio „comeback waits“ |
| **#134** | Vijenac pune livade nevidljiv do kraja sesije, a tačke gore | ulaz vijenca (alpha 0) otkazan promjenom sezone, a nova sezona ne vrati alpha | `setup()` s drugom sezonom vrati alpha i skalu | `test_meadow_trophy`: `test_badge_shows_again_when_the_season_changes_during_its_pop` |

Svaki test je pao bez ispravke i prolazi s njom. Detalji su u katalogu, #130–#134.

## 3. Tabela provjerenog

| Oblast | Šta je provjereno | Rezultat |
|---|---|---|
| **Datumi** | ključ dana = lokalni datum (`_today_key`), razlika dana kroz `ActivityLog.day_number` (UTC ponoć datuma → ljetno računanje vremena ne pomjera dan) | OK |
| | ponoć uz otvorenu igru: zadaci se otkotrljaju pri sljedećem pitanju (pločica svake sekunde), nepokupljeno se isplati samo; tap na stari zadatak vrati 0 | OK |
| | ponoć ili noć u pozadini: pločica Gift | **ispravljeno #131** |
| | sat vraćen unazad: niz stoji, povratak se ne pali (`touch` ignoriše gap ≤ 0) | OK (Pip i zadaci: § 4) |
| | sat pomjeren naprijed 3+ dana pa nazad: poklon za povratak | sumnjivo, § 4 |
| | prvi dan: zadaci, Pip i niz tek poslije tutorijala (prvi run se ne broji u zadatke) | OK |
| | igrač 30 dana odsutan: niz stoji (MISSED_STEP_BACK 0), povratak 150 C, zadaci za danas, stari nepokupljeni isplaćeni | OK (tekst „yesterday“: § 4) |
| **Save** | stari save build 20/21/22 bez ključeva `daily_gift`, `daily_goals`, `meadow_trophies`, `season_endless_goals` → prazno ili izvedeno, bez rušenja | OK |
| | stari save: prikaz niza na dan ažuriranja | **ispravljeno #130** |
| | pokvareni tipovi (`step: "x"`, `goals` nije niz, nepoznata vrsta zadatka, ciljevi Endlessa van liste) | OK — odbačeni |
| | `.bak` / `.tmp` vraćanje + newer-save: učita se, ne prepiše | OK |
| | newer-save guard: isti version code i isti SAVE_VERSION nisu „noviji“ (stroga `>`); stari save nema `build` = 0 | OK |
| | `project.godot` `config/version_code` = export (release-check to drži) | OK |
| | odgođeni save poslije isplate zadataka: ubijena igra prije savea ponovi isto otkotrljavanje (nema duple isplate) | OK |
| **Ekonomija** | dupli tap na Claim (zadatak, bonus, sanduk, Pip, vijenac, Level Path): druga isplata 0 ili {} | OK |
| | Revive: zadaci broje samo razliku (sirovi zbir runa), Endless ciljevi se ne vraćaju, clawback ne dira ciljeve | OK |
| | Double (reklama) ne udvostručuje Endless ciljeve | OK |
| | sjeme poklona: samo otključane vrste aktivne sezone; rijetko → ★2 / ★3, inače bilo koja; prazan bazen → Clover | OK |
| | Ember Fen: lokot isključen, SKU u konfiguraciji, vijenac i tačke samo za sezone koje se igraju (`is_season_playable`) | OK |
| | izvori coina za analitiku: svaki `_add_coins` ima izvor | OK (povrat u IAP: § 4) |
| **Analitika** | lični podaci, slobodan tekst: sve iz fiksnih lista, kategorija ili brojeva; poruka greške Reviewa se ne šalje | OK |
| | pristanak: opt-out ne postoji (anonimni Aptabase, analitika-v2 § 5); pristanak za reklame (UMP) se šalje jednom | OK, po planu |
| | duplo slanje (`goals_open` 1 × dnevno, `goal_done` samo novo, `goals_bonus`, `first_fail`, `season_unlock`) | OK |
| | rast reda i fajla (MAX_QUEUE 200, ograničeni ključevi) | OK |
| | stari događaji (#109), novi session na negativnom odsustvu | OK |
| **UI** | dupli tap ili tap tokom animacije (Goals, Pip, vijenac, Gift, Update notice) | OK |
| | tačke: Goals, Home, Arena, Pip oblačić, vijenac — gase se poslije claima | OK; Gift **#131**, vijenac **#134** |
| | Back s otvorenim prozorom | **ispravljeno #132** |
| | dva prozora preko istog PopupModala | **ispravljeno #133** |
| | signali spojeni dvaput, redovi koji cure | OK |
| | prije tutorijala: nema pločice Goals ni Pipovog poklona | OK |
| | F4 brojač coina, Level Path pilula cilja, loot red ciljeva, „New seed!“ (pita prije upisa u Journal) | OK |
| **Android** | In-App Review bez plugina, s greškom, bez povratnog signala: igra ide dalje (bez `await` i tajmera); `_in_flow` samo blokira novo pitanje u toj sesiji | OK |
| | Java plugin: svaki put emituje `review_flow_finished` jednom; tipovi argumenata se slažu | OK |
| | export: AAR, minSdk 24, plugin uključen u `project.godot` | OK |
| | AdMob izmjene: nagrada samo uz `_reward_earned`, bez duple nagrade | OK |

## 4. Sumnjivo, nije potvrđeno ili je namjerno

| Šta | Zašto nije ispravljeno | Preporuka |
|---|---|---|
| In-App Review: kad Play ne pokaže karticu (offline, nema Play, „busy“), igra ipak čeka 60 dana i šalje `review_prompt_shown` (`in_app_review.gd:162-173`) | namjerno: K1 § 4 i test `test_asked_is_saved_even_if_play_fails` | odluka vlasnika; ako hoće ponovni pokušaj, u `_on_flow_finished` za rezultat 1 ili 3 vratiti `last_ask_unix` (malo posla) |
| Sat vraćen unazad: Pipov mali poklon i zadaci tog dana se mogu dobiti ponovo; sat naprijed 3+ dana: poklon za povratak | isto važi za dnevni sanduk od ranije; korist je mala i u korist igrača (Pillar 2) | ostaviti |
| Putovanje preko datumske linije: dan se ponovi | kao gore | ostaviti |
| Red „Added from yesterday“ kaže „yesterday“ i poslije 30 dana odsustva | samo tekst | može ići u male stavke |
| Stari save: igrač koji je igrao svaki dan, ali 3+ dana nije otvorio sanduk, na dan ažuriranja dobije „Welcome back!“ | plan G2–G4 svjesno uzima dan zadnjeg sanduka kao zadnji viđen dan; u korist igrača | ostaviti |
| Novi igrač koji je instalirao, nije završio tutorijal i vratio se poslije 3+ dana dobije „Welcome back!“ odmah poslije prvog runa | u korist igrača, rijetko | ostaviti |
| Analitika: marker sesije čita se odgođeno, pa bi `err_unclean` mogao doći lažno | `ERROR_EVENTS_ENABLED = false` u ovom buildu, pa nema efekta | ispraviti prije uključivanja (čitati marker odmah u `_start()`) |
| Analitika: sažetak dana se ne šalje na pauzi dok je reklama „na ekranu“ (0,5 s) ili kad Review/Play kartica potroši kvotu od 2 sažetka dnevno | ništa se ne gubi, ide na prelazu dana; plan to prihvata | ostaviti |
| IAP: povrat coina kad kupovina coinima ne uspije bilježi izvor „other“ | ta grana „ne bi trebala“ da se desi; samo tačnost statistike | ostaviti |
| Red analitike: ako se red skrati sprijeda dok je paket u letu, `ack` obriše 1 neposlan događaj | od ranije (master), tek poslije sedmica offline | ostaviti |
| `project.godot` nema `application/config/quit_on_go_back` (Godot podrazumijeva `true`) | od ranije, van builda 23; nije provjereno na telefonu | jednom na telefonu provjeriti da Back na Homeu ne gasi igru |
| `daily_gift_smoke` dio G4 („tap na kutiju iznad Pipa“) pao je jednom pod opterećenjem, a prošao u 3 druga pokretanja | isti razred kao #115 (sačekaj N s) | ostaviti; ponoviti sam ako padne |

## 5. Testovi

Sve je pokrenuto headless, s `--audio-driver Dummy`, sa `APPDATA` u scratch kopiji (pravi save nije diran) i po jedan Godot proces.

- **GUT:** 421 / 421 (bilo 418; +2 za #130 u `test_daily_gift`, +1 za #134 u `test_meadow_trophy`).
- **Smokeovi** (za dijelove koje sam dirao), svi OK:
  - `daily_gift_smoke`, s novim dijelovima „new day“ (#131) i „comeback waits“ (#133);
  - `daily_goals_smoke`, s novim Backom (#132);
  - `meadow_trophy_smoke`, `wardrobe_smoke`, `settings_screen_smoke` (Back), `level_path_smoke`, `daily_chest_look_smoke`, `notify_dots_smoke`.
- Pun `smoke-all` nije pokrenut (pravilo zadatka); integraciona sesija ga pušta poslije spajanja.

## Povezano

- [[integracija]] · [[05-technical/godot/greske-katalog|greske-katalog]] · [[G2-G4-dnevni-pokloni]] · [[daily-goals]] · [[analitika-v2]] · [[K1-ocjena-i-tehnika]]
- [[06-production/_index|← Produkcija]]
