# Konzistentnost 4 mockupa redizajna (Krug 5)

Datum: 2026-12-28. Pravi ga grana `claude/mock-shop-seasons-d6f2bf`.

Pitanje kruga: rade li **iste radnje** isto u sva četiri mockupa, u kitu i u igri?
Za svaku radnju gledam trajanje, krivu, zvuk (id i jačinu) i Reduce motion (RM).
Izvor istine je **igra**, pa **kit**.

| Mockup | Grana | Tip prije kruga 5 | Kit na grani |
|---|---|---|---|
| Shop · Seasons | `claude/mock-shop-seasons-d6f2bf` | cf511cb | b58d5a1 → **54677d6** (merge u ovom krugu) |
| Shop · Looks | `claude/mock-shop-looks-5266e5` | 3a47155 | b58d5a1 (v1.2) |
| Shop · Boosters | `claude/mock-shop-boosters-cf6204` | f21ca50 | 0e91e5e (v1.1) |
| Journal | `claude/mock-journal-b1da3d` | a21a024 | debafba (v1.2 + `bloom_step`) |
| Kit | `claude/ui-kit-f5144a` | 54677d6 | — |

Kako je rađeno:
- Druge grane su čitane samo sa `git show <grana>:<putanja>`, bez checkouta i bez pokretanja.
- Svaki red „staro" u listama ispod je provjeren sa `git show … | sed -n '<red>p'` na tipu grane.
- Referentna tabela igra → kit: `docs/04-experience/ui-redesign/pokret-i-zvuk.md` (§ 2–5).
- Seasons je popravljen i provjeren živim testom u Edgeu (lease, bez zvuka).

## Sažetak

| Mockup | Prave razlike | Za odluku vlasnika | Stanje |
|---|---|---|---|
| Seasons | 5 | 1 (Support tab) | **popravljeno** u ovom krugu, živi test 29/29 + 40/40 |
| Looks | 10 | 4 | lista izmjena ispod (§ Looks) |
| Boosters | 6 | 4 | lista izmjena ispod (§ Boosters) |
| Journal | 6 | 2 | lista izmjena ispod (§ Journal) |

Uz to ima **7 stavki za kit** (§ Kit). To su mjesta gdje kit i igra nisu isti ili gdje kitu fali dio koji tri mockupa prave svaki za sebe.

### Zajednička pravila (važe za sva 4 mockupa)

Ova pravila sam izveo iz igre i kita. Mockupi se trebaju složiti s njima.

1. **Pritisak dugmeta:** lice ide 4 px igre dolje (1,5 CSS px) odmah, sjena je kraća (`ui_coin_price.gd:120`, kit `--m-press-px`).
   Tab, segment, čip i tier se skupe na 0,97 odmah (`shop_tab_bar.gd:146`, `item_card.gd:31`, kit `--m-press-scale-seg`).
2. **Kad svira zvuk dugmeta:**
   - van liste (tabovi, sheet, pop-up) na dodir (pointerdown);
   - u skrol listi na puštanje, a povlačenje preko dugmeta skrola listu.
   - Igra: `hub_pressable.gd:79–94`. Kit: `components.js:45–50` `ui.tapSound`.
3. **Kad se desi radnja:** na puštanje (click), kao u kitu.
   Igra van liste okida i radnju na dodir. To je razlika kita, ne pojedinog mockupa (stavka **K1**).
4. **Tap u listi** se poništi kad prst pređe 12 px igre (`drag_scroll.gd:7` `TAP_SLOP`).
5. **X sheeta / pop-upa:** `ui_back` na dodir, pa zvuk zatvaranja na puštanje (`ui_close`; u Seasons `field_close`).
   Tap na veo i povlačenje dolje: samo zvuk zatvaranja.
6. **Esc / Android back:** zatvara gornji sheet ili pop-up, samo zvuk zatvaranja, bez `ui_back`.
7. **Tabovi Shopa:**
   - živi, `ui_tab` na dodir, i na aktivnom tabu (`shop_tab_bar.gd:137`);
   - samo labela 0,97 dok je prst na njoj;
   - bijeli slotovi i jedan breskvin palac, klizi 0,2 s CUBIC OUT (`shop_tab_bar.gd:72`);
   - sadržaj kroz kit `MM.anim.tabSwitch`: staro alpha → 0, novo alpha 0 → 1 i x ±48 px igre, 0,2 s CUBIC OUT; uz RM bez pomaka;
   - potvrda kupovine se otkaže (`shop_screen.gd:346` `_cancel_confirm`);
   - **3 taba** (Seasons, Looks, Boosters), jer igra bez IAP-a nema Support (`ui_shop_v2.gd:145`). Tab drugog mockupa pokaže napomenu „The X tab is in its own mockup (mock-shop-x)."
   - Boosters predlaže 4. tab Support (njegovo pitanje 3). Ako ga vlasnik usvoji, dodaje se u sva tri Shop mockupa (odluka **O1**).
8. **Toast u Shopu** (`shop_screen.gd:984` `_Toast`):
   - tih, samo alpha 0,2 / 1,6 / 0,25 s linear, isto uz RM;
   - pilula s mint diskom i kvačicom (`PopupToast.draw_pill(…, "check")`);
   - **jedan u isto vrijeme:** nova poruka odmah zamijeni staru i kreće od alpha 0 (`show_text`, `shop_screen.gd:989`);
   - u mockupu: kit `MM.ui.toast(ph, text, {shop: true, at})` + disk.
   - Journal ima PopupToast (`ui_toast`, 0,18 / 1,6 / 0,16, najviše 2). To je ispravno, jer Journal nije Shop.
9. **Skrol liste:** kao `TouchScroller` — prag 12 px igre, os 1,2, inercija e^(−4,5t), bez gume i bez lijepljenja, bez zvuka.
   Seasons ima port. Za ostale je kratki korak `overscroll-behavior: none` (bez gume), a puni port treba ići u kit (**K2**).
10. **Veo sheeta** prati svoj sheet u igri:
    - Ormar i detalj cvijeta: `T_OPEN × 0,62` = 0,198 s (`wardrobe_sheet.gd:126`, `flower_detail_sheet.gd:150`), pa su Looks i Journal **isti kao igra**;
    - Basket i Upgrades: 0,22 s, pa je Boosters isti kao igra.
11. **Reduce motion:** sve ide kroz `MM.motion` (UiMotion): `dur` × 0,55, `peak` i `from_scale` = 1, BACK → CUBIC, bez drhtaja, `fx()` bez prstena i čestica.
    Zatvaranje sheeta ide kroz `dur` i kad igra to danas ne radi (Ormar, pz § 3 — stavka za igru).
12. **Kit 54677d6** u svim granama. Merge je čist na sve tri grane (`git merge-tree`), a zvuk mockupa se ne mijenja.

## Tabela po radnjama

Oznake: ✓ = isto kao igra/kit · ✗ = razlika · ~ = namjerno (drugi analog iz igre ili traži vlasnik, tokenima igre) · — = nema u mockupu · ✔ = popravljeno u krugu 5.

