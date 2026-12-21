---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, camp, claude-design, brief]
povezano: [plan-build-21, plan-fix-tel-10, camp-sell-cd-brief]
ai_sažetak: "P1 builda 21: samo Claude Design brief za Camp (Recommended / Not recommended to sell, crvena tačka + svjetlucanje, Sell all extra) — predaje se vlasniku odmah da CD radi dok ide ostatak builda; implementacija je P10."
---

# P01 — CD brief za Camp (10b + g4)

## Cilj

Riječi vlasnika (2026-12-17): Flowers podijeljen na **Recommended to sell** / **Not recommended to sell**; Seeds jedna lista „Not recommended to sell“; **crvena tačka + svjetlucanje** na tabu Flowers i crvena tačka na Campu u donjem meniju; „puni dizajn, ne bezveze nešto“. Odluka 2026-12-21 (pitanje 6): **kratki CD brief**. Uz to g4 „Sell all extra“.

P1 je **samo brief**. Implementacija (P10) čeka zip.

## Stanje u kodu (2026-12-21)

- `game/scripts/camp/camp_controller.gd` l.481–594: `_crystal_entries` (rezervisane vrste na kraj), `_reserve_info` (★3 za `next_locked_free_id`), `_reserve_map` (+ sljedeći nivo boostova **samo sezone sheeta**), `_apply_reserve_to_chip` → bedž „Kept · have / need“.
- `camp_stash_tab.gd`: tab = ikona + ime + brojač tipova; nema tačke ni svjetlucanja.
- `hub_tab.gd` + `UiChrome.badge_style()` (44 px roza pilula s brojem, Journal). `UiJournal.tab_dot_style()` postoji (30 px, roza).
- Stranica Campa `#4E3F5A` (camp v3), čip 489 × 176, tab 120.

## Dizajn i odluke

- Brief: [[camp-sell-cd-brief]] (`docs/04-experience/design-drafts/camp-sell-cd-brief.md`), u stilu [[camp-v3-cd-brief]], s punim putanjama (CD čita repo samo po tačnoj putanji).
- Pravila iz plana 10b prenesena kao **fiksna** (CD ne mijenja logiku): podjela po komadima, rezerva = sljedeći nivo svakog boosta u svakoj otključanoj sezoni + ★3 sljedeće sezone (pitanje 5), tačka „samo novi višak“ (pitanje 4).
- CD bira: tačnu crvenu, oblik zaglavlja, gdje stoji „+N coins“, animaciju skoka izbora.
- **Odluka agenta — push poslije P1** (umjesto tek na kraju P12): CD čita brief s GitHuba (`master`), pa bez pusha CD ne vidi brief. Push nosi samo commite P0 i P1 (docs + već testiran rad). Vlasnik je dao sve dozvole; CLAUDE.md dozvoljava push na `master`.

## Koraci implementacije

1. Napisati brief (§0–§8 + prompt za copy-paste).
2. Dodati ga u `docs/04-experience/_index.md`.
3. Commit + push.
4. Vlasniku: prompt iz §8 brief-a → Claude Design → zip `design_handoff_camp_sell/` u korijen repoa.

## Save i migracija

Nema (samo dokument).

## Testovi

Nema koda. Provjereno da sve putanje iz §6 postoje na disku.

## Rizici

- CD može predložiti promjenu pravila — brief ih drži fiksnim (§2, §3.1); P10 čita `decisions` prije koda.
- Zip kasni → P10 čeka; P2–P9 i P11 ne zavise od njega.

## Kriterij „gotovo“

Brief na `master` (pushan), vlasnik ima prompt. Status P1 = ✅ (brief predat); zip je ulaz za P10.

## Rezultat

- Brief napisan: `docs/04-experience/design-drafts/camp-sell-cd-brief.md` (§0–§8, puni put za svaki fajl, prompt u §8); upisan u `docs/04-experience/_index.md`; sve putanje iz §6 provjerene na disku.
- Commit + push na `master` (CD čita repo s GitHuba).
- **Čeka vlasnika:** pokrenuti Claude Design s promptom iz §8 brief-a, zip `design_handoff_camp_sell/` staviti u korijen repoa (`C:\Users\Alem\Desktop\Mobilna igra\`). Tada P10.

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
