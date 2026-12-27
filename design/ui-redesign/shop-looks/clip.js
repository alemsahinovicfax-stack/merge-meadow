/* Shop · Looks mockup · clip.js — „snimak runa" (v2): kadar kao ekran kamere usred pejzaža sezone.
 *
 * Pejzaž je iz ui-art (season_cards/<sezona>/layers → gen/season_land.js): 1240 × 720 s 80 px preklopa.
 * Kutija je visoka, pejzaž širok: zato se oko kadra vide LIJEVI i DESNI rub pejzaža (tu je sav detalj:
 * cvijeće u uglovima, drveće, lampioni, ledenice), a mirna sredina (nebo) je ispod kadra — šav se ne vidi.
 * Red: sky · far · mid · near · [kadar] · rim · fx. Rim i fx su ispred kadra samo do ivice ekrana
 * (prelaze preko okvira, nikad preko staze).
 * Pejzaž se NE boji nijansom: igra boji samo stazu. U kadru je prava staza iz igre (MM.RunLane, pogled
 * odozgo) s kamerom koja prati Pipa; kad kamera krene, slojevi pejzaža se pomjere (parallax).
 * Sezona prati Pipovu zonu: novi pejzaž se pretopi kao sezona na Homeu (UiHomeV3.SWAP_SEC 0,22 s; RM: UiMotion.dur).
 * Budžet (vizuelni-jezik § 9, UiSeasons.AMBIENT_MAX 24): živi dijelovi pejzaža + ambijent staze ≤ 24 — pejzaž dobija
 * 24 − ambijent sezone, naizmjenično lijevo / desno krilo; ostali dijelovi stoje (u Godotu pečeni u teksturu).
 * Dok se pretapa, stari pejzaž stoji (ne broji se dvaput).
 *
 * Perf (v3, mjereno A/B): animirani slojevi (sky, fx — inline SVG) imaju svoj kompozitni sloj (will-change), pa
 * njihov kadar ne crta ponovo mirne <img> slojeve ispod i iznad; animira se samo čestica koja se vidi (u svom krilu,
 * ne iza kadra / ekrana) — ostale stoje, a ionako se ne vide.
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
  const AMBIENT_MAX = 24;   // UiSeasons.AMBIENT_MAX (ui_seasons.gd:15)
  const fadeSec = () => (MM.motion ? MM.motion.dur(MM.motion.T.homeCard.swap) : 0.22);   // ui_home_v3.gd SWAP_SEC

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
    constructor(clip, season, live, budget = AMBIENT_MAX) {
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
        if (live && MM.StageAnim && Object.keys(g.layers).length) {
          for (const n in g.layers) g.layers[n].style.willChange = "transform";   // svoj sloj: repaint samo njega
          const an = new MM.StageAnim(g);
          an.items = an.items.filter((it) => this._seen(clip, it, g.layers.fx && g.layers.fx.contains(it.w)));
          this.anims.push(an);
        }
      }
      // budžet: naizmjenično iz lijevog i desnog krila, dok ima mjesta
      const lists = this.anims.map((a) => a.items), keep = lists.map(() => []);
      let left = Math.max(0, budget);
      for (let i = 0; left > 0; i++) {
        let any = false;
        lists.forEach((L, w) => { if (i < L.length && left > 0) { keep[w].push(L[i]); left--; any = true; } });
        if (!any) break;
      }
      this.anims.forEach((a, w) => (a.items = keep[w]));
      this.liveN = keep.reduce((n, k) => n + k.length, 0);
      this.shift = null;
    }
    /** Stani (stari pejzaž dok se novi pretapa): dijelovi ostaju gdje jesu, ništa se više ne animira. */
    freeze() { this.anims.forEach((a) => a.destroy()); this.anims = []; this.liveN = 0; }
    /** Vidi li se dio ikad (uz svoj pokret i parallax)? Krilo ga reže sa strane; iza: kadar (bezel je neproziran),
     *  ispred: samo ekran. Pad (fall) prelazi cijelu visinu, pa ga ne krije ništa osim krila. */
    _seen(clip, it, front) {
      const cr = clip.el.getBoundingClientRect();
      const sc = cr.width / clip.W || 1;
      const r = it.w.getBoundingClientRect();
      const wing = it.w.closest(".rc-wing").getBoundingClientRect();
      const [mx, my] = (MM.StageAnim.REACH[it.kind] || [40, 40]).map((v) => v * this.k);
      const pan = 26;   // parallax: najviše ~(1080 − 500) / 2 × 0,07 × 1 + rezerva
      let x0 = (r.left - cr.left) / sc - mx - pan, x1 = (r.right - cr.left) / sc + mx + pan;
      let y0 = (r.top - cr.top) / sc - my, y1 = (r.bottom - cr.top) / sc + my;
      if (it.kind === "fall") { y0 = -1e4; y1 = 1e4; }
      const wx0 = (wing.left - cr.left) / sc, wx1 = (wing.right - cr.left) / sc;
      x0 = Math.max(x0, wx0); x1 = Math.min(x1, wx1);
      y0 = Math.max(y0, 0); y1 = Math.min(y1, clip.H);
      if (x1 <= x0 || y1 <= y0) return false;
      const tv = clip.tv, m = front ? tv.bw + (clip.o.small ? 1.5 : 2.5) : 0;
      const hx0 = tv.l + m, hx1 = clip.W - tv.r - m, hy0 = tv.t + m, hy1 = clip.H - tv.b - m;
      return !(x0 >= hx0 && x1 <= hx1 && y0 >= hy0 && y1 <= hy1);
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
        this.lands.forEach((l) => l.land.freeze());
        const land = new Land(this, season, this.live, AMBIENT_MAX - (r.ambientCount ? r.ambientCount(season) : 0));
        top = { land, at: this.lands.length ? now : -99 };
        this.lands.push(top);
      }
      const p = Math.max(0, Math.min(1, (now - top.at) / fadeSec()));
      top.land.opacity(p.toFixed(3));
      if (p >= 1) while (this.lands.length > 1) this.lands.shift().land.destroy();
      // parallax: kamera lijevo → pejzaž desno (rim/fx najviše, nebo najmanje)
      const camC = r.vx + r.vw / 2;
      const px = MM.reduceMotion ? 0 : -(camC - 540) * (this.o.pan != null ? this.o.pan : 0.07);
      for (const l of this.lands) l.land.pan(px);
    }
    drawStatic(S) { this.run.drawStatic(S); }
    /** Žive čestice na ekranu sada: ambijent staze + živi dijelovi pejzaža (provjera budžeta). */
    particles() {
      const amb = this.run.ambientCount ? this.run.ambientCount(this.run.curSeason) : 0;
      return { ambient: amb, land: this.lands.reduce((n, l) => n + l.land.liveN, 0) };
    }
    destroy() { this.lands.forEach((l) => l.land.destroy()); this.run.destroy(); this.el.remove(); }
  }

  MM.RunClip = RunClip;
  MM.RunClip.preloadSeason = preloadSeason;
})();
