---
type: iskustvo
status: draft
milestone: M8
tags: [ui, redizajn, animacija, zvuk, reduce-motion, kit]
povezano:
  - vizuelni-jezik
  - novi-zvukovi
  - audio-direction
  - pristupacnost
  - art-direction
ai_sažetak: "Pokret i zvuk UI redizajna preuzeti iz koda igre (igra je uzor): tabela interakcija s trajanjima, krivuljama i fajl:linijom, Reduce motion po UiMotion, mapa interakcija na sfx id-eve igre, novi zvukovi redizajna — lista zatvorena (journal_page, journal_season, collect_all, bloom_step; look_try = wear; ambijent Shop Seasons samo uz ?amb=1) i izmjereni FPS kita; kit to izvršava kroz motion.css, motion.js i audio.js."
---

# Pokret i zvuk — UI redizajn

Roditelj: [[04-experience/_index|Iskustvo]] · hub redizajna: [[04-experience/ui-redesign/_index|UI redizajn]].
Vizuelni jezik: [[vizuelni-jezik]] (§ 8 animacija, § 9 budžet). Zvuk igre: [[audio-direction]].
Otvorena pitanja vlasniku (zvuk, pokret, FPS): [[pitanja-zvuk-pokret-fps]].

**Pravilo:** igra je uzor. Svaka brojka ovdje je pročitana iz koda igre (`game/scripts/…`, fajl:linija);
kit je ponavlja, ne izmišlja. Ako mockup treba pokret ili zvuk kojeg nema u tabeli, prvo se nađe
najbliži u igri; novi zvuk ide na listu u § 4.3, novi pokret se dogovara prije crtanja.

Kit: `design/ui-redesign/kit/` — `motion.css` (tokeni `--m-*` / `--mt-*` + Reduce motion), `motion.js`
(Godot easing, `UiMotion`, `MM.tween`, `MM.anim.*`, tokeni `MM.motion.T` s izvorom), `audio.js`
(`Sfx.play` po pravilima `AudioManager`, pravi WAV-ovi igre, `Sfx.ambient` samo uz `?amb=1`),
`motion-demo.html` (sve interakcije, krivulje, Journal s novim zvukovima, tura za MP4 sa zvukom).

## 1. Kako mockup koristi pokret i zvuk

1. Uključi `tokens.css` (sam uvozi `motion.css`) i skripte redom: `gen/audio_data.js`, `kit.js`,
   `motion.js`, `audio.js`, pa `phone.js`, `pip.js`, … `components.js` (kao u `motion-demo.html`).
2. U CSS-u koristi samo `var(--m-…)` i `var(--mt-…)` — bez vlastitih ms i `cubic-bezier`. U JS-u
   `MM.anim.*` / `MM.tween` s `MM.motion.T`; zvuk uvijek `Sfx.play(id)` (nikad `new Audio`).
   Interakcije u vremenskoj liniji kao pravi dodir: `buy.tap(t)`, `tabs.tap(id, t)`,
   `ui.sheet(ph, {at})`, `ui.toast(ph, txt, {at})`, `ui.reward(ph, el, {n, to, at})`.
3. `render.py … --seq N` pravi MP4 s audio trakom iz `Sfx.log` (nivoi igre, vrh ≤ −1 dBFS);
   `--no-audio` bez trake. Kit nikad ne svira na zvučnike u renderu; uživo tek poslije prvog dodira.

## 2. Pokret — igra → kit → Godot

Trajanja u sekundama; pikseli u px igre (1080 širina; u kitu ÷ 2,667). „Kit" je CSS token ili JS poziv.

