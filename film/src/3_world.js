// ---- timeline ------------------------------------------------------------
const TREE_SEED = 4243, DUR = 12, SEA = -2.6;
const LAMP = [-19, 9.25, -9.5], TOWER = [-19, 1.05, -9.5];
const W_LIFE = 17 * RAD, W_OUT = 14.5 * RAD, BEAM_W = 24 * RAD, BEAM_H = 12 * RAD, BEAM_PITCH = -20 * RAD;
function pchip(keys) { // monotone curve through the keys
  const n = keys.length, x = keys.map(k => k[0]), y = keys.map(k => k[1]), h = [], d = [], m = [];
  for (let i = 0; i < n - 1; i++) { h[i] = x[i + 1] - x[i]; d[i] = (y[i + 1] - y[i]) / h[i]; }
  for (let i = 0; i < n; i++) { if (i == 0 || i == n - 1) m[i] = 0; else if (d[i - 1] * d[i] <= 0) m[i] = 0; else { const a = 2 * h[i] + h[i - 1], b = h[i] + 2 * h[i - 1]; m[i] = (a + b) / (a / d[i - 1] + b / d[i]); } }
  return t => { if (t <= x[0]) return y[0]; if (t >= x[n - 1]) return y[n - 1]; let i = 0; while (t > x[i + 1]) i++; const s = (t - x[i]) / h[i], s2 = s * s, s3 = s2 * s; return y[i] * (2 * s3 - 3 * s2 + 1) + h[i] * m[i] * (s3 - 2 * s2 + s) + y[i + 1] * (3 * s2 - 2 * s3) + h[i] * m[i + 1] * (s3 - s2); };
}
const beamAz = pchip([[0, -64], [1.8, -64], [2.45, -52], [3.1, -26], [3.8, 0], [4.4, 11.5], [5.0, 20], [5.7, 28.3], [6.3, 33], [7.55, 35.2], [8.15, 41], [8.75, 54], [9.45, 75], [10.2, 100], [12, 118]]);
const beamWide = pchip([[0, 17.5], [3.7, 19], [7.3, 19], [8.2, 23.5], [12, 23.5]]); // opens a little as it leaves, so the fall is still seen in its light
const lampPower = pchip([[0, 0], [1.08, 0], [1.16, .10], [1.27, .015], [1.36, .05], [1.44, .012], [1.76, .02], [2.0, .32], [2.35, 1.08], [2.7, 1], [9.45, 1], [9.95, .45], [10.5, 0], [12, 0]]);
const windowPower = pchip([[0, 0], [5.85, 0], [6.2, .6], [6.6, 1], [10.3, 1], [10.95, .93], [11.25, 1.02], [12, .97]]);
const otherWindows = pchip([[0, 0], [5.7, 0], [6.3, 1], [7.6, 1], [7.95, 0], [12, 0]]);
// when does the middle of the beam pass a given bearing
const AZ0 = -1.4, AZ1 = 2.6, TCN = 512;
const tcTable = (() => { const o = new Float32Array(TCN); let t = 0; for (let i = 0; i < TCN; i++) { const az = mix(AZ0, AZ1, i / (TCN - 1)) / RAD; if (az <= -64) { o[i] = -50; continue; } while (t < DUR && beamAz(t) < az) t += .002; o[i] = t >= DUR ? 60 : t; } return o; })();
const tcAt = az => { const u = clamp((az - AZ0) / (AZ1 - AZ0)) * (TCN - 1), i = Math.floor(u); return mix(tcTable[i], tcTable[Math.min(i + 1, TCN - 1)], u - i); };
const bearing = p => Math.atan2(p[2] - LAMP[2], p[0] - LAMP[0]);

// ---- ground --------------------------------------------------------------
const HT = -55 * RAD, HU = [Math.cos(HT), 0, -Math.sin(HT)], HN = [Math.sin(HT), 0, Math.cos(HT)], HQ = Q.axis([0, 1, 0], HT);
const house = (x, y, z) => [HU[0] * x + HN[0] * z, y, HU[2] * x + HN[2] * z];
const toHouse = p => [p[0] * HU[0] + p[2] * HU[2], p[1], p[0] * HN[0] + p[2] * HN[2]];
const smax = (a, b, k) => { const h = clamp(.5 + .5 * (a - b) / k); return mix(b, a, h) + k * h * (1 - h); };
const pathX = z => -3.5 + .75 * Math.sin((z - 4.5) * .42);
function terrain(x, z) {
  const blob = (cx, cz, rx, rz, top, slope, drop) => { const a = Math.atan2(z - cz, x - cx), w = 1 + .16 * noise(Math.cos(a) * 1.7 + cx, Math.sin(a) * 1.7 + cz, 3.3) + .06 * noise(Math.cos(a) * 5 + cx, Math.sin(a) * 5, 1.3); const d = Math.hypot((x - cx) / rx, (z - cz) / rz) / w, e = (1 - d) * Math.min(rx, rz); return top - drop * (1 - sstep(-slope, slope * .35, e)); };
  let h = blob(3, 3, 13.5, 11.5, 0, 5.5, 7);
  h = smax(h, blob(-1, 17, 22, 13, .1, 5, 7), 1.2);
  h = smax(h, blob(-19.5, -10, 6.2, 5.6, 1.15, 4.5, 8.5), .8);
  const L = toHouse([x, 0, z]), flat = sstep(0, 2.5, Math.max(Math.abs(L[0] - .2) - 4.4, Math.abs(L[2] - 2) - 4.8));
  const fl2 = sstep(1.5, 3.5, Math.hypot(x - TOWER[0], z - TOWER[2]));
  const k = Math.min(flat, fl2), steep = clamp(-h * .6, 0, 1);
  h += k * (.20 * noise(x * .28, 1, z * .28) + .09 * noise(x * .8, 4, z * .8)) + k * (.25 + steep) * (.16 * noise(x * 1.7, 7, z * 1.7) + .10 * (1 - Math.abs(noise(x * 1.1, 9, z * 1.1)) * 2));
  const cliff = clamp(sstep(-9.5, -12, x) * 1.2 * fl2 + steep * .9); // limestone ledges
  if (cliff > 0) { const q = h * 1.9 + .8 * noise(x * .33, 3, z * .33) + .25 * noise(x * 1.3, 5, z * 1.3), f = Math.floor(q), led = (f + sstep(.52, .95, q - f) - .8 * noise(x * .33, 3, z * .33)) / 1.9; h = mix(h, led + .16 * noise(x * .9, 2, z * .9), cliff * .8); }
  const pd = Math.abs(x - pathX(z)); if (z > 5 && flat > 0) h -= .05 * (1 - sstep(.3, .8, pd)) * flat;
  return h;
}
const normalAt = (x, z) => { const e = .15; return V.norm([terrain(x - e, z) - terrain(x + e, z), 2 * e, terrain(x, z - e) - terrain(x, z + e)]); };

