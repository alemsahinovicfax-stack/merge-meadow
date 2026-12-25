/* Merge Meadow · UI kit · flowers.js — cvijeće iz pravih SVG-ova igre (assets/sprites/flowers).
 *
 *   MM.Flower.list("frost_orchard")         → [{id, name, rarity}] roster sezone
 *   const f = new MM.Flower({ parent, id: "daisy", tier: 3, size: 96, sway: true, index: 2 });
 *   f.grow({ at: 0.5 })                      → rast kao na Home polju (UiSeasons.GROW 0.42 s, vrh 1.12)
 *   f.setTier(2)
 *   MM.Flower.url("daisy", 3)                → data: URL (za <img>)
 *
 * Njihanje: ±3°, period 3 + (index % 5) · 0.5 s, pivot = baza (UiSeasons.SWAY_*). Reduce motion: mirno.
 * Sve je funkcija vremena (MM.now) — ?t= zamrzava tačan kadar.
 */
(function () {
  "use strict";
  const MM = window.MM;
  const GROW = { sec: 0.42, peak: 1.12 };
  const SWAY = { deg: 3, sec: 3, step: 0.5 };

  function url(id, tier) {
    const res = `res://assets/sprites/flowers/${id}_t${tier}.svg`;
    const txt = MM.svgText(res);
    if (!txt) { console.warn("nema cvijeta", res); return ""; }
    const u = MM.svgUrl(txt);
    MM.preload(u);
    return u;
  }

  /** Rast: 0 → 1.12 → 1 (ease-out pa nazad), kao tween u UiSeasons. */
  function growScale(p) {
    if (p <= 0) return 0;
    if (p >= 1) return 1;
    if (p < 0.7) { const k = p / 0.7; return GROW.peak * (1 - Math.pow(1 - k, 3)); }
    const k = (p - 0.7) / 0.3;
    return GROW.peak + (1 - GROW.peak) * (k * k * (3 - 2 * k));
  }

  class Flower {
    constructor(o = {}) {
      this.o = Object.assign({ tier: 3, size: 96, sway: true, index: 0 }, o);
      this.el = MM.el("div", "mm-flower");
      this.el.style.cssText = `position:relative;width:${this.o.size}px;height:${this.o.size}px;flex:none;`;
      this.img = MM.el("img", "", this.el);
      this.img.alt = "";
      this.img.style.cssText = "position:absolute;inset:0;width:100%;height:100%;transform-origin:50% 92%;";
      if (o.parent) o.parent.appendChild(this.el);
      this.growAt = null;
      this.setTier(this.o.tier);
      this._unsub = MM.onFrame((now) => this.tick(now));
    }
    setTier(t) { this.o.tier = t; this.img.src = url(this.o.id, t); return this; }
    grow(opt = {}) { this.growAt = opt.at != null ? opt.at : MM.now(); return this; }
    tick(now) {
      let s = 1, r = 0;
      if (this.growAt != null) s = MM.reduceMotion ? (now >= this.growAt ? 1 : 0) : growScale((now - this.growAt) / GROW.sec);
      if (this.o.sway && !MM.reduceMotion) {
        const per = SWAY.sec + (this.o.index % 5) * SWAY.step;
        r = SWAY.deg * Math.sin((now / per + this.o.index * 0.37) * Math.PI * 2);
      }
      this.img.style.transform = `rotate(${r.toFixed(2)}deg) scale(${s.toFixed(3)})`;
      this.img.style.opacity = s > 0 ? "" : "0";
    }
    destroy() { this._unsub && this._unsub(); this.el.remove(); }

    static url(id, tier = 3) { return url(id, tier); }
    static season(id) { return (window.MM_DATA_UI.seasons || []).find((s) => s.id === id); }
    static list(seasonId) {
      const s = Flower.season(seasonId);
      return s ? s.roster.map((r) => ({ id: r.id, name: r.display_name, rarity: r.rarity })) : [];
    }
  }
  MM.Flower = Flower;
})();