| Interakcija | Igra (izvor) | Trajanje · krivulja · vrijednosti | Kit | Godot poziv |
|---|---|---|---|---|
| Pritisak dugmeta | `shop_buy_button.gd:185`, `ui_coin_price.gd:120`, `hub_pressable.gd` | **trenutno** (zamjena stila); lice 4 px dolje, sjena za toliko kraća | `--m-press: 0s`, `--m-press-px` | `press * 4.0` u `_draw`, stil `pressed` |
| Pritisak taba | `hub_tab.gd:106`, `shop_tab_bar.gd:144` | trenutno; skala 0,96 (hub) / 0,97 (Shop); u Shopu se skupi samo labela (pilule i palac crta traka, `:146`) | `--m-press-scale-tab/-seg`; samo labela: `ui.tabs({press:"label"})` (K6) | `scale = Vector2.ONE * 0.96` |
| Pritisak kartice Ormara | `wardrobe_pressable.gd:92`, `item_card.gd:31`, `ui_wardrobe.gd:88` | 0,08 linear → 0,97 i nazad, oko centra; ne ide kroz UiMotion (isto uz RM) | `.mm-press-card`, `--m-press-card`, `T.cardPress` (K5) | `create_tween().tween_property(self, "scale", ONE * press_scale, T_PRESS)` |
| Skrol liste prstom | `touch_scroller.gd:15–18, 105–147`, `drag_scroll.gd:7` | prag 12 px i \|dy\| ≥ 1,2·\|dx\|; prst 1:1, bez gume; `cancel_press`; inercija v·e^(−4,5 t), 240…6000 px/s, staje < 30 px/s; prst stajao > 0,08 → bez inercije; tiho | `ui.list({touch:true})` / `ui.touchScroll` (K2), `T.scroll` | `TouchScroller.attach(scroll)` |
| Pop promjene stanja (buy → potvrda → Yours, timeout) | `shop_buy_button.gd:195` | 0,088 + 0,132 BACK OUT; 1 → 1,06 → 1 | `mm-state-pop`, `MM.anim.pop` | `tween_property(self, "scale", ONE * UiMotion.peak(1.06), T_POP * 0.4).set_trans(UiMotion.trans(TRANS_BACK))` |
| Traka potvrde | `ui_shop_v2.gd:86`, `shop_buy_button.gd:77` | 3,0 linear, 1 → 0; zlatna, 8 px, 12 px od dna | `--m-confirm`, `.mm-btn-bar` | `tween_method(_set_bar, 1.0, 0.0, T_CONFIRM_TIMEOUT)` |
| Kupljeno: prsten i „✓ Yours" | `ui_coin_price.gd:48–55, 160`, `shop_buy_button.gd:95` | prsten 0,42 CUBIC OUT, r = h · 0,3 → 1,6, 12 px, `#FFF5D1`, alpha 1 − k; lice 0,6 | `--m-ring`, `.mm-btn-ring`, `--m-buying` | `_play_buying()` |
| Drhtaj „fali coina" | `shop_buy_button.gd:147` | 5 × 0,064 linear; x −12 · 12 · −8 · 8 · 0 | `mm-shake-x`, `MM.anim.shake` | `tween_method(_set_shake, …, T_SHAKE / 5)` |
| Oblačić „Need N more coins" | `need_coins_bubble.gd:23, 81` | 0,15 BACK OUT 0,9 → 1 (pivot rep); živi 1,6; nestane odmah | `.mm-need`, `--m-need-*` | `NeedCoinsBubble` |
| Coin čip pulsira (fali) | `meta_hub_controller.gd:870` | 0,12 BACK OUT → 1,06, 0,18 linear → 1; prsten 6 px `#FFD56B` alpha 0,3 | `chip.pulse()` | `pulse_coin_chip()` |
| Potrošnja „−N" | `float_pop.gd:111`, `meta_hub_controller.gd:913` | 0,6 CUBIC IN: y +60, alpha → 0; broj u čipu **skače** | `ui.spendPop`, `MM.anim.spend` | `FloatPop.spend_at()` |
| Zauzeto (novac) | `shop_buy_button.gd:271` | 0,9 petlja; alpha 0,3 + 0,7·(½ − ½ cos); svaka tačka kasni 0,15 | `.mm-busy`, `--m-busy` | `_process` + `_dot_t` |
| Shop tab: palac | `shop_tab_bar.gd:64` | 0,2 CUBIC OUT do taba | `ui.tabs` (`--pos` kroz `MM.tween`) | `tween_property(thumb, "position:x", …, T_TAB)` |
| Shop tab: sadržaj | `shop_screen.gd:340–372` | 0,2 CUBIC OUT; staro alpha → 0; novo alpha 0 → 1 i x ±48 → 0 (smjer taba) | `MM.anim.tabSwitch` | `create_tween().set_parallel().set_trans(CUBIC).set_ease(OUT)` |
| Hub stranica (swipe / tab) | `swipe_pager.gd:11, 159` | 0,28 CUBIC OUT; prst 1:1, gumica ×0,35 na krajevima | `MM.anim.page`, `--m-page` | `tween_property(_pages_host, "position:x", …, UiMotion.dur(SNAP_DURATION))` |
| Hub tab aktivan | `hub_tab.gd:96`, `meta_hub_controller.gd:700` | trenutno (ikona 64 → 72 px, −2 px, alpha 0,82 → 1) | `ph.setTab(id)` | — |
| Sheet ulaz | `sheet_slide.gd:70`, `main_menu.gd:1571` | 0,32 cubic-out od +visina; veo 0 → 1 linear 0,22; 2 kadra zagrijavanja | `.mm-sheet`, `MM.anim.sheetIn` | `SheetSlide.run(sheet, from_y, to_y, ANIM.sheet_in, dim, ANIM.modal_in)` |
| Sheet izlaz | `main_menu.gd:1583–1600` | 0,28 CUBIC IN; veo linear | `.mm-sheet.is-out`, `MM.anim.sheetOut` | `tween_property(…, "position:y", …, UiMotion.dur(ANIM.sheet_out))` |
| Sheet povlačenje | `main_menu.gd:1604–1624`, `flower_detail_sheet.gd:410–447` | > 160 px dolje zatvara (samo `ui_close`); inače nazad 0,18 CUBIC OUT, uz RM odmah | `ui.sheet({drag})` (K3), `--m-sheet-snap`, `T.sheet.closePx` | isto |
| Sheet: Esc / Android back | `flower_detail_sheet.gd:204–214` | zatvara gornji sheet, samo `ui_close` | `ui.sheet({back:true})`, `MM.ui.back()` (K3) | `ui_cancel` / `NOTIFICATION_WM_GO_BACK_REQUEST` |
| Modal ulaz / izlaz | `popup_modal.gd:114–154` | 0,22: kutija 0,9 → 1 BACK OUT + alpha, veo linear · 0,16: → 0,96 CUBIC IN + alpha | `.mm-pop`, `MM.anim.modalIn/Out` | `PopupModal` |
| Coach oblačić | `popup/coach_bubble.gd:7`, `ui_popups.gd:280` | 0,18 BACK OUT 0,85 → 1 (pivot vrh repa); izlaz 0,14 alpha | `--m-coach-*` | `UiPopups.tween_coach_in` |
| Toast (PopupToast) | `popup_toast.gd:35–56`, `ui_popups.gd:289` | ulaz 0,18 (y +24 CUBIC OUT + alpha); vidljiv do 1,6 **od početka**; izlaz 0,16 alpha; najviše 2, korak 116 px | `ui.toast`, `MM.anim.toast`; položaj `{above: el}` / `{bottom}` (K4) | `UiPopups.tween_toast_in` |
| Shop toast | `shop_screen.gd:979–999` | samo alpha: 0,2 / 1,6 / 0,25 linear | `ui.toast(…, {shop: true})` | `_Toast` |
| Nagrade u modalu | `ui_popups.gd:299–312` | čip 0,24 BACK OUT 0,6 → 1 + alpha; stagger 0,09 | `MM.anim.rewardChips` | `UiPopups.tween_reward_reveal` |
| Rasipanje nagrade (berba, ★3, ciljevi, trofej) | `scatter_burst.gd:22–37, 77–139` | lepeza 0,16 (poz. QUAD OUT, skala 0,6 → 1 BACK OUT, nagib ±16°, −160°…−20°, 64–112 px) → čeka 0,05 + 0,045·i → let 0,35 SINE IN, luk 140·clamp(d/900; 0,35; 1), skala → 0,7; ≤ 6 komada, ≤ 24 živa; coin 64 px, sjeme 92 px | `MM.anim.scatter`, `ui.reward` | `ScatterBurst.play()` |
| Čip odskoči (stigla nagrada) | `scatter_burst.gd:152` | 0,09 + 0,09 linear, 1 → 1,08 → 1 | `chip.bump()`, `MM.anim.bump` | `ScatterBurst.bump_chip()` |
| Brojač coina | `coin_count_up.gd`, `meta_hub_controller.gd:796–842` | min(0,6; 0,25 + 0,1·log10 Δ), ease-out cubic, floor; ikona 1 → 1,08 (0,08 QUAD OUT) → 1 (0,12 QUAD IN); kreće kad stigne zadnji komad; pad skače | `chip.countTo(n)` | `_show_coins()` |
| Claim reda / slota | `daily_goals_panel.gd:288`, `collection_journal_row.gd:382` | 0,12 QUAD OUT → 1,05 (red) / 1,18 (slot), 0,2 BACK OUT → 1 | `MM.anim.claim` | — |
| Novo mjesto raste | `season_field_flower.gd:338–346` | 0,42 BACK OUT 0 → 1 (stvarni vrh ≈ 1,10; `GROW.peak` 1,12 se ne čita) | `MM.anim.grow` | — |
| Naklon cvijeta | `ui_seasons.gd:23`, `season_field_flower.gd:40` | 0,3 njuškanje / 0,22 berba, QUAD OUT, 1,08, −4° | `T.bow` | — |
| Njihanje cvijeta | `ui_seasons.gd:35–37` | period 3 + (i % 5)·0,5, ±3°, sinus, pivot dno | `T.sway` | — |
| Tačka „novo" | `notify_dot.gd:23–31` | dah 1,6 (1 → 1,12); sjaj 0,6 svake 3,0 | `.mm-badge.is-live` | shader |
| Prsten „tapni" | `home_stage_hint.gd:64–68`, `field_basket_button.gd:217` | 1,2 ciklus; 1 → 1,16 i alpha 0,7 → 0 u prvih 60 % | `T.hintRing` | — |
| Pip tap | `season_field.gd:80–87, 327–363` | giggle 0,7 → hop 1,0 → huff 1,4 → flop 2,6; sljedeći ako je prošli tap ≤ 3 s | `pip.tapReact()` | `_tap_pip()` |
| Home kartica ↔ polje | `ui_home_v3.gd:159–167` | 0,56 / 0,44; zamjena kartice 0,22; snap 0,18 | `T.homeCard` | `SeasonStage` |

