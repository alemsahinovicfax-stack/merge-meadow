/* Merge Meadow · UI kit · pip.js — Pip i Muncher iz PRAVIH dijelova igre.
 *
 * Čita game/data/pip/{rig,animations,skins}.json i game/data/muncher/* (preko gen/pip_data.js)
 * i crta ih kao SVG: svaki dio je <image> sa SVG-om iz game/assets/pip/parts/..., recolor
 * skina radi isto kao UiPip.recolor_svg, z-red isto kao Godot (relativni z, _part_z, gz skina).
 * Animacije su keyframe klipovi iz animations.json, easing = Godot ease(x, transition).
 *
 *   const pip = new MM.Pip({ parent: el, size: 160, skin: "blossom", view: "front", loop: "idle" });
 *   pip.play("greet")                 // jednokratno (mahanje), pa nazad na petlju
 *   pip.play("binky") / "tap_hop"     // skok
 *   pip.walk({ x0: 20, x1: 300 })     // hodanje lijevo-desno (side pogled, "hop" ciklus)
 *   pip.tapReact()                    // giggle → hop → huff → flop (kao igra)
 *   pip.expression("happy")           // set iz rig.expressions
 *   pip.setSkin("frost")              // skin key iz skins.json ili cosmetic id (pip_frost)
 *   MM.Pip.skins()                    // [{key,title,cosmetic_id,tokens,...}]
 *
 *   const m = new MM.Muncher({ parent: el, size: 140, loop: "m_sleep_spot" });
 *   m.walk({ x0, x1 })  · m.play("m_eat_front") · m.play("m_awake")
 *
 * Opcije: anchor:"bottom" (default; noge na dnu kutije) · interactive:true (tap → reakcija)
 *         sfx:false — Pip bez zvuka (kao poza u Shop listi: ui_pip.gd:745 svira samo „živ" Pip);
 *         sfxDb: pomak glasnoće događaja (ui_pip.sfx_db)
 */