| # | Radnja | Igra (izvor) | Kit | Seasons | Looks | Boosters | Journal |
|---|---|---|---|---|---|---|---|
| 1 | Pritisak · lice dugmeta | 4 px igre odmah (`ui_coin_price.gd:120`) | `--m-press-px` 1,5 | ✓ | ✓ `.lk-btn`; ✗ × i ‹ › bez pritiska | ✓; ✗ red Free coins bez pritiska | ✓ |
| 2 | Pritisak · tab, segment, čip | 0,97 odmah (`shop_tab_bar.gd:146`) | `--m-press-scale-seg` | ✔ čip i tier (bili bez) | ✗ segment bez | ✓ tab | ✓ |
| 3 | Zvuk dugmeta van liste | na dodir (`hub_pressable.gd:92`) | pointerdown (`ui.tapSound`) | ✔ u pop-upu (bio na puštanje) | ✓ ×; ✗ segment na puštanje | ✗ sve na puštanje | ✓; ✗ „Got it" tih |
| 4 | Radnja dugmeta van liste | na dodir | click (**K1**) | kit | kit | kit | kit |
| 5 | Prag tapa u listi | 12 px igre | — | ✓ `12·GPX` | ✗ 10 CSS px (≈ 27 igre) | ✗ 8 CSS px (≈ 21 igre) | nativni skrol |
| 6 | Sheet / pop-up · ulaz | `sheet_slide.gd` 0,32 cubic-out + `ui_open` | `sheetIn` | ~ Home kartica → polje 0,56 + `field_open` | ✓ (veo 0,198 = Ormar) | ✓ (veo 0,22) | ✓ (veo 0,198 = detalj) |
| 7 | Sheet · izlaz | 0,28 CUBIC IN + `ui_close` | `sheetOut` kroz `dur` | ~ polje → kartica 0,44 + `field_close` | ✓; ✗ uz RM se ne skraćuje | ✓ | ✓ |
| 8 | Sheet · povlačenje dolje | > 160 px igre zatvara, inače 0,18 CUBIC OUT; uz RM odmah | nema (**K3**) | — (polje se ne vuče ni u igri) | — | ✓ | ✓; ✗ uz RM nazad ide 0,18 |
| 9 | X | `ui_back` na dodir + `ui_close` | isto | ✔ `ui_back` na dodir (bio na puštanje) + `field_close` | ✓ | ✗ tih | ✓ |
| 10 | Esc / Android back | zatvara, samo zvuk zatvaranja | nema (**K3**) | ✓ `field_close` | ✗ nema | ✗ nema | ✗ nema |
| 11 | Kupovina za coine | `ui_tap`, traka 3 s, pop 1,06; 2. tap tih → `coins_spend`; „−N" 0,6 CUBIC IN | isto | ✓ | ✓ | ✓ | — |
| 12 | „✓ Yours" | 0,6 s + prsten 0,42 CUBIC OUT; RM bez prstena | isto | ✓ | ✓ | ✓ | — |
| 13 | Nema coina | drhtaj 5 × 0,064; `ui_denied`; puls čipa; oblačić 0,15 BACK, 1,6 s | isto | ✓ (u pop-upu pulsira čip pop-upa) | ✓; ✗ u sheetu pulsira čip iza zastora | ✓ | — |
| 14 | Tab Shopa | živi, `ui_tab` i na aktivnom, palac 0,2 | `ui.tabs` + `tabSwitch` | ✔ (bio statičan) | ✗ statičan | ✓ (4 taba, **O1**) | ✓ (Album / Seasons / Blooms) |
| 15 | Segment u sheetu | `ui_tab` i na aktivnom | isto | — | ✗ tih na aktivnom | — | ✓ |
| 16 | Skrol liste | TouchScroller, bez gume | nema (**K2**) | ✓ port | ✗ nativni, guma | ✗ miš 1:1, bez praga i ose | ✗ nativni, guma |
| 17 | Toast | Shop `_Toast` (8. pravilo) / PopupToast | `ui.toast` | ✔ jedan u isto vrijeme (bili su se slagali) | ✗ tamna pilula bez ✓ | ✓ | ✓ PopupToast; ✗ ne slažu se (**O5**) |
| 18 | Tap na zaključano | Shop: tiho; „ne može": `ui_denied` | — | ✓ Locked / Coming soon tiho; ★3 fali → `ui_denied` | — (Album „Later" tiho) | ~ „Not available" `ui_denied` | ~ „???" mini sheet (J23) |
| 19 | Reduce motion | UiMotion | `MM.motion` | ✓ | ✗ zatvaranje sheeta | ✓ | ✗ povratak sheeta |
| 20 | Kit | — | 54677d6 | ✔ merge 24c496f | ✗ b58d5a1 | ✗ 0e91e5e | ✗ debafba |

Isto u svim mockupima, bez nalaza: zvuk se pušta samo kroz `Sfx.play` (nema `new Audio`), nema `volume_db` pomaka koji igra nema, CSS nema `transition`, `cubic-bezier` ni ms vrijednosti.
Jedini pomak jačine je −6 dB na Pip klipovima života u Seasons, a to je igra (`season_field.gd:61` `PIP_LIFE_DB`).

## Seasons: šta je popravljeno (ova grana)

| # | Razlika | Prije | Sada | Izvor |
|---|---|---|---|---|
| S1 | Tabovi Shopa | statični `div`-ovi | živi tabovi po 7. pravilu; Looks i Boosters pokažu napomenu; ambijent `?amb=1` stane kad lista nije vidljiva | `shop_tab_bar.gd`, `shop_screen.gd:340` |
| S2 | Zvuk u pop-upu | X, dugme, čip i tier svirali na puštanje | zvuk na dodir (`soundOnPress`), radnja na puštanje (`takePre` sprječava dupli zvuk); dugme kupovine po stanju kao `_tap_sound` | `hub_pressable.gd:92`, kit `ui.tapSound` |
| S3 | Pritisak čipa i tiera | bez pritiska | skala 0,97 odmah | `item_card.gd:31` |
| S4 | Toast | dva toasta su se mogla preklopiti | jedan: nova poruka ukloni staru | `shop_screen.gd:989` |
| S5 | Kit | b58d5a1 | 54677d6 (merge 24c496f): `look_try` je alias `wear`, lista novih zvukova zatvorena | kit |

Provjera (Edge preko leasea, `?mute=1` + `--mute-audio`, bez prozora):
- `live_k5.py` 29/29:
  - 3 taba;
  - `ui_tab` stiže prije puštanja; labela 0,97; palac `--pos` 0 → 1 → 0;
  - stranica Looks se vidi, a lista je skrivena; sadržaj uđe sa strane (najviše 10–17 px od 18);
  - tap na aktivni tab: `ui_tab`, bez promjene;
  - promjena taba otkaže potvrdu kupovine;
  - dva toasta zaredom daju jedan;
  - čip i tier: 0,97 i zvuk na dodir, izbor na puštanje, bez duplog zvuka;
  - X: `ui_back` na dodir, a pop-up je još otvoren; na puštanje `field_close`;
  - RM: palac klizi, sadržaj bez pomaka (0,00 px), `ui_tab`.
- `live2.py` 40/40 (skrol, kupovina, pop-up, Pip, Esc — faza 2 bez regresije).
  U prvom prolazu je pala jedna provjera tajminga: isječak pop-upa se čita dva kadra poslije otvaranja, a CPU je bio pun.
  Sve ostale provjere pop-upa su tada prošle, a drugi prolaz je bio 40/40.
