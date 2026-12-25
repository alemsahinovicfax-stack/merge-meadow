---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, auto-merge, arena, tekst, tacke, notify, vodic, basket]
povezano: [plan-build-22a, boost-auto-merge, P07-home-tacke, P11-journal-tutorial-sezone, greske-katalog]
ai_sažetak: "Build 22 P12 (vlasnik 2026-12-23, druga proba na laptopu): 1 — Auto Merge let koji je krenuo uvijek se završi spojem (prst, ručni spoj, Nibbs, pauza, skrivena stranica i odlazak u Camp ga više ne prekidaju; sjemenka u letu se ne može uhvatiti); 2 — odsječeni repovi slova (g j p q y) popravljeni opšte; 3 — lekcija Basketa tek kad picker ima sjeme; 4 — tačke: tab Home u donjem meniju gori dok na Homeu nešto čeka (Basket, Boosts, Gift, berba aktivne sezone, Level Path, Looks), Journal brojač svjetluca kao tačka, tabela izvora."
---

# P12 — Auto Merge do kraja · odsječeni tekst · lekcija Basketa · tačke u meniju

> Vlasnik 2026-12-23, druga proba builda 22 na laptopu (poslije [[P11-journal-tutorial-sezone]], prije uploada; ostaje code 22 / 1.0.3). Dio [[plan-build-22a]].

## Cilj (riječi vlasnika, kratko)

1. **Auto Merge „gličuje":** kad igrač brzo spaja dok auto spoj leti, animacija se prekine i ponavlja. „Kada animacija krene, da je ništa ne može zaustaviti, ni igrač, ni čudovište" — let i spoj se uvijek završe.
2. **Tekst:** u Campu (Flowers) se slovo „g" vidi napola. Popraviti generalno.
3. **Basket lekcija** tek kad u Basketu ima sjeme koje se može izabrati.
4. **Tačke:** Basket (vrjednije sjeme), Boosts (nadogradnja), Daily chest — tačka u ćošku i svjetlucanje kao tab Flowers u Campu; u donjem meniju tačka dok se ne riješi, i za višak cvijeća (Camp), ★3 za claim u Journalu i cvijeće za berbu na polju trenutno izabrane sezone.

## 1 — Auto Merge: let koji je krenuo uvijek se završi

**Uzrok „gličovanja":**
- Hvatanje bilo koje sjemenke **iste vrste i tiera** kao par u letu poništavalo je let (`held_group`, pravilo 4). Hvatanje sjemenke u letu ga je također poništavalo (`grab`, pravilo 2).
- Poslije poništenja novi pokušaj je dolazio za 1 s.
- Kod brze igre (polje ima 2–3 vrste) igrač skoro uvijek dira istu grupu. Zato se let prekidao i ponavljao u krug.

**Novo pravilo (ide u [[boost-auto-merge]] § 3, pravila 2, 4, 5 i 6):**

| Šta se desi usred leta | Prije | Sada |
|---|---|---|
| Prst na sjemenku u letu (tap, vučenje) | let poništen, sjemenka u prstu | **ništa**: dodir se proguta (ne uhvati ni nju ni sjemenku ispod), let ide dalje |
| Igrač uhvati / spoji drugu sjemenku iste grupe | let poništen (`held_group`) | let ide dalje i spoji se |
| Igrač spoji bilo šta drugo | let ide dalje | isto |
| Nibbs | ne može pojesti sjemenku u letu | isto (pravilo 3) |
| Popup, vodič | let se završi, novi ne kreće | isto |
| Pozadina (Android pauza) | let poništen | let leti dalje; ako igra stoji u pozadini, sleti čim se igrač vrati. Novi let ne kreće |
| Stranica Arene nestane (tab, swipe) | let poništen | par **sleti odmah** (`finish_now`) |
| „Back to Camp" | let poništen | par prvo sleti, pa sjemenke polja idu u vreću |
| Nivo 0 / druga sezona usred leta | let poništen | let sleti, pa boost miruje |
| Sjemenka nestane s polja | poništen (`lost`) | isto. Odbrana koja se ne bi smjela desiti |
| Izlaz iz stabla (ekran se gasi) | poništen | isto. Sjemenke polja ionako nisu u saveu |

