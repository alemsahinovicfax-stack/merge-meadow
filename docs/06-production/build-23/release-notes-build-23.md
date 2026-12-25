---
type: produkcija
status: draft
milestone: M8
tags: [build-23, release-notes, play, store]
povezano: [featuring-store-paket, plan-build-22, upload-build-22, play-uploads]
ai_sažetak: "Release notes za build 23 na engleskom, spremne za Play (487 / 500 znakova), napisane 2026-12-25 iz commitova pet grana builda 23; kratka varijanta 227 znakova; šta izbaciti ako nešto ne uđe."
---

# Release notes — build 23

[[06-production/_index|← Produkcija]] · paket: [[06-production/build-23/featuring-store-paket|featuring-store-paket]] § 1.5

Napisano 2026-12-25 iz commitova grana builda 23. **Grane još nisu u masteru**, pa prije uploada ostavi samo redove za ono što je stvarno ušlo u AAB.

## Za Play (EN, 487 / 500)

Play Console → *Release* → *Release notes* → `<en-US>`:

```
What's new:
• Ember Fen: an eighth meadow with 25 levels and six new flowers.
• Daily Goals: three small goals a day and a bonus.
• A daily gift that grows over 7 days. A missed day costs you nothing.
• Gifts from Pip: a small one every day, a bigger one after a break.
• Grow every spot in a meadow to earn its wreath.
• Endless goals: coins for lasting 1 to 5 minutes.
• A "New seed!" note when you find a new kind of seed.
• Rate the game without leaving it.
• Small fixes and polish.
```

Znakove sam brojao skriptom: 487 od 500. Broj verzije namjerno nije u tekstu („What's new:"), jer 1.1 ili 1.0.4 još nije odlučeno. Play ionako pokazuje verziju pored teksta.

## Kratka varijanta (227 znakova)

Za Major update karticu, Reddit ili ako želiš manje teksta:

```
What's new:
• Ember Fen: an eighth meadow with six new flowers.
• Daily Goals and a daily gift that grows over 7 days.
• A wreath for every meadow in full bloom.
• Endless goals and a "New seed!" note.
• Small fixes and polish.
```

## Odakle je koji red (provjereno u commitovima)

| Red | Grana i commit | Šta igra stvarno radi |
|---|---|---|
| Ember Fen | `claude/ember-fen-trophy-34fbdf`, 3e19dd1 | 8. sezona otključana za 10 000 coina (Shop, Home Themes, Camp); 25 levela kao svaka sezona; 6 vrsta cvijeća |
| Daily Goals | `claude/daily-goals-7795df`, 5171ddd | 3 cilja dnevno po 20 coina; sva tri daju 40 coina + 3 sjemenke; nepreuzeta nagrada ostaje za sutra |
| Dnevni poklon 7 dana | `claude/daily-streak-b30d57`, 0995b4a | 75 → 150 coina kroz 7 dana; propušten dan ne resetuje niz |
| Pipovi pokloni | isto, 2d4b430 i 5576788 | mali poklon jednom dnevno na tap Pipa (20 coina + 1 sjemenka); poslije pauze od 3+ dana veći poklon (150 coina + 6 rijetkih sjemenki) |
| Vijenac | `claude/ember-fen-trophy-34fbdf`, b6e4c4e | kad svih 13 mjesta na polju izraste: vijenac + 300 coina, jednom po sezoni |
| Endless ciljevi | `claude/small-polish-0d1dcf`, 49d8ca6 | 1:00 … 5:00 preživljavanja = 50 … 400 coina, jednom po sezoni |
| „New seed!" | isto, ca75d5e | natpis kad prvi put pokupiš vrstu sjemenke koje nema u Journalu |
| Ocjena u igri | `claude/in-app-review-tech-1e71f2`, e1e2e3e | Playova kartica za ocjenu poslije nagrade na Level Pathu, najviše jednom u 60 dana, bez nagrade za ocjenu |
| Sitnice | `claude/small-polish-0d1dcf` (C3, F4), `claude/in-app-review-tech-1e71f2` (b85be95) | tačka na Arena tabu, coini se odbrojavaju u headeru, save s novije verzije se ne prepisuje |

**Namjerno nije u tekstu:**
- analitika v2: igrač je ne vidi;
- tačna pravila poklona i ciljeva: tekst je kratak, a brojke se mogu promijeniti u balansu.

**Red o ocjeni** smije ostati: ne nudi nagradu i ne traži 5 zvjezdica, pa ne krši Googleova pravila o ocjenama. Ako ti djeluje kao da tražimo ocjenu, izbriši ga, jer je to najslabiji red.

## Ako nešto ne uđe

| Ne uđe | Izbriši red | Kratka varijanta |
|---|---|---|
| Ember Fen | „Ember Fen: …" | prvi red |
| G2–G4 | „A daily gift …" i „Gifts from Pip …" | „Daily Goals and a daily gift …" → „Daily Goals: three small goals a day." |
| D3 vijenac | „Grow every spot …" | „A wreath …" |
| B15 ili B9 | njihov red | „Endless goals and …" prepraviti |
| K1 | „Rate the game …" | — |

Poslije uploada: red za build 23 u [[play-uploads]] (verzija, code, datum, ovaj tekst).
