/* Merge Meadow · UI kit · phone.js — MM.phone.mount(): telefon + hub zaglavlje + donja navigacija.
 *
 *   const ph = MM.phone.mount({ tab: "shop", coins: 8641, seeds: 70, flowers: 12,
 *                               badges: { journal: 2 }, season: "frost_orchard" });
 *   ph.page   → <main> u koji stranica crta (flex, visina = ostatak ekrana)
 *   ph.layer  → sloj za sheet / toast / letenje coina (iznad svega)
 *   ph.setCoins(n, {pop:true})
 *
 * Parametri iz URL-a imaju prednost: ratio, season, chrome=0, cutout=1, bare=1, render=1.
 */
(function () {
  "use strict";
  const MM = window.MM;

  const TABS = [
    { id: "shop", icon: "ui/chrome/tab_shop", label: "Shop" },
    { id: "journal", icon: "ui/chrome/tab_journal", label: "Journal" },
    { id: "home", icon: "ui/chrome/tab_home", label: "Home" },
    { id: "camp", icon: "ui/chrome/tab_camp", label: "Camp" },
    { id: "arena", icon: "ui/chrome/tab_arena", label: "Arena" },
  ];
  MM.TABS = TABS;

  function fit(bezel) {
    const r = bezel.getBoundingClientRect();
    const w = bezel.offsetWidth, h = bezel.offsetHeight;
    const s = Math.min(1, (innerWidth - 40) / w, (innerHeight - 40) / h);
    bezel.style.setProperty("--fit", s.toFixed(4));
    return r;
  }

  /* Čip u zaglavlju — kao meta_hub_controller.gd (igra je uzor):
   *  setValue(n)            broj odmah (potrošnja, prvo punjenje — igra uvijek skače naniže)
   *  countTo(n, {at})       rast se odbroji: min(0.6, 0.25 + 0.1·log10 Δ) s, ease-out cubic, floor;
   *                         ikona 1 → 1.08 (0.08 QUAD OUT) → 1 (0.12 QUAD IN). RM: skok (fx() = false)
   *  bump({at})             nagrada stigla: 1 → 1.08 → 1, 0.18 s linear (scatter_burst.gd:152)
   *  pulse({at})            fali coina: 1 → 1.06 BACK OUT 0.12 → 1 0.18 + prsten 6 px #FFD56B 0.3 s */
  function chip(icon, value, cls) {
    const c = MM.el("div", "mm-chip " + (cls || ""));
    const ic = MM.icon(icon);
    c.appendChild(ic);
    const b = MM.el("b", "", c, MM.fmt(value));
    let shown = value, countUn = null;
    const show = (n) => { if (n !== shown) { shown = n; b.textContent = MM.fmt(n); } };
    c.value = () => shown;
    c.setValue = (n, opt = {}) => {
      if (countUn) { countUn(); countUn = null; }
      show(n);
      if (opt.pop) c.bump(opt);
    };
    c.countTo = (to, o = {}) => {
      if (countUn) { countUn(); countUn = null; }
      const from = shown;
      if (to <= from || !MM.anim || !MM.motion.fx()) { show(to); return 0; }
      const at = MM.startT(o.at), d = MM.anim.countDur(to - from);
      const T = MM.motion.T.count;
      MM.tween({ at }).prop(ic, "scale", 1, T.iconPeak, T.iconUp, "QUAD", "OUT").prop(ic, "scale", T.iconPeak, 1, T.iconDown, "QUAD", "IN");
      countUn = MM.onFrame((now) => {
        if (now < at) return;
        const k = (now - at) / d;
        show(MM.anim.countValue(from, to, k));
        if (k >= 1 && !MM.frozen && countUn) { countUn(); countUn = null; }
      });
      return d;
    };
    c.bump = (o = {}) => (MM.anim ? MM.anim.bump(c, o) : null);
    c.pulse = (o = {}) => {
      if (!MM.tween) return;
      const P = MM.motion.T.chipPulse, at = MM.startT(o.at);
      const pk = MM.motion.peak(P.peak);
      MM.tween({ at }).prop(c, "scale", 1, pk, P.up, MM.motion.trans("BACK"), "OUT").prop(c, "scale", pk, 1, P.down);
      const ring = MM.el("i", "mm-chip-ring", c);
      MM.tween({ at }).prop(ring, "opacity", 1, 0, P.ring).callback(() => { if (!MM.frozen) ring.remove(); });
    };
    return c;
  }

  MM.phone = {
    TABS,
    mount(opts = {}) {
      const o = Object.assign({ tab: "shop", coins: 8641, seeds: 70, flowers: 12, badges: {}, chrome: true }, opts);
      const bare = MM.rendering || MM.param("bare") === "1";
      document.body.classList.add(bare ? "mm-bare" : "mm-desk");

      const bezel = MM.el("div", "mm-bezel", document.body);
      const phone = MM.el("div", "mm-phone mm", bezel);
      phone.dataset.ratio = MM.param("ratio", o.ratio || "20x9");
      phone.dataset.season = MM.param("season", o.season || "country_bloom");
      phone.dataset.cutout = MM.param("cutout", o.cutout ? "1" : "0");
      if (MM.reduceMotion) phone.classList.add("is-rm");
      MM.el("div", "mm-cutout", phone);
      const screen = MM.el("div", "mm-screen", phone);

      const showChrome = MM.param("chrome", o.chrome ? "1" : "0") !== "0";
      let header = null, nav = null;
      const api = { phone, screen, bezel };

      if (showChrome) {
        header = MM.el("header", "mm-hub", screen);
        api.coinChip = chip("ui/chrome/icon_coin", o.coins, "is-coins");
        api.seedChip = chip("ui/chrome/icon_seed", o.seeds, "is-seeds");
        api.flowerChip = chip("ui/chrome/icon_flower", o.flowers, "is-flowers");
        header.append(api.coinChip, api.seedChip, api.flowerChip);
        const gear = MM.el("button", "mm-gear", header);
        gear.setAttribute("aria-label", "Settings");
        gear.appendChild(MM.icon("ui/chrome/icon_settings_light"));
      }
      const page = MM.el("main", "mm-page", screen);
      if (showChrome) {
        nav = MM.el("nav", "mm-nav", screen);
        TABS.forEach((t) => {
          const b = MM.el("button", "mm-tab" + (t.id === o.tab ? " is-active" : ""), nav);
          b.dataset.tab = t.id;
          b.setAttribute("aria-label", t.label);
          b.appendChild(MM.icon(t.id === o.tab ? t.icon : t.icon + "_light"));
          if (o.badges[t.id]) {
            const bd = MM.el("span", "mm-badge", b, String(o.badges[t.id]));
            bd.dataset.n = o.badges[t.id];
          }
          // hub_tab.gd:30 — tab svira ui_tab na pritisak; aktivno stanje se mijenja odmah (bez tweena)
          b.addEventListener("pointerdown", () => window.Sfx && window.Sfx.play("ui_tab"));
          b.addEventListener("click", () => { if (api.setTab(t.id) && o.onTab) o.onTab(t.id); });
        });
      }
      const layer = MM.el("div", "mm-layer", phone);
      MM.el("div", "mm-homebar", phone);

      Object.assign(api, { header, nav, page, layer });
      api.setCoins = (n, opt) => api.coinChip && api.coinChip.setValue(n, opt);
      /** Aktivni tab donje navigacije — odmah, kao igra (meta_hub_controller.gd:700). Zvuk: ui_tab na
       *  pritisak (tap) ili ui_swipe na swipe (meta_hub_controller.gd:336; grupa „nav" ih ne pusti oba). */
      api.setTab = (id, o2 = {}) => {
        if (!nav) return false;
        const cur = nav.querySelector(".mm-tab.is-active");
        if (cur && cur.dataset.tab === id) return false;
        nav.querySelectorAll(".mm-tab").forEach((b) => {
          const on = b.dataset.tab === id;
          b.classList.toggle("is-active", on);
          const def = TABS.find((x) => x.id === b.dataset.tab);
          const img = b.querySelector("img");
          if (def && img) img.replaceWith(MM.icon(on ? def.icon : def.icon + "_light"));
        });
        if (o2.sfx && window.Sfx) window.Sfx.play(o2.sfx, { at: o2.at });
        return true;
      };
      api.season = phone.dataset.season;
      api.ratio = phone.dataset.ratio;

      if (!bare) {
        fit(bezel);
        addEventListener("resize", () => fit(bezel));
      }
      MM.currentPhone = api;
      return api;
    },
  };
})();