// ---- instance lists ------------------------------------------------------
const ISTRIDE = 28;
const shuffled = i => { const r = rng(3), n = i.n, d = i.d; for (let a = n - 1; a > 0; a--) { const b = Math.floor(r() * (a + 1)); for (let k = 0; k < ISTRIDE; k++) [d[a * ISTRIDE + k], d[b * ISTRIDE + k]] = [d[b * ISTRIDE + k], d[a * ISTRIDE + k]]; } return i; };
class Inst {
  constructor() { this.d = []; this.n = 0; }
  // a: pose in the light, b: pose in the dark
  add({ p, q = Q.id, s = [1, 1, 1], delay = 0, seed = Math.random(), pb = null, qb = null, out = 0, sb = 1, lift = .25, dur = .6, k = 0, c = [1, 1, 1], f = 0 }) {
    const still = !pb && sb === 1;
    this.d.push(...p, delay, ...q, ...s, seed, ...(pb || p), out, ...(qb || q), sb, lift, still ? -1 : dur, k, ...c, f); this.n++;
  }
}
const world = (() => {
  const R = rng(20261), D = []; // D: draws
  const draw = (mat, mesh, inst, o = {}) => D.push({ mat, mesh, inst, lamp: true, moon: true, sky: true, rsm: false, ...o });
  const one = (o = {}) => { const i = new Inst(); i.add({ p: [0, 0, 0], seed: 0, ...o }); return i; };
  const ground = (x, z) => terrain(x, z);

  // terrain mesh, finer near the house and the camera
  {
    const m = new Mesh(), N = 230, warpAxis = (t, c, lo, hi) => { const s = t * 2 - 1, e = s * (.32 + .68 * s * s); return c + (e < 0 ? e * (c - lo) : e * (hi - c)); };
    for (let j = 0; j <= N; j++) for (let i = 0; i <= N; i++) { const x = warpAxis(i / N, -3, -32, 30), z = warpAxis(j / N, 5, -22, 30); m.v([x, ground(x, z), z], normalAt(x, z)); }
    for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const a = j * (N + 1) + i; m.quad(a, a + N + 1, a + N + 2, a + 1); }
    draw('GROUND', m, one(), { rsm: true });
  }

  // ---- the house ----
  const LX = 7, LZ = 4.5, H = 3, RISE = 1.35, TH = .5, hx = LX / 2, hz = LZ / 2;
  const walls = [ // origin, direction, outward normal, length, openings [s0,s1,y0,y1], what still stands
    { o: [-hx, hz], d: [1, 0], n: [0, 1], L: LX, op: [[3.05, 4.05, 0, 2.15], [1.0, 1.85, .95, 2.05], [5.25, 6.1, .95, 2.05]], st: s => s < 2.9 ? .55 + .55 * Math.abs(noise(s * 1.3, 3, 1)) * 2 : s < 4.2 ? .2 : mix(.9, 2.95, sstep(4.3, 6.9, s)) + .3 * noise(s * 2.3, 5, 1) },
    { o: [hx, hz], d: [0, -1], n: [1, 0], L: LZ, gable: 1, op: [[1.75, 2.75, 1.0, 2.15]], st: s => s < 3.1 ? 3.15 + .55 * sstep(.3, 1.9, s) + .25 * noise(s * 2, 7, 1) : mix(2.9, 1.1, sstep(3.1, 4.4, s)) + .2 * noise(s * 3, 7, 1) },
    { o: [hx, -hz], d: [-1, 0], n: [0, -1], L: LX, op: [], st: s => 1.0 + .7 * noise(s * .9, 2, 8) + .5 * sstep(5, 7, s) },
    { o: [-hx, -hz], d: [0, 1], n: [-1, 0], L: LZ, gable: 1, op: [], st: s => 1.9 + .9 * noise(s * .8, 1, 4) },
  ];
  const stones = [0, 1, 2, 3, 4].map(() => new Inst()), gableH = (w, s) => w.gable ? H + RISE * (1 - Math.abs(s - w.L / 2) / (w.L / 2)) : H;
  const stoneTint = () => { const g = R.r(.72, 1.12), w = R.n(); return [g * (1 + .07 * w), g, g * (1 - .09 * w)]; };
  const heap = (lx, lz) => { const dx = Math.max(Math.abs(lx) - hx, 0), dz = Math.max(Math.abs(lz) - hz, 0); return .34 * Math.exp(-(dx + dz) * 1.5) * (1 + .5 * noise(lx * .8, lz * .8, 2)); };
  for (const [wi, w] of walls.entries()) {
    const rows = Math.ceil((H + (w.gable ? RISE : 0)) / .27);
    for (let r = 0; r < rows; r++) {
      const y = (r + .5) * .27; let s = (r % 2 ? -.12 : 0) + R.r(-.08, .08);
      while (s < w.L) {
        const len = R.r(.3, .62); let a = Math.max(s, 0), b = Math.min(s + len, w.L); s += len;
        for (const [o0, o1, y0, y1] of w.op) if (y > y0 - .11 && y < y1 + .06) { if (a >= o0 && b <= o1) b = a; else if (a < o0 && b > o0) b = o0; else if (a < o1 && b > o1) a = o1; }
        if (b - a < .1) continue; const c = (a + b) / 2; if (y + .12 > gableH(w, c) + (w.gable ? 0 : .1)) continue;
        const inn = TH / 2, px = w.o[0] + w.d[0] * c - w.n[0] * inn, pz = w.o[1] + w.d[1] * c - w.n[1] * inn;
        const along = w.d[0] ? 0 : PI / 2, q = Q.mul(HQ, Q.axis([0, 1, 0], along));
        const base = { p: house(px, y, pz), q, s: [(b - a) * 1.09, .27 * 1.12, TH * R.r(.95, 1.12)], c: stoneTint(), seed: R() };
        if (y < w.st(c)) stones[Math.floor(R() * 5)].add({ ...base, s: V.mul(base.s, 1) });
        else {
          const side = R() < .68 ? 1 : -1, off = side * Math.abs(R.n()) * 1.5 + side * .35, lx = px + w.n[0] * off + R.n() * .5, lz = pz + w.n[1] * off + R.n() * .5, wp = house(lx, 0, lz), gy = ground(wp[0], wp[2]);
          stones[Math.floor(R() * 5)].add({ ...base, pb: [wp[0], gy + .07 + heap(lx, lz) * R(), wp[2]], qb: Q.rand(R), delay: y * .17 + R() * .14, out: .30 - y * .05 + R() * .16, dur: .62, lift: .22 });
        }
      }
    }
  }
  for (const s of [-.27, .27]) stones[1].add({ p: house(hx - .24, .895, s), q: HQ, s: [.56, .17, .60], c: [1.05, 1.03, .98], seed: .3 + s });
  const stoneMeshes = [1, 2, 3, 4, 5].map(blockStone); stones.forEach((s, i) => draw('STONE', stoneMeshes[i], s, { rsm: false }));
  // small rubble, always there
  { const ch = [new Inst(), new Inst()]; for (let k = 0; k < 560; k++) { const w = walls[Math.floor(R() * 4)], c = R() * w.L, off = R.n() * 2.3, lx = w.o[0] + w.d[0] * c + w.n[0] * off, lz = w.o[1] + w.d[1] * c + w.n[1] * off, p = house(lx, 0, lz), s = .03 + .11 * R() ** 2.5; p[1] = ground(p[0], p[2]) + s * .2; ch[k & 1].add({ p, q: Q.rand(R), s: [s * 1.3, s, s], pb: p, sb: 1, delay: 0, dur: .5, c: stoneTint(), seed: R(), k: 1 }); } draw('STONE', boulder(41, 1), ch[0]); draw('STONE', boulder(42, 1), ch[1]); }

  // whitewash, a skin over the stones
  {
    const m = new Mesh();
    for (const w of walls) {
      const nU = Math.round(w.L / .085), nV = 36, off = .05, P = (s, y, o) => house(w.o[0] + w.d[0] * s + w.n[0] * o, y, w.o[1] + w.d[1] * s + w.n[1] * o), nn = house(w.n[0], 0, w.n[1]);
      // snap grid lines to the openings
      const us = []; for (let i = 0; i <= nU; i++) us.push(-off + (w.L + 2 * off) * i / nU); const vs = []; for (let j = 0; j <= nV; j++) vs.push(j / nV * H);
      for (const o of w.op) for (const e of [o[0], o[1]]) { let b = 0; us.forEach((u, i) => { if (Math.abs(u - e) < Math.abs(us[b] - e)) b = i; }); us[b] = e; }
      for (const o of w.op) for (const e of [o[2], o[3]]) { let b = 0; vs.forEach((u, i) => { if (Math.abs(u - e) < Math.abs(vs[b] - e)) b = i; }); vs[b] = e; }
      const bulge = (s, y) => off + .028 * noise(s * 1.1 + w.L, y * 1.1, 2) + .010 * noise(s * 3.5, y * 3.5, 5) - .05 * Math.exp(-Math.min(s + off, w.L + off - s) * 22);
      const grid = (vv, hgt) => { const o = m.p.length / 3, n = vv.length; for (let j = 0; j < n; j++) for (let i = 0; i <= nU; i++) { const y = hgt ? hgt(us[i], vv[j]) : vv[j]; m.v(P(us[i], y, bulge(us[i], y)), nn, [us[i], y, w.st(us[i]) - .28, 0]); }
        for (let j = 0; j < n - 1; j++) for (let i = 0; i < nU; i++) { const su = (us[i] + us[i + 1]) / 2, sv = (vv[j] + vv[j + 1]) / 2; if (!hgt && w.op.some(q => su > q[0] && su < q[1] && sv > q[2] && sv < q[3])) continue; const a = o + j * (nU + 1) + i; m.quad(a, a + 1, a + nU + 2, a + nU + 1); } };
      grid(vs); if (w.gable) grid([0, .2, .4, .6, .8, 1], (s, t) => H + t * Math.max(0, RISE * (1 - Math.abs(s - w.L / 2) / (w.L / 2))));
      for (const [a, b, c, d] of w.op) { const q = (p0, p1, p2, p3) => { const o = m.v(p0, nn, [0, c, 0, 1]); m.v(p1, nn, [0, c, 0, 1]); m.v(p2, nn, [0, c, 0, 1]); m.v(p3, nn, [0, c, 0, 1]); m.quad(o, o + 1, o + 2, o + 3); }, i = -.34; q(P(a, c, off), P(a, d, off), P(a, d, i), P(a, c, i)); q(P(b, c, i), P(b, d, i), P(b, d, off), P(b, c, off)); q(P(a, d, off), P(b, d, off), P(b, d, i), P(a, d, i)); if (c > 0) q(P(a, c, i), P(b, c, i), P(b, c, off), P(a, c, off)); }
    }
    draw('PLASTER', m.smooth(), one(), { rsm: true });
  }

  // roof: boards, beams, tiles
  const ang = Math.atan2(RISE, hz), eave = .36, slopeL = (hz + eave) / Math.cos(ang), cs = Math.cos(ang), sn = Math.sin(ang);
  const roofP = (x, side, d, up = 0) => house(x, H + RISE - d * sn + up * cs + .06, side * (d * cs + up * sn));
  const roofQ = side => { const z = V.norm(house(0, -sn, side * cs)), y = V.norm(house(0, cs, side * sn)), x = V.cross(y, z); return Q.basis(x, y, z); };
  {
    const m = new Mesh(); for (const side of [1, -1]) { const n = V.norm(house(0, cs, side * sn)), N = 30, o = m.p.length / 3; for (let j = 0; j <= 10; j++) for (let i = 0; i <= N; i++) m.v(roofP(mix(-hx - .28, hx + .28, i / N), side, j / 10 * slopeL, -.02), n, [i / N, j / 10, 0, 0]); for (let j = 0; j < 10; j++) for (let i = 0; i < N; i++) { const a = o + j * (N + 1) + i; m.quad(a, a + 1, a + N + 2, a + N + 1); } }
    draw('BOARDS', m, one(), { rsm: true });
  }
  const box = roundedBox(3, .05), cover = new Inst(), pan = new Inst(), timber = new Inst();
  const scatter = (near) => { const w = walls[Math.floor(R() * 4)], c = R() * w.L, off = R.n() * 1.5; const lx = near ? R.r(-hx, hx) : w.o[0] + w.d[0] * c + w.n[0] * off, lz = near ? R.r(-hz, hz) * 1.1 : w.o[1] + w.d[1] * c + w.n[1] * off, p = house(lx, 0, lz); p[1] = ground(p[0], p[2]) + .05 + heap(lx, lz) * .8; return p; };
  const COL = 32, ROW = 9, pitch = (LX + .56) / COL;
  for (const side of [1, -1]) for (let i = 0; i < COL; i++) for (let j = 0; j < ROW; j++) for (const t of [0, 1]) {
    const x = -hx - .28 + (i + (t ? .5 : 1)) * pitch, d = j * (slopeL - .42) / (ROW - 1) + R.n() * .012, q = Q.mul(roofQ(side), Q.axis([R.n() * .3, 1, R.n() * .3], R.n() * .035)), g = R.r(.72, 1.15), hot = R.n() * .1;
    const keep = R() < .34; (t ? pan : cover).add({ p: roofP(x, side, d, t ? .035 : .075), q, s: [1, 1, 1], c: [g * (1 + hot), g, g * (1 - hot)], seed: R(), pb: scatter(R() < .5), qb: Q.mul(Q.axis([0, 1, 0], R() * TAU), Q.axis([R.n(), 0, R.n()], R() * 1.3)), sb: keep ? 1 : 0, delay: .98 + (ROW - j) * .032 + R() * .1, out: R() * .2 + j * .012, dur: .5, lift: .5 });
  }
  for (let i = 0; i < 19; i++) cover.add({ p: house(mix(-hx - .3, hx - .1, i / 18), H + RISE + .15, 0), q: Q.mul(HQ, Q.axis([0, 1, 0], PI / 2)), s: [1.15, 1.15, 1.08], c: [.95, .9, .86], seed: R(), pb: scatter(1), qb: Q.rand(R), sb: i % 4 ? 0 : 1, delay: 1.30 + i * .012, out: R() * .1, dur: .45, lift: .5 });
  draw('TILE', barrelTile(.098, .116, .43, .016, true), cover); draw('TILE', barrelTile(.112, .098, .43, .016, false), pan);
  const WOOD = [.50, .36, .24], GREY = [.34, .31, .28], BLUE = [.10, .27, .47];
  const beam = (a, b, t, o) => { const d = V.sub(b, a), L = V.len(d), z = V.mul(d, 1 / L), x = V.norm(V.cross([0, 1, .01], z)), y = V.cross(z, x); return { p: V.mix(a, b, .5), q: Q.basis(x, y, z), s: [t, t, L], ...o }; };
  const leanList = [[[-2.2, .1, .8], [-1.0, 1.35, -1.9]], [[.3, .15, .9], [1.9, 1.9, -1.8]], [[2.4, .1, -.9], [3.2, 2.6, .9]], [[-3.0, .12, 2.9], [-.9, .45, 2.3]], [[1.0, .2, 3.1], [2.6, .32, 2.4]], [[-.6, .5, -.5], [1.9, .3, .6]]];
  let li = 0; for (let i = 0; i <= 10; i++) for (const side of [1, -1]) { const x = mix(-hx + .15, hx - .15, i / 10), a = roofP(x, side, 0, -.14), b = roofP(x, side, slopeL - .05, -.14), A = beam(a, b, .1, {}); let B = {}; if (li < leanList.length && (i * 2 + (side > 0)) % 3 == 1) { const [e, f] = leanList[li++], bb = beam(house(...e), house(...f), .1, {}); B = { pb: bb.p, qb: bb.q, sb: 1 }; } else B = { pb: scatter(1), qb: Q.rand(R), sb: 0 }; timber.add({ ...A, ...B, c: WOOD, k: 0, seed: R(), delay: .70 + i * .01, out: .05 + R() * .15, dur: .5, lift: .3 }); }
  timber.add({ ...beam(house(-hx, H + RISE - .22, 0), house(hx, H + RISE - .22, 0), .15, {}), pb: house(.2, .55, -.4), qb: Q.mul(HQ, Q.mul(Q.axis([0, 1, 0], PI / 2 + .22), Q.axis([1, 0, 0], .10))), sb: 1, c: WOOD, seed: .3, delay: .6, out: .1, dur: .55, lift: .2 });
  // lintels
  timber.add({ p: house(hx - .12, 2.22, 0), q: HQ, s: [.3, .14, 1.45], c: GREY, seed: .7 });
  for (const s of [3.55, 1.425, 5.675]) timber.add({ p: house(-hx + s, 2.13, hz - .1), q: HQ, s: [1.3, .12, .22], c: WOOD, seed: R(), pb: scatter(0), qb: Q.rand(R), sb: s > 5 ? 1 : 0, delay: .5, dur: .5 });
  // door and shutters, frames
  const paint = (x, y, z, sx, sy, sz, o = {}) => timber.add({ p: house(x, y, z), q: Q.mul(HQ, o.q || Q.id), s: [sx, sy, sz], c: o.c || BLUE, f: 1, seed: o.seed ?? R(), pb: o.pb || house(x + R.n() * .6, .1, z + .7 + R() * .8), qb: o.qb || Q.rand(R), sb: o.sb ?? 0, delay: o.delay ?? 1.0, out: o.out ?? .12, dur: .5, lift: .15 });
  for (let k = 0; k < 2; k++) for (let b = 0; b < 4; b++) paint(-hx + 3.11 + k * .5 + b * .118 + .03, 1.06, hz - .12, .114, 2.1, .05, { seed: k * .2 + b * .07, delay: .95 + b * .03 + k * .05, sb: k == 0 ? 1 : 0, pb: house(-.9 + b * .12, .16 + b * .004, hz + .95 + b * .02), qb: Q.mul(HQ, Q.mul(Q.axis([0, 1, 0], .5), Q.axis([1, 0, .2], 1.47))) });
  for (const y of [.35, 1.75]) for (let k = 0; k < 2; k++) paint(-hx + 3.305 + k * .5, y, hz - .085, .46, .09, .035, { delay: 1.1 });
  const WHITE = [.80, .78, .72];
  for (const c of [1.425, 5.675]) { const cx = -hx + c; for (const s of [-1, 1]) { for (let b = 0; b < 3; b++) paint(cx + s * (.455 + .08 + b * .135), 1.5, hz + .085, .13, 1.12, .035, { delay: 1.0 + b * .03, seed: b * .1 + s }); paint(cx + s * .67, 1.15, hz + .11, .40, .06, .03, { delay: 1.1 }); paint(cx + s * .67, 1.85, hz + .11, .40, .06, .03, { delay: 1.1 }); paint(cx + s * .395, 1.5, hz - .13, .06, 1.1, .06, { c: BLUE }); } for (const y of [.98, 1.5, 2.02]) paint(cx, y, hz - .13, .85, .05, .06); paint(cx, 1.5, hz - .13, .04, 1.1, .05); paint(cx, .93, hz + .05, 1.0, .07, .26, { c: WHITE }); }
  // the gable window stays once it has come back
  const stay = { out: 90, sb: 0 }; const wz = 0, wx = hx + .012;
  const gw = (y, z, sx, sy, sz, o = {}) => paint(wx + (o.dx || 0), y, z, sx, sy, sz, { delay: .9, ...stay, pb: house(wx + (o.dx || 0), y, z), qb: HQ, ...o });
  for (const s of [-1, 1]) gw(1.575, s * .47, .07, 1.15, .07); for (const y of [1.03, 1.72, 2.12]) gw(y, 0, .07, .06, 1.0); gw(1.575, 0, .06, 1.1, .045);
  draw('WOOD', box, timber);
  { const m = new Mesh(), P = (y, z) => m.v(house(wx - .05, y, z), house(1, 0, 0), [z / .5, (y - 1) / 1.15 * 2 - 1, 0, 0]); const a = P(1.03, .465), b = P(1.03, -.465), c = P(2.11, -.465), d = P(2.11, .465); m.quad(a, b, c, d); draw('GLOW', m, one(), { lamp: false, moon: false, sky: false }); }
  { const m = new Mesh(); for (const c of [1.425, 5.675]) { const cx = -hx + c, P = (x, y) => m.v(house(cx + x, y, hz - .17), house(0, 0, 1), [x / .42, (y - .95) / 1.1 * 2 - 1, 1, 0]); const a = P(-.42, .95), b = P(.42, .95), d = P(.42, 2.05), e = P(-.42, 2.05); m.quad(a, b, d, e); } draw('GLOW', m, one(), { lamp: false, moon: false, sky: false }); }
  // chimney
  { const c = new Inst(); for (let r = 0; r < 9; r++) for (let k = 0; k < 2; k++) { const y = H + .55 + r * .17; c.add({ p: house(-1.9 + (r % 2 ? k * .25 - .125 : 0), y, -.9 + (r % 2 ? 0 : k * .25 - .125)), q: r % 2 ? HQ : Q.mul(HQ, Q.axis([0, 1, 0], PI / 2)), s: [.27, .18, .5], c: [1, 1, 1], seed: R(), pb: scatter(1), qb: Q.rand(R), sb: 0, delay: .9 + r * .03, out: 0, dur: .5, lift: .3, k: 2 }); } draw('STONE', stoneMeshes[2], c); }

  // ---- table under the tree ----
  const T0 = [1.15, 3.75], TY = .74, tq = Q.mul(HQ, Q.axis([0, 1, 0], .22)), tp = house(T0[0], 0, T0[1]); tp[1] = ground(tp[0], tp[2]);
  const group = (inst, parts, a, qa, b, qb, o) => { for (const g of parts) inst.add({ p: V.add(a, Q.rot(qa, g.p)), q: Q.mul(qa, g.q || Q.id), s: g.s, pb: g.pb || V.add(b, Q.rot(qb, g.p)), qb: g.qb || Q.mul(qb, g.q || Q.id), c: g.c || WOOD, f: g.f || 0, seed: R(), dur: .75, lift: .12, ...o }); };
  const fur = new Inst();
  const tparts = [{ p: [0, TY - .02, 0], s: [1.5, .04, .9] }, { p: [0, TY - .09, .36], s: [1.3, .1, .04] }, { p: [0, TY - .09, -.36], s: [1.3, .1, .04] }]; for (const sx of [-1, 1]) for (const sz of [-1, 1]) tparts.push({ p: [sx * .64, TY / 2 - .04, sz * .36], s: [.07, TY - .06, .07] });
  const fallen = Q.mul(tq, Q.mul(Q.axis([0, 1, 0], -.35), Q.axis([0, 0, 1], -.33))); // one pair of legs gone, the top slid down
  tparts[5].pb = V.add(tp, house(.7, .06, .7)); tparts[5].qb = Q.mul(HQ, Q.axis([0, 0, 1], 1.5)); tparts[6].pb = V.add(tp, house(1.0, .06, -.2)); tparts[6].qb = Q.mul(HQ, Q.mul(Q.axis([0, 1, 0], .9), Q.axis([1, 0, 0], 1.52)));
  group(fur, tparts, tp, tq, V.add(tp, [0, -.17, 0]), fallen, { delay: .05, out: .25, sb: 1 });
  const chair = [{ p: [0, .45, 0], s: [.42, .05, .40], c: [.80, .63, .36], f: 0 }]; for (const sx of [-1, 1]) { chair.push({ p: [sx * .18, .22, .17], s: [.04, .45, .04], f: 1, c: BLUE }, { p: [sx * .18, .47, -.18], s: [.04, .95, .04], f: 1, c: BLUE }, { p: [sx * .18, .2, 0], s: [.025, .03, .36], f: 1, c: BLUE }); } for (const y of [.62, .76, .9]) chair.push({ p: [0, y, -.18], s: [.36, .055, .025], f: 1, c: BLUE }); chair.push({ p: [0, .16, .17], s: [.36, .03, .025], f: 1, c: BLUE });
  const seat = (x, z, yaw, b, sb, delay) => { const a = V.add(tp, Q.rot(tq, [x, 0, z])); a[1] = ground(a[0], a[2]); const pb = house(...b.p); pb[1] += ground(pb[0], pb[2]); group(fur, chair, a, Q.mul(tq, Q.axis([0, 1, 0], yaw)), pb, Q.mul(HQ, b.q), { delay, out: .3, sb }); };
  seat(-.45, -.78, .1, { p: [.3, .2, 3.1], q: Q.mul(Q.axis([0, 1, 0], .9), Q.axis([1, 0, 0], -1.5)) }, 1, .1);
  seat(.5, -.80, -.15, { p: [2.9, .1, 3.0], q: Q.id }, 0, .18);
  seat(1.15, .12, -PI / 2 + .25, { p: [3.4, .2, 4.7], q: Q.mul(Q.axis([0, 1, 0], 2.1), Q.axis([0, 0, 1], 1.45)) }, 1, .22);
  seat(-.25, 1.02, PI - .35, { p: [1.3, .1, 5.3], q: Q.id }, 0, .2);
  draw('WOOD', box, fur);
  { // cloth: rest shape in the mesh, the unfolding is in the shader
    const m = new Mesh(), nx = 74, nz = 54, hw = .76, hd = .46, drop = .30; for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) { const u = mix(-hw - drop, hw + drop, i / nx), w = mix(-hd - drop, hd + drop, j / nz), ox = Math.max(Math.abs(u) - hw, 0), oz = Math.max(Math.abs(w) - hd, 0), h = Math.max(ox, oz), corner = Math.min(ox, oz), fl = Math.min(h / drop, 1), fold = .030 * fl * Math.sin((ox > oz ? w : u) * 21 + (ox > oz ? 2 : 0) + Math.sign(ox > oz ? u : w)) + .02 * fl; const sx = Math.sign(u), sz = Math.sign(w); const x = sx * Math.min(Math.abs(u), hw) + (ox > 0 ? sx * (.012 + (ox >= oz ? fold : 0) + corner * .35) : 0), z = sz * Math.min(Math.abs(w), hd) + (oz > 0 ? sz * (.012 + (oz > ox ? fold : 0) + corner * .35) : 0); m.v([x, TY + .012 - h * .98, z], [0, 1, 0], [u, w, h / drop, 0]); } for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i; m.quad(a, a + nx + 1, a + nx + 2, a + 1); }
    draw('CLOTH', m.smooth(), one({ p: tp, q: tq, pb: tp, sb: 1, dur: .7, delay: .3 }), { rsm: true });
  }
  const on = (x, z, o) => ({ p: V.add(tp, Q.rot(tq, [x, TY + .022 + (o.y || 0), z])), q: Q.mul(tq, o.q || Q.id), s: o.s || [1, 1, 1], c: o.c || [1, 1, 1], f: o.f ?? .3, seed: R(), pb: V.add(tp, house(R.n() * 1.2, .06, R.n() * 1.1)), qb: Q.rand(R), sb: o.sb || 0, delay: o.delay ?? .85, out: .1, dur: .42, lift: .22 });
  const put = (mesh, list, mat = 'CERAMIC') => { const i = new Inst(); list.forEach(l => i.add(l)); draw(mat, mesh, i); };
  put(lathe(hardProfile([[.001, .004], [.06, .004], [.085, .012], [.125, .026], [.122, .032], [.08, .018], [.001, .014]], .004), 32), [[-.45, -.2], [.42, -.2], [-.3, .24], [.5, .16]].map(([x, z], i) => on(x, z, { c: [.84, .83, .78], delay: .8 + i * .07, sb: i == 2 ? 1 : 0 })));
  put(lathe(hardProfile([[.001, 0], [.05, 0], [.062, .02], [.07, .09], [.055, .17], [.034, .22], [.036, .26], [.046, .28], [.042, .28], [.03, .25], [.001, .24]], .004), 28), [on(.06, -.04, { c: [.62, .30, .18], delay: .98 })]);
  put(lathe(hardProfile([[.001, 0], [.026, 0], [.033, .09], [.031, .09], [.024, .01], [.001, .01]], .002), 18), [[-.24, -.16], [.24, -.22], [-.1, .27], [.3, .22]].map(([x, z], i) => on(x, z, { c: [.55, .62, .60], f: .8, delay: .95 + i * .05 })));
  put(boulder(77, 3), [on(-.12, .08, { y: .05, s: [.34, .15, .2], c: [.62, .38, .17], f: 0, delay: 1.05 })]);
  put(lathe(hardProfile([[.001, 0], [.06, 0], [.07, .015], [.14, .07], [.136, .074], [.07, .022], [.001, .02]], .004), 30), [on(.28, .05, { c: [.20, .36, .46], delay: .9 })]);
  { const L = []; for (const [x, y, z] of [[.24, .07, .02], [.32, .07, .03], [.27, .07, .1], [.28, .12, .05]]) L.push(on(x, z, { y, s: [.085, .075, .075], q: Q.rand(R), c: [.92, .66, .10], f: 0, delay: 1.1 + R() * .1 })); put(boulder(78, 3), L); }
  // pots by the door and the corner, with red flowers
  { const pot = lathe(hardProfile([[.001, 0], [.13, 0], [.19, .28], [.21, .29], [.215, .34], [.185, .345], [.17, .29], [.001, .27]], .01), 26), L = [], F = new Inst(), G = new Inst(); for (const [x, z, s, yaw] of [[.68, 2.72, 1, 1.5], [-.9, 2.7, .8, .3], [3.95, 1.15, 1.25, 0], [3.9, -1.25, .9, 2]]) { const p = house(x, 0, z); p[1] = ground(p[0], p[2]); L.push({ p, q: HQ, s: [s, s, s], c: [.58, .29, .17], f: 0, seed: R(), pb: V.add(p, [.1, .16 * s, .05]), qb: Q.mul(Q.axis([0, 1, 0], yaw), Q.axis([1, 0, 0], 1.45)), sb: x > 3 || x < 0 ? 1 : 0, delay: .5, out: .2, dur: .5 }); for (let k = 0; k < 26; k++) { const a = R() * TAU, r = Math.sqrt(R()) * .2 * s, h = R(), q = V.add(p, [Math.cos(a) * r, (.36 + h * .26) * s, Math.sin(a) * r]), o = { p: q, q: Q.rand(R), seed: R(), pb: V.add(q, [0, -.3, 0]), sb: 0, delay: .9 + h * .2, out: R() * .1, dur: .4, lift: 0 }; (k % 3 ? G : F).add({ ...o, s: k % 3 ? [.15, .15, .15] : [.11, .11, .11], c: k % 3 ? [.22, .30, .10] : [.72, .06, .05] }); } } put(pot, L); draw('LEAF', flowerCluster(5, 4, true), G); draw('LEAF', flowerCluster(6, 4, false), F); }

  // ---- the almond tree ----
  const TR = [-7.15, 0, 2.0]; TR[1] = ground(TR[0], TR[2]) - .05; const twigs = [], bark = new Mesh();
  {
    const r = rng(TREE_SEED);
    const grow = (p, d, rad, len, lvl, sway) => {
      const n = lvl == 0 ? 6 : 5, path = [p], rr = [rad], sw = [sway]; let q = p, dir = d; const r1 = rad * (lvl == 0 ? .68 : .55);
      for (let k = 1; k <= n; k++) { dir = V.norm(V.add(dir, [r.n() * .26, r.n() * .18 + (lvl ? .05 : .03), r.n() * .26])); q = V.mad(q, dir, len / n); path.push(q); rr.push(mix(rad, r1, k / n) * (1 + .1 * r.n())); sw.push(sway + k / n * .16 * (lvl + .3)); if (lvl >= 3) twigs.push({ p: q, d: dir, sw: sw[k] }); }
      if (lvl == 0) { rr[0] *= 1.5; rr[1] *= 1.12; } tube(bark, path, rr, lvl < 2 ? 12 : lvl < 4 ? 7 : 4, sw); if (lvl >= 5) return;
      const kids = lvl == 0 ? 4 : lvl < 3 ? 3 : 2 + (r() < .5 ? 1 : 0), ph = r() * TAU, [x, , z] = M.basis(dir), y = V.cross(z, x);
      for (let c = 0; c < kids; c++) { const a = ph + c / kids * TAU + r.n() * .5, sp = (lvl == 0 ? .75 : .6) * r.r(.7, 1.25), nd = V.norm(V.add(V.mul(dir, Math.cos(sp)), V.mul(V.add(V.mul(x, Math.cos(a)), V.mul(y, Math.sin(a))), Math.sin(sp)))); const at = c == 0 ? n : Math.max(2, n - Math.floor(r() * 3)); grow(path[at], nd, rr[at] * (lvl < 3 ? .74 : .62), len * (lvl == 0 ? .72 : .76) * r.r(.8, 1.12), lvl + 1, sw[at]); }
    };
    grow(TR, V.norm([.14, 1, .04]), .165, 1.42, 0, 0);
  }
  draw('BARK', bark, one());
  {
    const r = rng(99), B = [0, 1, 2].map(() => new Inst()), G = new Inst(), P = [];
    for (const t of twigs) for (let k = 0; k < 4; k++) { const q = V.add(t.p, [r.n() * .13, r.n() * .11 + .02, r.n() * .13]), s = r.r(.11, .22), o = { p: q, q: Q.rand(r), s: [s, s, s], seed: r(), pb: V.add(q, [.05, -.25, .03]), sb: 0, delay: .25 + (q[1] - TR[1]) * .11 + r() * .28, out: .08 + r() * .4, dur: .5, lift: 0, k: t.sw }; if (bearing(q) < 41 * RAD && q[1] < 3.15) continue; if (r() < .17) G.add({ ...o, c: [.30, .36, .12] }); else { const pk = r(); B[Math.floor(r() * 3)].add({ ...o, c: [.90, mix(.77, .56, pk * pk), mix(.76, .62, pk * pk)] }); } if (r() < .12) P.push(q); }
    B.forEach((b, i) => draw('LEAF', flowerCluster(10 + i, 5, false), shuffled(b), { thin: 1 })); draw('LEAF', flowerCluster(20, 4, true), G, { thin: 1 }); world_petals = P;
  }

  // ---- lighthouse ----
  {
    const m = lathe(hardProfile([[1.72, -1.2], [1.62, .0], [1.5, .25], [1.02, 6.9], [1.12, 7.0], [1.42, 7.12], [1.42, 7.26], [.92, 7.27], [.90, 7.62], [.001, 7.62]], .03), 56); draw('TOWER', m, one({ p: TOWER }), { lamp: false });
    const roof = lathe(hardProfile([[.86, 8.84], [1.04, 8.86], [1.0, 8.98], [.55, 9.45], [.16, 9.72], [.13, 9.85], [.17, 9.95], [.10, 10.07], [.02, 10.12], [.02, 10.6], [.001, 10.6]], .02), 40); const ri = new Inst(); ri.add({ p: TOWER, c: [.34, .07, .05], f: .35, seed: 0 }); draw('CERAMIC', roof, ri, { lamp: false });
    const iron = new Inst(), at = (a, r, y) => V.add(TOWER, [Math.cos(a) * r, y, Math.sin(a) * r]), dark = [.05, .055, .06]; const N = 18; for (let k = 0; k < N; k++) { const a = k / N * TAU, b = (k + 1) / N * TAU; iron.add({ p: at(a, 1.36, 7.72), q: Q.id, s: [.035, .95, .035], c: dark, f: 1, seed: k }); for (const y of [7.55, 7.86, 8.18]) iron.add({ ...beam(at(a, 1.36, y), at(b, 1.36, y), .028, {}), c: dark, f: 1, seed: k }); } for (let k = 0; k < 10; k++) { const a = k / 10 * TAU + .2; iron.add({ p: at(a, .82, 8.22), s: [.05, 1.25, .05], q: Q.axis([0, 1, 0], -a), c: dark, f: 1, seed: k }); }
    const fa = Math.atan2(1, .62); iron.add({ p: at(fa, 1.53, 1.0), q: Q.axis([0, 1, 0], PI / 2 - fa), s: [.85, 1.9, .2], c: BLUE, f: 1, seed: .1 }); for (const [y, a] of [[3.3, .1], [5.3, -.25]]) iron.add({ p: at(fa + a, mix(1.5, 1.02, (y - .25) / 6.65) - .04, y), q: Q.axis([0, 1, 0], PI / 2 - fa - a), s: [.34, .55, .14], c: [.03, .035, .05], f: 1, seed: .1 });
    draw('WOOD', box, iron, { lamp: false });
    const lens = lathe([[.001, -.46], [.2, -.44], [.33, -.2], [.36, 0], [.33, .2], [.2, .44], [.001, .46]], 26); draw('LENS', lens, one({ p: LAMP }), { lamp: false, moon: false, sky: false });
  }

  // ---- rocks, grass, flowers ----
  {
    const r = rng(8), B = [0, 1, 2, 3].map(() => new Inst()); const lay = (x, z, s, sink = .28) => { const y = ground(x, z), g = r.r(.75, 1.1); B[Math.floor(r() * 4)].add({ p: [x, y - s * sink + s * .25, z], q: Q.mul(Q.axis([0, 1, 0], r() * TAU), Q.axis([r.n(), 0, r.n()], .5)), s: [s * r.r(.9, 1.5), s * r.r(.6, .95), s * r.r(.8, 1.2)], c: [g, g * .99, g * .95], seed: r() }); };
    let n = 0; for (let k = 0; k < 14000 && n < 250; k++) { const x = r.r(-27, 20), z = r.r(-18, 22), h = ground(x, z); if (h > -.5 || h < -3.1) continue; const d = Math.hypot(x + 4, z - 16); if (r() > (x < 2 ? 1 : .6)) continue; lay(x, z, r.r(.45, 1.9) * (d < 12 ? .7 : 1)); n++; }
    for (let k = 0; k < 70; k++) { const a = r() * TAU, d = r.r(1.9, 6.4); lay(TOWER[0] + Math.cos(a) * d, TOWER[2] + Math.sin(a) * d, r.r(.5, 1.5)); }
    for (let k = 0; k < 46; k++) { const x = r.r(-14, 12), z = r.r(-8, 13), L = toHouse([x, 0, z]); if (Math.abs(L[0]) < 5 && L[2] > -3.4 && L[2] < 7.2) continue; if (ground(x, z) < -.4 || Math.abs(x - pathX(z)) < .7) continue; lay(x, z, r.r(.12, .6), .4); }
    for (const [x, z, q] of [[-.5, 10.9, .7], [.15, 10.5, .45], [-6.2, 9.2, .5], [-1.5, 11.6, .3], [-7.1, 10.1, .8]]) lay(x, z, q, .3);
    for (let z = 6.2; z < 14.5; z += r.r(.25, .6)) for (const sd of [-1, 1]) if (r() < .75) lay(pathX(z) + sd * r.r(.5, .72), z, r.r(.10, .26), .3);
    B.forEach((b, i) => draw('ROCK', boulder(i + 1, 3), b));
  }
  // the old field wall in front of the camera
  {
    const r = rng(31), B = [new Inst(), new Inst(), new Inst()], A = [-10.6, 10.6], E = [-5.55, 12.35], L = Math.hypot(E[0] - A[0], E[1] - A[1]), yaw = Math.atan2(-(E[1] - A[1]), E[0] - A[0]);
    for (let row = 0; row < 6; row++) { let s = r() * .2; const end = L - row * .34 - r() * .3; while (s < end) { const w = r.r(.28, .6), x = mix(A[0], E[0], (s + w / 2) / L), z = mix(A[1], E[1], (s + w / 2) / L), g = r.r(.7, 1.05); if (!(row > 3 && s > 1.6 && s < 2.9)) B[Math.floor(r() * 3)].add({ p: [x + r.n() * .04, ground(x, z) + .08 + row * .205, z + r.n() * .04], q: Q.mul(Q.axis([0, 1, 0], yaw + r.n() * .12), Q.axis([r.n(), 0, r.n()], .1)), s: [w * 1.06, .23 * r.r(.95, 1.2), .46 * r.r(.9, 1.2)], c: [g, g * .98, g * .93], seed: r() }); s += w; } }
    for (let k = 0; k < 16; k++) { const x = E[0] + r.r(-.5, 1.3), z = E[1] + r.r(-.6, .9), s = r.r(.14, .42), g = r.r(.7, 1); B[k % 3].add({ p: [x, ground(x, z) + s * .25, z], q: Q.rand(r), s: [s * 1.3, s * .8, s], c: [g, g, g * .95], seed: r() }); }
    B.forEach((b, i) => draw('STONE', stoneMeshes[i], b));
  }
  {
    const r = rng(55), G = [0, 1, 2].map(() => new Inst()), F = [0, 1].map(() => new Inst()); const cam = [-4.2, 15.6]; let n = 0;
    for (let k = 0; k < 90000 && n < 17000; k++) {
      const x = r.r(-15, 14), z = r.r(-9, 15.2), h = ground(x, z); if (h < -.9) continue; const L = toHouse([x, 0, z]); const inH = Math.abs(L[0]) < hx + .1 && Math.abs(L[2]) < hz + .1, terr = L[0] > -3.9 && L[0] < 4.3 && L[2] > hz && L[2] < 6.1;
      const d = Math.hypot(x - cam[0], z - cam[1]); if (z > 5 && Math.abs(x - pathX(z)) < .42 + .15 * r() && r() < .93) continue; let den = clamp(.42 + 2.1 * noise(x * .38, 2, z * .38) + .8 * noise(x * 1.4, 2, z * 1.4)); den = Math.max(den, .24) * clamp(9 / d, .25, 1) * (1 - sstep(0, -.9, h) * .9); if (inH) den *= .25; if (terr) den *= .05; if (r() > den) continue;
      const s = r.r(.7, 1.3) * (inH ? .8 : 1); G[Math.floor(r() * 3)].add({ p: [x, h - .01, z], q: Q.axis([0, 1, 0], r() * TAU), s: [s, s * r.r(.7, 1.3), s], seed: r(), pb: [x, h - .01, z], sb: 1, dur: .8, delay: r() * .2, out: r() * .25, c: [1, 1, 1] }); n++;
      if (r() < .11 && !inH) F[r() < .45 ? 0 : 1].add({ p: [x + r.n() * .1, h + r.r(.16, .34), z + r.n() * .1], q: Q.axis([r.n(), 0, r.n()], .5), s: [.062, .062, .062], seed: r(), pb: [x, h, z], sb: 0, delay: .35 + r() * .3, out: r() * .2, dur: .5, lift: 0, c: r() < .5 ? [.74, .08, .04] : [.86, .80, .62] });
    }
    G.forEach((g, i) => draw('GRASS', grassTuft(i + 1, 9, .27, .12, .55), g, { moon: false, sky: false, thin: 1 })); F.forEach((f, i) => draw('LEAF', flowerCluster(30 + i, 1, false), f));
    // thorny cushions, the plant of every dry island
    { const Sh = [new Inst(), new Inst()]; let c = 0; const add = (x, z, s) => { const h = ground(x, z); Sh[c++ & 1].add({ p: [x, h - .03, z], q: Q.axis([0, 1, 0], r() * TAU), s: [s, s * r.r(.7, 1), s], seed: r(), pb: [x, h - .03, z], sb: 1, dur: .8, delay: r() * .2, out: r() * .25, c: [1, 1, 1], k: .2 }); };
      for (let k = 0; k < 4000 && c < 150; k++) { const x = r.r(-15, 13), z = r.r(-8, 14), L = toHouse([x, 0, z]), h = ground(x, z); if (h < -1.2 || (Math.abs(L[0]) < 4.9 && L[2] > -3 && L[2] < 6.6) || Math.abs(x - pathX(z)) < .9 || noise(x * .5, 6, z * .5) < .05 || Math.hypot(x + 4.5, z - 15.5) < 2.5) continue; add(x, z, r.r(.5, 1.25)); }
      for (const [x, z, s] of [[-.1, 11.1, 1.25], [.8, 10.4, 1.0], [-1.1, 11.2, .7], [-6.6, 9.6, 1.0], [-5.9, 8.8, .6]]) add(x, z, s);
      Sh.forEach((g, i) => draw('GRASS', cushion(i + 1), g)); }
    // tall dry stalks close to the lens
    const S = new Inst(); for (let k = 0; k < 120; k++) { const right = k > 84, x = right ? r.r(.2, 2.2) : r.r(-9.6, -5.2), z = right ? r.r(11.6, 12.9) : r.r(11.2, 13.1), h = ground(x, z); S.add({ p: [x, h, z], q: Q.axis([0, 1, 0], r() * TAU), s: [1, r.r(.75, 1.25) * (right ? .7 : 1), 1], seed: r(), pb: [x, h, z], sb: 1, dur: .8, c: [1, 1, 1], k: 1 }); } draw('GRASS', grassTuft(9, 5, 1.0, .12, .28, 1.9), S);
  }
  return D;
})();
var world_petals;
