---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, izvjestaj, tutorijal, performanse, pristupacnost, zvuk, safe-area]
povezano:
  - plan-fix-tel-6
  - telefon-playtest-1114-izvjestaj
  - CHECKPOINT
  - play-uploads
ai_sažetak: "FIX-TEL-6 izvještaj (2026-12-08): mekan zvuk swipea (desno viši, lijevo niži); Reduce motion pokriva sve ekrane (UiMotion, audit 8 ekrana mirno, Pip ne diše); štekanje Campa poslije runa — scene huba ostaju učitane i pozadinska gradnja čeka da prst miruje (frejmovi > 33 ms za vrijeme skrola 28–32 → 0–6 na laptopu); kamera — safe area nikad nije radila (Window.get_window_safe_area ne postoji), sada DisplayServer; novi vodič s 15 lekcija (run, Home, Camp oba taba, Arena, Journal, Shop). AAB code 16. Ništa nije provjereno na telefonu."
---

# FIX-TEL-6 — izvještaj

> Roditelj: [[06-production/_index|06-production]] · Plan: [[plan-fix-tel-6|plan-fix-tel-6]] (pod-planovi 6a–6e) · 2026-12-08

## 1. Ukratko

Svih pet stavki je urađeno. Na telefonu ništa nije provjereno: sve je mjereno, testirano i slikano na laptopu, s rezolucijom i izrezom kamere koji glume visok telefon.

## 2. Šta je urađeno

| # | Prijava | Uzrok (nađen u kodu) | Šta je sada |
|---|---------|----------------------|-------------|
| 6a | Zvuk za swipe u runu, blag | Zvuk je postojao, ali je bio 0,13 s visokog šuma (1,4–3 kHz) u tihoj kategoriji — uz muziku se ne čuje kao potez | Mekan „fwip" 0,18 s: niži zrak (600 → 1500 Hz) i tih ton koji klizi naviše; ≈ 2 dB glasniji, prati glasnoću igre. Desno viši ton, lijevo niži. Potez u zid ne svira |
| 6b | Jači Reduce motion | Prekidač je pitalo 19 skripti; ~40 skripti s animacijama ga je ignorisalo | Jedno pravilo za cijelu igru (`UiMotion`): bez odskoka, tresenja, konfeta, iskri, prstenova i petlji u mirovanju; prelazi ~45 % kraći; letovi nagrada jedan komad. Pip i Nibbs ne „dišu" u mirovanju. Prekidač djeluje odmah |
| 6c | Štekanje u Campu poslije runa | (1) Na početku runa Godot izbaci skripte Homea / Campa iz memorije, pa ih pri povratku ponovo prevodi; (2) dok igrač skrola, hub u pozadini gradi Shop, Journal, Settings i šalje teksture na grafičku | Scene huba ostaju učitane cijelu sesiju; pozadinska gradnja čeka da prst miruje 0,65 s; run i loot scena se pripreme u pozadini (prvi Play brži) |
| 6d | Prednja kamera prekriva broj sjemena | Igra je pitala telefon za zonu kamere funkcijom koja u Godotu 4.7 **ne postoji** — odgovor je uvijek bio 0, od prvog dana | Zona kamere iz `DisplayServer` (safe area + izrezi): gornja traka, Settings i HUD runa počinju ispod kamere |
| 6e | Bolji tutorijal | Postojala su dva vođena runa s jednim oblačićem; swipe, Camp i spajanje se nigdje nisu objašnjavali | Vodič s reflektorom, kratkim tekstom i rukom koja pokazuje potez — 15 lekcija, svaka jednom |

## 3. Mjerenja (laptop, prozor 1080 × 2400)

### 6c — povratak iz runa u Camp, skrol 7 s (`camp_return_bench`)

Tok kao u igri: hub se upali i smiri, run 3 s, povratak na Camp, skrol liste.

| | Prije | Poslije |
|---|---|---|
| Frejmova > 33 ms dok traje skrol | 28, 32 (dva mjerenja) | 0, 0, 6 (tri mjerenja) |
| p95 frejma | 27,8 / 55,6 ms | 13,3–15,6 ms |
| Najgori frejm | 56,9 / 73,1 ms | 29,5–63,6 ms |
| Povratak iz runa do prvog frejma huba | 0,74–0,85 s | 0,54–0,64 s |
| Memorija dok traje run | 98,3 MB | 98,4 MB (+0,1 MB) |

Napomena o prvim brojevima: prvo mjerenje u svježem procesu je pokazalo 8–10 s do huba i jedan frejm od 4,2 s pri prelazu Arena → Camp. To je bilo prvo, „hladno" učitavanje (disk i prevođenje skripti prvi put u procesu); u stvarnom toku igre je to oko 0,8 s. Ispravka pokriva oba slučaja, ali ne tvrdim da je igrač na telefonu imao 4 s.

### 6a — zvuk

