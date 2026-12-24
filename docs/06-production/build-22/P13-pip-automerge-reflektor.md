---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, pip, auto-merge, arena, vodic, tutorijal, reflektor]
povezano: [plan-build-22a, boost-auto-merge, P12-automerge-tekst-tacke, greske-katalog, scope-i-granice]
ai_sažetak: "Build 22 P13 (vlasnik 2026-12-24): A — Pip na traci napretka u runu i u Garderobi je novi rig u opremljenom skinu (i Sir Pip), stari jednodijelni crtež i PipAssets / PipDraw obrisani; B — Auto Merge nikad ne uzme sjemenku iz ruke: par prvo nišani 0,25 s, uhvaćen par se odbaci i bira se drugi, upravo puštena sjemenka je 0,6 s još igračeva; C — reflektor u svim lekcijama vodiča je zaobljen (izrez, sjaj, obrub), krug / pilula za okrugle ciljeve."
---

# P13 — novi Pip svuda · Auto Merge ne uzima iz ruke · zaobljen reflektor

> Vlasnik 2026-12-24, proba builda 22 na laptopu (poslije [[P12-automerge-tekst-tacke]], prije uploada; ostaje code 22 / 1.0.3). Dio [[plan-build-22a]].

## Cilj (riječi vlasnika)

> „Čini mi se da pip koji je u runu sa strane na progress traci koristi stari svoj dizajn, to popravi, provjeri i za ostale i izbriši stare dizajnove, samo ostavi nove. Isto tako da auto merge ne može iz ruke igrača uzeti sjeme da bi ga spojilo u areni nego da uzme neko drugo. U tutorijalima da kada se na nešto ukazuje što može da se klikne ili ne da to ukazivanje ima zakrivljene uglove a ne samo da bude flat kvadrat koji na nešto označava."

## A — Pip: samo novi dizajn

**Gdje je bio stari crtež** (jednodijelni `pip_idle.svg` / `pip_sniff.svg` / `pip_sleep.svg`, pečeni `pip_blossom.svg` / `pip_sky.svg`, proceduralni `PipDraw`):

| Mjesto | Prije | Sada |
|---|---|---|
| Run, traka napretka lijevo | stari zec sa shaderom obruba; Sir Pip kao zeleni Classic | `UiPip` rig (front, idle petlja, skok trake ga nosi), opremljeni skin, bez sjene riga (traka ima svoju) |
| Garderoba, pilula „ko trči“ | stari crtež; Sir Pip kao Classic | glava novog dizajna po skinu (`pip_hud_<skin>.svg`, `UiPip.hud_texture`) |
| `CompanionAssets.draw_run` / `draw_portrait` | stari crtež | glava novog dizajna (Mochi ostaje kako jeste) |
| Polje, Home, Shop, Level Path, Arena, run odozgo, `ItemPreview` | već rig | bez promjene |

Rig ima i `sniff` / `sleep` / `fall_asleep` / `wake` / `doze` animacije, pa nijedna poza ne fali. Ikona aplikacije, splash i store grafika su 3D branding, nisu stari crtež i nisu dirani. `slot_pip.svg` (piktogram slota u Garderobi) ostaje.

**Obrisano:** `scripts/visual/pip_assets.gd`, `scripts/visual/pip_draw.gd`, `scripts/ui/companion_slot.gd` (mrtav), `scripts/dev/pip_capture.gd`, `tools/pip_export_png.gd` (svi + `.uid`); `assets/sprites/pip_idle.svg`, `pip_sniff.svg`, `pip_sleep.svg`, `assets/ui/wardrobe/pip_blossom.svg`, `pip_sky.svg` (+ `.import`); kopije `data/svg_src/assets/sprites/pip_*.svgsrc` (`sync-svg-src.ps1`: 3 obrisane). Mrtav kod: `UiHomeV3.draw_pip`, `UiHomeV3.PIP_SHADOW`, `UiSeasons.PIP_TEX`, `CompanionConfig.ui_scale_for_side`, `CompanionAssets.get_run_texture`, `seasons_kit.json` → `surfaces.field.pip_poses`. `recolor_svg` je prešao u `UiPip`.