- `smoke2.py`: svih 13 zamrznutih stanja ok.

Usput nađen i popravljen bug: stranica taba je ostajala nevidljiva, jer `visibility: ""` vrati CSS `hidden`. Sada je `inherit`, pa prati Shop. Isti bug je bio u prvom prijedlogu za Looks; ispod je ispravljen.

## Looks — izmjene (`claude/mock-shop-looks-5266e5`, tip 3a47155)

Redovi su iz tipa grane. Neke izmjene dodaju redove, pa ih primjenjuj **odozdo nagore** ili traži po tekstu „staro".
Fajlovi su u `design/ui-redesign/shop-looks/`.

**L1 · Živi tabovi Shopa** (7. pravilo).
- `looks.js` redovi 402–410, staro:
  ```js
    function awning(page) {
      const a = el("div", "lk-awning", page);
      const row = el("div", "lk-tabs", a);
      [["Seasons", false], ["Looks", true], ["Boosters", false]].forEach(([t, on]) => {
        const b = el("button", "lk-tab" + (on ? " is-on" : ""), row, t);
        if (on && ITEMS.some(isNew)) el("span", "lk-dot", b);
      });
      return a;
    }
  ```
  novo:
  ```js
    /* ---------- Tabovi Shopa (shop_tab_bar.gd, shop_screen.gd:339) ----------
       Bijeli slotovi i jedan breskvin palac koji klizi T_TAB 0,2 s CUBIC OUT. Tap: ui_tab na dodir, i na aktivnom
       tabu (ShopTabButton.tap_sfx, hub_pressable.gd:119); labela se skupi na 0,97 dok je prst na njoj
       (shop_tab_bar.gd:146). Sadržaj: kit MM.anim.tabSwitch (staro alpha → 0, novo alpha 0 → 1 i x ±48 px igre,
       CUBIC OUT 0,2 s; RM bez pomaka). Potvrda kupovine se gasi (_cancel_confirm, shop_screen.gd:346). Tri taba:
       dok je IAP ugašen, igra nema Support (ui_shop_v2.gd:145). Seasons i Boosters su svoji mockupi: napomena. */
    const TABS = [["seasons", "Seasons"], ["looks", "Looks"], ["boosters", "Boosters"]];
    const TB = { id: "looks", pages: {}, bar: null, row: null, tw: null, pos: 1 };
    const tabIdx = (id) => TABS.findIndex((x) => x[0] === id);
    function setThumb(v) { TB.pos = v; TB.bar.style.setProperty("--pos", v.toFixed(4)); }
    function awning(page) {
      const a = el("div", "lk-awning", page);
      const bar = (TB.bar = el("div", "lk-tabbar", a));
      const slots = el("div", "lk-tabs", bar);
      TABS.forEach(() => el("span", "lk-tab", slots));
      el("i", "lk-thumb", bar);
      TB.row = el("div", "lk-tabs lk-tabrow", bar);
      TABS.forEach(([id, label]) => {
        const b = el("button", "lk-tablbl" + (id === TB.id ? " is-on" : ""), TB.row, label);
        b.dataset.tab = id;
        if (id === "looks" && ITEMS.some(isNew)) el("span", "lk-dot", b);
        // ui_tab na pritisak (dugme van skrol liste), radnja na puštanje — kao × sheeta (onTap down)
        onTap(b, (e, at) => tabTap(id, at, true), { down: (t) => sfx("ui_tab", t) });
      });
      setThumb(tabIdx(TB.id));
      return a;
    }
    function buildTabPages(page) {
      TB.pages.looks = SCROLLER;
      ["seasons", "boosters"].forEach((id) => {
        const p = el("div", "lk-tabpage", page);
        el("div", "lk-tabnote", p, `<span class="i">i</span><span>The ${TABS[tabIdx(id)][1]} tab is in its own mockup (mock-shop-${id}).</span>`);
        TB.pages[id] = p;
      });
    }
    // „inherit": stranica prati Shop; CSS je inače drži skrivenom ("" bi vratio CSS hidden)
    const showPage = (p, on) => (p.style.visibility = on ? "inherit" : "hidden");
    /** Tap na tab. `pre` = ui_tab je već svirao na pritisak (živi dodir); scenarij (video) zove bez toga. */
    function tabTap(id, at = MM.now(), pre = false) {
      if (!pre) sfx("ui_tab", at);
      if (id === TB.id) return;
      const old = TB.id, dir = tabIdx(id) > tabIdx(old) ? 1 : -1;
      TB.id = id;
      TB.row.querySelectorAll("button").forEach((b) => b.classList.toggle("is-on", b.dataset.tab === id));
      if (TB.tw) TB.tw.kill();
      TB.tw = tw(at).prop(null, setThumb, TB.pos, tabIdx(id), T.tab.sec, T.tab.trans, T.tab.ease);
      const pIn = TB.pages[id], pOut = TB.pages[old];
      Object.keys(TB.pages).forEach((k) => { if (k !== id && k !== old) showPage(TB.pages[k], false); });
      showPage(pIn, true);
      MM.anim.tabSwitch(pOut, pIn, dir, { at });
      LK.at(at + T.tab.sec, () => { if (TB.id !== old) showPage(pOut, false); });
      if (MENU) { MENU.remove(); MENU = null; }        // filter meni pripada listi Looks
      if (P.confirm) { P.confirm = null; refresh(); }   // _cancel_confirm (shop_screen.gd:346)
    }
    LK.tabTap = tabTap;
  ```
- `looks.js:491`, staro: `    SCROLLER = sc;` → novo (2 reda):
  ```js
      SCROLLER = sc;
      buildTabPages(page);
  ```