Krivulje: `--mt-*` su Pennerove `cubic-bezier` aproksimacije istih jednačina koje koristi Godot
(`easing_equations.h`); `TRANS_BACK EASE_OUT` ima pravi prebačaj ≈ +10 % promjene (0 → 1 ide do
1,10). `motion-demo.html?state=curves` crta Godot krivu i CSS token jedno preko drugog. Tween bez
`set_trans` je u Godotu **linearan** (i kad je postavljen samo `set_ease`).

## 3. Reduce motion

Kit (`?rm=1`) radi tačno po `UiMotion` (`game/scripts/visual/ui_motion.gd:17–72`):

| UiMotion | Pravilo | Kit |
|---|---|---|
| `dur(s)` | s × 0,55, najmanje 0,06 s | `.mm-rm` prepiše `--m-*`; `MM.motion.dur` |
| `from_scale` / `peak` | 1 (ulaz je samo fade, bez popa) | `--m-modal-from`, `--m-pop-peak`, `--m-need-from`, `--m-chip-from` = 1 |
| `trans` | BACK / ELASTIC / BOUNCE / SPRING → CUBIC | `--mt-back-out` → `--mt-cubic-out`; `MM.motion.trans` |
| `shake` | 0 | `--m-shake-px`, `--m-toast-rise`, `--m-tab-slide`, `--m-spend-drop` = 0 |
| `fx()` | bez prstena, iskri, konfeta; brojač skače | `.mm-btn-ring` skriven; `chip.countTo` skače; rasipanje bez lepeze |
| `idle_loops()` | petlje stoje | beskonačne CSS petlje stanu; `.mm-badge.is-live`, `.mm-busy` mirni |
| `count(n)` | najviše 1 komad | `MM.anim.scatter` leti 1 komad 0,35 s |

