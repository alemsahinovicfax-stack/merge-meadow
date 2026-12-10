---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, tutorijal, onboarding, ux]
povezano:
  - plan-fix-tel-6
  - plan-fix-tel-6b-reduce-motion
ai_sažetak: "FIX-TEL-6e: novi tutorijal — sistem lekcija (GuideOverlay: zatamnjenje, reflektor na cilj, kartica s kratkim tekstom, ruka koja pokazuje potez) za run (swipe uživo, coini, sjeme, prepreka, grm, cilj), Home (sezone, polje, put, Boosts, korpa, poklon, izgled), Camp (Seeds i Flowers tab), Arenu (sipanje, spajanje, T3, Muncher) i kratko Journal / Shop; svaka lekcija jednom, pamti se u saveu."
---

# 6e — novi tutorijal

> Roditelj: [[plan-fix-tel-6|plan-fix-tel-6]]
> **Status: URAĐENO** (2026-12-08) — izvještaj [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]].

## Stanje

- `Tutorial` domena: dva vođena runa (RUN1, RUN2), pa gotovo. RUN1: oblačić „Coins for the shop!"; RUN2: zagarantovana prepreka na 25 s.
- Home: prsten i oblačić „Tap Play to start"; u polju traka o korpi.
- Arena: oblačić „sipaj sjeme" dok se ne prospe; „Muncher's awake!" prolazno.
- **Nema**: objašnjenja swipea, sjemena, prepreke, grma, cilja; ništa u Campu (ni Seeds ni Flowers); spajanja u Areni; Level Patha, Boostova, korpe, poklona, Journala, Shopa.

## Načela

1. **Kratko**: naslov ≤ 4 riječi, tekst ≤ 2 kratke rečenice (engleski, kao ostatak igre).
2. **U trenutku kad treba**: lekcija se pokaže kad igrač prvi put dođe do te stvari, ne sve odjednom na početku.
3. **Pokaži, pa pusti da uradi**: gdje ima potez (swipe, prevlačenje, tap na korpu) — igrač ga uradi sam, tutorijal čeka.
4. **Jednom**: svaka lekcija se pamti (`guide_seen` u saveu). Settings → dev „Reset tutorial" briše i to.
5. **Ne smeta**: nikad usred leta prepreke bez pauze; dugme „Skip" na prvoj kartici svake oblasti preskače tu oblast.
6. **Reduce motion**: ruka se ne pomjera — statična strelica i tačka cilja (6b).

## Sistem

- **`GuideOverlay`** (Control preko ekrana): tamni scrim s „rupom" (reflektor) oko cilja i obrubom, kartica u stilu oblačića sistema (design_handoff_popups: krem, ink obrub, radius) s naslovom, tekstom, tačkicama koraka i dugmetom „Next" / „Got it" / „Skip". Kartica se sama smjesti iznad ili ispod cilja, unutar safe area (6d).
- **Ruka** (crtana u kodu): krug vrha prsta + tijelo; animacije `tap`, `swipe_lr`, `drag(a → b)`.
- **`Guide` domena** (u `tutorial.gd`): lista lekcija, `should_show(id)`, `mark_seen(id)`, save / load, reset.
- **Lekcija** = id + koraci; korak = cilj (funkcija koja vrati rect na ekranu), naslov, tekst, gesta, uslov za dalje (`button` ili `action` — npr. „igrač je swipeao").

## Lekcije

### Run (RUN1 / RUN2 / prvi put)
| id | Kad | Tekst | Uslov |
|---|---|---|---|
| run_swipe | RUN1, start, svijet stoji | **Swipe to move** — Swipe left or right to change lanes. | igrač swipe-a lijevo **i** desno (ruka pokazuje; svaki uspjeh ✓ + zvuk) |
| run_coins | RUN1, prvi coin blizu | **Grab coins** — Spend them in the Shop. | sam nestane |
| run_seeds | RUN1, prvo sjeme blizu | **Collect seeds** — Merge them into flowers in the Arena. | sam nestane |
| run_obstacle | RUN2, prva prepreka u Pipovoj stazi (svijet stane) | **Dodge!** — Hitting a log or hay ends the run. Swipe away. | igrač swipe-a u slobodnu stazu |
| run_bush | prvi grm | **Bushes** — Run through a bush between lanes for bonus loot. | sam nestane |
| run_finish | RUN1, 10 s prije kraja | **Reach the gate** — Finish the level to move along your path. | sam nestane |

### Home
| id | Kad | Tekst |
|---|---|---|
| home_seasons | prvi Home (izbor sezone) | **Your meadows** — Each season grows its own flowers. Swipe to see more. → **Play** — Tap Play to open this meadow. |
| home_field | prvi ulaz u polje poslije tutorijala | **Play** — Play the next level on your path. → **Endless** — Unlocks after level 15. Survive as long as you can. → **Boosts** — Make your runs stronger. → **Choose** — Pick which seeds Pip collects. → **Gift & Looks** — A free gift every day. Dress up Pip. |
| home_path | prvo otvaranje Level Patha | **Level path** — Clear levels to climb. Chests every 5 levels. |

### Camp (oba taba)
| id | Kad | Tekst |
|---|---|---|
| camp_seeds | prvi ulaz u Camp | **Seeds** — Seeds from your runs land here. → **Arena** — Take them to the Arena to merge. → **Sell** — Tap a seed, then Sell for coins. Hold to sell fast. → **Next season** — This card shows what unlocks the next meadow. |
| camp_flowers | prvi put na tabu Flowers | **Flowers** — Crystal flowers (★3) from merging. → **Kept** — Flowers the next season needs are kept safe. → **Sell or save** — Sell spares for coins, or save them for Boosts. |

### Arena
| id | Kad | Tekst |
|---|---|---|
| arena_pour | prvi ulaz s otvorenim vratima | **Pour** — Tap the basket to pour seeds. (čeka tap) |
| arena_merge | poslije prvog sipanja | **Merge** — Drag two of the same seed together. (ruka vuče A → B; čeka prvi merge) |
| arena_tiers | poslije prvog merga | **Grow** — Two ★2 make a ★3 crystal flower. It blooms on your field. |
| arena_muncher | prvo buđenje Munchera (zamjenjuje sadašnji oblačić) | **Nibbs!** — He eats seeds. Merge a ★3 to freeze him. |

### Kratko, jedna kartica
| id | Kad | Tekst |
|---|---|---|
| journal | prvi Journal | **Journal** — Every flower you find is recorded here. |
| shop | prvi Shop | **Shop** — Spend coins on themes, looks and boosters. |

## Integracija sa sadašnjim

- RUN1 / RUN2 ostaju (garantovano sjeme, prepreka); stari oblačić u runu zamijenjen lekcijama.
- „Tap Play to start" prsten ostaje kao korak `home_seasons`.
- Oblačić u Areni zamijenjen lekcijama `arena_pour` / `arena_merge`; poruka Munchera kad je lekcija već viđena ostaje kratka kao do sada.

## Test

- `guide_smoke`: svaka lekcija se pokaže tačno jednom u pravom trenutku, cilj je na ekranu (rect unutar viewporta i safe area), kartica ne prekriva cilj, save / load pamti, reset briše; run_swipe čeka oba smjera; arena_merge čeka merge.
- Slike svake kartice na 1080 × 1920 i 1080 × 2400 s izrezom kamere.

## Kasnije (nije u ovom krugu)

- Ilustrovana ruka i kartice iz Claude Designa (brief se piše ako vlasnik želi).