- `looks.css` redovi 78–86, staro:
  ```css
  .lk-tabs {
    display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; padding: 4px;
    border-radius: 18px; background: var(--cream); border: var(--bw) solid var(--ink); box-shadow: var(--sh-card);
  }
  .lk-tab {
    position: relative; height: 44px; border-radius: 13px;
    font: 800 16px/1 var(--font) !important; color: var(--ink-sub) !important;
  }
  .lk-tab.is-on { background: var(--peach) !important; color: var(--ink) !important; font-weight: 900 !important; box-shadow: inset 0 2px 0 rgba(255, 255, 255, 0.5), 0 3px 0 var(--peach-edge); }
  ```
  novo:
  ```css
  /* kao shop_tab_bar.gd: bijeli slotovi, jedan breskvin palac klizi ispod labela (--pos 0..2), labele navrhu */
  .lk-tabbar { position: relative; height: 44px; }
  .lk-tabs { position: absolute; inset: 0; display: flex; gap: 6px; }
  .lk-tab {
    flex: 1 1 0; height: 44px; border-radius: var(--r-pill);
    background: var(--white); border: var(--bw) solid var(--ink); box-shadow: var(--sh-btn), var(--sh-hi);
  }
  .lk-thumb {
    position: absolute; left: 0; top: 0; width: calc((100% - 12px) / 3); height: 44px; pointer-events: none;
    border-radius: var(--r-pill); background: var(--peach); border: var(--bw) solid var(--ink);
    box-shadow: var(--sh-btn), var(--sh-hi);
    translate: calc(var(--pos, 0) * (100% + 6px)) 0;
  }
  .lk-tabrow { z-index: 1; }
  .lk-tablbl { position: relative; flex: 1 1 0; height: 44px; font: 900 16px/1 var(--font) !important; color: var(--ink) !important; }
  .lk-tablbl.is-press { scale: var(--m-press-scale-seg); }   /* shop_tab_bar.gd:146 — samo labela, odmah */
  /* tab koji je svoj mockup: samo napomena (kao tab Seasons u Boosters); 70 px = tenda (10 + 44 + 16);
     z 7 > traka sekcija (.lk-rail z 6) */
  .lk-tabpage { position: absolute; left: 0; right: 0; top: 70px; bottom: 0; z-index: 7; visibility: hidden; opacity: 0; padding: 24px 14px 0; background: var(--paper); }
  .lk-tabnote {
    display: flex; gap: 8px; align-items: flex-start; background: var(--cream); border: var(--bw-thin) solid var(--ink);
    border-radius: 10.5px; padding: 8px 10px; font: 800 13.5px/1.25 var(--font); color: var(--ink);
  }
  .lk-tabnote .i { width: 21px; height: 21px; border-radius: 50%; background: var(--ink); color: var(--cream); display: grid; place-items: center; font-weight: 900; font-size: 14px; flex: none; }
  ```
- `looks.css:122`, staro: `.lk-tab::before, .lk-filter::before, .lk-seg-b::before { content: ""; position: absolute; inset: -2px 0; }`
  novo: `.lk-tablbl::before, .lk-filter::before, .lk-seg-b::before { content: ""; position: absolute; inset: -2px 0; }`
- Posljedica: tenda je 13 px niža (83 → 70 px), pa se svi PNG-ovi liste pomjere. Treba ponovo renderovati PNG-ove i video.
- Kod je provjeren samo čitanjem. Looks sesija ga mora živo testirati (3 taba, `ui_tab` prije puštanja, palac, napomena vidljiva, RM bez pomaka).

**L2 · Toast kao u igri** (8. pravilo).
- `looks.js` redovi 286–302 (red 303 `LK.toast = toast;` ostaje), staro:
  ```js
    /** Toast Shopa (shop_screen.gd:984 _Toast): samo alpha — ulaz 0,2 s, drži T_TOAST 1,6 s, izlaz 0,25 s; tih
     *  (zvuk nosi wear). Igra ovdje ne zove UiMotion → isto i u RM. Jedan toast u isto vrijeme. */
    function toast(text, at) {
      if (LK._toast) LK._toast.remove();
      const t = el("div", "lk-toast", LK.ph.layer, text);
      if (S.open && S.stage) {
        // sheet otvoren: toast pri dnu bine (ne preko dugmeta i opisa)
        const r = S.stage.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect(), sc = pr.width / LK.ph.phone.offsetWidth;
        t.style.bottom = ((pr.bottom - r.bottom) / sc + 16).toFixed(1) + "px";
      }
      LK._toast = t;
      const set = (v) => (t.style.opacity = v.toFixed(3));
      set(0);
      const Q = T.shopToast;
      tw(at).prop(null, set, 0, 1, Q.in).interval(Q.hold).prop(null, set, 1, 0, Q.out)
        .callback(() => { t.remove(); if (LK._toast === t) LK._toast = null; });
    }
  ```
  novo:
  ```js
    /** Toast Shopa (shop_screen.gd:984 _Toast → PopupToast pilula s mint ✓): kit ui.toast({shop: true}) — tih
     *  (zvuk nosi wear), samo alpha 0,2 / 1,6 / 0,25 s, isto i u RM. Igra ima jedan čvor: nova poruka odmah
     *  zamijeni staru i kreće od alpha 0 (show_text, shop_screen.gd:989). */
    function toast(text, at) {
      if (LK._toast) LK._toast.remove();
      const t = (LK._toast = MM.ui.toast(LK.ph, text, { shop: true, at }));
      const d = el("span", "lk-tdisc");
      d.appendChild(icon("ui/chrome/check_ink", "lk-tdisc-ic"));
      t.prepend(d);   // metvica s kvačicom (PopupToast „check")
      if (S.open && S.stage) {
        // sheet otvoren: toast pri dnu bine (ne preko dugmeta i opisa); kit ga stavlja iznad donje navigacije
        const r = S.stage.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect(), sc = pr.width / LK.ph.phone.offsetWidth;
        t.style.bottom = ((pr.bottom - r.bottom) / sc + 16).toFixed(1) + "px";
      }
    }
  ```
- `looks.css` redovi 306–311, staro:
  ```css
  .lk-toast {
    position: absolute; z-index: 80; left: 50%; bottom: 92px; translate: -50% 0; pointer-events: none;
    padding: 12px 18px; border-radius: 16px; white-space: nowrap;
    background: var(--ink); color: var(--cream); font: 800 15px/1 var(--font);
    box-shadow: 0 4px 0 rgba(26, 26, 20, 0.3);
  }
  ```
  novo:
  ```css
  /* Shop toast (shop_screen.gd _Toast → PopupToast „check"): kit .mm-toast.is-shop + metvica s kvačicom */
  .lk-tdisc { flex: none; width: 28px; height: 28px; margin-left: -10px; border-radius: 50%; background: var(--mint); border: 1.5px solid var(--ink); display: grid; place-items: center; }
  .mm-toast .lk-tdisc-ic { width: 15px; height: 15px; }
  ```
- Napomena: z-index toasta pada s 80 na kitovih 70 (sheet je 41, pa je toast i dalje iznad). Kit nema opciju za poziciju, pa Looks prepiše `bottom` (stavka **K4**).

**L3 · Puls coin čipa kad je sheet otvoren.**
- `looks.js:195`, staro: `      LK.ph.coinChip && LK.ph.coinChip.pulse({ at });   // meta_hub pulse_coin_chip (shop_screen.gd:579)`
  novo: `      pulseCoins(at);                             // meta_hub pulse_coin_chip (shop_screen.gd:579); u pop-upu čip sheeta`
- `looks.js:304`, staro: `  LK.needBubble = needBubble;` → novo:
  ```js
    LK.needBubble = needBubble;
    /** Coin čip pulsira kad fali coina (meta_hub_controller.gd:870, T.chipPulse): 1 → 1,06 BACK OUT 0,12, → 1 0,18;
     *  prsten 6 px igre #FFD56B 0,3 s. U pop-upu pulsira čip sheeta (zaglavlje je iza zastora) — kao Seasons pulseCoins. */
    function pulseCoins(at) {
      if (!(S.open && S.coinChip)) { if (LK.ph.coinChip) LK.ph.coinChip.pulse({ at }); return; }
      const Q = T.chipPulse, c = S.coinChip, pk = M.peak(Q.peak);
      tw(at).prop(c, "scale", 1, pk, Q.up, M.trans("BACK"), "OUT").prop(c, "scale", pk, 1, Q.down);
      const ring = el("i", "mm-chip-ring", c);
      tw(at).prop(ring, "opacity", 1, 0, Q.ring).callback(() => { if (!MM.frozen) ring.remove(); });
    }
  ```
