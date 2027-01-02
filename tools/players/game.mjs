// Lets a playtester (see .claude/skills/playtest-lab) play the web build through Playwright, with pictures only.
//   node tools/players/game.mjs serve web 8201 /tmp/players/first 390x844 touch    a phone; 1280x720 mouse for a computer. '#2' at the end opens the second night
//   node tools/players/game.mjs do 8201 "tap 200 400" "drag 200 600 260 600 2" "key ArrowLeft 1" "wait 3"   then it saves a picture
// Nothing leaves the machine: comments and counting are emptied, and every other host is blocked.
import { createRequire } from 'node:module'; import http from 'node:http'; import { readFileSync, existsSync, mkdirSync, statSync, appendFileSync } from 'node:fs'; import { join, extname, normalize } from 'node:path';
const [cmd, a, b, ...rest] = process.argv.slice(2);
if (cmd === 'do') {
  const r = await (await fetch(`http://127.0.0.1:${a}/__do`, { method: 'POST', body: JSON.stringify([b, ...rest].filter(Boolean)) })).text(); console.log(r); process.exit(0);
}
const root = a, port = +b, [out, size, kind, from = ''] = rest, [width, height] = size.split('x').map(Number), touch = kind === 'touch'; mkdirSync(out, { recursive: true });
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm', '.png': 'image/png', '.webmanifest': 'application/json', '.ttf': 'font/ttf' };
const wait = s => new Promise(r => setTimeout(r, s * 1000)), log = []; let page, cdp, n = 0, lock = Promise.resolve();
const finger = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
async function one(line) {
  const [verb, ...v] = line.trim().split(/\s+/), f = v.map(Number);
  if (verb === 'wait') return wait(Math.min(f[0] || 1, 60));
  if (verb === 'key') { await page.keyboard.down(v[0]); await wait(Math.min(f[1] || .15, 30)); return page.keyboard.up(v[0]); }
  if (verb !== 'tap' && verb !== 'drag') throw Error('use: tap x y | drag x1 y1 x2 y2 seconds | key Name seconds | wait seconds');
  const [x, y] = f, [x2, y2, s] = verb === 'drag' ? f.slice(2) : [x, y, .15], steps = Math.max(1, Math.round((s || 1) * 12));
  if (touch) await finger('touchStart', x, y); else { await page.mouse.move(x, y); await page.mouse.down(); }
  for (let i = 1; i <= steps; i++) { await wait((s || 1) / steps); if (verb === 'drag') { const X = x + (x2 - x) * i / steps, Y = y + (y2 - y) * i / steps; touch ? await finger('touchMove', X, Y) : await page.mouse.move(X, Y); } }
  return touch ? finger('touchEnd') : page.mouse.up();
}
async function run(lines) {
  for (const l of lines) { await one(l); await wait(.3); }
  const file = join(out, String(++n).padStart(3, '0') + '.png'); await page.screenshot({ path: file, timeout: 120000 });
  appendFileSync(join(out, 'moves.txt'), `${n} ${lines.join(' | ')}\n`);
  return `picture: ${file}${log.length ? '\nerrors on the page: ' + log.splice(0).join(' | ').slice(0, 600) : ''}`;
}
http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  if (u === '/__do') { let t = ''; q.on('data', c => t += c); q.on('end', () => { lock = lock.then(() => run(JSON.parse(t))).then(x => r.end(x), e => r.end('not done: ' + e.message)); }); return; }
  if (u === '/config.js') { r.setHeader('Content-Type', 'text/javascript'); return r.end('window.FAROS_CONFIG={feedback:{url:"",field:""},goatcounter:""};'); }
  let p = normalize(join(root, u)); if (!p.startsWith(normalize(root))) return r.writeHead(403).end(); if (existsSync(p) && statSync(p).isDirectory()) p = join(p, 'index.html');
  if (!existsSync(p)) return r.writeHead(404).end(); r.setHeader('Content-Type', types[extname(p)] || 'application/octet-stream'); r.end(readFileSync(p));
}).listen(port, '127.0.0.1');
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await br.newContext({ viewport: { width, height }, deviceScaleFactor: 1, hasTouch: touch, isMobile: touch, locale: 'el-GR', serviceWorkers: 'block' });
await ctx.route('**', r => new URL(r.request().url()).host === `127.0.0.1:${port}` ? r.continue() : r.abort());
page = await ctx.newPage(); cdp = await ctx.newCDPSession(page);
page.on('pageerror', e => log.push(e.message)); page.on('console', m => m.type() === 'error' && !/ERR_FAILED/.test(m.text()) && log.push(m.text()));
await page.goto(`http://127.0.0.1:${port}/${from}`); console.log('ready');
