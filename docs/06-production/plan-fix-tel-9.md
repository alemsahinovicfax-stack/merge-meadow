---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, run, polje, kamp, boostovi, settings]
povezano:
  - plan-fix-tel-8
  - telefon-playtest-1209b-izvjestaj
  - CHECKPOINT
ai_sažetak: "FIX-TEL-9 (2026-12-10): glavni plan — grm s pravim cvijećem/coinima i sezonskim izgledom, brže skakanje po stazama, polje bez stropova (sjeme 60 % jednom dnevno po cvijetu) i Pip hoda do cvijeta s perspektivom, boost bez resursa vodi u Camp i pokaže šta fali, Camp zaključava cvijeće potrebno za boostove, korpa +10 %, slider zvuka na tap, album bez T3."
---

# FIX-TEL-9 — glavni plan

> Zahtjev vlasnika 2026-12-10 (poslije FIX-TEL-8 / build 18). Prethodno: [[plan-fix-tel-8|FIX-TEL-8]] · izvještaj [[telefon-playtest-1209b-izvjestaj|1209b]].
> Svi zahtjevi su **eksplicitni** → scope odluka vlasnika (bez ⚠️ SCOPE bloka; red u `scope-i-granice.md`). Pillar 2: ništa ne uvodi plaćanje ni reklame — OK.

## Podplanovi i vlasništvo nad fajlovima

Rad ide paralelno u **istom checkoutu** (FIX-TEL-5…8 nisu commitani → bez worktreeja). Svaki agent dira **samo svoje fajlove**; zajednički fajlovi su označeni i mijenjaju se samo u svom dijelu (Edit, nikad prepisivanje cijelog fajla).