- `looks.css:338`, staro: `  height: 38px; padding: 0 12px 0 5px; border-radius: 12px; display: flex; align-items: center; gap: 5px;`
  novo: `  position: relative; height: 38px; padding: 0 12px 0 5px; border-radius: 12px; display: flex; align-items: center; gap: 5px;`

**L4 · Prag tapa 12 px igre** (4. pravilo).
- `looks.js:110`, staro: `    node.addEventListener("pointermove", (e) => { if (pid === e.pointerId && Math.hypot(e.clientX - sx, e.clientY - sy) > 10) { moved = true; node.classList.remove("is-press"); } });`
  novo: `    node.addEventListener("pointermove", (e) => { if (pid === e.pointerId && Math.hypot(e.clientX - sx, e.clientY - sy) > 12 * GPX) { moved = true; node.classList.remove("is-press"); } });`
- `looks.js:105`, staro: ``  /** Tap na puštanje; pomak > 10 px = skrol (pravilo dugmeta u skrol listi). Zvuk svira radnja (u `fn`);``
  novo: ``  /** Tap na puštanje; pomak > TAP_SLOP 12 px igre = skrol (drag_scroll.gd:7). Zvuk svira radnja (u `fn`);``

**L5 · Pritisak segmenta** (1. pravilo). `looks.css:397` ostaje, a ispod njega dodaj novi red:
`.lk-seg-b.is-press { scale: var(--m-press-scale-seg); }   /* shop_tab_bar.gd:146 */`

**L6 · Pritisak × i ‹ ›** (1. pravilo).
- `looks.css:265`, staro: `.lk-btn.is-press { translate: 0 var(--m-press-px); box-shadow: var(--sh-btn-press); }`
  novo: `.lk-btn.is-press, .lk-close.is-press, .lk-arrow.is-press { translate: 0 var(--m-press-px); box-shadow: var(--sh-btn-press); }`

**L7 · Zatvaranje sheeta uz RM** (11. pravilo).
- `looks.js:673`, staro: `      .prop(null, setVeil, 1, 0, T.sheet.out)` → novo: `      .prop(null, setVeil, 1, 0, M.dur(T.sheet.out))`
- `looks.js:674`, staro: `      .prop(null, setSheetY, 0, h, T.sheet.out, "CUBIC", "IN");` → novo: `      .prop(null, setSheetY, 0, h, M.dur(T.sheet.out), "CUBIC", "IN");`
- `looks.js:675`, staro: `    LK.at(at + T.sheet.out, () => { if (S.open) return; S.sh.style.display = "none"; S.veil.style.display = "none"; teardownStage(); });`
  novo: `    LK.at(at + M.dur(T.sheet.out), () => { if (S.open) return; S.sh.style.display = "none"; S.veil.style.display = "none"; teardownStage(); });`
- `looks.js:664`, staro: ``   *  linear 0,28 s. Igra tu ne zove UiMotion → isto i u RM. `how` = "x" → prije toga ui_back (dugme ×). */``
  novo: ``   *  linear 0,28 s; RM: UiMotion.dur (kit sheetOut; Ormar bez dur je stavka za igru, pz.md § 3). `how` = "x" → prije toga ui_back (dugme ×). */``

**L8 · `ui_tab` i na aktivnom segmentu.** Zamijeni redoslijed dva reda:
- `looks.js:739`, staro: `          if (S.mode === k) return;` → novo: `          sfx("ui_tab", at2);`
- `looks.js:740`, staro: `          sfx("ui_tab", at2);` → novo: `          if (S.mode === k) return;`

**L9 · Lista bez gume** (9. pravilo, kratki korak do **K2**).
- `looks.css:94`, staro: `  overflow-y: auto; overflow-x: hidden; scrollbar-width: none;`
  novo: `  overflow-y: auto; overflow-x: hidden; scrollbar-width: none; overscroll-behavior: none;   /* TouchScroller: bez gume */`

**L10 · Kit 54677d6:** `git merge claude/ui-kit-f5144a` (bez konflikta). Zastarjeli komentari „kit v1.1" su u `looks.js:15` i `index.html:19`: treba „kit v1.2 (54677d6)".

Nije izmjena: agent je predložio veo 0,22 umjesto `T.sheet.in * 0.62` (`looks.js:654`).
To se **ne mijenja**, jer je baš tako u igri za Ormar: `wardrobe_sheet.gd:126` `UiWardrobe.T_OPEN * 0.62` = 0,198 s.

Ako se usvoje L7 i L8: u `docs/04-experience/ui-redesign/shop-looks.md` ažurirati redove #3, #15 i #16 tabele pokreta.

Za odluku (Looks):
- **O6** ‹ › na skinu sviraju `ui_swipe` i `wear` u istom trenutku (`looks.js:617` + `:885`).
  - U Ormaru zvuk izbora nosi samo `wear` (`wardrobe_pressable.gd:14`).
  - Prijedlog: `looks.js:617` staro `    sfx("ui_swipe", at);` → novo `    if (slotDef(itemById(S.id).slot).preview !== "companion") sfx("ui_swipe", at);   // skin: zvuk nosi proba (wear)`.
  - Igra strelice nema, pa odlučuje vlasnik.
- **O7** Kartica Ormara se pritisne kroz 0,08 s linear (`wardrobe_pressable.gd:92`), a Looks je pritisne odmah (`looks.css:195–196`). Kit nema token (**K5**).

## Boosters — izmjene (`claude/mock-shop-boosters-cf6204`, tip f21ca50)

Fajl `design/ui-redesign/shop-boosters/js/shop.js` ima LF krajeve. Primjenjuj **odozdo nagore** ili traži po tekstu.

**BO1 · Zvuk van liste na dodir, radnja na puštanje** (2. i 3. pravilo).

Ovo je jedna velika izmjena (B2a–B2e). U nju ulaze i X (`ui_back`) i prag 12 px igre.
- Van liste (tabovi, X, dugmad u sheetu): zvuk na pointerdown, radnja na puštanje.
- U listi (`.page`): zvuk i radnja na puštanje, a dodir ide do skrola.
- `buySnd` vraća zvuk po stanju, kao `shop_buy_button.gd:176–182` `_tap_sound`.

