// ---- renderer ------------------------------------------------------------
const film = (() => {
  const canvas = document.getElementById('c'), gl = canvas.getContext('webgl2', { antialias: false, alpha: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' });
  if (!gl || !(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float'))) return null;
  gl.getExtension('OES_texture_float_linear');
  const sh = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); return s; };
  const pending = [];
  const program = (vs, fs, name) => { const p = gl.createProgram(), a = sh(gl.VERTEX_SHADER, vs), b = sh(gl.FRAGMENT_SHADER, fs); gl.attachShader(p, a); gl.attachShader(p, b); gl.linkProgram(p); const o = { p, a, b, name, u: {} }; pending.push(o); return o; };
  const def = (src, d) => src.replace('#version 300 es\n', '#version 300 es\n' + d.map(x => `#define ${x}\n`).join(''));
  const defsOf = mat => ({ LEAF: ['LEAF', 'POP'], STONE: ['STONE', 'KK'] }[mat] || [mat]);
  const progs = {}, depthP = {}, rsmP = {};
  for (const m of new Set(world.map(d => d.mat))) progs[m] = program(def(VS_COMMON, defsOf(m)), def(FS_MAIN, [m]), m);
  const dk = m => ['PLASTER', 'BOARDS', 'CLOTH', 'LEAF', 'GRASS', 'BARK'].includes(m) ? m : 'PLAIN';
  for (const m of new Set(world.map(d => dk(d.mat)))) depthP[m] = program(def(VS_COMMON, defsOf(m)), def(FS_DEPTH, [m]), 'd' + m);
  for (const m of new Set(world.filter(d => d.rsm).map(d => dk(d.mat)))) rsmP[m] = program(def(VS_COMMON, defsOf(m)), def(FS_RSM, [m]), 'r' + m);
  const P = { sea: program(VS_SEA, FS_SEA, 'sea'), air: program(VS_FULL, FS_AIR, 'air'), comp: program(VS_FULL, FS_COMP, 'comp'), dust: program(VS_DUST, FS_DUST, 'dust'), spray: program(VS_SPRAY, FS_DUST, 'spray'), petal: program(VS_PETAL, FS_PETAL, 'petal'), down: program(VS_FULL, FS_DOWN, 'down'), up: program(VS_FULL, FS_UP, 'up'), fin: program(VS_FULL, FS_FINAL, 'fin') };
  for (const o of pending) { if (!gl.getProgramParameter(o.p, gl.LINK_STATUS)) throw new Error(o.name + ': ' + gl.getShaderInfoLog(o.a) + gl.getShaderInfoLog(o.b) + gl.getProgramInfoLog(o.p)); const n = gl.getProgramParameter(o.p, gl.ACTIVE_UNIFORMS); for (let i = 0; i < n; i++) { const u = gl.getActiveUniform(o.p, i), k = u.name.replace('[0]', ''); o.u[k] = gl.getUniformLocation(o.p, u.name); } }

  // buffers
  const buf = (data, t = gl.ARRAY_BUFFER) => { const b = gl.createBuffer(); gl.bindBuffer(t, b); gl.bufferData(t, data, gl.STATIC_DRAW); return b; };
  const meshVB = new Map();
  for (const d of world) {
    if (!meshVB.has(d.mesh)) { const m = d.mesh; meshVB.set(m, { p: new Float32Array(m.p), n: new Float32Array(m.n), a: new Float32Array(m.a), i: new Uint32Array(m.i) }); }
    const m = meshVB.get(d.mesh); d.vao = gl.createVertexArray(); gl.bindVertexArray(d.vao);
    m.bp ??= buf(m.p); m.bn ??= buf(m.n); m.ba ??= buf(m.a);
    [[m.bp, 3], [m.bn, 3], [m.ba, 4]].forEach(([b, n], i) => { gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, n, gl.FLOAT, false, 0, 0); });
    if (m.bi) gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, m.bi); else m.bi = buf(m.i, gl.ELEMENT_ARRAY_BUFFER);
    buf(new Float32Array(d.inst.d)); for (let k = 0; k < 7; k++) { gl.enableVertexAttribArray(3 + k); gl.vertexAttribPointer(3 + k, 4, gl.FLOAT, false, ISTRIDE * 4, k * 16); gl.vertexAttribDivisor(3 + k, 1); }
    d.count = m.i.length; d.n = d.inst.n; d.from = 99; d.to = -99; for (let k = 0, D = d.inst.d; k < D.length; k += ISTRIDE) { if (D[k + 20] > 0 || D[k + 22] < 0) { d.from = -99; d.to = 99; break; } const az = bearing([D[k], 0, D[k + 2]]); d.from = Math.min(d.from, tcAt(az - W_LIFE) + D[k + 3] - .1); d.to = Math.max(d.to, tcAt(az + W_OUT) + D[k + 15] + 1.6); } d.inst = d.mesh = null;
  }
  // sea: a fan that gets coarser with distance
  const sea = (() => { const v = [], ix = [], A = 260, Rn = 200; for (let j = 0; j <= Rn; j++) { const r = 4 * Math.pow(160, j / Rn); for (let i = 0; i <= A; i++) { const a = -PI / 2 + (i / A - .5) * 2.2; v.push(Math.cos(a) * r, Math.sin(a) * r, 0); } } for (let j = 0; j < Rn; j++) for (let i = 0; i < A; i++) { const a = j * (A + 1) + i; ix.push(a, a + 1, a + A + 2, a, a + A + 2, a + A + 1); } const vao = gl.createVertexArray(); gl.bindVertexArray(vao); buf(new Float32Array(v)); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 0, 0); buf(new Uint32Array(ix), gl.ELEMENT_ARRAY_BUFFER); return { vao, n: ix.length }; })();
  const points = (n, f) => { const d = []; for (let i = 0; i < n; i++) d.push(...f(i)); const vao = gl.createVertexArray(); gl.bindVertexArray(vao); buf(new Float32Array(d)); for (const k of [0, 1]) { gl.enableVertexAttribArray(k); gl.vertexAttribPointer(k, 4, gl.FLOAT, false, 32, k * 16); gl.vertexAttribDivisor(k, 1); } return { vao, n }; };
  const rr = rng(404), spray = (() => { const L = []; for (const [x, z, t, n, k] of [[-13.6, -5.2, .75, 420, .8], [-3.4, -11, 2.92, 2200, 1.6], [-1.0, -11.6, 3.12, 2600, 1.85], [1.8, -11.6, 3.36, 2200, 1.6], [-13.4, -4.6, 6.6, 500, .9], [-7.4, -9.4, 9.9, 800, 1]]) for (let i = 0; i < n; i++) { const a = rr() * TAU, u = rr(), sp = rr.r(.3, 1.9) * k; L.push([x + rr.n() * 1.1, -2.5, z + rr.n() * .5, t + rr() * .30, Math.cos(a) * sp * .8, (2.6 + 5.2 * u * u) * k, Math.sin(a) * sp * .6, rr()]); } return points(L.length, i => L[i]); })(), dust = points(9000, () => [rr(), rr(), rr(), 0, rr(), rr(), rr(), rr()]);
  const petals = points(620, i => { const p = world_petals[Math.floor(rr() * world_petals.length)], to = tcAt(bearing(p) + W_OUT), ti = tcAt(bearing(p) - W_LIFE), late = i % 3 != 0; return [...p, late ? to + rr() * .7 : ti + .9 + rr() * 1.4, rr(), rr(), rr(), late ? 1 : 0]; });
  const empty = gl.createVertexArray();

  // textures
  const tex = (target, fn, filt, wrap = gl.CLAMP_TO_EDGE) => { const t = gl.createTexture(); gl.bindTexture(target, t); fn(); gl.texParameteri(target, gl.TEXTURE_MIN_FILTER, filt); gl.texParameteri(target, gl.TEXTURE_MAG_FILTER, filt === gl.NEAREST ? gl.NEAREST : gl.LINEAR); for (const w of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T, gl.TEXTURE_WRAP_R]) if (w !== gl.TEXTURE_WRAP_R || target === gl.TEXTURE_3D) gl.texParameteri(target, w, wrap); return t; };
  const tN3 = tex(gl.TEXTURE_3D, () => { gl.texImage3D(gl.TEXTURE_3D, 0, gl.RGBA8, 64, 64, 64, 0, gl.RGBA, gl.UNSIGNED_BYTE, noiseVolume()); gl.generateMipmap(gl.TEXTURE_3D); }, gl.LINEAR_MIPMAP_LINEAR, gl.REPEAT);
  const tTc = tex(gl.TEXTURE_2D, () => gl.texImage2D(gl.TEXTURE_2D, 0, gl.R32F, TCN, 1, 0, gl.RED, gl.FLOAT, tcTable), gl.NEAREST);
  const tTer = tex(gl.TEXTURE_2D, () => { const n = 256, d = new Uint16Array(n * n * 1), hf = new Float32Array(1), hi = new Int32Array(hf.buffer); const half = v => { hf[0] = v; const x = hi[0], s = (x >> 16) & 0x8000, e = ((x >> 23) & 255) - 112; if (e <= 0) return s; return s | (e << 10) | ((x >> 13) & 1023); }; for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) d[j * n + i] = half(terrain((i + .5) / n * 80 - 40, (j + .5) / n * 80 - 40)); gl.texImage2D(gl.TEXTURE_2D, 0, gl.R16F, n, n, 0, gl.RED, gl.HALF_FLOAT, d); }, gl.LINEAR);
  const color = (w, h, f = gl.RGBA16F) => tex(gl.TEXTURE_2D, () => gl.texStorage2D(gl.TEXTURE_2D, 1, f, w, h), gl.LINEAR);
  const depthTex = (w, h, cmp) => { const t = tex(gl.TEXTURE_2D, () => gl.texStorage2D(gl.TEXTURE_2D, 1, gl.DEPTH_COMPONENT24, w, h), cmp ? gl.LINEAR : gl.NEAREST); if (cmp) { gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL); } return t; };
  const fbo = (cols, dep) => { const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); cols.forEach((t, i) => gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t, 0)); gl.drawBuffers(cols.length ? cols.map((_, i) => gl.COLOR_ATTACHMENT0 + i) : [gl.NONE]); if (!cols.length) gl.readBuffer(gl.NONE); if (dep) gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, dep, 0); return f; };
  const SL = 2048, SM = 2048, SS = 1024, RS = 64;
  const mk = n => { const t = depthTex(n, n, true); return { t, f: fbo([], t), n }; };
  const shL = mk(SL), shM = mk(SM), shS = mk(SS);
  const rA = tex(gl.TEXTURE_2D, () => gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA16F, RS, RS), gl.NEAREST), rB = tex(gl.TEXTURE_2D, () => gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, RS, RS), gl.NEAREST), rF = fbo([rA, rB], depthTex(RS, RS, false));
  let W = 0, H = 0, T = null;
  function size(w, h) { if (w === W && h === H) return; if (T) { for (const t of T.all) gl.deleteTexture(t); for (const f of T.fb) gl.deleteFramebuffer(f); } W = canvas.width = w; H = canvas.height = h; const col = color(w, h), dep = depthTex(w, h, false), acc = color(w, h), air = color(w >> 1, h >> 1); T = { col, dep, acc, air, fMain: fbo([col], dep), fAcc: fbo([acc]), fAir: fbo([air]), all: [col, dep, acc, air], fb: [], mips: [] }; T.fb.push(T.fMain, T.fAcc, T.fAir); let a = w, b = h; for (let i = 0; i < 7; i++) { a = Math.max(2, a >> 1); b = Math.max(2, b >> 1); const t = color(a, b), f = fbo([t]); T.mips.push({ t, f, w: a, h: b }); T.all.push(t); T.fb.push(f); } }

  // camera: one shot that drifts in
  const cx = pchip([[0, -4.7], [3, -4.55], [7.6, -3.95], [12, -3.35]]), cy = pchip([[0, 2.05], [4, 2.25], [8, 2.6], [12, 2.7]]), cz = pchip([[0, 17.3], [3, 16.9], [7.6, 15.7], [12, 14.2]]);
  const cyaw = pchip([[0, -4], [2.5, -3.8], [7.4, -.6], [9.2, -.2], [12, 6.5]]), cpit = pchip([[0, 1.2], [3, 1.0], [7.5, -1.4], [12, -3.2]]), cfov = pchip([[0, 44], [7.4, 43.5], [12, 38]]);
  function camera(t) { const e = [cx(t), cy(t), cz(t)], y = cyaw(t) * RAD, p = cpit(t) * RAD; const sway = [.012 * Math.sin(t * .9), .010 * Math.sin(t * 1.3 + 1), 0]; const f = [Math.sin(y) * Math.cos(p), Math.sin(p), -Math.cos(y) * Math.cos(p)]; return { e: V.add(e, sway), f, fov: cfov(t) * RAD }; }
  const NEAR = .25, FAR = 700, MOON = V.norm([-.66, .50, -.60]);
  const halton = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
  const dirView = (center, d, w, h, depth) => { const [x, y, z] = M.basis(V.mul(d, -1)); return M.mul(M.ortho(w, h, 1, depth), M.view(V.mad(center, d, depth * .5), x, y, z)); };

  function use(o, S) {
    gl.useProgram(o.p); const u = o.u, t3 = (n, v) => u[n] && gl.uniform3f(u[n], v[0], v[1], v[2]), f1 = (n, v) => u[n] && gl.uniform1f(u[n], v), m4 = (n, v) => u[n] && gl.uniformMatrix4fv(u[n], false, v);
    f1('uT', S.t); f1('uBW', Math.tan(beamWide(S.t) * RAD)); f1('uLampI', S.lamp); f1('uWinI', S.win); f1('uWin2', S.win2); f1('uDust', S.dust); t3('uCam', S.cam); t3('uLamp', S.L); t3('uBF', S.BF); t3('uBR', S.BR); t3('uBU', S.BU); t3('uMoonD', S.moon); t3('uMoonC', [.34, .45, .60]); t3('uSkyD', S.skyD); t3('uWinP', S.winP); t3('uWinN', HU);
    m4('uVP', S.VP); m4('uML', S.ML); m4('uMM', S.MM); m4('uMS', S.MS); f1('uSoft', S.soft); f1('uVW', 441 * .0128 * beamWide(S.t) / PI / S.vn); u.uVN && gl.uniform1i(u.uVN, S.vn); u.uV && gl.uniform2iv(u.uV, S.v);
    u.uNF && gl.uniform2f(u.uNF, NEAR, FAR); u.uRes && gl.uniform2f(u.uRes, W, H);
    const T2 = [['uTc', tTc], ['uTer', tTer], ['uShL', shL.t], ['uShM', shM.t], ['uShS', shS.t], ['uR0', rA], ['uR1', rB], ['uDep', T.dep], ['uCol', T.col], ['uAir', T.air]]; T2.forEach(([n, t], i) => { if (u[n]) { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, t); gl.uniform1i(u[n], i); } });
    if (u.uN3) { gl.activeTexture(gl.TEXTURE10); gl.bindTexture(gl.TEXTURE_3D, tN3); gl.uniform1i(u.uN3, 10); }
  }
  const unbind = () => { for (const i of [2, 3, 4, 5, 6, 7, 8, 9]) { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, null); } };
  const geo = d => { if (d.now === false) return; gl.bindVertexArray(d.vao); gl.drawElementsInstanced(gl.TRIANGLES, d.count, gl.UNSIGNED_INT, 0, d.n); };
  function depthPass(S, map, vp, key) { gl.bindFramebuffer(gl.FRAMEBUFFER, map.f); gl.viewport(0, 0, map.n, map.n); gl.clear(gl.DEPTH_BUFFER_BIT); const q = { ...S, VP: vp }; let last = null; for (const d of world.filter(d => d[key]).sort((a, b) => dk(a.mat) < dk(b.mat) ? -1 : 1)) { const p = depthP[dk(d.mat)]; if (p !== last) { use(p, q); last = p; } if (d.now === false) continue; gl.bindVertexArray(d.vao); gl.drawElementsInstanced(gl.TRIANGLES, d.count, gl.UNSIGNED_INT, 0, d.thin ? d.n >> 1 : d.n); } }

  function render(time, N, opt = {}) {
    const shutter = opt.shutter ?? 1 / 48, vn = opt.vpl ?? 4, steps = opt.steps ?? 14, live = !!opt.live;
    gl.bindFramebuffer(gl.FRAMEBUFFER, T.fAcc); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); const s0 = 0;
    for (let i = 0; i < N; i++) {
      const t = clamp(time + ((i + .5) / N - .5) * shutter, 0, DUR); for (const d of world) d.now = t > d.from && t < d.to; const C = camera(t), az = beamAz(t) * RAD, k = i + 1;
      // lens: a disc of eyes around the real one, all aimed at the same sharp plane
      const la = k * 2.399963, lr = N > 1 ? Math.sqrt((i + .5) / N) * .034 : 0, FOC = 14.5, [X, Y, Z] = M.basis(C.f), th = Math.tan(C.fov / 2), asp = W / H, dx = Math.cos(la) * lr, dy = Math.sin(la) * lr;
      const ox = -dx / FOC / (th * asp) + (halton(k, 2) - .5) * 2 / W * 1.25, oy = -dy / FOC / th + (halton(k, 3) - .5) * 2 / H * 1.25, e = V.add(C.e, V.add(V.mul(X, dx), V.mul(Y, dy)));
      const proj = M.persp((-1 + ox) * th * asp * NEAR, (1 + ox) * th * asp * NEAR, (-1 + oy) * th * NEAR, (1 + oy) * th * NEAR, NEAR, FAR), VP = M.mul(proj, M.view(e, X, Y, Z));
      const VP0 = M.mul(M.persp(-th * asp * NEAR, th * asp * NEAR, -th * NEAR, th * NEAR, NEAR, FAR), M.view(C.e, X, Y, Z));
      const BF = [Math.cos(az) * Math.cos(BEAM_PITCH), Math.sin(BEAM_PITCH), Math.sin(az) * Math.cos(BEAM_PITCH)], [BR, BU, BZ] = M.basis(BF);
      const lj = Math.sqrt(halton(k, 5)) * .30, lb = halton(k, 7) * TAU, L = live ? LAMP : V.add(LAMP, V.add(V.mul(BR, Math.cos(lb) * lj), V.mul(BU, Math.sin(lb) * lj)));
      const q = Math.tan(BEAM_W) * 1.1, qh = Math.tan(BEAM_H) * 1.1, ML = M.mul(M.persp(-q * 2.2, q * 2.2, -qh * 2.2, qh * 2.2, 2.2, 120), M.view(L, BR, BU, BZ));
      const u1 = (i + .5) / N, sy = N > 1 ? 1 - u1 * .97 : .8, sr = Math.sqrt(1 - sy * sy), sa = k * 2.399963 + 1, skyD = [Math.cos(sa) * sr, sy, Math.sin(sa) * sr];
      const mj = live ? 0 : .02, moon = V.norm(V.add(MOON, [mj * (halton(k, 3) - .5), mj * (halton(k, 5) - .5), mj * (halton(k, 2) - .5)]));
      const v = new Int32Array(12); for (let j = 0; j < vn; j++) { const h = (live ? j : i * vn + j) + 1, r = Math.sqrt(halton(h, 2)) * .45, a = halton(h, 3) * TAU; v[j * 2] = Math.floor((.5 + Math.cos(a) * r) * RS); v[j * 2 + 1] = Math.floor((.5 + Math.sin(a) * r) * RS); }
      const wp = house(hx0 + .05, 1.6, (halton(k, 3) - .5) * .8); wp[1] += (halton(k, 2) - .5) * .9;
      const building = sstep(4.2, 5.3, t) * (1 - sstep(6.9, 8.1, t) * .75) + 1.2 * sstep(7.75, 8.2, t) * (1 - sstep(8.7, 10.2, t));
      const S = { t, cam: e, lamp: lampPower(t), win: windowPower(t), win2: otherWindows(t), dust: 1.5 * building, L, BF, BR, BU, moon, skyD, winP: wp, VP, ML, MM: dirView([-5, 1, 0], moon, 46, 40, 90), MS: dirView([-1, 1, 4], skyD, 34, 34, 70), soft: live ? 1 : 0, vn, v };
      gl.disable(gl.BLEND); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LEQUAL); gl.depthMask(true); unbind(); const mark = opt.prof ? (k => { const fb = gl.getParameter(gl.FRAMEBUFFER_BINDING), px = new Uint8Array(4); gl.bindFramebuffer(gl.FRAMEBUFFER, rF); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.FLOAT, new Float32Array(4)); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); const n = performance.now(); opt.prof[k] = (opt.prof[k] || 0) + n - mark.t; mark.t = n; }) : null; if (mark) { mark.t = 0; mark('x'); opt.prof.x = 0; }
      if (S.lamp > 0) { depthPass(S, shL, ML, 'lamp'); gl.bindFramebuffer(gl.FRAMEBUFFER, rF); gl.viewport(0, 0, RS, RS); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); for (const d of world) if (d.rsm) { use(rsmP[dk(d.mat)], { ...S, VP: ML }); geo(d); } }
      mark && mark('lamp'); depthPass(S, shM, S.MM, 'moon'); mark && mark('moon'); depthPass(S, shS, S.MS, 'sky'); mark && mark('sky');
      gl.bindFramebuffer(gl.FRAMEBUFFER, T.fMain); gl.viewport(0, 0, W, H); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      // near things first, they hide the most
      let last = null; for (const d of order) { const p = progs[d.mat]; if (p !== last) { use(p, S); last = p; } geo(d); mark && mark(d.mat); }
      use(P.petal, S); gl.bindVertexArray(petals.vao); gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, petals.n);
      use(P.sea, S); gl.bindVertexArray(sea.vao); gl.drawElements(gl.TRIANGLES, sea.n, gl.UNSIGNED_INT, 0);
      mark && mark('sea');
      // air over it, added to the pile
      const px = [(halton(k, 2) - .5) * 2 / W, (halton(k, 3) - .5) * 2 / H], full = (pr, a, b) => { use(pr, S); const u = pr.u; gl.uniform3f(u.uCX, ...X); gl.uniform3f(u.uCY, ...Y); gl.uniform3f(u.uCZ, ...Z); gl.uniform2f(u.uTan, th * asp, th); gl.uniform4f(u.uJit, a, b, (k * .6180339) % 1, (k * .7548777) % 1); u.uW && gl.uniform1f(u.uW, 1 / N); u.uSteps && gl.uniform1i(u.uSteps, steps); u.uOff && gl.uniform2f(u.uOff, px[0], px[1]); gl.bindVertexArray(empty); gl.drawArrays(gl.TRIANGLES, 0, 3); };
      gl.disable(gl.DEPTH_TEST); gl.bindFramebuffer(gl.FRAMEBUFFER, T.fAir); gl.viewport(0, 0, W >> 1, H >> 1); full(P.air, ox, oy);
      gl.bindFramebuffer(gl.FRAMEBUFFER, T.fAcc); gl.viewport(0, 0, W, H); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); full(P.comp, px[0], px[1]);
      mark && mark('air'); if (S.lamp > .01) { use(P.dust, { ...S, VP: VP0 }); gl.uniform1f(P.dust.u.uW, 1 / N); gl.uniform1f(P.dust.u.uSoftDot, 0); gl.uniform3f(P.dust.u.uLens, .034, FOC, th); gl.bindVertexArray(dust.vao); gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, dust.n); }
      use(P.spray, { ...S, VP: VP0 }); gl.uniform1f(P.spray.u.uW, 1 / N); gl.uniform1f(P.spray.u.uSoftDot, 1); gl.uniform3f(P.spray.u.uLens, .034, FOC, th); gl.bindVertexArray(spray.vao); gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, spray.n);
    }
    // bloom and print
    gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.bindVertexArray(empty); gl.activeTexture(gl.TEXTURE0);
    const blit = (o, src, sw, shh, f, w, h, set) => { gl.useProgram(o.p); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.viewport(0, 0, w, h); gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, src); gl.uniform1i(o.u.uS, 0); o.u.uPx && gl.uniform2f(o.u.uPx, 1 / sw, 1 / shh); set && set(o.u); gl.drawArrays(gl.TRIANGLES, 0, 3); };
    let src = T.acc, sw = W, shh = H; T.mips.forEach((m, i) => { blit(P.down, src, sw, shh, m.f, m.w, m.h, u => gl.uniform1f(u.uFirst, i ? 0 : 1)); src = m.t; sw = m.w; shh = m.h; });
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); for (let i = T.mips.length - 1; i > 0; i--) { const a = T.mips[i], b = T.mips[i - 1]; blit(P.up, a.t, a.w, a.h, b.f, b.w, b.h, u => gl.uniform1f(u.uK, 1.12)); } gl.disable(gl.BLEND);
    const expo = mix(1.85, 1.0, lampPower(time) * sstep(3.3, 6.1, time) * (1 - sstep(8.5, 9.9, time))), fade = sstep(-.02, .5, time) * (1 - .97 * sstep(10.75, 11.7, time)) * (1 - sstep(11.72, 11.97, time));
    blit(P.fin, T.acc, W, H, null, W, H, u => { gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, T.mips[0].t); gl.uniform1i(u.uB, 1); gl.uniform1f(u.uExp, opt.exp ?? expo); gl.uniform1f(u.uT, time); gl.uniform1f(u.uFade, opt.nofade ? 1 : fade); gl.uniform1f(u.uLast, 1 - sstep(11.72, 11.97, time)); gl.uniform2f(u.uRes, W, H); });
  }
  const hx0 = 3.5, prio = ['PLASTER', 'TILE', 'WOOD', 'STONE', 'ROCK', 'GROUND']; const order = [...world].sort((a, b) => { const f = d => { const i = prio.indexOf(d.mat); return i < 0 ? 50 + d.mat.charCodeAt(0) : i; }; return f(a) - f(b); });
  return { gl, size, render, canvas };
})();