| Podplan | Šta | Vlasnik | Glavni fajlovi |
|---|---|---|---|
| [[plan-fix-tel-9a-grm|9a]] | Grm: cvijet te vrste viri iz grma (2 cvijeta = 2 sjemena), tačan broj coina nacrtan, sezonski izgled + blaga razlika po grmu | agent „run-grm" | `run/reward_bush.gd`, `run/run_bush_fx.gd`, `visual/ui_run.gd` (samo bush dio), `assets/run/bush/*`, generator grma, `run/run_controller.gd` (samo bush spawn/nagrada) |
| [[plan-fix-tel-9b-staze|9b]] | Brže skakanje staza: potez se okida tokom prevlačenja, ne tek na puštanje; više poteza zaredom bez čekanja | agent „run-staze" | `run/player.gd`, novi smoke |
| [[plan-fix-tel-9c-polje-pip|9c]] | Polje: bug „ne pušta ništa", **bez dnevnih stropova** (coini uvijek kad izraste; sjeme 60 % **jednom dnevno po cvijetu**), Pip hoda do cvijeta po x i y, perspektiva (manji gore) | agent „polje" | `economy/field_harvest.gd`, `ui/season_field*.gd`, `meta/meta_hub_controller.gd` (samo harvest dio), `autoload/game_state.gd` (samo `field_*`), `dev/economy_sim.gd` (berba), field smokes, vodič `home_pick` |
| [[plan-fix-tel-9d-fali-resurs|9d]] | Boost bez resursa: shake do kraja → prebaci u Camp → označi cvijet koji fali (trese, okvir blinka, „Need N more …"); coini: blinka coin čip gore; ako cvijeta nema u Campu → izmišljen „duh" čip / poruka | agent „kamp" | `ui/main_menu.gd` (samo deny put), `meta/meta_hub_controller.gd` (nova navigacija + chrome highlight), `camp/camp_controller.gd`, `camp/camp_stash_chip.gd`, `camp/camp_stash_tab.gd`, `visual/ui_camp.gd` |
| [[plan-fix-tel-9e-kamp-zakljucano|9e]] | Camp zaključava T2/T3 cvijeće potrebno za boostove (kao zlatni T3 za sezonu): katanac + upozorenje „Magnet Lv 3 needs N more of these" pri trejdu | agent „kamp" (poslije 9d) | `camp/camp_trade_bar.gd`, `camp/camp_controller.gd`, `camp/camp_stash_chip.gd`, `visual/ui_camp.gd`, `autoload/game_state.gd` (samo `upgrade_*` reserve) |
| [[plan-fix-tel-9f-sitnice|9f]] | Korpa **+10 %** (×2 za izabranu vrstu ostaje), slider zvuka na tap bilo gdje, album bez oznake „T3" | glavni agent | `autoload/game_state.gd` (const), `visual/ui_home_field.gd`, `ui/settings_screen.gd`, `ui/collection_journal_row.gd`, `visual/ui_journal.gd` |

Zajednički fajlovi: `meta_hub_controller.gd` (9c harvest dio / 9d navigacija), `game_state.gd` (9c `field_*` / 9e `upgrade_*` / 9f const), `run_controller.gd` (9a bush; 9b ga ne dira — ako mora, javlja glavnom agentu).

## Zahtjevi (riječi vlasnika → kriteriji)

### 9a Grm
- Ako je u grmu sjeme vrste X → iz grma **viri baš cvijet X** (npr. crveni cvijet rijetkosti 2 iz prve sezone). Vrsta se bira **pri spawnu** (ne pri skupljanju), da crtež i nagrada budu isti.
- 2 sjemena → **2 cvijeta vire** i pokupe se 2 (rasipanje 2 komada). Provjeriti da li 2 iz grma postoji (danas `BUSH_SEEDS = 1–2`) — ako ne, dodati.
- Coini: koliko ih je u grmu, toliko ih je **nacrtano** u grmu (danas 3–5; nacrtati tačno N). Iznose ne mijenjati bez sima.
- Grm: tekstura i boje **po sezoni** + blaga razlika po grmu (nijansa, oblik, flip), bez gubitka čitljivosti i bez novih čvorova po frejmu (bench).
- Rasipanje (FIX-TEL-8a) ostaje: komadi = isti crtež koji je virio.

### 9b Staze
- Osjećaj: „kad skočiš na stazu, sljedeće skakanje malo čeka". Uzrok (pregled): potez se okida tek na **puštanje** prsta (`player._handle_swipe` na touch up) → novi potez traži podizanje prsta. Cilj: potez se okida čim prevlačenje pređe prag (ScreenDrag), start se resetuje → više poteza u jednom prevlačenju i brz drugi potez; tween se prekida i nastavlja s trenutne pozicije. Lekcija vodiča `run_swipe` mora i dalje raditi.

### 9c Polje
- Bug: „cvijeće sada ne pušta ništa" — naći tačan uzrok (sumnja: dnevni strop coina 60 / sjemena 6), reprodukovati na kopiji pravog savea (samo čitanje originala).
- Pravila: **nema dnevnih stropova**. Coini uvijek kad je cvijet izrastao (runovi ili vrijeme). Sjeme: 60 % šansa, **svaki cvijet (mjesto) najviše jednom dnevno**.
- Pip **hoda do cvijeta** koji je tapnut — po x i po y (i zadnji red gore), s **perspektivom** (manji gore, veći dolje, proporcionalno), za svaki cvijet.
- Sim ekonomije: izmjeriti pomak tempa (izvještaj, ne blokira — odluka vlasnika).

### 9d Fali resurs
- Tap na boost bez dovoljno resursa: završi se shake → igra prebaci u **Camp**, pravi tab.
- Ako taj cvijet postoji u Campu: čip se označi, **trese**, okvir **blinka**, poruka „Need N more <ime>".
- Coini: isto prebaci u Camp i **označi coin čip gore** (trese / blinka) + poruka koliko fali; ako fale i cvijeće i coini — oboje.
- Ako cvijeta nema u Campu: izmisliti jasan znak (npr. „duh" čip sa siluetom cvijeta i „0 / N" + kako se dobija).

### 9e Camp zaključava za boostove
- Kao zlatni T3 za sljedeću sezonu: T2/T3 cvijeće potrebno za **sljedeći nivo boostova** (Magnet, Loot Boost, Twin Seeds na Homeu) je zaključano (katanac) i trejd upozori: „<Boost> needs N more of these". Ne smije se moći prodati ispod potrebnog.

### 9f Sitnice
- Korpa: `LOADOUT_SPAWN_BONUS` 0,05 → **0,10** (izabrana vrsta ×2 ostaje); tekstovi i testovi; sim.
- Settings: tap bilo gdje na baru zvuka postavi vrijednost (i dalje se može prevlačiti); pravi `InputEventScreenTouch` test.
- Album (Journal): izbaciti oznaku „T3" na trećem cvijetu.

### 9g / 9h (dodato poslije izvještaja, 2026-12-10)
- 9g: korpa = izabrano sjeme +20 % češće nego inače, samo ta vrsta (vlasnik: Loot Boost je već množitelj); izbor korpe bez „N in bag", kratko „+20%".
- 9h: bug s telefona — revive broji run dvaput (polje izraste poslije jednog levela).

## Redoslijed i provjera
1. Glavni agent: ovaj plan, red u `scope-i-granice.md`, 9f.
2. Paralelno: 9a, 9b, 9c, 9d→9e. Svaki agent **prvo** napiše svoj podplan (nalazi iz koda, uzrok, odluke), pa implementira; slike prije/poslije u `fix-tel-9-slike/`.
3. Spajanje: GUT, svi smokeovi (izolovani APPDATA), bench runa (grm) i Arene/Campa, sim ekonomije (9c + 9f zajedno).
4. Version code 19, `release-check.ps1` → RELEASE OK, izvještaj `telefon-playtest-1210-izvjestaj.md`, changelog, katalog grešaka po potrebi.