**Testovi:** `svg_source_smoke` (stari crtež ne smije postojati ni u resursima ni u `svg_src`; svaki pip skin iz kataloga ima rig skin i svoju HUD glavu), `run_progress_stones_smoke` (Pip na traci je `UiPip` u opremljenom skinu, bez sjene; skok uzorkovan u usporenom vremenu, pa više ne pada pod opterećenjem), `wardrobe_smoke`, `pip_rig_smoke`, `premium_pip_smoke`, `companion_picker_smoke`.

**Iz exportovanog paketa** (`--export-pack`, `--main-pack`): `svg_source_smoke`, `touch_scroll_smoke`, `shop_open_smoke`, `run_progress_stones_smoke`, `premium_pip_smoke` OK; slike trake i pilule u 4 skina (`P13-slike/A3_…`). `pip_rig_smoke` i `wardrobe_smoke` iz paketa padaju: namjerno čitaju sirove SVG-ove (`FileAccess` / `DirAccess` na `assets/pip/parts`), kojih u exportu nema. Te provjere su iste kao u P12 i nisu na listi `release-check` testova iz paketa; igra sama čita SVG kroz `SvgSource`.

**FPS (A/B, HP laptop, `run_hud_d_capture` MM_PART=bench, P12 kopija ↔ P13, 2 kruga naizmjenično), trošak iznad „traka sakrivena“, medijan:**

| Stanje | Stara traka (P12) | Nova (P13) |
|---|---|---|
| mirovanje (disanje, puls) | +0,23 / +0,28 ms | +0,30 / +0,20 ms |
| skok svake sekunde | +0,37 / +0,35 ms | +0,49 / +0,23 ms |
| Reduce motion | +0,10 / +0,11 ms | +0,28 / +0,12 ms |

Razlika je u šumu laptopa: rig na traci košta isto kao stari crtež.

## B — Auto Merge nikad ne uzima sjemenku iz ruke