- **Izbor para** je isti kao prije. Sjemenka u prstu i njena grupa, Nibbsova meta, Magnet partner i meta Merge Hinta se ne biraju za **novi** let.
- **Puls „spoji me"** (držana sjemenka) više ne pali par u letu, jer se taj par spaja sam.
- **Kod:**
  - `arena_auto_merge.gd`:
    - `tick` pomjera let prije provjere pauze;
    - nema `on_player_grab`;
    - novo `finish_now(reason)`;
    - brojači `flights_this_round` i `finished_now_this_round`.
  - `arena_seed_chip.gd` `_gui_input`: dodir na sjemenku u letu se proguta.
  - `merge_arena_controller.gd`:
    - skrivanje stranice i `_end_session_to_camp` zovu `finish_now`;
    - `_set_pair_pulses` preskače let.
- **Testovi:**
  - novi `arena_auto_merge_touch_smoke` § 5 (pravi dodir, nivo 4, 16 s brze igre): igrač ručno spaja (prvo istu grupu kao par u letu) i tapka sjemenke u letu. Rezultat: 8 letova, 8 spojeva, 14 ručnih spojeva za vrijeme letova, 0 poništenja. Stari kod bi tu pao: hvatanje iste grupe je poništavalo let;
  - prepisani slučajevi u `arena_auto_merge_smoke` (§ 2, 5, 6), `arena_auto_merge_touch_smoke` (1, 2), `arena_auto_merge_bughunt_smoke` (tap_flying, grab_flying_to_partner, grab_partner, same_group_press, multitouch, touch_on_overlap, cancel_next_to_finger, long_frames, season_switch, level_change) i `arena_auto_merge_hub_smoke` (page_hidden, background, novi camp_exit);
  - novi GUT `test_auto_merge_flight` (5): let sleti uz svaki razlog pauze, `finish_now`, dodir na sjemenku u letu, `lost` jedino poništenje.

## 2 — Odsječeni repovi slova

