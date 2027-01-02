---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-24, arena, nibbs, haptika, pristupacnost]
povezano: [dizajn-sljedeci-talas, boost-auto-merge, scope-i-granice, greske-katalog, CHECKPOINT]
ai_sažetak: "Build 24 · #9 Arena: Q11 ispravka (sjemenka u prstu se nikad ne jede), C2 spas od Nibbsa (huff + 0,6 s bez mete), C4 vibracija 12 ms kad vučena sjemenka uđe u magnetni krug para, C8 tap na pilulu zaliha objasni limit od 200."
---

# Build 24 · Arena — spas od Nibbsa, vibracija, objašnjenje (C2 + C4 + C8)

> Pod-plan za korak **P2 / #9** iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 8.9 (i Q11 u § 0.2).
> Vlasnik je rad tražio 2026-12-24/25 („neprekidan paralelni rad sesija na poboljšanjima“). Grana `claude/b24-arena-c9892b`, poseban worktree; u master spaja glavna sesija kad vlasnik kaže.
> Roditelj: [[06-production/_index|produkcija]] · scope: [[06-production/scope-i-granice|scope-i-granice]] (red „Build 24 · Arena“).

## 1. Šta i zašto

| # | Šta igrač vidi | Zašto |
|---|---|---|
| **Q11** | Sjemenka koju uhvatiš dok je Nibbs jede **ostaje u prstu**. Ranije je jelo od 0,5 s teklo dalje i sjemenka je nestajala iz ruke. | Greška pravednosti: igrač je bio brži, a izgubio je. |
| **C2** | Spas ima osjećaj: sjemenka se odmah vrati u punu veličinu (pod prstom), čuje se `pip_pop`, Nibbs odigra „hmph“ (postojeći klip `m_escaped_*`) i **0,6 s ne bira novu metu**. | Spas je trenutak koji igrač treba osjetiti; Nibbs ne smije odmah skočiti na susjednu sjemenku. |
| **C4** | Kad vučena sjemenka uđe u magnetni krug para (182 px), telefon kratko zavibrira (12 ms). Jednom po partneru u jednom potezu, najviše 4 u sekundi; poštuje Settings → Vibration. | Dodir „našao si par“ bez gledanja; danas Arena vibrira samo na T3 spoj (40 ms). |
| **C8** | Tap na pilulu zaliha iznad korpe (`N / 200` ili `N / 50`) → oblačić 3 s: iznad kapije `Up to 200 seeds per round. {N} more wait in your bag.`, ispod kapije `The Arena opens at 50 seeds. You have {N}.` Pilula ne pokreće ništa drugo. | Igrači ne znaju zašto brojač staje na 200 kad u vreći imaju 1.400 sjemenki. |

Pillar 2 (Fair F2P): sve četiri izmjene su besplatne i bez reklama. Nibbs postaje malo blaži prema brzim igračima — namjerno.

## 2. Pravila (specifikacija za kod i testove)

### Q11 · sjemenka u prstu se nikad ne jede

1. Nibbs **ne počinje** jelo sjemenke u prstu. Ako je prst drži, a on stigne do nje (jedina hrana, meta otprije), čeka puštanje.
2. Uhvati li igrač sjemenku **usred jela**, jelo se prekida u istom frejmu (`ArenaPest.tick` → `_rescue_target`).
3. Zaštita u dubinu: `MergeArenaController._pest_eat_chip` odbije sjemenku u prstu.
4. Neuhvaćena sjemenka se jede kao i ranije (0,5 s, dva zalogaja).

### C2 · spas

1. Spašena sjemenka: `set_being_eaten(false)` vraća pozu **pod prstom** (`DRAG_SCALE`, puna boja), ne „mirnu“ veličinu.
2. Nibbs: stanje lov, bez mete `RESCUE_HUFF_SEC` = 0,6 s, ne kreće se; preko lova klip „hmph“ (`m_escaped_front` / `_side`, isti kao kad mu meta pobjegne spojem) i zvuk `muncher_hmph`.
3. Zvuk spasa: `pip_pop`.
4. Poslije 0,6 s bira najbližu jestivu sjemenku po starim pravilima (prst i let nisu hrana); nema je → zaspi na mjestu (kao i ranije).
5. Auto Merge (build 22 P12–P13) bez izmjene: let koji je krenuo se završi; sjemenka iz ruke nikad nije u paru; dok Nibbs „huffa“ nema metu koju bi Auto Merge morao zaobići.

### C4 · vibracija para

1. Okidač: držana sjemenka dobije Magnet partnera (`_apply_magnet_pull`, isti partner kojeg igra privlači, unutar `ARENA_MAGNET_RADIUS` 182 px).
2. 12 ms (`Sfx.haptic` → `UiSettings.vibrate`), jednom po partneru u jednom potezu (novo hvatanje = nova lista), najviše 4 u bilo kojoj sekundi (višak se preskače, ne kasni).
3. Vibration isključen → ništa (ni brojač pokušaja).
4. Sat: zbir `delta` u `_process` Arene (testovi vrte `_process` ručno).

### C8 · pilula zaliha