**Uzrok:** pritisak prsta odmah počne vučenje, pa držana sjemenka nikad nije bila kandidat. Ali par je kretao **u istom frejmu** kad je izabran. Ako je prst stigao koji milisekund poslije, P12 je dodir na sjemenku u letu progutao: igraču je sjemenka „otišla iz ruke“ ([[greske-katalog]] #104).

**Novo (pravilo 4b u [[boost-auto-merge]] § 3):**
- Izabran par prvo **nišani 0,25 s**: mint prsten oko obje sjemenke, miruju i mogu se uhvatiti.
- Uhvati li igrač jednu od njih ili sjemenku iste grupe, par se odbaci i odmah se bira drugi bez te grupe. Nema drugog para → čeka.
- Upravo puštena sjemenka je još igračeva 0,6 s (`TOUCH_GRACE_SEC`).
- Pauza za vrijeme nišana pusti par.
- P12 pravilo ostaje: let koji je krenuo uvijek se završi.
- Jedno pravilo za kontroler i test: `ArenaAutoMerge.chip_free(chip, held, now)`.

Usput: `_get_magnet_lock_partner` je dobijao obrisanu sjemenku u tipiziranom parametru (SCRIPT ERROR u 1 od 3 pokretanja touch smokea, i na P12 kodu) — sad se zapamćena meta prvo provjeri ([[greske-katalog]] #106).

**Testovi:** novi GUT `test_auto_merge_hand.gd` (6), `test_auto_merge_flight.gd` (prolazi kroz nišan), `arena_auto_merge_touch_smoke` § 6 (pravi prst na sjemenku koja nišani; 4 od 4 pokretanja bez SCRIPT ERROR), `arena_auto_merge_smoke`, `_bughunt_smoke`, `_hub_smoke` prilagođeni nišanu. `arena_auto_merge_capture` snima i nišan (`arena_2a_nisan`).

## C — reflektor vodiča: zaobljen

**Prije:** obrub je imao radijus 30, ali je zatamnjeni izrez bio četvrtast — u uglovima se vidio svijetli kvadrat oko zaobljenog obruba.

**Sada (`GuideOverlay`, sve lekcije: Home, Level Path, Gift, Camp Seeds / Sell, Journal, Shop, Garderoba, Arena Pour / Merge / Tiers / Nibbs, run Swipe / Dodge / Gate / savjeti):**
- izrez u zatamnjenju, meki krem sjaj (30 px, blijedi prema van) i obrub dijele isti radijus;
- `GuideOverlay.hole_radius`: mali cilj je krug / pilula (pola kraće strane); veći je zaobljen pravougaonik do 61 px, pa ugao cilja nikad ne ode u mrak;
- `round: true` (Pip u runu, Nibbs, stvar u runu) uvijek krug / pilula;
- `radius` (par sjemenki u Merge lekciji): ugao izreza je koncentričan sa sjemenkom, pa par ukoso ostaje cijeli u izrezu;
- područje za tap (prolaz dodira) ostaje pravougaono, malo šire od crteža — prstu lakše.

**Testovi:** novi GUT `test_guide_spotlight.gd` (6), `guide_smoke` (sve lekcije, s izrezom kamere), `guide_tap_through_smoke`, `guide_touch_smoke`. Slike svih 22 kartice na 16:9, 20:9 i 21:9 (`P13-slike/sve_lekcije/`).

## Rezultati testova (2026-12-24)

- **GUT:** 250 / 250 (12 novih: `test_auto_merge_hand` 6, `test_guide_spotlight` 6).
- **`smoke-all -CleanSave`** (3 radnika): 134 / 139 OK. Pali `home_tab_news`, `level_path`, `run_hud_v2`, `run_pickups` i `season_sync`, svi na provjerama vremena (otvaranje za 0,56 s, komadi žbuna za 0,8 s, učitavanje huba). Laptop je za vrijeme testa bio na 100 % CPU-a od drugih programa (Defender, Edge).
- **Ponovo, 1 radnik:** `run_pickups` i `text_clip_audit` OK. `level_path`, `season_sync` i `home_tab_news` padaju i na **P12 kopiji** (`git archive HEAD`), pa nisu od P13. `run_hud_v2` (komadi žbuna ~0,7 s, test čeka 0,8 s): u naizmjeničnim A/B pokretanjima P13 je pao 1 od 7, P12 0 od 7. Ukupno na P13 je pao 5 od 13, a ti padovi su bili u najopterećenijim periodima: paralelni `smoke-all` i ponavljanje odmah poslije. Broj frejmova u tom trenutku je isti na obje strane (14–34 frejma u ~0,85 s), pa traka ne pravi frejm težim. Pad dolazi kad frejm traje 60–90 ms: jedan frejm zakašnjenja prebaci 0,8 s.
- **`text_clip_audit_smoke`:** OK.
- **Auto Merge smokeovi:** `touch` 4 od 4 puta paralelno, `smoke`, `bughunt`, `hub` OK.
- **Iz paketa:** `svg_source`, `touch_scroll`, `shop_open`, `run_progress_stones`, `premium_pip` OK.
- **Vlasnikov save** (`player_save.json`, `settings.cfg`): heš isti prije i poslije.

Preporuka: `release-check` pokrenuti kad je laptop miran. On sam ponavlja pale testove s jednim radnikom.

## Slike (`P13-slike/`, lokalno, nije u gitu)

- `A1_traka_prije_gore_poslije_dolje.png` — traka u runu, 4 skina
- `A2_garderoba_pilula_prije_gore_poslije_dolje.png` — pilula u Garderobi
- `A3_iz_paketa_traka_i_pilula_4_skina.png` — isto iz exportovanog paketa
- `C1_reflektor_prije_lijevo_poslije_desno.png` — Camp lista, škrinja, par sjemenki, run, korpa, Play
- `C2_lekcije_16x9.png`, `C3_lekcije_20x9.png`, `C4_lekcije_21x9.png` — 8 lekcija po omjeru
- `sve_lekcije/<omjer>/` i `sve_lekcije/prije_16x9/` — svih 22 kartice

## Za vlasnika (proba na laptopu)

- **Run:** traka lijevo — Pip je isti kao na Homeu, u skinu koji nosiš (probaj i Sir Pip).
- **Garderoba:** pilula „ko trči“ pokazuje glavu u tvom skinu.
- **Arena, Auto Merge nivo 4:** uhvati sjemenku koja dobije mint prsten — ostane ti u prstu, a spoji se neki drugi par.
- **Novi save (Reset tutorial):** reflektor oko onoga na šta vodič pokazuje je zaobljen, sa mekim sjajem; oko Pipa u runu i Nibbsa je krug.

## Release notes

Bez promjene: P13 su ispravke („Many small fixes“). Prijedlog iz [[P12-automerge-tekst-tacke]] (470 znakova) ostaje.

## Povezano

- [[plan-build-22a]] · [[boost-auto-merge]] · [[P12-automerge-tekst-tacke]] · [[greske-katalog]] · [[_index|← Produkcija]]
