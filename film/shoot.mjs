// node film/shoot.mjs out/ 960x540 8 0,1,2.5 : renders chosen moments to png
import { createRequire } from 'node:module'; import { writeFileSync, mkdirSync } from 'node:fs';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const [out, size, n, times, extra] = process.argv.slice(2), [w, h] = size.split('x').map(Number); mkdirSync(out, { recursive: true });
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage();
p.on('console', m => console.log('page:', m.text().slice(0, 1500)));
await p.route('**', r => r.request().url().startsWith('file:') ? r.continue() : r.abort());
await p.goto('file://' + new URL('faros-film.html', import.meta.url).pathname + '?still');
await p.waitForFunction(() => window.ready || window.filmError, null, { timeout: 240000 }); const err = await p.evaluate(() => window.filmError); if (err) { console.log('ERR', err.slice(0, 3000)); await b.close(); process.exit(1); }
await p.evaluate(([w, h]) => { (0, eval)('film').size(w, h); }, [w, h]);
const list = times.includes(':') ? (([a, z, f]) => Array.from({ length: Math.round((z - a) * f) }, (_, i) => a + i / f))(times.split(':').map(Number)) : times.split(',').map(Number);
let k = 0; for (const t of list) { const t0 = Date.now(), d = await p.evaluate(([t, n, o]) => { const f = (0, eval)('film'); f.render(t, n, o); return f.canvas.toDataURL('image/png'); }, [t, +n, extra ? JSON.parse(extra) : {}]); writeFileSync(`${out}/${times.includes(':') ? String(k).padStart(4, '0') : 't' + t.toFixed(2)}.png`, Buffer.from(d.split(',')[1], 'base64')); if (k++ % 24 == 0 || !times.includes(':')) console.log(t.toFixed(2), Date.now() - t0, 'ms'); }
await b.close();