(function () {
  "use strict";
  const MM = window.MM;
  const DATA = () => {
    if (!window.MM_DATA_PIP) throw new Error("Učitaj gen/pip_data.js prije pip.js");
    return window.MM_DATA_PIP;
  };

  const partZ = (z) => (z >= 42 ? 11 : z >= 40 ? 10 : z >= 20 ? 9 : z <= -50 ? -4 : z <= -40 ? -3 : z <= -20 ? -2 : z);
  const NVALS = { position: 2, scale: 2, rotation_degrees: 1, "modulate:a": 1, visible: 1, frame: 1 };
  const D2R = Math.PI / 180;

  function mul(P, L) {
    return [
      P[0] * L[0] + P[2] * L[1],
      P[1] * L[0] + P[3] * L[1],
      P[0] * L[2] + P[2] * L[3],
      P[1] * L[2] + P[3] * L[3],
      P[0] * L[4] + P[2] * L[5] + P[4],
      P[1] * L[4] + P[3] * L[5] + P[5],
    ];
  }
  function local(x, y, r, sx, sy) {
    const c = Math.cos(r * D2R), s = Math.sin(r * D2R);
    return [c * sx, s * sx, -s * sy, c * sy, x, y];
  }

  function sampleTrack(track, t, defTrans) {
    const keys = track.keys;
    const n = NVALS[track.prop] || 1;
    if (!keys || !keys.length) return null;
    const val = (k) => (n === 1 ? k[1] : k.slice(1, 1 + n));
    if (t <= keys[0][0]) return val(keys[0]);
    const last = keys[keys.length - 1];
    if (t >= last[0]) return val(last);
    let i = 0;
    while (i < keys.length - 1 && keys[i + 1][0] <= t) i++;
    const a = keys[i], b = keys[i + 1];
    if (track.prop === "frame" || track.prop === "visible") return val(a);
    const trans = a.length > 1 + n ? a[1 + n] : defTrans;
    if (trans === 0) return val(a);
    const p = (t - a[0]) / Math.max(1e-6, b[0] - a[0]);
    const e = MM.godotEase(p, trans);
    if (n === 1) return a[1] + (b[1] - a[1]) * e;
    const out = [];
    for (let j = 1; j <= n; j++) out.push(a[j] + (b[j] - a[j]) * e);
    return out;
  }

  // season_field.gd:87 — zvuk na tap Pipa (uz zvučni događaj samog klipa)
  const PIP_TAP_SFX = { tap_giggle: "pip_pop", tap_hop: "pip_pop", tap_huff: "pip_thump", tap_flop: "pip_bonk" };

  class Rig {
    constructor(kind, opts = {}) {
      this.kind = kind;
      this.opts = Object.assign({ size: 160, view: "front", anchor: "bottom", interactive: false }, opts);
      const d = DATA()[kind];
      this.data = d;
      this.rig = d.rig;
      this.anims = {};
      d.anims.list.forEach((a) => (this.anims[a.id] = a));
      this.defTrans = d.anims.default_transition != null ? d.anims.default_transition : -2;
      this.el = MM.el("div", "mm-rig mm-rig-" + kind);
      if (this.opts.position) this.el.style.position = this.opts.position;
      this.inner = MM.el("div", "mm-rig-inner", this.el);
      this.inner.style.cssText = "position:absolute;inset:0;transform-origin:50% 100%;";
      if (opts.parent) opts.parent.appendChild(this.el);
      this.skinKey = kind === "pip" ? Rig.resolveSkin(opts.skin || "classic") : "";
      this.exprOverride = null;
      this.base = null;
      this.over = null;
      this.walkCfg = null;
      this.tapN = 0;
      this.build(this.opts.view);
      this.setLoop(opts.loop || (kind === "pip" ? "idle" : "m_sleep_spot"), opts.loopOffset || 0);
      if (this.opts.interactive) {
        this.el.style.cursor = "pointer";
        this.el.addEventListener("click", () => (kind === "pip" ? this.tapReact() : this.play("m_wake_spot")));
      }
      this._unsub = MM.onFrame((now) => this.tick(now));
    }

    static skinDefs() { return DATA().pip.skins.skins; }
    static resolveSkin(k) {
      const defs = Rig.skinDefs();
      if (defs.find((s) => s.key === k)) return k;
      const byCos = defs.find((s) => s.cosmetic_id === k);
      return byCos ? byCos.key : "classic";
    }

    skinDef() {
      if (this.kind !== "pip") return {};
      return Rig.skinDefs().find((s) => s.key === this.skinKey) || Rig.skinDefs()[0];
    }

    /* ---------- Gradnja SVG-a za pogled ---------- */
    build(view) {
      this.view = view;
      const v = this.rig.views[view];
      if (!v) throw new Error("Nema pogleda " + view);
      const [fw, fh] = v.frame;
      const [ox, oy] = v.origin;
      const size = this.opts.size;
      this.el.style.width = size + "px";
      this.el.style.height = (size * fh) / fw + "px";
      this.inner.innerHTML = "";
      const svg = MM.svgEl("svg", {
        viewBox: `${-ox} ${-oy} ${fw} ${fh}`,
        width: "100%", height: "100%", overflow: "visible", "aria-hidden": "true",
      });
      svg.style.overflow = "visible";
      svg.style.display = "block";
      this.inner.appendChild(svg);
      this.svg = svg;

      const sk = this.skinDef();
      const rep = (sk.replace && sk.replace[view]) || {};
      const gz = (sk.gz && sk.gz[view]) || {};
      const overlayIds = new Set((sk.overlays || []).map((o) => o.id));
      const recolor = sk.recolor || null;
      const fxFrames = this.rig.fx_frames || {};
      const url = (spr) => {
        if (!spr || !spr.file) return null;
        const txt = MM.svgText(spr.file);
        if (!txt) return null;
        const u = MM.svgUrl(recolor ? MM.recolor(txt, recolor) : txt);
        MM.preload(u);
        return u;
      };

      const nodes = {};
      const roots = [];
      (v.nodes || []).forEach((n) => {
        if (n.skin && n.skin !== this.skinKey) return;
        if (n.overlay && !overlayIds.has(n.overlay)) return;
        const z = gz[n.id] != null ? gz[n.id] : this.kind === "pip" ? partZ(Math.floor(n.z || 0)) : Math.floor(n.z || 0);
        const node = {
          id: n.id, parent: n.parent, children: [],
          rest: { x: n.pos[0], y: n.pos[1], r: n.rot_deg || 0, sx: (n.scale || [1, 1])[0], sy: (n.scale || [1, 1])[1] },
          z, rigZ: n.z || 0, visible: n.visible !== false,
          isFx: n.sprite === "fx", frames: null, defaultFrame: n.default_frame || null, sprite: null,
        };
        if (n.frames) {
          node.frames = {};
          for (const f in n.frames) node.frames[f] = { spr: n.frames[f], url: url(n.frames[f]) };
        } else if (rep[n.id]) {
          node.sprite = { spr: rep[n.id], url: url(rep[n.id]) };
        } else if (n.sprite && typeof n.sprite === "object") {
          node.sprite = { spr: n.sprite, url: url(n.sprite) };
        }
        nodes[n.id] = node;
        const p = n.parent != null ? nodes[n.parent] : null;
        if (!p) { roots.push(node); return; }
        // dodatak skina ide prije braće s istim z i većim rig z (UiPip._insert_by_rig_z)
        if (n.skin) {
          const idx = p.children.findIndex((c) => c.z === node.z && c.rigZ > node.rigZ);
          if (idx >= 0) { p.children.splice(idx, 0, node); return; }
        }
        p.children.push(node);
      });
      // fx okviri (iskre, note, latice...) — url po imenu
      this.fxUrl = {};
      for (const f in fxFrames) this.fxUrl[f] = { spr: fxFrames[f], url: url(fxFrames[f]) };

      // DFS red + apsolutni z (relativni z kao Godot), pa stabilno sortiranje
      const order = [];
      const walk = (node, zAcc) => {
        node.absZ = zAcc + node.z;
        node.dfs = order.length;
        order.push(node);
        node.children.forEach((c) => walk(c, node.absZ));
      };
      roots.forEach((r) => walk(r, 0));
      this.order = order;
      this.nodes = nodes;
      const draw = order.filter((n) => n.sprite || n.frames || n.isFx).sort((a, b) => a.absZ - b.absZ || a.dfs - b.dfs);
      draw.forEach((n) => {
        const g = MM.svgEl("g", {}, svg);
        const im = MM.svgEl("image", { preserveAspectRatio: "none" }, g);
        n.g = g;
        n.img = im;
        n.curHref = n.curDisp = n.curTf = n.curOp = null;
      });
      this.cur = {};
      order.forEach((n) => (this.cur[n.id] = {}));
    }

    /* ---------- Reprodukcija ---------- */
    setLoop(id, offset = 0) {
      if (!this.anims[id]) { console.warn("nema animacije", id); return this; }
      this.loopId = id;
      this.base = { id, t0: MM.now() - offset };
      return this;
    }
    /** Jednokratna animacija na base sloju (overlay klipovi idu na overlay sloj). */
    play(id, opt = {}) {
      const a = this.anims[id];
      if (!a) { console.warn("nema animacije", id); return this; }
      const at = MM.startT ? MM.startT(opt.at) : opt.at != null ? opt.at : MM.now();   // u MM.timeline: tačno vrijeme događaja
      if (a.view && a.view !== "any" && a.view !== this.view && this.rig.views[a.view] && !opt.keepView) {
        this._returnView = this.view;
        this.build(a.view);
      }
      if (a.layer === "overlay") this.over = { id, t0: at };
      else this.base = { id, t0: at, once: !a.loop };
      return this;
    }
    expression(name) {
      const ex = this.kind === "pip" ? this.rig.expressions : this.rig.faces;
      if (!name || !ex || !ex.sets[name]) { this.exprOverride = null; return this; }
      const o = {};
      ex.nodes.forEach((nid, i) => (o[nid] = ex.sets[name][i]));
      this.exprOverride = o;
      return this;
    }
    setSkin(key) {
      if (this.kind !== "pip") return this;
      this.skinKey = Rig.resolveSkin(key);
      this.build(this.view);
      return this;
    }
    setView(view) { if (view !== this.view) this.build(view); return this; }
    /** Tap reakcija kao igra: 1 giggle, 2 hop, 3 huff, 4+ flop. */
    tapReact() {
      const seq = this.kind === "pip" ? ["tap_giggle", "tap_hop", "tap_huff", "tap_flop"] : ["m_wake_spot"];
      const id = seq[Math.min(this.tapN, seq.length - 1)];
      this.tapN = (this.tapN + 1) % (seq.length + 1);
      if (this.walkCfg) this.walkCfg.pausedAt = MM.startT ? MM.startT() : MM.now();
      // season_field.gd:87 PIP_TAP_SFX (Pip) · arena_pest.gd:494 muncher_wake (Muncher)
      const sfx = this.kind === "pip" ? PIP_TAP_SFX[id] : "muncher_wake";
      if (sfx && window.Sfx && this.opts.sfx !== false) window.Sfx.play(sfx);
      return this.play(id);
    }
    /** Hodanje lijevo-desno između x0 i x1 (px u roditelju); brzina px/s. Deterministički po vremenu. */
    walk(cfg = {}) {
      const size = this.opts.size;
      this.walkCfg = Object.assign({ x0: 0, x1: size * 2, speed: size * 0.55, y: null, t0: MM.now(), turnPause: 0.5 }, cfg);
      this.el.style.position = "absolute";
      this.el.style.left = "0";
      if (this.walkCfg.y != null) this.el.style.top = this.walkCfg.y + "px";
      this.walkLoop = this.kind === "pip" ? "hop" : "m_hunt_side";
      if (this.view !== "side") this.build("side");
      this.setLoop(this.walkLoop);
      return this;
    }
    stopWalk() { this.walkCfg = null; this.inner.style.transform = ""; this.build(this.opts.view); this.setLoop(this.kind === "pip" ? "idle" : "m_sleep_spot"); return this; }

    _walkPose(now) {
      const w = this.walkCfg;
      const d = Math.max(1, w.x1 - w.x0);
      const run = d / w.speed;
      const period = 2 * (run + w.turnPause);
      let ph = (now - w.t0) % period;
      if (ph < 0) ph += period;
      let x, dir, moving = true;
      if (ph < run) { x = w.x0 + (ph / run) * d; dir = 1; }
      else if (ph < run + w.turnPause) { x = w.x1; dir = 1; moving = false; }
      else if (ph < 2 * run + w.turnPause) { x = w.x1 - ((ph - run - w.turnPause) / run) * d; dir = -1; }
      else { x = w.x0; dir = -1; moving = false; }
      this.el.style.transform = `translateX(${(x - this.opts.size / 2).toFixed(2)}px)`;
      this.inner.style.transform = dir < 0 ? "scaleX(-1)" : "";
      return moving;
    }

    /* ---------- Kadar ---------- */
    tick(now) {
      if (!this.order) return;
      if (this._evNow == null || now < this._evNow) this._evNow = now;
      let moving = true;
      if (this.walkCfg) moving = this._walkPose(now);
      // stanje svakog čvora kreće od mirovanja
      const cur = this.cur;
      for (const n of this.order) {
        const c = cur[n.id];
        c.x = n.rest.x; c.y = n.rest.y; c.r = n.rest.r; c.sx = n.rest.sx; c.sy = n.rest.sy;
        c.a = 1; c.vis = n.visible;
        c.frame = n.defaultFrame;
        if (this.exprOverride && this.exprOverride[n.id] != null && n.frames) c.frame = this.exprOverride[n.id];
      }
      // base
      if (this.base) {
        let a = this.anims[this.base.id];
        let t = now - this.base.t0;
        if (this.walkCfg && !moving && a.id === this.walkLoop) t = 0;
        if (a.loop) t = ((t % a.length) + a.length) % a.length;
        else if (t > a.length) {
          if (a.hold_last) t = a.length;
          else {
            const end = this.base.t0 + a.length;
            if (this._returnView && !this.walkCfg) { this.build(this._returnView); this._returnView = null; }
            if (this.walkCfg) { this.walkCfg.t0 += a.length; }
            const back = this.walkCfg ? this.walkLoop : this.loopId;
            this.base = { id: back, t0: end };
            a = this.anims[back];
            t = ((now - end) % a.length + a.length) % a.length;
          }
        }
        this._apply(a, t);
        this._events(a, now - t, now);
      }
      if (this.over) {
        const a = this.anims[this.over.id];
        const t = now - this.over.t0;
        if (t > a.length) this.over = null;
        else { this._apply(a, t); this._events(a, this.over.t0, now); }
      }
      this._evNow = now;
      this._render();
    }

    /** Zvučni događaji iz animations.json ("sfx:land" → pip_land), kao ui_pip.gd:745 emit_event:
     *  samo „živ" Pip (ne still poza) i samo ako mu je zvuk uključen (opts.sfx !== false). */
    _events(anim, t0, now) {
      const ev = anim.events;
      if (!ev || !ev.length || !window.Sfx || this.opts.sfx === false || this.opts.still) return;
      const prev = this._evNow;
      for (const e of ev) {
        if (!String(e.name).startsWith("sfx:")) continue;
        const at = t0 + e.t;
        if (at > prev && at <= now) window.Sfx.play(this.kind + "_" + e.name.slice(4), { at, volume_db: this.opts.sfxDb || 0 });
      }
    }

    _apply(anim, t) {
      const rm = MM.reduceMotion;
      for (const tr of anim.tracks) {
        const c = this.cur[tr.node];
        if (!c) continue;
        if (rm && tr.prop !== "frame") continue; // Reduce motion: samo izraz (kao reduce_motion "expr")
        const v = sampleTrack(tr, rm && anim.loop ? 0 : t, this.defTrans);
        if (v == null) continue;
        switch (tr.prop) {
          case "position": c.x += v[0]; c.y += v[1]; break;
          case "scale": c.sx *= v[0]; c.sy *= v[1]; break;
          case "rotation_degrees": c.r += v; break;
          case "modulate:a": c.a = v; break;
          case "visible": c.vis = !!v; break;
          case "frame": c.frame = v; break;
        }
      }
    }

    _render() {
      const world = {};
      for (const n of this.order) {
        const c = this.cur[n.id];
        const p = n.parent != null ? world[n.parent] : null;
        const L = local(c.x, c.y, c.r, c.sx, c.sy);
        const M = p ? mul(p.M, L) : L;
        const vis = (p ? p.vis : true) && c.vis;
        const a = (p ? p.a : 1) * c.a;
        world[n.id] = { M, vis, a };
        if (!n.g) continue;
        let spr = null;
        if (n.frames) spr = n.frames[c.frame] || n.frames[n.defaultFrame];
        else if (n.isFx) spr = c.frame ? this.fxUrl[c.frame] : null;
        else spr = n.sprite;
        const show = vis && a > 0.001 && spr && spr.url;
        // pisanje u DOM samo kad se vrijednost promijeni (isti atribut/stil = nepotreban stil/layout)
        const disp = show ? "" : "none";
        if (n.curDisp !== disp) { n.curDisp = disp; n.g.style.display = disp; }
        if (!show) continue;
        const tf = `matrix(${M[0].toFixed(4)} ${M[1].toFixed(4)} ${M[2].toFixed(4)} ${M[3].toFixed(4)} ${M[4].toFixed(2)} ${M[5].toFixed(2)})`;
        if (n.curTf !== tf) { n.curTf = tf; n.g.setAttribute("transform", tf); }
        const op = a < 0.999 ? a.toFixed(3) : "";
        if (n.curOp !== op) { n.curOp = op; n.g.style.opacity = op; }
        if (n.curHref !== spr.url) {
          n.curHref = spr.url;
          const s = spr.spr;
          n.img.setAttribute("href", spr.url);
          n.img.setAttribute("x", s.offset[0]);
          n.img.setAttribute("y", s.offset[1]);
          n.img.setAttribute("width", s.size[0]);
          n.img.setAttribute("height", s.size[1]);
        }
      }
    }

    destroy() { this._unsub && this._unsub(); this.el.remove(); }
  }

  class Pip extends Rig {
    constructor(opts) { super("pip", opts); }
    static skins() { return Rig.skinDefs(); }
    /** HUD portret glave (assets/pip/hud/pip_hud_<key>.svg) kao <img>. */
    static headIcon(key = "classic", cls = "mm-pip-head") {
      const k = Rig.resolveSkin(key);
      const res = `res://assets/pip/hud/pip_hud_${k}.svg`;
      const txt = MM.svgText(res) || MM.svgText("res://assets/pip/hud/pip_hud_classic.svg");
      const img = document.createElement("img");
      img.className = cls;
      img.alt = "";
      img.src = MM.svgUrl(txt);
      MM.preload(img.src);
      return img;
    }
    static anims() { return DATA().pip.anims.list.map((a) => ({ id: a.id, length: a.length, loop: a.loop, view: a.view, desc: a.desc })); }
  }
  class Muncher extends Rig {
    constructor(opts) { super("muncher", opts); }
    static anims() { return DATA().muncher.anims.list.map((a) => ({ id: a.id, length: a.length, loop: a.loop, view: a.view, desc: a.desc })); }
  }
  MM.Rig = Rig;
  MM.Pip = Pip;
  MM.Muncher = Muncher;
})();
