/* Rig player for the mockup — draws Muncher (Nibbs) and Pip from the game's own rig.json +
 * animations.json (window.GAME, built by tools/build_data.py).
 *
 * Same model as the Godot rig player: node = translate(pos) · rotate(rot) · scale(scale),
 * keys are deltas from the rest pose (position / rotation add, scale multiplies),
 * transition = Godot ease() curve (1 linear, 0 hold, 0.5 out, 2 in, -2 in-out).
 * Effective z = sum of z up the tree (Godot z_as_relative), drawn in tree order per z.
 *
 * Pure: rig.pose(animId, localTime) sets the whole pose from scratch, so a scene can be
 * rendered at any time t (needed for frame-exact PNG / video capture).
 */
(function () {
  "use strict";
  const NS = "http://www.w3.org/2000/svg";
  const G = window.GAME;
  const urlCache = new Map();

  function svgUrl(rel, recolor) {
    const key = rel + "|" + (recolor ? JSON.stringify(recolor) : "");
    let u = urlCache.get(key);
    if (u) return u;
    let text = G.svg[rel];
    if (!text) { console.warn("missing svg", rel); return ""; }
    if (recolor) {
      for (const [from, to] of Object.entries(recolor)) {
        text = text.replace(new RegExp(from.replace("#", "#"), "gi"), to);
      }
    }
    u = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(text);
    urlCache.set(key, u);
    if (window.MM && window.MM.preload) window.MM.preload(u);
    return u;
  }
  window.svgUrl = svgUrl;

  function godotEase(x, c) {
    if (x < 0) x = 0; else if (x > 1) x = 1;
    if (c > 0) {
      if (c < 1) return 1 - Math.pow(1 - x, 1 / c);
      return Math.pow(x, c);
    } else if (c < 0) {
      if (x < 0.5) return Math.pow(x * 2, -c) * 0.5;
      return (1 - Math.pow(1 - (x - 0.5) * 2, -c)) * 0.5 + 0.5;
    }
    return 0;
  }
  window.godotEase = godotEase;

  const DIMS = { position: 2, scale: 2, rotation_degrees: 1, "modulate:a": 1, visible: 1, frame: 1 };
  const DISCRETE = { visible: true, frame: true };

  function evalTrack(track, t, defTrans) {
    const keys = track.keys;
    const n = DIMS[track.prop] || 1;
    const val = (k) => k.slice(1, 1 + n);
    if (DISCRETE[track.prop]) {
      let v = val(keys[0]);
      for (const k of keys) { if (k[0] <= t + 1e-6) v = val(k); else break; }
      return v;
    }
    if (t <= keys[0][0]) return val(keys[0]);
    for (let i = 0; i < keys.length - 1; i++) {
      const k0 = keys[i], k1 = keys[i + 1];
      if (t < k1[0]) {
        const tr = k0.length > 1 + n ? k0[1 + n] : defTrans;
        const a = val(k0), b = val(k1);
        if (tr === 0) return a;
        const f = godotEase((t - k0[0]) / Math.max(1e-6, k1[0] - k0[0]), tr);
        return a.map((av, j) => av + (b[j] - av) * f);
      }
    }
    return val(keys[keys.length - 1]);
  }

  // 2D affine [a b c d e f] like SVG matrix(a,b,c,d,e,f)
  function mul(m, n) {
    return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1],
      m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
      m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]];
  }
  function local(px, py, deg, sx, sy) {
    const r = deg * Math.PI / 180, c = Math.cos(r), s = Math.sin(r);
    return [c * sx, s * sx, -s * sy, c * sy, px, py];
  }

  const FX_IDS = ["fx_a", "fx_b", "fx_c", "fx_d", "fx_e", "fx_f", "emote"];

  class Rig {
    /** kind: "muncher" | "pip"; opts: {skin: "classic"|"blossom", views: [..]} */
    constructor(parent, kind, opts = {}) {
      this.kind = kind;
      this.rig = G.rigs[kind];
      this.anims = {};
      for (const a of G.anims[kind].list) this.anims[a.id] = a;
      this.defTrans = G.anims[kind].default_transition ?? -2;
      this.skin = null;
      this.recolor = null;
      this.overlays = new Set();
      if (kind === "pip") {
        const sk = G.pipSkins[opts.skin || "classic"];
        if (sk && sk.recolor) this.recolor = sk.recolor;
        if (sk && sk.overlays) sk.overlays.forEach((o) => this.overlays.add(o.id));
      }
      this.root = document.createElementNS(NS, "g");
      this.root.setAttribute("class", "rig rig-" + kind);
      parent.appendChild(this.root);
      this.views = {};
      const want = opts.views || Object.keys(this.rig.views);
      for (const vn of want) this._buildView(vn);
      this.viewName = null;
      this.setView(want[0]);
      this.flipX = false;
    }

    _buildView(vn) {
      const v = this.rig.views[vn];
      if (!v) return;
      const nodes = v.nodes.map((n) => Object.assign({}, n));
      const byId = {};
      nodes.forEach((n) => { byId[n.id] = n; });
      // Muncher has runtime fx nodes that are not listed in rig.json — add them under root.
      for (const id of FX_IDS) {
        if (!byId[id]) {
          const n = { id, parent: "root", pos: [0, 0], rot_deg: 0, scale: [1, 1], z: id === "emote" ? 42 : 40, sprite: "fx", visible: false };
          nodes.push(n); byId[id] = n;
        }
      }
      for (const n of nodes) {
        n.children = [];
        if (n.skin) n.hidden = true;
        if (n.overlay && !this.overlays.has(n.overlay)) n.hidden = true;
      }
      for (const n of nodes) if (n.parent && byId[n.parent]) byId[n.parent].children.push(n);
      // effective z + tree order
      // Pip: UiPip._part_z compresses rig z (same as kit pip.js); Muncher uses raw z.
      const partZ = (z) => (z >= 42 ? 11 : z >= 40 ? 10 : z >= 20 ? 9 : z <= -50 ? -4 : z <= -40 ? -3 : z <= -20 ? -2 : z);
      const zOf = (n) => (this.kind === "pip" ? partZ(Math.floor(n.z || 0)) : Math.floor(n.z || 0));
      const order = [];
      const walk = (n, zAcc) => {
        n.ez = zAcc + zOf(n);
        order.push(n);
        n.children.forEach((c) => walk(c, n.ez));
      };
      nodes.filter((n) => !n.parent || !byId[n.parent]).forEach((n) => walk(n, 0));
      const g = document.createElementNS(NS, "g");
      g.style.display = "none";
      const drawn = order.filter((n) => n.sprite || n.frames).map((n, i) => ({ n, i }))
        .sort((a, b) => (a.n.ez - b.n.ez) || (a.i - b.i)).map((x) => x.n);
      for (const n of drawn) {
        const im = document.createElementNS(NS, "image");
        im.setAttribute("preserveAspectRatio", "none");
        n.el = im; n.curHref = null;
        g.appendChild(im);
      }
      this.root.appendChild(g);
      this.views[vn] = { g, nodes, byId, order, drawn };
    }

    setView(vn) {
      if (!this.views[vn] || vn === this.viewName) return;
      if (this.viewName) this.views[this.viewName].g.style.display = "none";
      this.viewName = vn;
      this.views[vn].g.style.display = "";
    }

    /** Full pose from rest + animation at local time lt. extra: {face:{node:frame}} */
    pose(animId, lt = 0, extra = null) {
      const a = this.anims[animId];
      if (a && a.view && this.views[a.view]) this.setView(a.view);
      const V = this.views[this.viewName];
      const st = {};
      for (const n of V.nodes) {
        st[n.id] = {
          px: n.pos[0], py: n.pos[1], rot: n.rot_deg || 0, sx: (n.scale || [1, 1])[0], sy: (n.scale || [1, 1])[1],
          vis: n.visible !== false && !n.hidden, a: 1, frame: n.default_frame || null,
        };
      }
      // base layer + overlays (UiPip layers: lane_left / pickup_* play over run_gallop; keys are
      // deltas from rest, so layers add: position / rotation add, scale multiplies)
      const layers = a ? [[a, lt]] : [];
      if (extra && extra.over) for (const o of extra.over) { const oa = this.anims[o.id]; if (oa) layers.push([oa, o.t]); }
      for (const [a, lt] of layers) {
        let t = lt;
        if (a.loop) t = ((lt % a.length) + a.length) % a.length;
        else t = Math.min(Math.max(lt, 0), a.length);
        for (const tr of a.tracks) {
          const s = st[tr.node];
          if (!s) continue;
          const v = evalTrack(tr, t, this.defTrans);
          switch (tr.prop) {
            case "position": s.px += v[0]; s.py += v[1]; break;
            case "rotation_degrees": s.rot += v[0]; break;
            case "scale": s.sx *= v[0]; s.sy *= v[1]; break;
            case "modulate:a": s.a = v[0]; break;
            case "visible": s.vis = !!v[0] && !V.byId[tr.node].hidden; break;
            case "frame": s.frame = v[0]; break;
          }
        }
      }
      if (extra && extra.face) {
        for (const [id, fr] of Object.entries(extra.face)) if (st[id]) st[id].frame = fr;
      }
      // world transforms
      const root = V.order[0];
      const W = {};
      const walk = (n, pm, pa, pv) => {
        const s = st[n.id];
        const m = mul(pm, local(s.px, s.py, s.rot, s.sx, s.sy));
        const al = pa * s.a, vis = pv && s.vis;
        W[n.id] = { m, al, vis };
        n.children.forEach((c) => walk(c, m, al, vis));
      };
      const base = this.flipX ? [-1, 0, 0, 1, 0, 0] : [1, 0, 0, 1, 0, 0];
      V.nodes.filter((n) => !n.parent || !V.byId[n.parent]).forEach((n) => walk(n, base, 1, true));
      for (const n of V.drawn) {
        const w = W[n.id];
        const s = st[n.id];
        let spr = null;
        if (n.frames) spr = n.frames[s.frame] || n.frames[n.default_frame];
        else if (n.sprite === "fx") spr = s.frame ? (this.rig.fx_frames || {})[s.frame] : null;
        else spr = n.sprite;
        if (!w.vis || !spr || w.al <= 0.001) { n.el.style.display = "none"; continue; }
        n.el.style.display = "";
        const href = svgUrl(spr.file.replace("res://assets/", ""), this.recolor);
        if (href !== n.curHref) {
          n.el.setAttribute("href", href);
          n.el.setAttribute("x", spr.offset[0]); n.el.setAttribute("y", spr.offset[1]);
          n.el.setAttribute("width", spr.size[0]); n.el.setAttribute("height", spr.size[1]);
          n.curHref = href;
        }
        const m = w.m;
        n.el.setAttribute("transform", `matrix(${m.map((x) => +x.toFixed(3)).join(" ")})`);
        n.el.style.opacity = w.al < 0.999 ? w.al.toFixed(3) : "";
      }
    }

    /** Place the rig root (rig origin = feet / eat centre) at x,y with uniform scale. */
    place(x, y, s = 1, extraTransform = "") {
      this.root.setAttribute("transform", `translate(${x.toFixed(2)} ${y.toFixed(2)}) scale(${s})${extraTransform}`);
    }
    animLength(id) { return this.anims[id] ? this.anims[id].length : 0; }
  }
  window.Rig = Rig;
})();