| | Prije | Poslije |
|---|---|---|
| Trajanje | 0,13 s | 0,18 s |
| Opseg | 1,4–3 kHz šum | 0,6–1,5 kHz zrak + ton 520 → 760 Hz |
| Kategorija / pomak | ui, −11,4 dB | game, −9,1 dB |

### 6b — audit mirovanja (`reduce_motion_smoke`)

S uključenim Reduce motion, 90 frejmova mirovanja na svakom ekranu: Home (sezone), polje, Level Path, Camp Seeds, Camp Flowers, Journal, Shop, Arena sa sjemenkama — **0 čvorova se pomjera**. Kontrola: bez Reduce motiona isti test vidi Pipa kako šeta (test stvarno mjeri).

## 4. Tutorijal (6e)

| Oblast | Lekcije |
|--------|---------|
| Prvo pokretanje | Welcome → Your meadows (kartica sezone) → Play |
| Prvi run | **Swipe to move** — svijet stoji dok igrač ne swipe-a lijevo i desno; Grab coins; Collect seeds; Bushes; Reach the gate |
| Drugi run | **Dodge!** — svijet stoji pred prvom preprekom dok se Pip ne skloni |
| Polje sezone | Play, Endless, Boosts, Choose seeds, Daily gift, Looks, Pages (tabovi) |
| Level Path | Level path (sanduk na levelu 5) |
| Camp — Seeds | Your seeds, Trade, Flowers tab, Next meadow, Arena |
| Camp — Flowers | Crystal flowers, Kept for later, Sell or save |
| Arena | **Pour** (čeka tap na korpu), **Merge** (ruka vuče sjemenku na najbližu istu; čeka prvi spoj), Grow, Nibbs! |
| Journal, Shop | po jedna kartica |

- Svaka lekcija se pokaže jednom; „Skip" preskače cijelu oblast. Dev → „Reset tutorial" ih vraća.
- Kartice „Got it" pauziraju igru dok se čitaju; lekcije koje traže potez puštaju dodir do igre.
- S Reduce motion ruka stoji (bez animacije), ostalo isto.
- Kartica nikad ne ide ispod kamere (provjereno s izrezom od 110 px) i ne prekriva cilj, osim kad je cilj veći od pola ekrana (kartica sezone, cijela lista).
- Slike svih kartica: `guide_smoke` s prozorom (MM_OUT).

Claude Design nije korišten: kartice su u stilu postojećih oblačića, ruka je crtana u kodu. Ako želiš ilustrovanu ruku ili posebne kartice, napišem brief.

## 5. Šta provjeriti na telefonu

Build 16 ne briše napredak (reset je bio samo u buildu 15). Da vidiš tutorijal od početka: Settings → Developer → **Reset tutorial**, pa zatvori i otvori igru.

1. Run: potez lijevo / desno daje mekan zvuk; desno malo viši ton.
2. Reduce motion uključen: ništa ne odskače, ne trese se i ne trepće; Pip stoji mirno; prelazi su kraći.
3. Poslije runa u Campu skrolaj odmah: bez zastoja. Isto Arena → Camp odmah poslije runa.
4. Telefon s kamerom u sredini: brojač sjemena je ispod kamere; Settings naslov i X isto; HUD u runu isto.
5. Tutorijal (poslije Reset tutorial): run swipe čeka tvoj potez; Camp oba taba; Arena pour i merge čekaju tvoj potez; kartice su čitljive i ne idu ispod kamere.

## 6. Šta nije potvrđeno

- **Android i kamera:** zona kamere dolazi iz Godotove Android implementacije. Na laptopu sam je simulirao; nisam je vidio na pravom telefonu ni emulatoru.
- **Zvuk:** „blago" je subjektivno; izmjereno je, ali ne i odslušano na telefonu.
- **Brzina na telefonu:** mjerenja su s laptopa; telefon je drugačiji procesor i drugačiji disk.
- **Tutorijal na testerima:** testeri koji već igraju ga neće vidjeti bez Reset tutorial (napredak im ostaje).

## 7. Kapija

`release-check.ps1` → **RELEASE OK**, verzija 1.0.1, code 16, 20,5 min. GUT 149 / 149; smoke 92 / 98 s kopijom savea, preostalih 6 (isti Camp testovi kao u prošlim krugovima) prolazi na čistom saveu. AAB: `game/export/android/merge_meadow.aab`, 69,3 MB.

Prvi prolaz kapije je stao na `reduce_motion_smoke`: poruka „Muncher's awake!" se gasila postepeno (fade), a test je i promjenu prozirnosti brojao kao pokret. Test sada broji samo položaj, rotaciju i skalu; fade je dozvoljen s Reduce motion.

## Povezano

- [[plan-fix-tel-6|plan-fix-tel-6]]
- [[play-uploads|play-uploads]]
- [[CHECKPOINT|CHECKPOINT]]
