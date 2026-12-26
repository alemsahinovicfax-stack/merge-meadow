/* Shop · Looks mockup · clip.js — „snimak runa" (v2): kadar kao ekran kamere usred pejzaža sezone.
 *
 * Pejzaž je iz ui-art (season_cards/<sezona>/layers → gen/season_land.js): 1240 × 720 s 80 px preklopa.
 * Kutija je visoka, pejzaž širok: zato se oko kadra vide LIJEVI i DESNI rub pejzaža (tu je sav detalj:
 * cvijeće u uglovima, drveće, lampioni, ledenice), a mirna sredina (nebo) je ispod kadra — šav se ne vidi.
 * Red: sky · far · mid · near · [kadar] · rim · fx. Rim i fx su ispred kadra samo do ivice ekrana
 * (prelaze preko okvira, nikad preko staze).
 * Pejzaž se NE boji nijansom: igra boji samo stazu. U kadru je prava staza iz igre (MM.RunLane, pogled
 * odozgo) s kamerom koja prati Pipa; kad kamera krene, slojevi pejzaža se pomjere (parallax).
 * Sezona prati Pipovu zonu: novi pejzaž se pretopi za 0.5 s (Reduce motion: odmah, bez pomjeranja).
 *
 *   const c = new MM.RunClip({ parent, width, height, tv: { l, t, r, b, bw, rad }, run: {…RunLane}, live, small })
 *   c.run · c.runOffset() → { x, y } ekrana u kutiji · c.drawStatic(S) · c.destroy()
 */
