---
type: produkcija
status: draft
milestone: M8
tags: [store, aso, lokalizacija, k5, njemacki]
povezano: [store-listing-en, aso-google-play, featuring-store-paket, scope-i-granice]
ai_sažetak: "K5 nacrt (2026-12-25): njemački Play listing za build 23 — naslov (3 prijedloga ≤ 30), kratki opis (≤ 80), pun opis (1695 / 4000) i natpisi za 8 screenshotova; ton topao, s „du“; rečenica da je igra na engleskom. Samo nacrt: lokalizacija je OUT v1 dok vlasnik ne odluči (Q3)."
---

# Njemački store listing (K5) — nacrt

[[06-production/_index|← Produkcija]] · engleski original: [[store-listing-en]] · ASO: [[aso-google-play]] L1 · natpisi prate [[06-production/build-23/featuring-store-paket|featuring-store-paket]] § 6.2

> **Samo nacrt.** Lokalizacija je danas OUT v1 u [[scope-i-granice]]. Prije objave treba tvoja odluka (Q3) i red u scopeu. Igra ostaje na engleskom: ovo je samo tekst na Playu, pa ga zato prati rečenica „Das Spiel selbst ist auf Englisch."

**Za koju verziju:** tekst opisuje igru **poslije builda 23** (8 livada, dnevni ciljevi i pokloni, vijenac). Prije builda 23 izbaci Ember Fen, „8 Wiesen" i red o dnevnim ciljevima.

**Ton:** „du", kratke rečenice, toplo i mirno, kao engleski tekst. Ne doslovan prevod: npr. „coffee break" je „Kaffeepause", a „Run today, bloom tomorrow" je „Heute laufen, morgen blühen". Imena iz igre (Country Bloom, Ember Fen, Bloom Album, Muncher, Pip) ostaju na engleskom, jer ih igrač tako vidi u igri.

**Ograničenja** (Play Console Help, *Create and set up your app*, pročitano 2026-12-25): naslov ≤ 30, kratki opis ≤ 80, pun opis ≤ 4000 znakova, isto za svaki jezik. Umlauti (ä, ö, ü, ß) su po jedan znak. Brojeve ispod sam izmjerio skriptom.

---

## 1. Naslov (≤ 30)

| # | Naslov | Znakova | Zašto |
|---|---|---|---|
| **A (preporuka)** | `Merge Meadow: Blumengarten` | 26 | „Blumengarten" je obična riječ koju ljudi traže, a opisuje Home polje. Brend ostaje naprijed |
| B | `Merge Meadow: Hase & Blumen` | 27 | dvije riječi za pretragu („Hase", „Blumen"); manje lijepo |
| C | `Merge Meadow: Gemütlicher Lauf` | 30 | najbliže engleskom „Cozy Flower Run", ali „Lauf" se rijetko traži, a naslov je na samom limitu |

Podatke o broju pretraga za njemačke riječi nemam: izbor A je procjena, ne mjerenje. Poslije 2–4 sedmice izvještaj „Pojmovi za pretraživanje" ([[aso-google-play]] W6) za Njemačku pokaže da li riječ donosi posjete.

## 2. Kratki opis (≤ 80)

| # | Tekst | Znakova |
|---|---|---|
| **A (preporuka)** | `Lauf mit Häschen Pip, kombiniere Samen zu Blumen. Keine Energie, kein Timer.` | 76 |
| B | `Lauf mit Pip, dem Häschen, und kombiniere Samen zu Kristallblumen. Ohne Energie.` | 80 |
| C | `Gemütliches Merge-Spiel mit Häschen-Läufen und Kristallblumen. Keine Energie.` | 77 |