*B2a* · `shop.js` redovi 158–171, staro:
```js
  // =========================================================== press handling (fires on release)
  function onTap(el, fn, pressEl) {
    el._tap = fn;
    el._press = pressEl || el;
    let sx = 0, sy = 0, down = false;
    el.addEventListener("pointerdown", (e) => { down = true; sx = e.clientX; sy = e.clientY; (el._press).classList.add("pressed"); e.stopPropagation(); });
    el.addEventListener("pointermove", (e) => { if (down && Math.hypot(e.clientX - sx, e.clientY - sy) > 8) { down = false; el._press.classList.remove("pressed"); } });
    el.addEventListener("pointerleave", () => { down = false; el._press.classList.remove("pressed"); });
    el.addEventListener("pointerup", (e) => {
      el._press.classList.remove("pressed");
      if (!down) return; down = false; e.stopPropagation();
      live(); fn();
    });
  }
```
novo:
```js
  // =========================================================== press handling: action on release; outside a list the tap sound plays on press (kit ui.tapSound)
  /** snd = tap sound id, or a function that returns it by state (tap_sfx / _tap_sound()); "" = silent, the action plays its own.
   *  Outside a list (.page): sound on pointerdown, action on release (kit components.js:45-50).
   *  In a list: sound and action on release; the touch goes on to the list's drag-scroll (hub_pressable.gd:79-101). */
  function onTap(el, fn, pressEl, snd) {
    el._tap = fn;
    el._press = pressEl || el;
    el._snd = () => (typeof snd === "function" ? snd() : snd || "");
    let sx = 0, sy = 0, down = false, pre = false;
    el.addEventListener("pointerdown", (e) => {
      if (e._mmTap || e.button !== 0) { down = false; return; }   // the deepest onTap takes the tap (button before its card)
      e._mmTap = true; down = true; sx = e.clientX; sy = e.clientY; (el._press).classList.add("pressed");
      pre = !el.closest(".page");
      if (pre) { e.stopPropagation(); const id = el._snd(); if (id) sfx(id); }
    });
    el.addEventListener("pointermove", (e) => { if (down && !pre && Math.hypot(e.clientX - sx, e.clientY - sy) > 12 * gp.getBoundingClientRect().width / 1080) { down = false; el._press.classList.remove("pressed"); } });   // DragScroll.TAP_SLOP 12 game px, only in a list (drag_scroll.gd:7)
    el.addEventListener("pointerleave", () => { down = false; el._press.classList.remove("pressed"); });
    el.addEventListener("pointerup", () => {          // no stopPropagation: the list's drag-scroll must see the release (B4)
      el._press.classList.remove("pressed");
      if (!down) return; down = false;
      live();
      if (!pre) { const id = el._snd(); if (id) sfx(id); }
      fn();
    });
  }
```

*B2b* · skriptovani tap (videi i PNG stanja):
- `shop.js:194`, staro: `    el._press.classList.add("pressed");` → novo (3 reda):
  ```js
      el._press.classList.add("pressed");
      const pre = !el.closest(".page"), snd = () => { const id = el._snd(); if (id) sfx(id); };
      if (pre) snd();                                  // like a real press: outside a list the sound comes on press
  ```
- `shop.js:195`, staro: `    after(0.12, () => { el._press.classList.remove("pressed"); el._tap(); });`
  novo: `    after(0.12, () => { el._press.classList.remove("pressed"); if (!pre) snd(); el._tap(); });`
- Posljedica: u videu zvuk tapa van liste dolazi 0,12 s ranije, na pritisku. Videe treba ponovo renderovati.

*B2c* · `shop.js:245` (pomoćnik iznad `setBuy`), staro: `  /** cfg: {state, coins, flowers:[{type,n,miss}], label, money} */` → novo (4 reda):
```js
  /** Tap sound of a buy button by state (shop_buy_button.gd:176-182 _tap_sound): buy → ui_tap; confirm and owned
   *  are silent (the purchase plays its own); short and "na" play ui_denied in the action (_emit_clicked :166-171). */
  const buySnd = (btn) => () => (btn._state === "coins.buy" || btn._state === "money.buy" ? "ui_tap" : "");
  /** cfg: {state, coins, flowers:[{type,n,miss}], label, money} */
```

*B2d* · pozivi `onTap` (zvuk izlazi iz `fn` i ide u parametar):

| Red | Gdje | Staro | Novo |
|---|---|---|---|
| 214 | tab, van liste | `      onTap(b, () => { sfx("ui_tab"); selectTab(id); });   // ShopTab.tap_sfx = "ui_tab" (shop_tab_bar.gd:137)` | `      onTap(b, () => selectTab(id), null, "ui_tab");   // ShopTab.tap_sfx = "ui_tab" (shop_tab_bar.gd:137)` |
| 493 | kupovina na kartici, lista | `    onTap(btn, () => buyFn(btn), btn);` | `    onTap(btn, () => buyFn(btn), btn, buySnd(btn));` |
| 494 | kartica s pregledom, lista | `    if (b.preview) onTap(card, () => { sfx("ui_tap"); openSheet(b.id); }, card);   // HubPressable tap_sfx` | `    if (b.preview) onTap(card, () => openSheet(b.id), card, "ui_tap");   // HubPressable tap_sfx` |
| 526 | Loot Burst, lista | `    onTap(btn, () => buyLoot(btn), btn);` | `    onTap(btn, () => buyLoot(btn), btn, buySnd(btn));` |
| 609 | `.lvl` u sheetu | `        onTap(e, () => { sfx("ui_tap"); S.amSel = l; restartPreview(s, l); refreshSheet(); });` | `        onTap(e, () => { S.amSel = l; restartPreview(s, l); refreshSheet(); }, null, "ui_tap");` |
| 616 | kupovina u sheetu | `    onTap(s.btn, () => (id === "merge_hint" ? buyHint(s.btn) : buyAuto(s.btn)), s.btn);` | `    onTap(s.btn, () => (id === "merge_hint" ? buyHint(s.btn) : buyAuto(s.btn)), s.btn, buySnd(s.btn));` |
| 618 | X sheeta | `    onTap(close, () => closeSheet());       // close: tap_sfx "" — the sheet plays ui_close` | `    onTap(close, () => closeSheet(), null, "ui_back");       // X: ui_back on press (wardrobe_sheet.gd:932, kit ui.sheet); closeSheet plays ui_close on release` |
| 746 | Free coins, lista | `      onTap(fc, () => freeCoinsTap());          // the row is a HubPressable: ui_tap when it acts` | `      onTap(fc, () => freeCoinsTap(), null, () => (S.fc.state === "ready" \|\| S.fc.state === "none" ? "ui_tap" : ""));   // ShopFreeCoinsRow (HubPressable): ui_tap, silent while not tappable` |
| 758 | Remove Ads, lista | `    onTap(sup.raBtn, () => moneyTap("remove_ads", sup.raBtn), sup.raBtn);` | `    onTap(sup.raBtn, () => moneyTap("remove_ads", sup.raBtn), sup.raBtn, buySnd(sup.raBtn));` |
| 782 | Starter Pack, lista | `    onTap(sup.spBtn, () => moneyTap("starter_pack", sup.spBtn), sup.spBtn);` | `    onTap(sup.spBtn, () => moneyTap("starter_pack", sup.spBtn), sup.spBtn, buySnd(sup.spBtn));` |
| 785 | Restore, lista | `    onTap(sup.restore, () => restoreTap());` | `    onTap(sup.restore, () => restoreTap(), null, () => (S.iap && !S.restoring && !S.busy ? "ui_tap" : ""));   // _RestoreLink: disabled while busy (shop_screen.gd:906-909)` |

U redu 746 `\|\|` je `||` (escape za tabelu).
Red 619 (`onTap(back, () => closeSheet());`, veo) se ne mijenja: veo nema zvuk tapa, a `closeSheet` pušta `ui_close`.

*B2e* · obriši ugrađeni `ui_tap`, inače svira dvaput. Svaki od ova četiri reda je tačno `sfx("ui_tap");`:
- 391 (6 razmaka, `coinFlow`, ispod `if (S.confirm !== id) {`);
- 826 (4 razmaka, `freeCoinsTap`);
- 857 (4 razmaka, `moneyTap`);
- 870 (4 razmaka, `restoreTap`).

