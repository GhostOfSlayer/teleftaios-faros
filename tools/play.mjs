// Plays the first night in Chromium like a player would, and takes pictures.
// URL_BASE=https://... plays a published version instead.
// Run: node tools/play.mjs WEB_DIR OUT_DIR WIDTH HEIGHT [all|first|room|extras]  (needs playwright)
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import path from 'path';
const { chromium } = createRequire(process.env.PW_FROM || import.meta.url)('playwright');
const part = process.argv[6] || 'all';
const [dir, out, W, H] = [process.argv[2], process.argv[3], +process.argv[4], +process.argv[5]];
fs.mkdirSync(out, { recursive: true });
const type = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const srv = http.createServer((q, r) => { const f = path.join(dir, q.url === '/' ? 'index.html' : q.url.split('?')[0]); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': type[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r); }).listen(0);
const proxy = process.env.URL_BASE && process.env.HTTPS_PROXY ? { server: process.env.HTTPS_PROXY } : undefined;
const b = await chromium.launch({ proxy, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const pg = await b.newPage({ viewport: { width: W, height: H }, hasTouch: true }); const log = [];
pg.on('console', m => { if (/error|warn/i.test(m.type()) || /ERROR|SCRIPT/.test(m.text())) log.push(m.text()); }); pg.on('pageerror', e => log.push('PAGE ' + e.message));
const t0 = Date.now(), say = (...a) => console.log(((Date.now() - t0) / 1000).toFixed(0) + 's', ...a);
const S = () => pg.evaluate(() => window.faros); let n = 0;
const shot = async (name) => { await pg.screenshot({ path: `${out}/${String(n++).padStart(2, '0')}-${name}.jpg`, type: 'jpeg', quality: 85 }); };
const until = async (f, what, secs = 60) => { const e = Date.now() + secs * 1000; for (;;) { const s = await S(); if (s && f(s)) return s; if (Date.now() > e) { await shot('STUCK'); throw Error('timeout: ' + what + ' ' + JSON.stringify(s)); } await pg.waitForTimeout(100); } };
const still = () => until(s => !s.walking, 'stop walking');
const tap = async (name) => { const s = await until(s => s.spots[name], 'spot ' + name); await pg.touchscreen.tap(s.spots[name][0] * W, s.spots[name][1] * H); await pg.waitForTimeout(400); await still(); await pg.waitForTimeout(500); };
const turn = async (to) => { for (let i = 0; i < 14; i++) { const s = await S(); const d = to - s.x; if (Math.abs(d) < .12) return; const px = Math.max(-W * .42, Math.min(W * .42, d / 7 * W)) * 1; await pg.mouse.move(W / 2, H - 40); await pg.mouse.down(); await pg.mouse.move(W / 2 + px / 2 + Math.sign(px) * 9, H - 40); await pg.mouse.move(W / 2 + px, H - 40); await pg.mouse.up(); let last; do { last = (await S()).x; await pg.waitForTimeout(350); } while (Math.abs((await S()).x - last) > .01); } };
let ok = true;
try {
  await pg.goto(`${process.env.URL_BASE || `http://localhost:${srv.address().port}/`}#test${part === 'room' || part === 'extras' ? '-room' : ''}`); await until(s => s, 'boot', 90); say('booted');
  const go = async (g) => { const s = await S(); await pg.touchscreen.tap(Math.max(8, Math.min(W - 8, s.ground[g][0] * W)), s.ground[g][1] * H); await pg.waitForTimeout(400); await still(); await pg.waitForTimeout(400); return S(); };
  let s;
  if (part !== 'room' && part !== 'extras') {
  await pg.waitForTimeout(3500); await shot('title');
  await pg.touchscreen.tap(W / 2, H / 2); await until(s => s.state === 1, 'start'); await pg.waitForTimeout(1500); await shot('dark');
  await tap('tower'); await until(s => s.state === 2, 'kindling'); await pg.waitForTimeout(6500); await shot('kindling'); await until(s => s.state === 3, 'lit', 60); await pg.waitForTimeout(1500); await shot('alive'); say('lit', (await S()).fps, 'fps');
  // straight to the house, as a new player would
  await go('path'); for (let i = 0; i < 4 && (s = await go('room')).said !== 'locked'; i++); say('door:', s.said); await shot('locked');
  if (s.said !== 'locked') throw Error('door should be locked');
  await go('path'); await tap('rope_a'); await shot('rope'); await turn(.4); await pg.waitForTimeout(1000); await shot('edge'); say('after turn', (await S()).x, (await S()).said);
  for (let i = 0; i < 4 && !(await S()).spots.rope_b; i++) { await go('room'); if (!i) await shot('walk-in'); }
  }
  if (part === 'first') { await pg.waitForTimeout(1500); await shot('entered'); s = await until(s => s.spots.rope_b, 'inside', 20); throw 0; }
  if (part === 'extras') {                                             // English, and the light turned to the open sea
    await until(s => s.spots.rope_b, 'inside', 20); await pg.waitForTimeout(3000); await pg.touchscreen.tap(W - 34 * Math.min(W, H) / 390, 34 * Math.min(W, H) / 390);
    await tap('rope_b'); await turn(14.6); await until(s => s.said === 'sea', 'answer from the sea', 40); await pg.waitForTimeout(3200); await shot('sea-english'); await pg.waitForTimeout(1200); await shot('sea-english2'); throw 0;
  }
  s = await until(s => s.spots.rope_b, 'inside', 20); await pg.waitForTimeout(1500); await shot('inside-dark');
  await tap('letter'); await shot('blank'); say('said', (await S()).said);
  await tap('rope_b'); await turn(7.6); await pg.waitForTimeout(1500); await shot('inside-lit');
  await go('yard'); s = await S(); say('unbolt:', s.said, s.at); if (s.at[1] < -1) throw Error('should be able to leave from inside'); await go('room'); await tap('letter'); await until(s => s.letter > .95, 'letter'); await shot('letter'); await pg.touchscreen.tap(W / 2, H * .9); await until(s => s.letter < .05 && s.state === 3, 'letter closed');
  await tap('jar'); await shot('jar'); await tap('chair'); await until(s => s.state === 5, 'ending'); await pg.waitForTimeout(4000); await shot('sit');
  await until(s => s.said === 'dawn', 'dawn', 90); await pg.waitForTimeout(1500); await shot('dawn'); await until(s => s.state === 6, 'over', 120); await pg.waitForTimeout(3500); await shot('end');
  const u = Math.min(W, H) / 720, wide = W > H; await pg.touchscreen.tap(W / 2, H * .09 + (wide ? 175 : 215) * u); await until(s => s.state !== 6, 'play again', 30); await pg.waitForTimeout(3000); await shot('again'); say('finished');
} catch (e) { if (e === 0) say('finished this part'); else { ok = false; say('FAILED', e.message); } }
console.log([...new Set(log)].slice(0, 12).join('\n')); await b.close(); srv.close(); process.exit(ok ? 0 : 1);