A nosi istu poruku kao engleski kratki opis („No energy, no timers") i ostavlja 4 znaka rezerve. B je na samom limitu.

## 3. Pun opis (1695 / 4000)

```
Merge Meadow ist ein gemütliches Merge-Spiel mit einer kleinen Besonderheit: Kurze Läufe mit dem Häschen Pip bringen dir die Samen, und beim Kombinieren werden daraus leuchtende Kristallblumen für deinen Garten.

🏃 LAUFEN
Wechsle mit Pip zwischen drei Bahnen, sammle Münzen und Samen und weiche Baumstämmen und Heuballen aus. Jedes Level ist ein kurzer, entspannter Lauf – genau richtig für die Kaffeepause.

🌱 KOMBINIEREN
Schütte deinen Samenbeutel in die Arena und zieh zwei Gleiche zusammen. Aus zwei Samen wird eine Blume, aus zwei Blumen eine leuchtende Kristallblume. Kombiniere mehrere hintereinander für Combos – und behalte den hungrigen Muncher im Auge.

🌸 BLÜHEN
Jede Kristallblume blüht in deinem eigenen Garten. Ernte deine Wiese, öffne Truhen auf dem Levelpfad, hol dir das tägliche Geschenk und schalte die nächste Wiese frei. Steht eine Wiese in voller Blüte, bekommt sie ihren Kranz.

✨ VIEL ZU ENTDECKEN
• 8 Wiesen, von Country Bloom bis Ember Fen – jede eine eigene kleine Welt
• 25 Level pro Wiese, mit Belohnungen am Weg
• Ein Endlos-Modus auf jeder Wiese: Schlag deinen Rekord
• Drei kleine Tagesziele und ein Geschenk, das 7 Tage lang wächst
• Das Bloom Album zum Füllen und neue Looks für Pip

💛 FAIR UND ENTSPANNT
• Keine Energie, kein Timer: Spiel, so lange du willst
• Keine Käufe: Wiesen, Looks und Booster verdienst du mit Münzen aus dem Spiel
• Werbung ist freiwillig (doppelte Beute oder eine zweite Chance), dazu ab und zu eine kurze Pausen-Werbung, die nie einen Lauf unterbricht
• Einen Tag ausgelassen? Du verlierst nichts
• Kein Konto nötig

Hinweis: Das Spiel selbst ist auf Englisch. Die Texte im Spiel sind kurz und einfach.

Heute laufen, morgen blühen. 🌼
```

**Razlike od engleskog teksta** (namjerne):
- dodano za build 23: vijenac (*„bekommt sie ihren Kranz"*), dnevni ciljevi i poklon od 7 dana, *„Einen Tag ausgelassen? Du verlierst nichts"*. **Engleski tekst treba iste dopune kad build 23 izađe**, da jezici kažu isto;
- „175 levels" → „25 Level pro Wiese" (pravilo iz paketa § 6.2: ukupan broj zastari sa svakom sezonom);
- rečenica da je igra na engleskom ([[aso-google-play]] L1): bez nje bi Nijemac koji ne zna engleski instalirao, pa brzo deinstalirao, a to šteti rangiranju.

**Provjeriti prije objave** (tvrdnje su iz engleskog teksta, provjerenog 2026-12-11, i iz commitova builda 23):
- „Pausen-Werbung, die nie einen Lauf unterbricht": interstitial ide samo na Retry, a ne usred runa;
- „Kein Konto nötig": igra nema prijavu;
- ako build 23 promijeni nagrade, tekst ih ionako ne navodi brojkama.

## 4. Natpisi na screenshotovima (8 kadrova iz paketa § 6.2)

Natpisi na njemačkom, slike iste (UI igre ostaje engleski). Naslov ≤ 28 znakova, da stane u dva reda kao u CD v3.

| # | Kadar | Naslov (DE) | Znakova | Podnaslov (DE) | Znakova |
|---|---|---|---|---|---|
| 1 | Run | Laufen. Kombinieren. Blühen. | 28 | Ein gemütlicher Hasenlauf mit Merge-Garten | 42 |
| 2 | Arena | Zwei Gleiche kombinieren | 24 | Aus Samen werden Blumen, aus Blumen Kristallblüten | 50 |
| 3 | Home polje | Deine Wiese blüht auf | 21 | Jede Kristallblume wächst in deinem Garten | 42 |
| 4 | No energy | Keine Energie. Kein Timer. | 26 | Spiel, so lange du willst. Nichts zu kaufen | 43 |
| 5 | 8 livada | 8 Wiesen zum Entdecken | 22 | Von sonnigen Feldern bis zum leuchtenden Moor | 45 |
| 6 | Level Path | 25 Level pro Wiese | 18 | Truhen und Belohnungen am Weg | 29 |
| 7 | Endless | Schlag deinen Rekord | 20 | Ein Endlos-Lauf auf jeder Wiese | 31 |
| 8 | Journal | Füll dein Bloom Album | 21 | Finde jede Blume auf jeder Wiese | 32 |

- Naslov 1 je duži od engleskog („Run. Merge. Bloom.", 18). Ako ne stane u dva reda fontom iz CD v3, rezerva je **„Lauf. Merge. Blüh auf."** (22).
- Podnaslov 2 (50) je najduži. Ako se lomi u tri reda, rezerva je **„Aus Samen werden Kristallblumen"** (31).
- Alt tekst za njemačke slike (≤ 140): prevod engleskog iz paketa § 6.2, kad se slike naprave.

**Važno za A/B testove:** čim njemački listing dobije svoje slike, korisnici na njemačkom su isključeni iz eksperimenata na zadanim slikama ([[06-production/build-23/k4-ab-test-plan|k4-ab-test-plan]] § 1). Ako je A/B test slika u toku, njemački listing neka prvo ide samo s tekstom (slike ostaju engleske).

## 5. Kako unijeti (vlasnik, kad odluči)

1. Play Console → *Grow users* → *Store presence* → *Store listings* → glavni listing → upravljanje prevodima → dodaj svoj prevod → **German – de-DE**. Put do *Store listings* je potvrđen u Googleovoj pomoći 2026-12-25; tačne nazive dugmadi za prevod nisam vidio, jer zahtijevaju prijavu.
2. Zalijepi naslov, kratki i pun opis iz § 1–3.
3. Slike po želji (§ 4). Bez njih Play pokazuje engleske slike.
4. Pošalji na pregled zajedno sa sljedećom izmjenom listinga.

Mašinski prevod (besplatan u istom meniju) je rezerva. Za glavni jezik koji ciljaš ovaj tekst je bolji, jer ga čovjek može pročitati i ispraviti.

**Prije objave:** neka tekst pročita neko kome je njemački maternji. Nacrt pazi na ton i gramatiku, ali nije prošao izvornog govornika.
