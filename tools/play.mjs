// Plays the nights in Chromium like a player would, and takes pictures.
// URL_BASE=https://... plays a published version instead.
// Run: node tools/play.mjs WEB_DIR OUT_DIR WIDTH HEIGHT [all|first|room|extras|PATH]  (needs playwright)
// PATH plays one way through a later night: 2:orchard+cafe 2:school+orchard 2:cafe+school 3:chapel 3:boat 4:rock 4:home 4:harbour 4:sea; 2:cafe plays only one place
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import path from 'path';
const { chromium } = createRequire(process.env.PW_FROM || import.meta.url)('playwright');
const part = process.argv[6] || 'all';
const [dir, out, W, H] = [process.argv[2], process.argv[3], +process.argv[4], +process.argv[5]];
fs.mkdirSync(out, { recursive: true });
const type = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.css': 'text/css' };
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
  await pg.goto(`${process.env.URL_BASE || `http://localhost:${srv.address().port}/`}#test${part === 'room' || part === 'extras' ? '-room' : /^4:(?!rock)/.test(part) ? '-4b' : /^\d:/.test(part) ? '-' + part[0] : ''}`); await until(s => s, 'boot', 90); say('booted');
  const go = async (g) => { const s = await S(); await pg.touchscreen.tap(Math.max(8, Math.min(W - 8, s.ground[g][0] * W)), s.ground[g][1] * H); await pg.waitForTimeout(400); await still(); await pg.waitForTimeout(400); return S(); };
  const press = async (name) => { const s = await until(s => s.buttons[name], 'button ' + name); await pg.waitForTimeout(600); await pg.touchscreen.tap(s.buttons[name][0] * W, s.buttons[name][1] * H); await pg.waitForTimeout(500); };
  const closeLetter = async (name) => { await until(s => s.letter > .95, 'letter'); if (name) await shot(name); await pg.touchscreen.tap(W / 2, H * .9); await pg.waitForTimeout(900); };
  const wait = async (ms) => { await pg.waitForTimeout(ms); };
  // go somewhere, again if the screen had not caught up yet
  const goTill = async (g, f, what) => { for (let i = 0; i < 6; i++) { if (f(await S())) return; await go(g); } const s = await S(); if (!f(s)) { await shot('STUCK'); throw Error('cannot get to ' + what + ' ' + JSON.stringify(s)); } };
  const light = async (rope, name) => { await tap(rope); await press('yes'); await until(s => s.state === 3, name + ' lit', 60); await wait(1500); await shot(name); };
  const play2 = {
    orchard: async () => {
      await light('rope_orchard', 'orchard'); await turn(-9.4); await tap('cutting'); say((await S()).said); await tap('bed_b'); say((await S()).said); await shot('planted');
      await tap('rope_orchard'); await turn(-13.5); await wait(1500); say((await S()).said); await shot('grown'); await goTill('terrace', s => s.spots.rope_terrace, 'the terrace'); await shot('terrace');
      await tap('tin'); say((await S()).said); await tap('rope_terrace'); await turn(-7.1); await wait(1500); say((await S()).said); await shot('scales'); await tap('pin'); say((await S()).said); await tap('rope_terrace'); await turn(-1.2); await wait(800); await tap('tin'); await closeLetter('markos'); await goTill('below', s => s.at[0] < -6.9 && s.at[1] > -1, 'the ground');
    },
    cafe: async () => {
      await light('rope_cafe', 'cafe'); await tap('cafe_door'); say((await S()).said);
      for (const k of [1, 2]) { await tap('slate'); await closeLetter('slate'); await closeLetter('slate-mine'); say((await S()).said); await tap('rope_cafe'); await turn(-1.5); await wait(900); if (k === 1) await shot('half-cafe'); await turn(3.1); await wait(900); say((await S()).said); }
      await tap('pot'); say((await S()).said); await tap('cafe_door'); say((await S()).said); await goTill('cafe', s => s.spots.list, 'the coffee house'); await wait(1800); await shot('inside-cafe'); await tap('list'); say((await S()).said); await goTill('out', s => s.at[1] > .3, 'the street'); await tap('rope_cafe'); await turn(1.6); await wait(1500); await shot('counter'); await goTill('cafe', s => s.at[1] < -1.5, 'the coffee house'); await goTill('flap', s => s.at[0] > 5, 'the end of the counter'); say((await S()).said); await tap('list'); await closeLetter('stratis'); await tap('coffee'); say((await S()).said); await goTill('out', s => s.at[1] > .3, 'the street');
    },
    school: async () => {
      await light('rope_school', 'school'); await turn(13.8); for (let i = 0; i < 3; i++) { await tap('cart'); await until(s => s.state === 3, 'cart'); await wait(300); } say((await S()).said); await shot('cart');
      await tap('rope_school'); await turn(10.8); await wait(900); await shot('school-dark'); await goTill('class_in', s => s.spots.rope_class, 'the classroom'); await wait(1500); await shot('class-dark'); await tap('rope_class'); await turn(17.2); await wait(1200); await shot('class-lit'); await tap('board'); await closeLetter('anthi');
      await tap('rope_class'); await turn(11); await goTill('street', s => s.at[1] > .3, 'the street');
    },
  };
  if (/^\d:/.test(part)) {
    const [n, way] = part.split(':'); await wait(3000); await shot('title'); await pg.touchscreen.tap(W / 2, H / 2); await until(s => s.state !== 0, 'start');
    if (n === '2') {
      const [a, b = '-'] = way.split('+'); await wait(3000); await shot('village'); say('fps', (await S()).fps); await play2[a](); if (b !== '-') { await play2[b]();
      const third = { orchard: 'rope_orchard', cafe: 'rope_cafe', school: 'rope_school' }[['orchard', 'cafe', 'school'].find(p => p !== a && p !== b)]; await tap(third); say((await S()).said); await tap('bench'); await wait(3500); await shot('bench'); } else throw 0;
    } else if (n === '3') {
      await wait(4000); await shot('cove');
      if (way === 'chapel') { await light('chapel', 'chapel-rope'); await turn(8.6); await wait(1200); await shot('sea-low'); await go('bed_r'); await shot('on-the-bed'); await goTill('mid', s => s.spots.middle, 'the middle rock'); await tap('middle'); await shot('middle'); await turn(14.6); await wait(1800); say((await S()).said); await turn(11.9); await wait(2500); await shot('log'); say((await S()).said); await goTill('islet', s => s.spots.chapel_top, 'the chapel rock'); await shot('islet'); await tap('chapel_top'); await turn(21.3); await wait(800); await goTill('chapel', s => s.spots.note, 'the chapel'); await wait(1500); await shot('in-chapel'); await tap('note'); await closeLetter('note'); await tap('votive'); say((await S()).said); await tap('bench'); }
      else { await light('boat', 'boat-rope'); await turn(-8.8); await wait(1200); await shot('sea-low'); await goTill('bed_l', s => s.spots.push, 'the sea bed'); for (let i = 0; i < 2; i++) { await tap('push'); await until(s => s.state === 3, 'push'); await wait(400); } await shot('pushed'); await goTill('raft', s => s.spots.raft, 'the raft'); await shot('on-raft'); await tap('raft'); await turn(-15.8); await wait(3000); await shot('raft-up'); say((await S()).said); await goTill('rock', s => s.spots.ledge, 'the rock'); await tap('letter'); await closeLetter('letter'); await tap('deck'); }
      await wait(3500); await shot('sit');
    } else if (way === 'rock') {
      await until(s => s.state === 3, 'the small light', 40); await wait(1500); await shot('shore'); say('fps', (await S()).fps);
      await tap('slate'); await closeLetter('slate'); await closeLetter('slate-mine'); await tap('shore'); await turn(9); await wait(900); await shot('low'); await turn(2); await until(s => s.said === 'answered' || s.said === 'r_empty', 'a day later', 20); say('answered');
      await tap('slate'); await closeLetter('her-answer'); await tap('shore'); await turn(9); await tap('jug'); await tap('boat'); say((await S()).said); await shot('planted');
      await tap('shore'); await turn(9.8); for (let i = 0; i < 3; i++) { await tap('boat'); await until(s => s.state === 3, 'push'); await wait(300); } say((await S()).said); await shot('there');
      await goTill('ledge', s => s.spots.ledge, 'the ledge'); await tap('ledge'); await turn(5); await until(s => s.said === 'r_tree', 'the tree', 40); say('r_tree'); await shot('tree');
      await goTill('cliff', s => s.spots.crank, 'the top'); await shot('top'); await tap('crank'); await until(s => s.state === 5, 'crank'); await shot('crank');
      await until(s => s.state === 1 && s.spots.tower, 'back at the lighthouse', 60); await wait(1500); await shot('back'); say('back'); throw 0;
    } else {
      await wait(5000); await tap('tower'); say((await S()).said); await tap('rope_a'); await wait(1500); await shot('ring'); const to = { home: 5, harbour: -18.6, sea: 24 }[way]; await turn(to); await wait(2500); await shot('aim-' + way); say((await S()).said); await press('here'); await until(s => s.state !== 2, 'lit', 60); await wait(1200); await shot('lit');
      if (way === 'home') { await goTill('room', s => s.spots.chair, 'the table'); await tap('chair'); await wait(3000); await shot('sit'); }
      if (way === 'harbour') { const e = Date.now() + 240000; let k = 0; for (;;) { const s = await S(); if (s.state >= 5) break; if (Date.now() > e) throw Error('the boats never left ' + JSON.stringify(s)); await turn(Math.max(-34, s.extra.sail - .9)); if (k++ % 4 === 0) await shot('sail'); } await wait(5000); await shot('past'); }
      if (way === 'sea') { await until(s => s.said === 's_wait', 'silence', 90); await shot('silence'); await until(s => s.said === 's_one', 'one', 90); await wait(1500); await shot('one'); await until(s => s.said === 's_eleven', 'eleven', 120); await wait(500); await shot('eleven'); }
    }
    await until(s => /dawn/.test(s.said), 'dawn', 90); await wait(2500); await shot('dawn'); await until(s => s.state === 6, 'over', 120); await wait(3500); await shot('end'); say('end card');
    await press('next'); await until(s => s.state !== 6 && s.night === Math.min(4, +n + 1), 'next night', 30); await wait(2500); await shot('next'); say('next night', (await S()).night); throw 0;
  }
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
  await press('again'); await until(s => s.state !== 6, 'play again', 30); await pg.waitForTimeout(3000); await shot('again'); say('finished');
} catch (e) { if (e === 0) say('finished this part'); else { ok = false; say('FAILED', e.message); } }
console.log([...new Set(log)].slice(0, 12).join('\n')); await b.close(); srv.close(); process.exit(ok ? 0 : 1);
