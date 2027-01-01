'use strict';
// ---- small maths ---------------------------------------------------------
const PI = Math.PI, TAU = PI * 2, RAD = PI / 180;
const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
const mix = (a, b, t) => a + (b - a) * t;
const sstep = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const V = {
  add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a, s) => [a[0] * s, a[1] * s, a[2] * s],
  mad: (a, b, s) => [a[0] + b[0] * s, a[1] + b[1] * s, a[2] + b[2] * s],
  dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: a => Math.hypot(a[0], a[1], a[2]),
  norm: a => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; },
  mix: (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)],
};
function rng(seed) {
  let s = seed >>> 0;
  const f = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  f.r = (a, b) => a + (b - a) * f();
  f.n = () => (f() + f() + f() - 1.5) / 1.5;
  return f;
}
// quaternions [x,y,z,w]
const Q = {
  id: [0, 0, 0, 1],
  axis: (a, ang) => { const s = Math.sin(ang / 2), n = V.norm(a); return [n[0] * s, n[1] * s, n[2] * s, Math.cos(ang / 2)]; },
  mul: (a, b) => [
    a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
    a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
    a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
    a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]],
  rot: (q, v) => { const t = V.mul(V.cross(q, v), 2); return V.add(V.add(v, V.mul(t, q[3])), V.cross(q, t)); },
  basis: (x, y, z) => { // columns
    const m00 = x[0], m10 = x[1], m20 = x[2], m01 = y[0], m11 = y[1], m21 = y[2], m02 = z[0], m12 = z[1], m22 = z[2];
    const tr = m00 + m11 + m22; let q;
    if (tr > 0) { const s = Math.sqrt(tr + 1) * 2; q = [(m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, s / 4]; }
    else if (m00 > m11 && m00 > m22) { const s = Math.sqrt(1 + m00 - m11 - m22) * 2; q = [s / 4, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s]; }
    else if (m11 > m22) { const s = Math.sqrt(1 + m11 - m00 - m22) * 2; q = [(m01 + m10) / s, s / 4, (m12 + m21) / s, (m02 - m20) / s]; }
    else { const s = Math.sqrt(1 + m22 - m00 - m11) * 2; q = [(m02 + m20) / s, (m12 + m21) / s, s / 4, (m10 - m01) / s]; }
    return q;
  },
  rand: r => { const a = Q.axis([r() - .5, r() - .5, r() - .5], r() * TAU); return a; },
};
// matrices, column major
const M = {
  mul(a, b) { const o = new Float32Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) { let s = 0; for (let k = 0; k < 4; k++) s += a[k * 4 + r] * b[c * 4 + k]; o[c * 4 + r] = s; } return o; },
  persp(l, r, b, t, n, f) { return new Float32Array([2 * n / (r - l), 0, 0, 0, 0, 2 * n / (t - b), 0, 0, (r + l) / (r - l), (t + b) / (t - b), -(f + n) / (f - n), -1, 0, 0, -2 * f * n / (f - n), 0]); },
  ortho(w, h, n, f) { return new Float32Array([2 / w, 0, 0, 0, 0, 2 / h, 0, 0, 0, 0, -2 / (f - n), 0, 0, 0, -(f + n) / (f - n), 1]); },
  view(e, x, y, z) { return new Float32Array([x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -V.dot(x, e), -V.dot(y, e), -V.dot(z, e), 1]); },
  basis(fwd, up = [0, 1, 0]) { const z = V.mul(V.norm(fwd), -1); let x = V.cross(up, z); if (V.len(x) < 1e-3) x = [1, 0, 0]; x = V.norm(x); return [x, V.cross(z, x), z]; },
};
// gradient noise, tileable when a period is given
const PERM = (() => { const r = rng(77), p = [...Array(256).keys()]; for (let i = 255; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [p[i], p[j]] = [p[j], p[i]]; } return Uint8Array.from([...p, ...p]); })();
const GR = (() => { const r = rng(5), g = new Float32Array(256 * 3); for (let i = 0; i < 256; i++) { const z = r() * 2 - 1, a = r() * TAU, s = Math.sqrt(1 - z * z); g[i * 3] = Math.cos(a) * s; g[i * 3 + 1] = Math.sin(a) * s; g[i * 3 + 2] = z; } return g; })();
function noise(x, y, z, per = 0) {
  let X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z); const fx = x - X, fy = y - Y, fz = z - Z;
  const u = fx * fx * fx * (fx * (fx * 6 - 15) + 10), v = fy * fy * fy * (fy * (fy * 6 - 15) + 10), w = fz * fz * fz * (fz * (fz * 6 - 15) + 10);
  const W = per ? (k => ((k % per) + per) % per) : (k => k & 255);
  const x0 = W(X), x1 = W(X + 1), y0 = W(Y), y1 = W(Y + 1), z0 = W(Z), z1 = W(Z + 1);
  const g = (a, b, c, dx, dy, dz) => { const h = PERM[PERM[PERM[a & 255] + (b & 255)] + (c & 255)] * 3; return GR[h] * dx + GR[h + 1] * dy + GR[h + 2] * dz; };
  return 1.5 * mix(
    mix(mix(g(x0, y0, z0, fx, fy, fz), g(x1, y0, z0, fx - 1, fy, fz), u), mix(g(x0, y1, z0, fx, fy - 1, fz), g(x1, y1, z0, fx - 1, fy - 1, fz), u), v),
    mix(mix(g(x0, y0, z1, fx, fy, fz - 1), g(x1, y0, z1, fx - 1, fy, fz - 1), u), mix(g(x0, y1, z1, fx, fy - 1, fz - 1), g(x1, y1, z1, fx - 1, fy - 1, fz - 1), u), v), w);
}
function fbm(x, y, z, o = 4, per = 0) { let s = 0, a = .5, f = 1; for (let i = 0; i < o; i++) { s += a * noise(x * f, y * f, z * f, per * f); a *= .5; f *= 2; } return s; }

// 64^3 tiling noise: r soft fbm, g finer fbm, b cells, a grain
function noiseVolume() {
  const n = 64, d = new Uint8Array(n * n * n * 4), C = 8, r = rng(9), cells = new Float32Array(C * C * C * 3).map(() => r());
  let k = 0;
  for (let z = 0; z < n; z++) for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const X = x / n, Y = y / n, Z = z / n;
    const a = fbm(X * 4, Y * 4, Z * 4, 4, 4), b = fbm(X * 8 + .3, Y * 8 + .7, Z * 8 + .1, 3, 8);
    let m = 9; const cx = Math.floor(X * C), cy = Math.floor(Y * C), cz = Math.floor(Z * C);
    for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (let l = -1; l < 2; l++) {
      const q = (((cx + i + C) % C) + ((cy + j + C) % C) * C + ((cz + l + C) % C) * C * C) * 3;
      const dx = cx + i + cells[q] - X * C, dy = cy + j + cells[q + 1] - Y * C, dz = cz + l + cells[q + 2] - Z * C; m = Math.min(m, dx * dx + dy * dy + dz * dz);
    }
    d[k++] = clamp(.5 + a * .9) * 255; d[k++] = clamp(.5 + b * .9) * 255; d[k++] = clamp(Math.sqrt(m)) * 255; d[k++] = r() * 255;
  }
  return d;
}