`ui_denied` na redovima 381 i 855 ostaje u radnji, kao `_emit_clicked`.

**BO2 · Skrol: prag 12 px i os 1,2** (9. pravilo). Traži BO1, jer se oslanja na to da `pointerdown` u listi i `pointerup` više nisu zaustavljeni.
- `shop.js:173`, staro: `    let y0 = 0, s0 = 0, drag = false;` → novo: `    let y0 = 0, x0 = 0, s0 = 0, drag = false, on = false;`
- `shop.js:174`, staro: `    page.addEventListener("pointerdown", (e) => { drag = true; y0 = e.clientY; s0 = page.scrollTop; });`
  novo: `    page.addEventListener("pointerdown", (e) => { drag = true; on = false; x0 = e.clientX; y0 = e.clientY; s0 = page.scrollTop; });`
- `shop.js:175`, staro: `    addEventListener("pointermove", (e) => { if (drag) page.scrollTop = s0 - (e.clientY - y0) / (gp.getBoundingClientRect().width / 1080); });`
  novo: `    addEventListener("pointermove", (e) => { if (!drag) return; const k = gp.getBoundingClientRect().width / 1080, dx = (e.clientX - x0) / k, dy = (e.clientY - y0) / k; if (!on) { if (Math.abs(dy) <= 12) { if (Math.abs(dx) > 24) drag = false; return; } if (Math.abs(dy) < Math.abs(dx) * 1.2) { drag = false; return; } on = true; } page.scrollTop = s0 - dy; });   // TouchScroller: 12 game px threshold, axis 1.2 (touch_scroller.gd:105-122)`
- Inercija ostaje za kit (**K2**).

**BO3 · Pritisak reda Free coins.** `css/shop.css:130` (`.fc.done { background: #EDE6DA; box-shadow: none; cursor: default; }`) ostaje. Iznad njega umetni:
`.fc.pressed:not(.done) { translate: 0 4px; box-shadow: 0 2px 0 var(--shadow-card); } /* ShopFreeCoinsRow: face 4 px, shadow 6 → 2 (b24 shop_free_coins_row.gd:134-139) */`

**BO4 · Kit 54677d6:** `git merge claude/ui-kit-f5144a`.
- Merge je čist. Dira `kit/`, `game/data/audio/sounds.json`, `bloom_step.wav` (+ `.import`) i dokumentaciju.
- Zvuk Boostersa se ne mijenja: zajedničkih 60 id-eva je bajt-identično.

**BO5 · Dokumentacija** (prati BO1 i BO2).
- `docs/04-experience/ui-redesign/shop-boosters.md:150`
  - staro: ``| Sheet zatvaranje (×, zastor, povlačenje) | `ui_close`; tap na × je tih | `mm:1590`, × `tap_sfx = ""` | usklađeno |``
  - novo: ``| Sheet zatvaranje (×, zastor, povlačenje) | × `ui_back`, pa `ui_close`; zastor i povlačenje samo `ui_close` | `mm:1590`, × `wardrobe_sheet.gd:932` (kit `ui.sheet`) | usklađeno |``
- `docs/04-experience/ui-redesign/shop-boosters.md:81`
  - staro: ``| Pritisak dugmeta | lice 4 px dolje, odmah; donji rub sjene ostaje (`sbb:185`) | isto (sjena 10 → 6); okida na puštanje | usklađeno | isto (igra isto) |``
  - novo: ``| Pritisak dugmeta | lice 4 px dolje, odmah; donji rub sjene ostaje (`sbb:185`) | isto (sjena 10 → 6); radnja na puštanje; van liste (tabovi, sheet) zvuk na pritisak (kit `ui.tapSound`), u listi i zvuk na puštanje; prag 12 px igre | usklađeno | isto (igra isto) |``
- `design/ui-redesign/shop-boosters/spec.md:60`
  - staro: `Dugme i kartica okidaju na puštanje prsta. Pomak > 8 px poništava tap (lista se skrola).`
  - novo: `Dugme i kartica okidaju na puštanje prsta. Van liste (tabovi, sheet) zvuk tapa ide na pritisak, kao kit ui.tapSound. U listi pomak > 12 px igre poništava tap, a povlačenje preko dugmeta skrola listu (prag 12 px, os 1,2).`

Za odluku (Boosters):
- **O1** Support tab (4 taba) i kad IAP ne radi: Boosters pitanje 3 (`shop-boosters.md:38, 45`). Ako „da":
  - Seasons: u `TABS` dodaj `["support", "Support"]` (širina palca već računa broj tabova);
  - Looks: isto u `TABS`, a u `.lk-thumb` piše `calc((100% - 18px) / 4)`.
- **O3** Zvuk Arena pregleda u sheetu (Boosters pitanje 6): `novi-zvukovi` pravilo 4 kaže da su demo petlje tihe.
- Pritisak za `.lvl` i karticu s pregledom: igra te elemente nema; prijedlog je lice 4 px kao HubPressable.
- Esc / back za sheet: kao Journal J3, samo `closeSheet()` (`ui_close`). Bolje je da to dođe iz kita (**K3**).

## Journal — izmjene (`claude/mock-journal-b1da3d`, tip a21a024)

Fajlovi su u `design/ui-redesign/journal/`.

**J1 · „Got it" svira `ui_tap`** (2. pravilo).
- `journal.js:1161`, staro: `    const b = el("button", "jr-btn peach wide", c, "Got it");`
  novo: `    const b = tapSound(el("button", "jr-btn peach wide", c, "Got it")); // ui_tap na pritisak (hub_pressable.gd:11); zatvaranje doda ui_close`

**J2 · Povratak sheeta poslije kratkog povlačenja uz RM je odmah** (`flower_detail_sheet.gd:441–443`; spec § 10).
- `journal.js:1078`, staro: ``      JR.tween({ dur: T.sheet.snap, ease: G.cubicOut, update: (e) => (D.card.style.transform = `translateY(${lerp(y, 0, e).toFixed(1)}px)`), done: () => (D.card.style.transform = "") });``
  novo (2 reda):
  ```js
        if (RM()) { D.card.style.transform = ""; return; } // RM: nazad odmah (flower_detail_sheet.gd:441–443)
        JR.tween({ dur: T.sheet.snap, ease: G.cubicOut, update: (e) => (D.card.style.transform = `translateY(${lerp(y, 0, e).toFixed(1)}px)`), done: () => (D.card.style.transform = "") });
  ```

**J3 · Esc / Android back zatvara gornji sheet** (6. pravilo; `flower_detail_sheet.gd:201–210`, spec l. 175).
- `journal.js:1397`, staro: `  MM.onFrame((now) => { stepScenario(now); stepTweens(now); stepLoops(now); });`
  novo (3 reda):
  ```js
    MM.onFrame((now) => { stepScenario(now); stepTweens(now); stepLoops(now); });
    // Android back / Esc zatvara gornji sheet, samo ui_close (flower_detail_sheet.gd:201–210)
    document.addEventListener("keydown", (e) => { if (e.key !== "Escape") return; if (JR.mystery) JR.mystery.close(); else if (JR.detail) JR.closeDetail(); });
  ```