Igra sama nije svugdje dosljedna (kit ide po `UiMotion`, ovo su stavke za igru, ne za mockup):
`PopupModal` ne skraćuje trajanje (`popup_modal.gd:130`); toast izlaz, zatvaranje Ormara i veo pri
zatvaranju sheeta nisu kroz `dur` (`popup_toast.gd:54`, `wardrobe_sheet.gd:151`, `main_menu.gd:1594`);
čipovi nagrade nisu kroz `dur` (`ui_popups.gd:306`); prsten kupovine, Shop busy tačke, „−N" i prsten
coin čipa ne gledaju RM; Level Path nagrada (zraci 14°/s, cvijet lebdi) se vrti i s RM
(`level_path_reward_popup.gd:318`); prsten otključavanja sezone u Campu i Home ne gleda RM.

## 4. Zvuk

### 4.1 Pravila (kao `AudioManager`)

`audio.js` čita `game/data/audio/sounds.json` (63 id-a, od toga 3 nova redizajna; 66 WAV-ova; sekcija
`ambience`; `build_data.py --only audio`) i pušta prave fajlove iz `game/assets/audio/`, po pravilima
`game/scripts/autoload/audio_manager.gd`:

- glasnoća = `db` iz kataloga + pomak poziva (l. 243); SFX bus 0 dB (default 100); master limiter −1 dB;
- pitch = pitch poziva × slučajno iz `pitch` × 2^(polutonovi/12) (l. 242); varijanta = slučajan fajl;
- cooldown po `group` ili id-u (l. 228) — `ui_tab` i `ui_swipe` su grupa `nav`, pa tap taba „pojede" swipe;
- lanac (l. 253): `coin` +1 st do 7, `reward_tick` +1 do 12 (prozor 300 ms), `loot_reveal` +2 po koraku;
- glasovi: 12 ukupno, isti zvuk najviše `max` (default 2) — krade se onaj koji najduže svira;
- `duck` spušta Music bus (0,06 s dolje, hold/2 drži, hold/2 nazad; l. 426–432). Mockup nema muziku,
  pa duck utiša samo ambijent kad je uključen (§ 4.3); u logu je uvijek.

Slučajnost je deterministička (sjeme = id + vrijeme), pa svaki render daje istu traku.

### 4.2 Interakcija → zvuk igre

