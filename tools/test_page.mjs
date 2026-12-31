// The page around the game in Chromium: an old save and old settings are taken in, the new settings work, nothing is sent anywhere.
// Run: node tools/test_page.mjs WEB_DIR OUT_DIR
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import path from 'path';
const { chromium } = createRequire(process.env.PW_FROM || import.meta.url)('playwright');
const [dir, out] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
const type = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.css': 'text/css' };
const srv = http.createServer((q, r) => { const f = path.join(dir, q.url === '/' ? 'index.html' : q.url.split('?')[0]); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': type[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r); }).listen(0);
await new Promise(d => srv.once('listening', d));
const home = `http://localhost:${srv.address().port}/`;
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
let bad = 0; const check = (ok, what) => { if (!ok) bad++; console.log(ok ? 'ok   ' : 'WRONG', what); };
const errors = [], outside = [];
async function visit(w, h, store, f) {
  const c = await b.newContext({ viewport: { width: w, height: h }, serviceWorkers: 'block' });
  await c.route(u => !u.href.startsWith(home) && !/^(blob|data):/.test(u.href), r => { outside.push(r.request().url()); r.abort(); });
  const pg = await c.newPage();
  pg.on('pageerror', e => errors.push(e.message)); pg.on('console', m => { if (/ERROR/.test(m.text())) errors.push(m.text()); });
  await pg.addInitScript(s => { if (!localStorage.getItem('put')) { localStorage.setItem('put', 1); for (const k in s) localStorage.setItem(k, JSON.stringify(s[k])); } }, store);
  await pg.goto(home); await pg.waitForSelector('#fm-btn:not([hidden])', { timeout: 60000 }); await pg.waitForTimeout(4000);
  try { await f(pg); } finally { await c.close(); }
}
const read = (pg, k) => pg.evaluate(k => JSON.parse(localStorage.getItem(k)), k);
// a player of 1.6: the third night half played, with the settings of then
const old = { 'faros.settings': { lang: 'el', vol: 70, buzz: true, size: 1.18 }, 'faros.save': { unlocked: 3, lit: ['home', 'orchard', 'cafe'], ever: ['home', 'orchard', 'cafe'], endings: [], crank: false, mid: {
  night: 3, rock: false, state: 3, lit: ['home', 'orchard', 'cafe', 'chapel'], at: [1.4, 0.6], face: 0, x: 8.6, lo: 5, hi: 22, on: 1, lamp: 1.25, active: 'chapel', paid: { chapel: 8.6 }, rope: '', turned: true, drops: 1, things: { said: {}, done: '', log_hints: 1 } } } };
await visit(390, 780, old, async pg => {
  await pg.screenshot({ path: out + '/old-save.jpg', type: 'jpeg' });
  await pg.click('#fm-btn'); await pg.screenshot({ path: out + '/menu.jpg', type: 'jpeg' });
  await pg.click('text=Ρυθμίσεις'); check(await pg.locator('#fm input[type=range]').count() === 3, 'three volumes');
  await pg.screenshot({ path: out + '/settings.jpg', type: 'jpeg' });
  for (const row of ['Λεζάντες ήχων', 'Έντονο όριο']) await pg.locator('#fm .row', { hasText: row }).getByText('Ναι').click();
  await pg.locator('#fm input[type=range]').nth(1).fill('30');
  const s = await read(pg, 'faros.settings'); check(s.captions === true && s.edge === true && s.music === 30 && s.vol === 70 && s.size === 1.18, 'new settings beside the old ones ' + JSON.stringify(s));
  await pg.keyboard.press('Escape'); await pg.waitForTimeout(500);
  await pg.mouse.click(195, 420); await pg.waitForTimeout(5000);
  await pg.screenshot({ path: out + '/went-on.jpg', type: 'jpeg' });
  const v = await read(pg, 'faros.save'); check(v.unlocked === 3 && v.mid.night === 3 && v.mid.active === 'chapel', 'the old night goes on');
});
await visit(1280, 720, { 'faros.settings': { lang: 'en' } }, async pg => {
  await pg.keyboard.press('Enter'); await pg.waitForTimeout(6000);
  await pg.keyboard.press('ArrowLeft'); await pg.waitForTimeout(700); await pg.screenshot({ path: out + '/keys.jpg', type: 'jpeg' });
  await pg.keyboard.press('h'); await pg.waitForTimeout(1200); await pg.screenshot({ path: out + '/help.jpg', type: 'jpeg' });
});
check(outside.length === 0, 'nothing sent anywhere ' + outside.join(' ')); check(errors.length === 0, 'no errors ' + errors.slice(0, 3).join(' | '));
await b.close(); srv.close(); process.exit(bad ? 1 : 0);