1. Pilula (`GateCount`) prima dodir (`MOUSE_FILTER_STOP`): oblačić na puštanje prsta / miša; emulirani miš se ignoriše (kao korpa).
2. Tekst iznad kapije: `Up to 200 seeds per round. {N} more wait in your bag.` — N = sjemenke spremne za Arenu (`mergeable_seed_count`) − 200, s razmakom hiljada (`1,240`). Ako ništa ne čeka: `Up to 200 seeds per round.`
3. Ispod kapije: `The Arena opens at {min} seeds. You have {N}.` (min = 50, prije prvog spoja 8).
4. `NeedCoinsBubble` iznad pilule, 3 s, z iznad pilule; ugasi se kad pilula nestane (runda krene) i kad se stranica pauzira (#107).
5. Korpa ostaje sipanje: oblačić se ne pokazuje na tap korpe (vidi Odluke).

## 3. Testovi

| Test | Šta provjerava |
|---|---|
| GUT `test_pest_rescue` | Q11: uhvaćena usred jela ostaje, držana jedina hrana se ne jede dok je u prstu, neuhvaćena pojedena; C2: 0,6 s bez mete i bez hoda, pa najbliža; poza pod prstom poslije spasa |
| GUT `test_arena_pair_buzz` | C4: jednom po partneru, reset na novo hvatanje, najviše 4 u sekundi, Vibration isključen |
| Smoke `arena_pest_rescue_smoke` (pravi dodir) | Nibbs jede, prst uhvati → sjemenka živa i spoji se s parom; neuhvaćena pojedena; kontroler ne briše sjemenku iz prsta; s Auto Merge 4 drugi par sleti, spašena nikad u auto spoju; C2 huff, `pip_pop`, 0,6 s bez mete |
| Smoke `arena_pair_buzz_smoke` (pravi dodir) | C4: vučenje kroz krug para → 1 vibracija; ponovni ulazak isti partner → 0; drugi partner → +1; tratinčica pored puta → 0; novo hvatanje → isti partner opet +1; Vibration isključen → 0 |
| Smoke `arena_count_tip_smoke` (pravi dodir) | C8: tap na pilulu iznad / ispod kapije → tačan tekst, ništa se ne sipa; oblačić nestane kad runda krene |
| Postojeći | svi `arena_auto_merge*` smokei, GUT `test_auto_merge*`, `arena_round_cap_smoke`, cijeli `smoke-all` |

## 4. Odluke za vlasnika (uzete preporuke, rad nije čekao)

- **Q11 u buildu 24** (preporuka § 0.2), ne hotfix — osim ako stigne žalba igrača.
- **„Huff“ = postojeći klip „hmph“** (`m_escaped_*`): Nibbs nema poseban klip `huff`; novi crtež nije tražen (§ 8.9 „Art: nema“).
- **Tap na korpu ne pokazuje oblačić:** korpa je dugme za sipanje, oblačić bi iskakao na svako sipanje. Odbijeni tap korpe već objašnjava sam sebe (modal kapije ispod 50; poruka „200 seeds this round…“ kad je runda puna). Oblačić je samo na pilulama `N / 200` i `N / 50`.
- **„{N} more wait“ broji sjemenke spremne za Arenu** (isti broj kao pilula), ne sitne stogove ispod 4.
- **Držana jedina hrana:** Nibbs stoji kraj nje i čeka puštanje (kao i ranije „čeka je“), ali je ne jede iz prsta.

Slike: `game/scripts/dev/arena_b24_capture.gd` (van ekrana, bez zvuka) → `docs/06-production/build-24/arena-slike/` (ne commitaju se):
`c8_1_iznad_kapije` (oblačić „Up to 200 seeds per round. 1,240 more wait in your bag.“), `c8_2_ispod_kapije` („The Arena opens at 50 seeds. You have 36.“), `c2_1_nibbs_jede`, `c2_2_spasena` (sjemenka u prstu, puna; Nibbs „hmph“ s oblačićima pare), `c4_1_u_krugu_para` (vibracija se ne vidi; brojač u logu 0 → 1); uz svaku i `_izrez`.

## 5. Status

| Korak | Commit | Status |
|---|---|---|
| Q11 test + ispravka + katalog #122 | `9afe0ca` | gotovo — GUT `test_pest_rescue` na starom kodu pada 2 od 3, smoke pada u slučajevima 1, 3 i 4; s ispravkom sve zeleno |
| C2 spas | `9eb76c7` | gotovo |
| C4 vibracija | `f3430af` | gotovo |
| C8 pilula | `6b17e49` | gotovo |
| Docs (pod-plan, scope, changelog) + skripta za slike | vidi `git log` grane | gotovo |

Grana `claude/b24-arena-c9892b` (od `45ce508`), nije spojena u `master` ni pushana — spaja glavna sesija kad vlasnik kaže.

### Usput naučeno (za testove Arene)

- Smoke koji pusti sjemenku bez spoja mora imati **sjemenke tog tipa u vreći** (ili ≥ 4 na polju): inače `_resolve_t3_starved_types` vrati cijelo polje u vreću i sljedeći korak radi s obrisanim sjemenkama (`arena_pair_buzz_smoke`, prvo pokretanje).
- Sjemenke stvorene kroz `_spawn_poured_chips` nemaju crtež dok ne „slete“ iz korpe (`lazy_art`): skripta za slike zove `_ensure_art()`.