| Interakcija redizajna | Zvuk (id) | Izvor u igri | Napomena |
|---|---|---|---|
| Bilo koje dugme | `ui_tap` (−10,6 dB, cd 40 ms, ≤ 3) | `hub_pressable.gd:11, 122` | na pritisak; u skrol listi na puštanje |
| Nazad / X | `ui_back`, pa sheet `ui_close` | `wardrobe_sheet.gd:932` | |
| Tab u ekranu (Shop, Home, Ormar) | `ui_tab` | `shop_tab_bar.gd:137` | grupa `nav` |
| Tab donje navigacije | `ui_tab` | `hub_tab.gd:30` | prateći `ui_swipe` blokira grupa `nav` |
| Swipe između stranica | `ui_swipe` | `meta_hub_controller.gd:336` | |
| Sheet / modal otvori · zatvori | `ui_open` · `ui_close` | `popup_modal.gd:124/139`, `main_menu.gd:1573/1590` | i tap na veo zatvara |
| Toast | `ui_toast` | `popup_toast.gd:36` | Shop `_Toast` i „Unlocked" na Home su **tihi** |
| Prvi tap coin kupovine (potvrda) | `ui_tap` | `shop_buy_button.gd:182` | timeout potvrde je tih |
| Drugi tap = kupljeno (coini) | `coins_spend` (+ vibra 25 ms) | `shop_screen.gd:550`, `audio_manager.gd:109` | drugi tap sam po sebi je tih |
| Kupljeno pravim novcem | `purchase_ok` (+ vibra 35 ms) | `audio_manager.gd:112` | u v1 isključeno (`IAP_ENABLED = false`) |
| Greška trgovine | `purchase_fail` | `audio_manager.gd:121` | busy / owned / need_coins … su tihi |
| Fali coina / zaključano / ne može | `ui_denied` | `shop_buy_button.gd:169`, `season_stage.gd:1122` | uz drhtaj i oblačić |
| „−N" potrošnja | — (tiho) | `shop_screen.gd:642` | zvuk je već `coins_spend` |
| Komad nagrade stigne u čip | `reward_tick` (lanac +1 st) | `scatter_burst.gd:145` | Level Path / Arena: `coin` po komadu |
| Brojač broji | — | `meta_hub_controller.gd:796` | tik daje komad, ne broj |
| Claim (Journal ★3, dnevni cilj) | `seed_pick` + `gift`, pa `reward_tick` po komadu | `collection_journal_row.gd:374–375, 392`, `scatter_burst.gd:145`, `daily_goals_panel.gd:280` | **ne `coin`**: let s `coin` (`journal_claim_fx.gd:368`) je samo rezerva bez huba (test); `journal_claim_smoke.gd:265` traži `reward_tick` |
| Journal: okret stranice (swipe, tab sezone u traci) | **`journal_page`** (novo) | — (Journal danas nema stranice) | tap taba u traci je tih; grupa `nav` |
| Journal: otvori poglavlje sezone / skok 2+ stranice | **`journal_season`** (novo) | — | tada se `journal_page` ne svira |
| Journal: „Collect N" | **`collect_all`** (novo) jednom, pa `reward_tick` po komadu | — | po cvijetu **bez** `seed_pick` / `gift` |
| Kovčeg / dnevni poklon | `gift` (+ vibra 30), pa `ui_open` i `loot_reveal` po čipu (korak i) | `main_menu.gd:950, 1011`, `ui_popups.gd:312` | zaključan: `ui_denied` |
| Otključana sezona / kraj staze | `unlock` (+ vibra 40) | `season_stage.gd:1077`, `level_path_view.gd:770` | duck muzike −9 dB / 1,4 s |
| Obuci izgled | `wear` | `wardrobe_sheet.gd:255`, `shop_screen.gd:567` | ponovni tap istog: `ui_tap` |
| Probaj izgled na Pipu (Shop Looks, nije obučen) | `wear`, punom jačinom (kit: `look_try` = alias) | `wardrobe_sheet.gd:245–258` (Ormar: tap stavi izgled na Pipa, obuče se pri zatvaranju) | isti izgled ponovo: `ui_tap` + skok Pipa |
| Bina cvijeta (Shop Seasons): tier se sam niže | **`bloom_step`** (novo): T2 `{step: 1}`, T3 `{step: 2}` | — (Home polje rast ne ozvučava) | T1, ručni tap na tier i Reduce motion su tihi |
| Novo u Journalu / otkriće | `discover` | `collection_journal.gd:268` | jednom po posjeti |
| Nadogradnja | `upgrade` (+ vibra 25) | `main_menu.gd:871` | |
| Prekidač | `ui_toggle_on` / `ui_toggle_off` | `settings_screen.gd:575` | |
| Play | `ui_play` | `home_v3_play_button.gd:124` | |
| Kartica sezone → puni pregled | `field_open` / `field_close` | `season_stage.gd:805` | kao Home kartica → polje |
| Pip tap | `pip_pop` · `pip_pop` · `pip_thump` · `pip_bonk` | `season_field.gd:87` | + zvučni događaji klipa (`sfx:land` → `pip_land` …) |
| Pip u Shop listi / pozi | — (tiho) | `ui_pip.gd:745` | samo „živ" Pip svira (`sfx: false` u kitu) |
| Skrol liste | — | — | igra nema zvuk skrola; ne dodaje se |

### 4.3 Novi zvukovi redizajna

Pravi ih sesija „redesign-sfx" ([[novi-zvukovi]], grana `claude/redesign-sfx-dc426e`, 5f6e3a8 i 7a2a80a —
uvučeno u kit granu). **Lista je zatvorena:** 4 nova efekta i 1 opcionalni ambijent; sve ostalo je
postojeći zvuk igre (§ 4.2). U `sounds.json` su sa `"pending": "ui-redesign"`: igra ih još ne zove
(uvezuju se s novim ekranima), a kit ih svira odmah, iz kataloga (ne rezervu).

