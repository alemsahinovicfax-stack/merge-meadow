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

  function chip(icon, value, cls) {
    const c = MM.el("div", "mm-chip " + (cls || ""));
    c.appendChild(MM.icon(icon));
    const b = MM.el("b", "", c, MM.fmt(value));
    c.setValue = (n, opt = {}) => {
      b.textContent = MM.fmt(n);
      if (opt.pop && !MM.reduceMotion) { c.classList.remove("is-pop"); void c.offsetWidth; c.classList.add("is-pop"); }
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
        });
      }
      const layer = MM.el("div", "mm-layer", phone);
      MM.el("div", "mm-homebar", phone);

      Object.assign(api, { header, nav, page, layer });
      api.setCoins = (n, opt) => api.coinChip && api.coinChip.setValue(n, opt);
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
