---
type: produkcija
status: draft
milestone: M8
tags: [sezona-9, ekonomija, simulacija, wip]
povezano:
  - sezona-9
  - dizajn-sljedeci-talas
  - ember-fen-trofej
  - ekonomija-brojevi
ai_sažetak: "WIP (2026-12-25, sačuvano za kasnije): simulacija 9. sezone u b24_economy_sim modelu (build 23 + paket build 24 + Ember + paket 3, 12 putovanja po ćeliji). Kao 5. besplatna sezona (8500 C + 55 Amber Magnolia) otključa je casual / prosječan / vješt igrač oko 60. / 47. / 27. dana; kao 5. tema za 10 000 C oko 128. / 98. / 55. dana; obje dodaju ~1–2,5 sedmice sadržaja, a besplatna pomjeri sve teme ~9–16 dana kasnije. Skripta: scripts/analytics/season9_sim.py. Poređenje s granom origin/cloud/season-9 na kraju."
---

# 9. sezona — simulacija ekonomije (WIP)

> Sačuvano usred rada na zahtjev glavne sesije: dizajn 9. sezone je u međuvremenu napisala sesija u oblaku (grana `origin/cloud/season-9`, `docs/06-production/build-25/sezona-9.md`, preporuka **Rainpetal Hollow kao 5. besplatna sezona**). Ovdje je samo simulacija, alat i razlike. Dokument sezone se ovdje ne piše ponovo.

## 1. Šta je simulirano

- Model: `scripts/analytics/b24_economy_sim.py` (Python port `economy_sim.gd`, bez Godota). Čita pravi `levels.json`, `seasons.json` i `seasons_kit.json`; pravi podaci se ne mijenjaju.
- 9. sezona se dodaje samo u memoriji (`scripts/analytics/season9_sim.py`):
  - **besplatna:** odmah poslije Amber Canopy, **8500 C + 55 Amber Magnolia** (nastavak niza 2500/40 → 4500/45 → 6500/50);
  - **tema:** poslije Ember Fena, **10 000 C**, kupuje se redom kao ostale teme;
  - 6 vrsta (★1 ×3, ★2 ×2, ★3 ×1), 13 mjesta na polju kao Ember, 25 levela i Endless kao svaka sezona, nadogradnje i nagrade Level Patha kao kod ostalih.
- Sve tri varijante imaju isto: ekonomija builda 23 (dnevni zadaci, niz dana, Pipov poklon, gornja granica: igrač uzme sve), preporučeni paket builda 24 (`rec_one`: zlatni grm, kombo ×1,5, sjemenka sedmice, Weekly bloom 150 C jednom sedmično), Ember Fen kao 4. tema i kozmetika paket 3. To je varijanta `b23_rec_one_p3` iz [[dizajn-sljedeci-talas]] § 11.9.
- 25 min igre dnevno, 12 putovanja po profilu i varijanti (isti seedovi u sve tri, pa su razlike od promjene, ne od šuma), medijan dana.

## 2. Rezultati

Medijan dana (25 min dnevno). „—" = taj korak ne postoji u varijanti.

| profil | varijanta | Amber | S9 besplatna | Ember (4. tema) | S9 tema | sve teme | paket 2 počeo | sve kupljeno |
|---|---|---|---|---|---|---|---|---|
| casual | bez S9 | 45 | — | 111 | — | 111 | 124 | 160 |
| casual | S9 tema | 45 | — | 111 | **128** | 128 | 140 | 177 |
| casual | S9 besplatna | 45 | **60** | 127 | — | 127 | 140 | 177 |
| prosječan | bez S9 | 34 | — | 85 | — | 85 | 94 | 126 |
| prosječan | S9 tema | 34 | — | 85 | **98** | 98 | 107 | 139 |
| prosječan | S9 besplatna | 34 | **47** | 97 | — | 97 | 107 | 137 |
| vješt | bez S9 | 20 | — | 47 | — | 47 | 54 | 66 |
| vješt | S9 tema | 20 | — | 47 | **55** | 55 | 62 | 73 |
| vješt | S9 besplatna | 20 | **27** | 56 | — | 56 | 62 | 74 |