(function () {
  "use strict";
  const MM = window.MM;
  const LAND = () => window.MM_SEASON_LAND || { seasons: {} };
  const BACK = ["sky", "far", "mid", "near"], FRONT = ["rim", "fx"];
  const PAR = { sky: 0.12, far: 0.3, mid: 0.55, near: 0.8, rim: 1, fx: 1 };
  const FADE = 0.5;

  const urls = new Map();
  function layerUrl(season, name) {
    const key = season + "/" + name;
    let u = urls.get(key);
    if (u == null) {
      const a = LAND().seasons[season];
      u = a && a[name] ? MM.svgUrl(a[name]) : "";
      if (u) MM.preload(u);
      urls.set(key, u);
    }
    return u;
  }
  const preloadSeason = (sid) => BACK.concat(FRONT).forEach((n) => layerUrl(sid, n));

  /** Jedan pejzaž: dva krila (lijevi/desni rub umjetnine) u sloju iza kadra i sloju ispred. */
  class Land {
    constructor(clip, season, live) {
      this.season = season;
      const W = clip.W, H = clip.H, a = LAND().seasons[season];
      const k = H / 720;
      this.k = k;
      this.back = MM.el("div", "rc-land", clip.backC);
      this.front = MM.el("div", "rc-land", clip.frontC);
      if (a) this.back.style.background = a.top;
      this.nodes = [];
      this.anims = [];
      const half = W / 2;
      for (const side of [0, 1]) {
        const wb = MM.el("div", "rc-wing", this.back), wf = MM.el("div", "rc-wing", this.front);
        for (const w of [wb, wf]) { w.style.left = (side ? half - 0.5 : 0) + "px"; w.style.width = (half + 0.5) + "px"; }
        // lijevo krilo: x umjetnine 0 na rubu kutije; desno: x 1080 na desnom rubu (slika počinje na −80)
        const left = side ? W - 1160 * k - (half - 0.5) : -80 * k;
        const g = { layers: {}, top: 0, bot: 740 };
        for (const name of BACK.concat(FRONT)) {
          if (!a || !a[name]) continue;
          const inline = live && (name === "sky" || name === "fx");
          let node;
          if (inline) {
            const d = document.createElement("div");
            d.innerHTML = a[name];
            node = d.firstElementChild;
          } else {
            node = document.createElement("img");
            node.src = layerUrl(season, name);
            node.alt = "";
            node.draggable = false;
          }
          node.setAttribute("class", "rc-layer rc-" + name);
          node.style.cssText = `position:absolute;left:${left.toFixed(2)}px;top:${(H - 720 * k).toFixed(2)}px;` +
            `width:${(1240 * k).toFixed(2)}px;height:${(720 * k).toFixed(2)}px;pointer-events:none;overflow:visible`;
          (FRONT.includes(name) ? wf : wb).appendChild(node);
          this.nodes.push({ node, name });
          if (inline) g.layers[name] = node;
        }
        if (live && MM.StageAnim && Object.keys(g.layers).length) this.anims.push(new MM.StageAnim(g));
      }
      this.shift = null;
    }
    pan(px) {
      if (this.shift !== null && Math.abs(px - this.shift) < 0.05) return;
      this.shift = px;
      for (const { node, name } of this.nodes) node.style.transform = `translateX(${(px * PAR[name]).toFixed(2)}px)`;
    }
    opacity(v) { this.back.style.opacity = this.front.style.opacity = v; }
    destroy() { this.anims.forEach((a) => a.destroy()); this.back.remove(); this.front.remove(); }
  }

  class RunClip {
    constructor(o) {
      this.o = o;
      const W = (this.W = o.width), H = (this.H = o.height);
      const tv = Object.assign({ l: 44, t: 40, r: 44, b: 78, bw: 5, rad: 22 }, o.tv || {});
      this.tv = tv;
      this.el = MM.el("div", "rc" + (o.small ? " rc-small" : ""), o.parent);
      this.el.style.width = W + "px";
      this.el.style.height = H + "px";
      this.backC = MM.el("div", "rc-back", this.el);
      this.tvEl = MM.el("div", "rc-tv", this.el);
      this.frontC = MM.el("div", "rc-front", this.el);
      const tw = W - tv.l - tv.r, th = H - tv.t - tv.b;
      Object.assign(this.tvEl.style, { left: tv.l + "px", top: tv.t + "px", width: tw + "px", height: th + "px",
        borderWidth: tv.bw + "px", borderRadius: tv.rad + "px" });
      // ispred kadra: sve osim ekrana (rim/fx prelaze preko okvira, ne preko staze)
      const m = tv.bw + (o.small ? 1.5 : 2.5);
      const x0 = tv.l + m, y0 = tv.t + m, x1 = W - tv.r - m, y1 = H - tv.b - m;
      this.frontC.style.clipPath = `path(evenodd, "M0 0H${W}V${H}H0Z M${x0} ${y0}H${x1}V${y1}H${x0}Z")`;
      this.screen = MM.el("div", "rc-screen", this.tvEl);
      this.screen.style.borderRadius = Math.max(4, tv.rad - tv.bw) + "px";
      this.sw = tw - 2 * tv.bw;
      this.sh = th - 2 * tv.bw;
      this.lands = [];
      this.live = o.live !== false;
      this.run = new MM.RunLane(Object.assign({}, o.run, {
        parent: this.screen, width: this.sw, height: this.sh, live: this.live,
        onDraw: (r, S, now) => this._onDraw(r, S, now),
      }));
      const glass = MM.el("div", "rc-glass", this.screen);
      ["tl", "tr", "bl", "br"].forEach((c) => MM.el("i", "rc-c rc-" + c, glass));
      preloadSeason(this.run.seasonAt(this.run.S(MM.now())));
    }
    runOffset() { return { x: this.tv.l + this.tv.bw, y: this.tv.t + this.tv.bw }; }

    _onDraw(r, S, now) {
      const season = r.curSeason;
      let top = this.lands[this.lands.length - 1];
      if (!top || top.land.season !== season) {
        const land = new Land(this, season, this.live);
        top = { land, at: this.lands.length && !MM.reduceMotion ? now : -99 };
        this.lands.push(top);
      }
      const p = Math.max(0, Math.min(1, (now - top.at) / FADE));
      top.land.opacity(p.toFixed(3));
      if (p >= 1) while (this.lands.length > 1) this.lands.shift().land.destroy();
      // parallax: kamera lijevo → pejzaž desno (rim/fx najviše, nebo najmanje)
      const camC = r.vx + r.vw / 2;
      const px = MM.reduceMotion ? 0 : -(camC - 540) * (this.o.pan != null ? this.o.pan : 0.07);
      for (const l of this.lands) l.land.pan(px);
    }
    drawStatic(S) { this.run.drawStatic(S); }
    destroy() { this.lands.forEach((l) => l.land.destroy()); this.run.destroy(); this.el.remove(); }
  }

  MM.RunClip = RunClip;
  MM.RunClip.preloadSeason = preloadSeason;
})();