**J4 · Skrol bez gume** (9. pravilo).
Agent je predložio `contain` (kao kit `.mm-scroll`). Ja predlažem `none`, isto kao Looks L9, jer TouchScroller nema gumu (`contain` je ostavlja). Kit je stavka **K2**.
- `journal.css:179`, staro: `  position: absolute; inset: 0; overflow-y: auto; overflow-x: hidden; scrollbar-width: none;`
  novo: `  position: absolute; inset: 0; overflow-y: auto; overflow-x: hidden; scrollbar-width: none; overscroll-behavior: none;`
- `journal.css:352`, staro: `.jr-scroll { flex: 1 1 auto; min-height: 0; overflow-y: auto; scrollbar-width: none; position: relative; }`
  novo: `.jr-scroll { flex: 1 1 auto; min-height: 0; overflow-y: auto; scrollbar-width: none; overscroll-behavior: none; position: relative; }`
- `journal.css:452`, staro: `.jd-scroll { position: relative; flex: 1 1 auto; min-height: 0; overflow-y: auto; scrollbar-width: none; padding: 0 12px 14px; }`
  novo: `.jd-scroll { position: relative; flex: 1 1 auto; min-height: 0; overflow-y: auto; scrollbar-width: none; overscroll-behavior: none; padding: 0 12px 14px; }`

**J5 · Vlastite krive koje se ne koriste.** Obriši tri reda (ne koriste ih ni `index.html` ni `shots.js`; `back` ima 1,1× jači prebačaj od igre):
- `journal.js:40`: `    out: (p) => 1 - Math.pow(1 - p, 4),`
- `journal.js:43`: `    soft: (p) => 0.5 - 0.5 * Math.cos(Math.PI * p),`
- `journal.js:44`: `    back: (p) => { const c1 = 1.70158 * 1.1, c3 = c1 + 1; return 1 + c3 * Math.pow(p - 1, 3) + c1 * Math.pow(p - 1, 2); },`

**J6 · Kit 54677d6:** `git merge claude/ui-kit-f5144a`. Merge je čist, a zvuk Journala se ne mijenja.

Za odluku (Journal):
- **O4** Prag listanja prstom.
  - Sada je 50 px **ekrana** (ovisi o zumu pregleda), omjer osa 1,4 i nema brzog poteza.
  - Igra: 18 % širine stranice ili 320 px/s, omjer 1,15 (`swipe_pager.gd:15, 320–322`).
  - Prijedlog bez brzog poteza:
    - `journal.js:716`, staro: `      const dx = e.clientX - sx, dy = e.clientY - sy;` → novo: `      const dx = (e.clientX - sx) / k, dy = (e.clientY - sy) / k; // px telefona, kao pointermove`
    - `journal.js:717`, staro: `      if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy) * 1.4) JR.turnBy(dx < 0 ? 1 : -1);` → novo: `      if (Math.abs(dx) > JR.ph.page.offsetWidth * 0.18 && Math.abs(dx) > Math.abs(dy) * 1.15) JR.turnBy(dx < 0 ? 1 : -1); // swipe_pager.gd:15, 320–322`
  - Brzi potez (320 px/s igre ≈ 120 CSS px/s) traži praćenje brzine. Isto pitanje vrijedi za prag početka (red 703: 8 px / 1,4 prema 20 px igre / 1,15).
- **O5** Slaganje toastova: igra drži najviše 2 PopupToasta, korak 116 px igre (`popup_toast.gd:44, 96`). Journal ih stavlja jedan preko drugog (`journal.js:1339–1344`). Toast je gore, a igra slaže prema dolje, pa treba odlučiti smjer.

## Kit — stavke (`claude/ui-kit-f5144a`)

Ovo ne popravlja nijedan mockup sam. Ide sesiji kita.

- **K1** Radnja dugmeta van liste: igra je okida na dodir (`hub_pressable.gd:92–94`), kit na click. Svi mockupi sada prate kit. Ako vlasnik želi kao igra, mijenja se `ui.tapSound` / `ui.button` i sva četiri mockupa zajedno.
- **K2** Zajednički TouchScroller (prag 12 px, os 1,2, inercija, bez gume, `cancel_press`). Seasons ima port (`app.js` `bindList`), koji se može prenijeti u kit.
  - Kit `.mm-scroll` ima `overscroll-behavior: contain` (`components.css:275`), a igra nema gumu, pa bi bolje bilo `none`.
- **K3** `ui.sheet`: povlačenje dolje (> 160 px igre, inače 0,18 CUBIC OUT, uz RM odmah) i Esc / back. Tokeni postoje (`T.sheet.closePx`, `T.sheet.snap`). Danas Boosters i Journal to prave svaki za sebe, a Looks nema.
- **K4** `ui.toast`: opcija za poziciju (`bottom` ili `above: el`), jer Looks pomjera toast iznad bine sheeta.
- **K5** Token za pritisak kartice Ormara: 0,97 kroz 0,08 s linear (`wardrobe_pressable.gd:92`, `T_PRESS`). Kit kaže „trenutno".
- **K6** `ui.tabs` skuplja cijeli slot (`.mm-tabs-btn:active`), a igra samo labelu (`shop_tab_bar.gd:146`; palac i slotovi crta traka). Seasons i Boosters rade kao igra.
- **K7** `MM.anim.tabSwitch` uz RM gasi pomak od 48 px. Igra `T_TAB` ne pušta kroz UiMotion, pa ga uz RM ima. Mockupi prate kit; to je svjesno pravilo kita (`pokret-i-zvuk.md` § 3), samo neka ostane zapisano.

## Odluke za vlasnika (skupljeno)

| # | Pitanje | Prijedlog |
|---|---|---|
| O1 | Support tab (4. tab) u sva tri Shop mockupa i kad kupovine ne rade? | po Boosters pitanju 3: prikazati; onda jedan red u Seasons i Looks |
| O2 | Radnja dugmeta van liste: na dodir (igra) ili na puštanje (kit)? (K1) | ostaviti kit (puštanje); zvuk je ionako na dodir |
| O3 | Zvuk Arena pregleda u Boosters sheetu | tiho, po pravilu 4 (`novi-zvukovi.md`), ili samo prva 2 kruga kao sada |
| O4 | Prag listanja u Journalu | kao `swipe_pager.gd` (18 %, 1,15) |
| O5 | Slaganje toastova u Journalu | najviše 2, kao igra |
| O6 | ‹ › na skinu u Looks: jedan zvuk (`wear`) ili dva? | jedan, kao Ormar |
| O7 | Pritisak kartice u Looks 0,08 s kao Ormar? (K5) | da, kad kit doda token |

## Povezano

- `docs/04-experience/ui-redesign/pokret-i-zvuk.md` — igra → kit, § 2–5.
- `docs/04-experience/ui-redesign/pitanja-zvuk-pokret-fps.md` — pitanja vlasniku iz kita (P1–P16).
- `docs/04-experience/ui-redesign/shop-seasons.md` — Seasons tabela pokreta (redovi 9, 19 i 29 ažurirani u krugu 5).