**Ukratko:**

| | casual | prosječan | vješt |
|---|---|---|---|
| S9 besplatna (8500 + 55 ★3) otključana | ~60. dan | ~47. dan | ~27. dan |
| S9 tema (10 000) kupljena | ~128. dan | ~98. dan | ~55. dan |
| novi sadržaj, tema („sve kupljeno") | +17 dana | +13 | +7 |
| novi sadržaj, besplatna („sve kupljeno") | +17 dana | +11 | +8 |
| teme kasne zbog besplatne S9 | +16 dana | +12 | +9 |

- Besplatna S9 dođe **~13–15 dana poslije Ambera** (casual 45 → 60, prosječan 34 → 47, vješt 20 → 27). Tu danas besplatni sadržaj staje, pa ona zatvara rupu.
- Kao tema stiže tek u 4.–5. mjesecu igre (casual, prosječan).
- Obje varijante produže igru isto (~1–2,5 sedmice do „sve kupljeno"). Razlika je samo **ko** je i **kad** vidi.
- Cijena besplatne: coini i Amber Magnolia za S9 i njene nadogradnje idu prije tema, pa su **sve 4 teme kupljene 9–16 dana kasnije**. Paket 2 počinje isti dan u obje varijante.

## 3. Kako ponoviti

```
python scripts/analytics/season9_sim.py make <scratch>
python <scratch>/s9_sim.py --reps=12 --seed0=2000 --profiles=casual,average,skilled --variants=s9_base,s9_paid,s9_free --workers=3 --day-min=25 --out=<scratch>/s9_full.json
python scripts/analytics/season9_sim.py table <scratch>/s9_full.json
```

- `<scratch>` je folder van repoa. `make` piše zakrpljenu kopiju `b24_economy_sim.py` (putanja do `game/` je apsolutna), a pravi sim ostaje netaknut. Ako se `b24_economy_sim.py` promijeni, `make` stane s porukom koja tačka zakrpe fali.
- 108 putovanja je trajalo ~10 min na laptopu (3 radnika, 2026-12-25).
- Cijena besplatne je u `season9_sim.py` (`S9_FREE_COINS`, `S9_FREE_T3`). Za blažu varijantu iz pitanja S3 (npr. 8000 / 50) promijeni te dvije konstante i ponovi.

## 4. Šta model ne zna

- **Zid levela 15–25** ([[dizajn-sljedeci-talas]] § 11.2) važi i za S9: isti leveli. Stvarni prolaz daje analitika v2.
- Pokloni builda 23 su gornja granica: igrač svaki dan uzme sve. Sa pola zadataka Amber, a time i S9, dođe ~3–6 % kasnije (§ 11.9).
- Stari igrači koji su već prodali Amber Magnolije trebaju uzgojiti 55 novih. Model kreće od praznog savea.
- Polje S9 je kopija rasporeda Embera (13 mjesta). Druga podjela mjesta po vrstama malo pomjeri „polje puno", ali ne i otključavanje.
- Model nema prodaju Amber Magnolija „preko rezerve" prije nego što S9 postoji. Kad S9 izađe, Camp ih od tada čuva (`Kept`).

## 5. Poređenje s `origin/cloud/season-9` (`0360751`)

Grana ima jedan novi fajl, `docs/06-production/build-25/sezona-9.md`, na istoj bazi `37c6ab9` kao ova grana.

### 5.1 Brojke

- Cloud § 1 koristi brojke iz ove simulacije: 47 / 60 / 27 za besplatnu, ~98 za temu i +13–17 dana. Slažu se.
- Za temu cloud piše „—" za casual i vještog. Tačno je **~128. dan** (casual) i **~55. dan** (vješt).
- Cloud nema nalaz da besplatna S9 pomjeri **sve teme 9–16 dana kasnije** (casual 111 → 127, prosječan 85 → 97, vješt 47 → 56). Vrijedi ga dodati u § 1 kao cijenu izbora.
- Preporuka „besplatna, 8500 / 55" se slaže s ovom simulacijom.

### 5.2 Tema

- Cloud preporučuje **A — Rainpetal Hollow** (kiša poslije jeseni). Ova sesija je radila na temi **Kitewind Heights** (vjetrovita visoravan iznad oblaka, zmajevi). Ona je bliska cloud opciji **B — Thistle Heights**, ali s drugačijim odlukama, ako B ikad postane 10. sezona ili tema:
  - **paleta:** zasićeno nebesko plava + magenta vrijes + toplo sunce, bez ljubičaste (rizik „kao Lantern" iz cloud § 2.4 otpada) i bez srebra (da ne liči na Frost);
  - **identitet:** zmajevi na nebu (ambijent: 2 zmaja `float` + paperje pamučice `drift` + sjene oblaka `drift`, ukupno ~17 ≤ 24);
  - **★3 Windrose:** ruža s 8 latica kao ruža vjetrova (4 duge breskvasto-zlatne, 4 kratke nebesko plave), čista silueta zvijezde;
  - **★1 / ★2:** Cloud Cottongrass, Breeze Heather, Hilltop Gorse / Skybell Gentian, Pinwheel Poppy (cvijet se vrti kao vjetrenjača);
  - **prepreke:** kamena gomila (cairn) i zapetljan zmaj na kolcu, nijedna nije grm (da se ne miješa s nagradnim grmom);
  - **muzika:** andski folk (pan flaute s hoketom, charango, bombo), žanr koji nijedna sezona nema i nijedan dijeljeni instrument;
  - **Pip:** `kh_kite` (drži mali zmaj, novi fx `kite`) i `kh_gust` (nalet vjetra podigne uši, postojeći fx `cloud` + `seedfluff`; `cb_dandelion` u Country Bloomu se ne ponavlja).
- Isti biljni motivi se javljaju u obje (heather, cotton grass, gorse). Pri izboru 10. sezone ne dati iste id-eve dvaput.
- Argumenti za A u cloud § 3 (priča jesen → kiša → proljeće, najmanje novih oblika, kiša kao CC0 zvuk) stoje. Ova sesija ih ne osporava.

### 5.3 Lista fajlova (cloud § 6)

Cloud lista je šira od one koju je ova sesija skupila (dodaje `ui_camp.gd` `season_tint`, `game_state_debug.gd`, `data/svg_src`). Fali joj ili je netačno:

| Šta | Gdje | Varijanta |
|---|---|---|
| `boost_price_smoke.gd` | rječnik rijetkih vrsta po sezoni (red 18, za Ember `flame_iris`, `smoke_lotus`, `fenfire_crown` ×2) + petlja preko tema (red 123) | obje (rječnik), tema (petlja) |
| `run_bush_v2_smoke.gd` | tvrda lista 8 sezona (red 17) | obje |
| `camp_paid_card_smoke.gd`, `iap_off_smoke.gd` | lista tema (`PAID`) i provjera lokota | samo tema |
| `levels25_smoke.gd` | osim petlje, i rječnik rijetkih vrsta po sezoni (red 15) | obje |
| `scripts/analytics/b24_economy_sim.py` | `free_ids` / `paid_ids` su na **redovima 187–188** (cloud piše 236–237; ista baza `37c6ab9`) | obje |
| `seasons_kit.json` → `surfaces.shop.seasons`, `surfaces.camp.seasons` | kod ih ne čita (čita samo `bands`, `ui_seasons.gd:149`), ali su popis sezona u kitu; uskladiti da kit ne laže | obje |

## Povezano

- [[dizajn-sljedeci-talas]] § 11 (model i paket build 24) · [[ember-fen-trofej]] (kako je ušla 8. sezona) · [[ekonomija-brojevi]]
- `origin/cloud/season-9`: `docs/06-production/build-25/sezona-9.md`
- [[../_index|← Produkcija]]