| Id | Kad svira | Glasnoća · kat. | cooldown · grupa | Rezerva u kitu* |
|---|---|---|---|---|
| `journal_page` | okret stranice u Journalu: swipe ili tab sezone u traci (tap taba je tih) | −14,8 dB · `ui`, 0,53 s | 150 ms · `nav`, max 2 | `ui_swipe` |
| `journal_season` | otvaranje poglavlja sezone (iz Seasons / Blooms liste) i skok preko 2+ stranice — tada bez `journal_page` | −9,0 dB · `soft`, 0,94 s (u katalogu `sec` 1,17 — zastarjelo) | 300 ms | `field_open` |
| `collect_all` | „Collect N" — jednom na tap; komadi u čip `reward_tick` (lanac), po cvijetu bez `seed_pick` / `gift` | −7,7 dB · `reward`, 1,06 s, duck −6 dB / 1 s | 600 ms | `gift` |
| `bloom_step` | bina cvijeta u Shop Seasons: tier se sam niže (korak 0,45 s) — T2 `Sfx.play("bloom_step", {step: 1})`, T3 `{step: 2}`; T1 (nosi ga `ui_tap` ili otvaranje), ručni tap na tier i Reduce motion (odmah T3) su tihi | −10,8 dB · `ui`, 0,41 s; lanac +2 st, ≤ 2 koraka (C → D → E) | 120 ms, max 2 | — (bez fajla tiho) |
| `amb_shop_seasons` | ambijent ispod liste sezona — **samo varijanta `?amb=1`** (dolje) | −21,6 dB + Music bus −3,88 = −25,5 dB (≈ 0,053) · petlja 20 s | — | — |

\* Rezerva svira samo ako WAV nije u worktreeu (mockup grana bez `game/assets`): uživo `el.onerror`,
u renderu `render.py` (log nosi `alt`). Sa fajlom svira novi zvuk.

**Odluke (koordinator, 2026-12-27):**

- **Ambijent je u Shopu ugašen po defaultu**, jer ga igra nema (nijedan ekran igre nema ambijent; ambijent bašte je
  prijedlog I2 u `plan-zvuka`, grana `cloud/zvuk-plan`; pitanje 1 u [[novi-zvukovi]]). Pali se samo kao varijanta mockupa `?amb=1`:
  `Sfx.ambient("amb_shop_seasons", {at})` na ulasku u listu Seasons, `Sfx.ambientStop(id, {at})` na
  izlasku (pretapanje 0,5 s, izbor kita). Bez `?amb=1` oba poziva ne rade ništa, pa ih mockup smije
  ostaviti u kodu. Uživo svira tek poslije prvog dodira; u renderu je nijem, a log nosi `loop`/`stop_ms`.
- **`look_try` = postojeći `wear`, punom jačinom** (redesign-sfx 7a2a80a): Ormar za isti korak svira
  `wear` (`wardrobe_sheet.gd:245–258`), a ponovni tap istog izgleda `ui_tap`. Nov zvuk se ne pravi.
  U kitu je `look_try` samo alias (`ALIAS` u `audio.js`): svira `wear` 0 dB, dijeli njegov cooldown,
  log `alias: true`. Novi mockup neka zove `Sfx.play("wear")` direktno.
- **`bloom_step` = nov zvuk** (redesign-sfx 7a2a80a), jer igra nema isti korak: rast na Home polju je
  tih (`season_field_flower.gd:338–346`), a `merge` / `merge_t3` su spajanje igrača u Areni. Korak se
  zadaje izvana (`step = tier − 1`), jer bi automatski lanac T2 pustio na osnovnom tonu (T1 je tih).
  Bez rezerve: u worktreeu bez fajla bina je tiha.
