---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, tutorijal, performanse, pristupacnost, zvuk]
povezano:
  - plan-fix-tel-6a-swipe-zvuk
  - plan-fix-tel-6b-reduce-motion
  - plan-fix-tel-6c-camp-stekanje
  - plan-fix-tel-6d-kamera-safe-area
  - plan-fix-tel-6e-tutorijal
  - CHECKPOINT
ai_sažetak: "FIX-TEL-6 glavni plan (2026-12-08): pet pod-planova — zvuk swipea u runu, jači Reduce motion, štekanje Campa poslije runa, prednja kamera prekriva brojač sjemena (safe area nikad nije radila), novi tutorijal za run / Home / Camp / Arenu. Redoslijed, zavisnosti, kriteriji gotovosti."
---

# FIX-TEL-6 — glavni plan

> Roditelj: [[06-production/_index|06-production]] · Prethodni krug: [[plan-telefon-playtest-1114|plan-telefon-playtest-1114]] · 2026-12-08
> **Status: URAĐENO** (2026-12-08) — izvještaj [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]].
> Zahtjev vlasnika: „Napravićeš plan za kreiranje više planova … stvari rješavaj detaljno, precizno i u dubinu." Svaki problem ima svoj pod-plan s uzrokom, rješenjem, testom i kriterijem gotovosti.

## Prijave

| # | Prijava (vlasnik) | Šta je nađeno u kodu | Pod-plan |
|---|-------------------|----------------------|----------|
| 1 | „Treba zvuk za swipe u runu, nešto blago" | Zvuk `lane` već postoji i svira na svaku promjenu trake, ali je 0,13 s šuma na 1,4–3 kHz u kategoriji `ui` — tanak „šššt" koji se uz muziku ne primijeti | [[plan-fix-tel-6a-swipe-zvuk\|6a]] |
| 2 | „Poboljšati jačinu Reduce motiona" | Reduce motion provjerava 19 skripti; ~40 skripti s animacijama ga ne pita (popupi, prelazi stranica, Arena, konfete, letovi coina, tresenje dugmadi, Shop) | [[plan-fix-tel-6b-reduce-motion\|6b]] |
| 3 | „Kad se vratim s runa u Camp i skrolam, igra par sekundi baš šteka" | Poslije runa se hub gradi ispočetka na stranici Camp, a u istih par sekundi se u pozadini grade ostale 4 stranice, Settings, Journal i teksture cvijeća. Treba izmjeriti šta tačno pada u frejmove skrola | [[plan-fix-tel-6c-camp-stekanje\|6c]] |
| 4 | „Neki androidi: prednja kamera prekriva broj sjemena gore u sredini" | `SafeAreaHelper.get_insets()` zove `Window.get_window_safe_area()`, a ta funkcija u Godotu 4.7 **ne postoji** — igra je od početka dobijala nulu i nikad nije pomjerila gornju traku ispod kamere | [[plan-fix-tel-6d-kamera-safe-area\|6d]] |
| 5 | „Bolji tutorijal: run (i swipe), Home, Camp (oba taba), Arena, s kratkim tekstom" | Sadašnji tutorijal su dva runa s jednim oblačićem („Coins for the shop!"), prsten oko Play, traka o korpi i oblačić u Areni. Swipe se nigdje ne objašnjava; Camp nema ništa | [[plan-fix-tel-6e-tutorijal\|6e]] |

## Redoslijed i zavisnosti

1. **6c — mjerenje prije svega.** Bench štekanja Campa se pušta na netaknutom kodu (pravilo: „prije" se mjeri prvo, bez git stasha). Ispravke dolaze poslije.
2. **6d — safe area.** Mala izmjena s velikim dometom (svaki ekran dobija gornji pomak), pa ide rano da je sve kasnije slikano s njom.
3. **6a — zvuk.** Nezavisno.
4. **6b — Reduce motion.** Uvodi zajednički helper `UiMotion`, koji koristi i 6e.
5. **6c — ispravke** po rezultatu mjerenja.
6. **6e — tutorijal.** Najveći; koristi `UiMotion` (6b) i ispravnu safe area (6d).
7. **Provjera:** testovi, slike na 6 omjera ekrana s izrezom kamere i bez njega, `release-check.ps1`, izvještaj.

## Kriteriji gotovosti (cijeli krug)

- Svaki pod-plan ima svoj test (smoke ili bench) i ispunjen kriterij.
- `release-check.ps1` → `RELEASE OK`, version code 16.
- Izvještaj `telefon-playtest-1208-izvjestaj.md`: šta je urađeno, mjerenja prije / poslije, šta provjeriti na telefonu, šta nije potvrđeno.
- `scope-i-granice.md` i `changelog.md` ažurirani (zahtjev vlasnika = odluka o scopeu).

## Claude Design

Nije potreban za ovaj krug: tutorijal koristi postojeći sistem oblačića (design_handoff_popups), a ruka koja pokazuje swipe / prevlačenje se crta u kodu. Ako vlasnik poslije poželi ilustrovanu ruku ili posebne kartice, pod-plan 6e § Kasnije ima spreman brief.
