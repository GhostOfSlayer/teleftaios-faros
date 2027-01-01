// ---- shapes --------------------------------------------------------------
class Mesh {
  constructor() { this.p = []; this.n = []; this.a = []; this.i = []; }
  v(p, n, a = [0, 0, 0, 0]) { this.p.push(p[0], p[1], p[2]); this.n.push(n[0], n[1], n[2]); this.a.push(a[0], a[1], a[2], a[3]); return this.p.length / 3 - 1; }
  tri(a, b, c) { this.i.push(a, b, c); }
  quad(a, b, c, d) { this.i.push(a, b, c, a, c, d); }
  add(m, tp = p => p, tn = n => n, aux) { const o = this.p.length / 3; for (let k = 0; k < m.p.length / 3; k++) { const p = [m.p[k * 3], m.p[k * 3 + 1], m.p[k * 3 + 2]], n = [m.n[k * 3], m.n[k * 3 + 1], m.n[k * 3 + 2]]; this.v(tp(p), tn(n), aux || [m.a[k * 4], m.a[k * 4 + 1], m.a[k * 4 + 2], m.a[k * 4 + 3]]); } for (const j of m.i) this.i.push(j + o); return this; }
  smooth() { // weld by position, then area weighted normals
    const n = this.p.length / 3, key = new Map(), id = new Int32Array(n), N = new Float64Array(n * 3);
    for (let k = 0; k < n; k++) { const s = Math.round(this.p[k * 3] * 2e4) + ',' + Math.round(this.p[k * 3 + 1] * 2e4) + ',' + Math.round(this.p[k * 3 + 2] * 2e4); if (!key.has(s)) key.set(s, k); id[k] = key.get(s); }
    const P = k => [this.p[k * 3], this.p[k * 3 + 1], this.p[k * 3 + 2]];
    for (let t = 0; t < this.i.length; t += 3) { const a = this.i[t], b = this.i[t + 1], c = this.i[t + 2], f = V.cross(V.sub(P(b), P(a)), V.sub(P(c), P(a))); for (const k of [a, b, c]) for (let j = 0; j < 3; j++) N[id[k] * 3 + j] += f[j]; }
    for (let k = 0; k < n; k++) { const q = V.norm([N[id[k] * 3], N[id[k] * 3 + 1], N[id[k] * 3 + 2]]); this.n[k * 3] = q[0]; this.n[k * 3 + 1] = q[1]; this.n[k * 3 + 2] = q[2]; }
    return this;
  }
}
function cubeGrid(n) { // unit cube -.5...5
  const m = new Mesh();
  const F = [[[1, 0, 0], [0, 1, 0], [0, 0, 1]], [[-1, 0, 0], [0, 1, 0], [0, 0, -1]], [[0, 0, 1], [0, 1, 0], [-1, 0, 0]], [[0, 0, -1], [0, 1, 0], [1, 0, 0]], [[1, 0, 0], [0, 0, -1], [0, 1, 0]], [[1, 0, 0], [0, 0, 1], [0, -1, 0]]];
  for (const [u, v, w] of F) { const o = m.p.length / 3; for (let j = 0; j <= n; j++) for (let i = 0; i <= n; i++) m.v(V.add(V.add(V.mul(u, i / n - .5), V.mul(v, j / n - .5)), V.mul(w, .5)), w); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const a = o + j * (n + 1) + i; m.quad(a, a + 1, a + n + 2, a + n + 1); } }
  return m;
}
function warp(m, f) { for (let k = 0; k < m.p.length; k += 3) { const q = f([m.p[k], m.p[k + 1], m.p[k + 2]]); m.p[k] = q[0]; m.p[k + 1] = q[1]; m.p[k + 2] = q[2]; } return m.smooth(); }
function roundedBox(n, e) { // e: how much of the corner is rounded
  return warp(cubeGrid(n), p => { const q = p.map(x => clamp(x, -.5 + e, .5 - e)), d = V.sub(p, q), l = Math.max(Math.abs(d[0]), Math.abs(d[1]), Math.abs(d[2])); return l < 1e-6 ? p : V.mad(q, V.norm(d), l); });
}
function blockStone(seed) { // rough cut wall stone filling the unit cube
  return warp(cubeGrid(6), p => {
    const e = .2, q = p.map(x => clamp(x, -.5 + e, .5 - e)), d = V.sub(p, q), l = Math.max(Math.abs(d[0]), Math.abs(d[1]), Math.abs(d[2]));
    let r = l < 1e-6 ? p : V.mad(q, V.norm(d), l); const dir = V.norm(p);
    const k = .11 * noise(r[0] * 2.1 + seed * 7.1, r[1] * 2.1, r[2] * 2.1 + seed) + .05 * noise(r[0] * 5 + seed, r[1] * 5, r[2] * 5);
    return V.mad(r, dir, k);
  });
}
function boulder(seed, sub) { // polyhedral limestone with worn edges
  const t = (1 + Math.sqrt(5)) / 2; let vs = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(V.norm);
  let fs = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]];
  for (let s = 0; s < sub; s++) { const c = new Map(), mid = (a, b) => { const k = a < b ? a + '_' + b : b + '_' + a; if (!c.has(k)) { c.set(k, vs.length); vs.push(V.norm(V.add(vs[a], vs[b]))); } return c.get(k); }; const nf = []; for (const [a, b, d] of fs) { const x = mid(a, b), y = mid(b, d), z = mid(d, a); nf.push([a, x, z], [b, y, x], [d, z, y], [x, y, z]); } fs = nf; }
  const r = rng(seed * 991 + 3), pl = []; for (let k = 0; k < 15; k++) { const z = r() * 2 - 1, a = r() * TAU, s = Math.sqrt(1 - z * z); pl.push([[Math.cos(a) * s, z, Math.sin(a) * s], r.r(.62, .95)]); }
  const m = new Mesh();
  for (const d of vs) { let inv = 0; for (const [n, h] of pl) { const q = Math.max(0, V.dot(d, n) / h); inv += q ** 18; } let R = 1 / Math.max(inv ** (1 / 18), .9); R += .05 * noise(d[0] * 3 + seed, d[1] * 3, d[2] * 3) + .025 * noise(d[0] * 8 + seed, d[1] * 8, d[2] * 8); m.v(V.mul(d, R * .5), d); }
  for (const f of fs) m.tri(...f); return m.smooth();
}
function lathe(prof, seg = 24, aux = 0) { // prof [[r,y],...] bottom to top on the outside
  const m = new Mesh(); for (let j = 0; j < prof.length; j++) for (let i = 0; i <= seg; i++) { const a = i / seg * TAU; m.v([Math.cos(a) * prof[j][0], prof[j][1], -Math.sin(a) * prof[j][0]], [0, 1, 0], [i / seg, j / prof.length, 0, aux]); }
  for (let j = 0; j < prof.length - 1; j++) for (let i = 0; i < seg; i++) { const a = j * (seg + 1) + i; m.quad(a, a + 1, a + seg + 2, a + seg + 1); } return m.smooth();
}
function hardProfile(pts, e = .012) { // doubles the corners so a lathe keeps crisp edges
  const o = [pts[0]]; for (let k = 1; k < pts.length - 1; k++) { const a = pts[k - 1], b = pts[k], c = pts[k + 1], t = (p, q) => { const l = Math.hypot(q[0] - p[0], q[1] - p[1]), s = Math.min(e / l, .4); return [p[0] + (q[0] - p[0]) * s, p[1] + (q[1] - p[1]) * s]; }; o.push(t(b, a), t(b, c)); } o.push(pts[pts.length - 1]); return o;
}
function barrelTile(r0, r1, len, th, up) { // half pipe along +z
  const m = new Mesh(), S = 8, ring = (r, z) => { const o = m.p.length / 3; for (let i = 0; i <= S; i++) { const a = PI * (.06 + .88 * i / S); m.v([Math.cos(a) * r, (Math.sin(a) - .25) * r * (up ? 1 : -1), z], [0, 1, 0]); } return o; };
  const strip = (a, b, f) => { for (let i = 0; i < S; i++) f ? m.quad(a + i, a + i + 1, b + i + 1, b + i) : m.quad(a + i, b + i, b + i + 1, a + i + 1); };
  const f = !up; strip(ring(r0, 0), ring(r1, len), !f); strip(ring(r0 - th, 0), ring(r1 - th, len), f); strip(ring(r1, len), ring(r1 - th, len), !f); strip(ring(r0, 0), ring(r0 - th, 0), f);
  return m.smooth();
}
function flowerCluster(seed, flowers, leaf) {
  const m = new Mesh(), r = rng(seed * 31 + 7);
  for (let f = 0; f < flowers; f++) {
    const c = [r.r(-.5, .5), r.r(-.5, .5), r.r(-.5, .5)], dir = V.norm(V.add(V.mul(c, 2), [r.n() * .5, .35 + r() * .5, r.n() * .5])), [x, , z] = M.basis(dir), y = V.cross(z, x), cup = .25 + r() * .5, s = r.r(.28, .42);
    const P = leaf ? 1 : 5, roll = r() * TAU;
    for (let k = 0; k < P; k++) {
      const a = roll + k / P * TAU, out = V.add(V.mul(x, Math.cos(a)), V.mul(y, Math.sin(a))), side = V.add(V.mul(x, -Math.sin(a)), V.mul(y, Math.cos(a))), tint = r();
      const pt = (u, w, l) => V.add(c, V.add(V.mul(V.add(V.mul(out, u), V.mul(side, w)), s), V.mul(dir, l * s)));
      const n = V.norm(V.mad(dir, out, -cup)), wd = leaf ? .22 : .34;
      const A = m.v(pt(.03, 0, 0), n, [0, tint, 0, 1]), B = m.v(pt(.55, -wd, cup * .45), V.norm(V.mad(n, side, -.35)), [.6, tint, 0, 1]), C = m.v(pt(.55, wd, cup * .45), V.norm(V.mad(n, side, .35)), [.6, tint, 0, 1]), D = m.v(pt(1, leaf ? 0 : -.14, cup), n, [1, tint, 0, 1]), E = m.v(pt(leaf ? 1.5 : 1, leaf ? 0 : .14, cup), n, [1, tint, 0, 1]);
      m.tri(A, B, C); m.quad(B, D, E, C);
    }
  }
  return m;
}
function cushion(seed) { // a dome of short stiff twigs
  const m = new Mesh(), r = rng(seed * 53 + 1);
  for (let b = 0; b < 210; b++) { const z = Math.sqrt(r()), a = r() * TAU, s = Math.sqrt(1 - z * z), d = [Math.cos(a) * s, z * .8 + .08, Math.sin(a) * s], R = .42 * r.r(.8, 1.12) * (1 + .12 * Math.sin(a * 3 + seed)), side = V.norm(V.cross(d, [r.n(), r.n(), r.n()])), base = V.mul(d, R * .55), w = r.r(.008, .02), tint = r() * .84, tip = V.mad(V.mul(d, R), [r.n(), r.n() + .3, r.n()], .05), n = V.norm(V.add(d, [0, .2, 0]));
    const A = m.v(V.mad(base, side, -w), n, [.25, tint, 0, 0]), B = m.v(V.mad(base, side, w), n, [.25, tint, 1, 0]), C = m.v(V.mad(V.mix(base, tip, .6), side, w * 1.3), n, [.75, tint, 1, .3]), D = m.v(V.mad(V.mix(base, tip, .6), side, -w * 1.3), n, [.75, tint, 0, .3]), E = m.v(tip, n, [1, tint, 0, .5]); m.quad(A, B, C, D); m.tri(D, C, E); }
  return m;
}
function grassTuft(seed, blades, h, spread, bend, fat = 1) {
  const m = new Mesh(), r = rng(seed * 17 + 11);
  for (let b = 0; b < blades; b++) {
    const a = r() * TAU, d = Math.sqrt(r()) * spread, c = [Math.cos(a) * d, 0, Math.sin(a) * d], az = a + r.n() * 1.2, dir = [Math.cos(az), 0, Math.sin(az)], side = [-dir[2], 0, dir[0]], H = h * r.r(.5, 1.15), w = r.r(.0035, .0075) * (.6 + h) * fat, be = bend * r.r(.3, 1.3), tint = r(); let pr = -1;
    for (let s = 0; s < 4; s++) { const t = s / 3, y = H * (t - .18 * be * t * t), o = H * be * t * t, W = w * (1 - t * .92), q = V.add(c, V.add(V.mul(dir, o), [0, y, 0])), n = V.norm(V.add(V.mul(dir, -.6), [0, .8, 0])); const i = m.v(V.mad(q, side, -W), n, [t, tint, 0, t * t]); m.v(V.mad(q, side, W), n, [t, tint, 1, t * t]); if (pr >= 0) m.quad(pr, pr + 1, i + 1, i); pr = i; }
  }
  return m;
}
function tube(m, path, rad, seg, sway) { // path of points with radii
  let base = -1, ref = [0, 0, 1];
  for (let k = 0; k < path.length; k++) {
    const d = V.norm(V.sub(path[Math.min(k + 1, path.length - 1)], path[Math.max(k - 1, 0)])); let x = V.cross(ref, d); if (V.len(x) < .05) x = V.cross([1, 0, 0], d); x = V.norm(x); const y = V.cross(d, x); ref = V.cross(x, d); ref = V.mul(ref, -1);
    const o = m.p.length / 3; for (let i = 0; i <= seg; i++) { const a = i / seg * TAU, n = V.add(V.mul(x, Math.cos(a)), V.mul(y, Math.sin(a))); m.v(V.mad(path[k], n, rad[k]), n, [i / seg, k, rad[k], sway[k]]); }
    if (base >= 0) for (let i = 0; i < seg; i++) m.quad(base + i, base + i + 1, o + i + 1, o + i); base = o;
  }
}