**Uzrok** ([[greske-katalog]] #103):
- Tijesni fontovi u Campu, Journalu i popupima (`UiCamp.tight_font`, `UiStage.font`) imaju red visok tačno koliko i font (kao u mockupu). Rep „g“ zato viri oko 7 px ispod recta Labela.
- Label s `clip_text = true` reže sve što viri iz njegovog recta.
- Na slici vlasnika (Camp → Flowers, „Amber Magnolia“) to je chip i Trade traka.

**Ispravka (opšta):**
- `clip_text` je izbačen iz cijele igre. Ostao je samo u dev skriptama.
- Jednoredni tekst koji ne stane dobije „…“ kroz novi `UiTextLayout.ellipsize`. Godot takvom Labelu već daje minimalnu širinu 1, pa se raspored ne mijenja ni za piksel, a „…“ izgleda isto.
- Ispravljeno:
  - Camp chip (ime i oznaka „Kept“) i duh-chip;
  - Trade traka (ime, linija spajanja, traka rezerve);
  - ime sezone na kartici Campa;
  - ime u Journalu;
  - natpis moda u runu;
  - 4 helpera naslova i statistike (`UiTextLayout`).

**Test:**
- novi `text_clip_audit_smoke` hoda po pravom hubu na 4 ekrana (1080×1920, 1080×2400, 1440×1920 tablet, 1080×2160). Obiđe 88 ekrana i ~1100 tekstova: Home, Camp, Arena, Journal, Shop, Settings, Run HUD i pauza. Kutija slova (pravi ascent / descent fonta) mora stati u svaki clip rect;
- prije ispravke je pao s 8 odsječenih tekstova na sva 4 ekrana, a sad prolazi;
- Camp, Journal, Shop, Settings i Run smokeovi (20) prolaze; GUT prolazi.

**Slike** (`P12-slike/`, lokalno, gore prije / dole poslije):
- `textclip_chip_amber_magnolia_*`, `textclip_trade_bar_*`, `textclip_trade_warning_*`, `textclip_chip_kept_badge_*`, `textclip_journal_row_*`;
- cijele stranice `textclip_camp_flowers_*`, `textclip_camp_seeds_*`, `textclip_journal_*`;
- `textclip_ellipsis_gore_clip_text_dole_ellipsize.png` pokazuje da je „…“ isto.

## 3 — Lekcija Basketa tek kad ima izbora

- `GuideHub._home_extra`: kartica „Choose seeds" (`home_basket`) kreće tek kad `GameState.get_basket_candidates(sezona polja na Homeu)` nije prazan. To je ista lista koju picker nudi: vrsta koju je igrač uhvatio bar jednom i koja je otključana, u sezoni polja (P11).
- Prije toga picker bi pokazao samo praznu karticu, a lekcija bi tražila izbor koji ne postoji. Lekcija čeka i pojavi se sama kad igrač uhvati prvo sjeme te sezone (vodič gleda 4 × u sekundi).
- **Test:** GUT `test_guide_basket_gate` (4): ništa uhvaćeno → čeka; uhvaćeno sjeme sezone → može; sjeme druge sezone se ne računa; null je siguran.

## 4 — Tačke: element, donji meni, svjetlucanje

Stil ostaje jedan za cijelu igru ([[P07-home-tacke]], `NotifyDot`): crvena Ø 36, rub 4, gore desno, diše, a peach pojas pređe preko elementa svake 3 s. Uz Reduce motion stoji, bez pojasa.

**Šta je već postojalo (P7):** Basket, Boosts i Gift već imaju tačku s pojasom, isto kao tab Flowers. Tab Camp u meniju ima tačku za višak cvijeća, a Journal ima brojač.

**Novo u P12:**
- **Tab Home** u donjem meniju dobije tačku s pojasom dok na Homeu nešto čeka (`scripts/ui/home_news.gd`).
- **Journal** brojač ★3 nagrada (i novih cvjetova) sad svjetluca kao tačka: pojas ide preko tile-a ispod brojača, a brojač ostaje na vrhu.
- Hub osvježava tačke menija **jednom u sekundi**, pa i na svaku promjenu stranice i headera. Tako se upale i kad se stanje promijeni samo od sebe: cvijet izraste, počne novi dan za poklon.

### Tabela

| Izvor | Tačka + pojas na elementu | Tab u donjem meniju | Gasi se kad |
|---|---|---|---|
| Basket: picker nudi vrjednije sjeme koje igrač još nije vidio (korpa nije prazna) | Basket pločica (P7) | **Home** | otvori picker (sve ponuđeno = viđeno) |
| Boosts: nadogradnja se može kupiti (sezona polja) | Boosts pločica (P7) | **Home** | kupi je, ili više nema dovoljno coina / cvijeća |
| Daily chest spreman | Gift pločica (P7) | **Home** | otvori poklon (do sutra) |
| Berba: izrasli ★3 cvjetovi na polju **trenutno izabrane sezone** | — (cvijet se vidi na polju i ima svoj „spreman“ znak) | **Home** | ubere sve spremne |
| Level Path nagrada čeka (sezona polja) | Play (P7) | **Home** | pokupi nagradu |
| Nova stavka u Ormaru | Looks pločica (P7) | **Home** | otvori Ormar |
| Nagrada dnevnog zadatka ili bonus čeka (build 23 · G1, [[daily-goals]]) | Goals pločica ispod Gifta (tačka + tri tačkice napretka) | **Home** | pokupi sve nagrade u modalu „Daily goals“ (sutra novi zadaci) |
| Pip drži poklon na polju (build 23 · G4 mali dnevni, G3 povratak, [[G2-G4-dnevni-pokloni]]) | — (kutija u oblačiću iznad Pipa se vidi na polju) | **Home** | tap na Pipa (preda poklon) |
| Vijenac pune livade čeka claim (build 23 · D3, sezona polja) | kartica sezone (Themes / Seasons) | **Home** | pokupi 300 coina tapom na „Claim“ ispod vijenca |
| Novi višak cvijeća | tab Flowers u Campu (P7) | **Camp** (P7) | otvori tab Flowers / proda |
| ★3 nagrada u Journalu (i novi cvjetovi) | red u Journalu („Tap!“) | **Journal**: brojač, sad i s pojasom | pokupi nagradu / pogleda novo |

**Odluke:**
- **Home tab = bilo koja tačka na Home polju + berba.** Vlasnik je nabrojao Basket, Boosts, Daily chest i berbu. Level Path i Looks su dodani da pravilo bude jedno: „tačka na tabu = nešto s tačkom čeka iza njega“. Ako vlasnik želi samo njegova četiri izvora, to je jedan red u `home_news.gd`.
- **Sezona** je polje otvoreno na Homeu, a inače aktivna sezona (`upgrade_sheet_season_id`, ista kao Boosts pločica). Od P11 je to uvijek ista sezona. Izrasli cvjetovi druge sezone ne pale Home tab.
- **Tačka gori i dok je igrač na Homeu.** Gasi se tek kad se stvar riješi (vlasnik: „dok se ne riješi“). Na aktivnom (peach) Home tabu pojas se slabo vidi, ali tačka i dalje diše.
- **Kartica sezone** u izboru sezona (nagrada druge sezone) ostaje samo na kartici, ne pali Home tab.

**FPS** (laptop, AMD iGPU, OpenGL, `notify_dots_capture` MM_PART=bench, 5 krugova, 8 tačaka na ekranu: Gift, Upgrades, Looks, Basket, Play, tab Home, tab Camp, Journal):

| Slučaj | medijan | prosjek | p95 |
|---|---|---|---|
| A — tačke ugašene | 5,82 ms | 6,50 ms | 9,23 ms |
| B — upaljene (disanje + pojas) | 5,74 ms | 6,36 ms | 8,95 ms |
| C — upaljene, Reduce motion | 5,97 ms | 6,59 ms | 9,10 ms |

B − A je u šumu (−0,08 ms medijan). Apsolutna vremena su viša nego u P7 jer je u isto vrijeme radio drugi test. Shader je isti kao u P7 (jedan `ColorRect`, `TIME`, bez `_process`). Novo je samo što pojas ide i uz brojač.

**Testovi:**
- novi `home_tab_news_smoke` (pravi hub): svaki izvor sam upali tačku Home taba, a njegovo rješenje je ugasi (Basket, Boosts, Gift, berba). Berba broji tačno onoliko cvjetova koliko polje nudi. Cvjetovi druge sezone ne pale tačku. Tačka diše i svjetluca. Journal tab s brojačem svjetluca bez tačke. Reduce motion: tačka stoji;
- ažuriran `notify_dots_smoke` (brojač pobjeđuje tačku, ali tab svjetluca; pojas je ispod brojača).
- novi GUT `test_home_news` (6): prazan Home bez tačke; Gift do otvaranja (i tek poslije tutorijala); Boosts dok ima coina i cvijeća; berba broji samo izabranu sezonu i gasi se kad je sve ubrano.

**Slike** (`P12-slike/tacke/`, lokalno): `dots_home.png` (tab Home s tačkom, Camp s pojasom), `dots_camp.png`, `dots_home_rm.png` (Reduce motion).

## Za vlasnika (proba na laptopu)

- **Auto Merge:** Arena, nivo 4, puno polje, spajaj što brže, i istu vrstu koja leti. Svaki par koji krene doleti i spoji se, bez ponavljanja. Tap na sjemenku u letu ne radi ništa.
- **Basket lekcija:** na novom saveu se ne pojavi dok ne uhvatiš prvo sjeme sezone.
- **Tačke:** kad na Homeu nešto čeka (poklon, boost, vrjednije sjeme, cvijeće za berbu), tab Home dole ima crvenu tačku koja svjetluca.

## Release notes (prijedlog za novi AAB, 470 znakova)

Prijedlog P11 je imao 479 znakova. Red o Basketu sad govori o tačkama i na tabu Home. Kad prođe novi `release-check`, ovaj tekst ide u [[upload-build-22]] § 6.

```
What's new in 1.0.3:
• New Auto Merge boost: matching Arena seeds merge on their own.
• New run screen: Pip hops stones as a flower grows.
• Each season keeps its own seeds and flowers.
• Tap a 3-star flower in the Journal for bonus coins.
• Tap to move option (Settings > Gameplay) and a calmer swipe.
• Sound controls in the pause menu.
• Red dots show what's waiting, on the Home tab too.
• Sell all shows your coins; Revive keeps the track ahead.
• Many small fixes.
```

## Povezano

- [[plan-build-22a]] · [[boost-auto-merge]] · [[P07-home-tacke]] · [[P11-journal-tutorial-sezone]] · [[greske-katalog]] · [[_index|← Produkcija]]