- **Coini Journal claima su `reward_tick`, ne `coin`.** U [[novi-zvukovi]] (red „Coini doleti u chip")
  stoji `coin` po `journal_claim_fx.gd:368`, ali to je rezerva kad nema huba (testovi). U igri claim
  ide `hub.show_harvest_from` → ScatterBurst → `reward_tick` po komadu (`collection_journal_row.gd:390–392`,
  `scatter_burst.gd:145`). Isto važi za „Collect N".

Ostale interakcije redizajna imaju zvuk u igri (§ 4.2). Novi id ulazi u `sounds.json` sa `source`,
`cat`, `db` (pomak do cilja kategorije, [[audio-direction]] § Miks) i `cooldown_ms`; poslije toga
`python build_data.py --only audio` i kit ga svira sam. Lista je zatvorena; nov id otvara se samo
odlukom koordinatora (do fajla: `Sfx.plan(id, {fallback, db})`, `fallback: null` = tiho).

Primjer u kitu: `motion-demo.html?state=journal` (okret, skok na poglavlje, Collect 3) i
`?state=seasons-amb&amb=1`; snimci `out/motion-demo/journal.mp4` i `seasons-amb.mp4`.

### 4.4 Audio traka u renderu

`render.py --seq` (MP4): za svaki događaj iz `Sfx.log` u prozoru snimka → `adelay` na tačno vrijeme,
`asetrate` za pitch, `volume` = `db` iz kataloga, ukradeni glas se odsiječe (`atrim`); `amix`
(bez normalizacije) → limiter −1,5 dBFS (master −1 dB igre + 0,5 dB rezerve za AAC) → AAC 160 kb/s.
Ambijent (`loop` u logu) je petlja (`-stream_loop`) od ulaska do `stop_ms`, s pretapanjem 0,5 s i
duckom Music busa iz loga. Pending zvuk bez fajla svira `alt`; planiran tihi (`silent`) se preskače.
Uz MP4 ide `<stanje>_sfx.json` (log). `--no-audio` preskače traku.

## 5. Šta je u kitu ispravljeno (v1 → igra)

| Bilo u kitu v1 | Sada (kao igra) |
|---|---|
| Pritisak 80 ms linear, lice 3 px | trenutno, lice 4 px igre (1,5 px) |
| Tab: boja se mijenja za 140 ms | palac klizi 0,2 s CUBIC OUT; sadržaj ±48 px igre |
| Krivulja „ease-out" quint `(0.22,1,0.36,1)` | CUBIC OUT `(0.215,0.61,0.355,1)` |
| „Back" `(0.34,1.56,0.64,1)` (≈ 2× jači prebačaj) | Penner/Godot BACK OUT `(0.175,0.885,0.32,1.275)` |
| Sheet izlaz 200 ms | 0,28 s CUBIC IN; veo 0,22 / 0,28 linear |
| Pop „bought" 1,08 za 0,26 s; potvrda 0,94 → 1 | jedan pop stanja 1 → 1,06 → 1 (0,088 + 0,132) |
| Bez trake potvrde | traka 3 s kao igra (otkazni tajmer drugog tapa — nije odbrojavanje ponude, Pillar 2 ostaje) |
| Toast 1,6 s ukupno, izlaz s pomakom | PopupToast 0,18 / do 1,6 / 0,16 + `ui_toast`; Shop toast tih |
| Potrošnja: coini lete iz čipa u dugme | „−N" pada ispod čipa, broj skače (igra) |
| Zarada: 6 coina 0,6 s smoothstep | ScatterBurst (lepeza + let 0,35 SINE IN) + `reward_tick` lanac |
| Broj u čipu poskoči 1,22 zlatno | čip 1,08 (0,18 linear) + ikona 1,08 + brojač ease-out |
| Busy tačke skaču 3 px | samo alpha (kosinus) |
| „New" iskoči i zarotira | statično (igra) |
| RM: sheet / modal = fade 0,12 s; sve tranzicije 0,12 s | `UiMotion`: isti pokret × 0,55 (min 0,06), bez popa i drhtaja |

### 5.1 Svjesne razlike kita od igre (ostaju dok vlasnik ne odluči)

Iz poređenja četiri mockupa (`design/ui-redesign/_konzistentnost.md`, grana `claude/mock-shop-seasons-d6f2bf`,
c42613d, „Kit — stavke"). K2–K6 su u kitu v1.3 kao opcija (README kita § Dodir); ove dvije su pravilo:

| # | Igra | Kit | Zašto ostaje |
|---|---|---|---|
| K1 | dugme van liste okida radnju na **dodir** (`hub_pressable.gd:92–94`) | radnja na **click** (puštanje); zvuk tapa je i u kitu na dodir | svi mockupi prate kit; promjena ide u `ui.tapSound` / `ui.button` i sva četiri mockupa zajedno — pitanje vlasniku D1 (`pitanja-zvuk-pokret-fps.md`) |
| K7 | Shop tab: pomak novog sadržaja 48 px **i uz RM** (`shop_screen.gd:365`, `T_TAB` ne ide kroz UiMotion) | `MM.anim.tabSwitch` uz RM: pomak 0 (`shake()`), trajanje isto kao igra | pravilo kita: Reduce motion ide po `UiMotion` (§ 3); igra je ovdje nedosljedna (§ 7) |

## 6. Budžet — izmjereno

`bench.py --seek` (2026-12-27): rad **stranice** po kadru — za svaki kadar 60 fps-a `MM.seek` (tickeri,
vremenska linija, CSS `currentTime`) + prisilni stil/layout, sinhrono, CPU usporen 4× (≈ telefon
srednje klase prema laptopu), viewport 1080 × 2400. Paint/raster nisu uključeni. `MM.seek` pušta tickere
dva puta po kadru (da se stanje smiri za render), pa je uživo trošak otprilike upola manji.
Stari kit = commit `73715d1` (v1) izvučen u privremeni folder, ista stanja.

| Stanje (`demo.html`) | v1: Ø / p95 ms | sada: Ø / p95 ms | Šta je skupo |
|---|---|---|---|
| `overview` (sva dugmad) | 0,13 / 0,3 | 0,16 / 0,4 | ništa ne animira |
| `cards` (lista, 3 Pipa, scene s česticama) | 9,34 / 12,9 | **3,92 / 9,7** | Pip rig + čestice |
| `particles` (10 preseta) | 12,01 / 16,2 | **2,45 / 6,0** | bile su SVG čestice |
| `stage` (Pip hoda, Muncher, čestice) | 13,97 / 7,4 | 11,17 / 5,7 | Ø diže jedan kadar od 1,6–1,9 s (prvo dekodiranje sprite-a, u obje verzije) |
| `buy-direct` | 4,98 / 10,9 | 5,08 / 7,6 | jedan kadar 0,37 s pri prvom crtanju prstena |
| `buy-confirm` | 3,83 / 7,1 | **2,07 / 6,4** | — |
| `sheet` (sheet + Pip + scena iznad liste) | 25,39 / 27,6 | **11,56 / 13,8** | 4 Pip riga + 3 scene s česticama |
| `pop` | 12,49 / 15,4 | **4,39 / 10,7** | — |
| `motion-demo.html` `tour` (11 s, sve interakcije) | — | **2,88 / 7,9** | — |
| `tour` uz `?rm=1` | — | **1,26 / 4,4** | — |

Šta je spušteno:
- **Sprite čestice:** `drawImage` iz SVG slike rasterizuje SVG pri svakom crtanju; sada se svaki sprite
  jednom nacrta u bitmapu (128 px) i crta se ona, bez `save/restore` po čestici (`particles.js`).
- **Veličina platna:** `clientWidth` se više ne čita svaki kadar (prisilni layout poslije Pip-ovih
  upisa) — keš + `ResizeObserver`.
- **Pip rig:** `transform`, `display` i `opacity` se upisuju samo kad se vrijednost promijeni (`pip.js`).
- **Pritisak i stanja dugmadi:** bez CSS tranzicija (igra je trenutna), pa nema stil/layout rada na dodir
  (živo mjerenje: layout+stil na `overview` 39 → 4 ms/s, na `buy-direct` 46 → 3 ms/s).
- Sloj pokreta i zvuka (`motion.js`, `audio.js`) sam ne košta mjerljivo: tura s 20 zvukova i svim
  animacijama je jeftinija od jednog Pip riga.

Živi FPS (`bench.py` bez `--seek`) u dijeljenom headless Edgeu na ovom laptopu nije pouzdan: rAF stane
kad druga sesija renderuje (mediana kadra 16,7 ms, a p95 0,4–1 s, uz skoro nikakav rad stranice). Za
odluke koristi `--seek`; pravi FPS se mjeri u Godotu na telefonu.

**Za igru** (Godot, ne kit): pravila budžeta su u [[vizuelni-jezik]] § 9 — pokret samo kroz
transform/alpha, nagrada ≤ 6 komada / ≤ 24 živa, UI petlje u `_draw`, zvuk ≤ 12 glasova, čestice kao
teksture.

## 7. Nedosljednosti u igri (za kasniju sesiju igre, ne za mockup)

- Odskok čipa kad stigne nagrada ima 5 recepata (1,08 linear 0,18; 1,12 sinus 0,12; 1,08 0,09 + 0,12;
  1,06 sinus 0,14; 1,06 BACK 0,12 + 0,18). Kit koristi ScatterBurst (1,08 / 0,18).
- Let do čipa: 4 krivulje (ScatterBurst SINE IN 0,35; Journal rezerva smoothstep 0,55; Level Path
  in-out quad 0,36 / 0,40; Camp quad-in 0,30). Kit: ScatterBurst.
- Toast: 5 stilova (PopupToast, ApplyToast, Shop `_Toast`, Home „Unlocked", NeedCoinsBubble).
  Kit: PopupToast, uz `shop: true` za Shop.
- Drhtaj: 5 izvedbi (Shop, Camp kartica, Camp „fali", korpa ±10 px, Endless ±8 px sinus). Kit: Shop.
- Tab u ekranu: Shop 0,2 s / 48 px u smjeru taba; Camp 0,16 s / 24 px uvijek zdesna. Shop pomak ostaje i uz RM (kit ga gasi, K7).
- Veo sheeta 0,198 s (Ormar, detalj cvijeta) ili 0,22 s (Korpa, Nadogradnje). Kit: 0,22.
- Sheet pod RM: četiri ponašanja (odmah / kraći ulaz / kraći ulaz bez kraćeg izlaza / fade).
- Signal „tapni me" ★3: Journal (sjaj 1,2, iskre 1,6, klimanje svake 2,4) ≠ polje (2,4 / 1,8 / 4,2+).
- `UiSeasons.GROW.peak` 1,12, `LOOPS_MAX`, `PIP_BOB_*`, `SWIPE_SEC` deklarisani, a ne čitaju se.
- Reduce motion se čita na tri načina (`UiMotion.on()`, `UiPip.reduce_motion()`, `GameState.reduce_motion`).
