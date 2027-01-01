// node film/shoot.mjs out/ 960x540 8 0,1,2.5      renders chosen moments to png
// node film/shoot.mjs out/ 1920x1080 10 0:12:24:1/4  every frame, this being worker 1 of 4; frames already there are skipped
import { createRequire } from 'node:module'; import { writeFileSync, mkdirSync, existsSync } from 'node:fs';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const [out, size, n, times, extra] = process.argv.slice(2), [w, h] = size.split('x').map(Number); mkdirSync(out, { recursive: true });
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage();
p.on('console', m => { if (!m.text().includes('GL Driver Message')) console.log('page:', m.text().slice(0, 1500)); });
await p.route('**', r => r.request().url().startsWith('file:') ? r.continue() : r.abort());
await p.goto('file://' + new URL('faros-film.html', import.meta.url).pathname + '?still');
await p.waitForFunction(() => window.ready || window.filmError, null, { timeout: 240000 }); const err = await p.evaluate(() => window.filmError); if (err) { console.log('ERR', err.slice(0, 3000)); await b.close(); process.exit(1); }
await p.evaluate(([w, h]) => { (0, eval)('film').size(w, h); }, [w, h]);
const seq = times.includes(':'), [a, z, f, part] = times.split(':'), [me, of] = (part || '0/1').split('/').map(Number);
const list = seq ? Array.from({ length: Math.round((z - a) * f) }, (_, i) => [i, +a + i / f]).filter(([i]) => i % of === me % of) : times.split(',').map(t => [0, +t]);
for (const [k, t] of list) {
  const name = `${out}/${seq ? String(Math.round(+a * f) + k).padStart(4, '0') : 't' + t.toFixed(2)}.png`; if (seq && existsSync(name)) continue;
  const t0 = Date.now(), d = await p.evaluate(([t, n, o]) => { window.film.render(t, n, o); return window.film.canvas.toDataURL('image/png'); }, [t, +n, extra ? JSON.parse(extra) : {}]);
  writeFileSync(name, Buffer.from(d.split(',')[1], 'base64')); console.log(t.toFixed(2), Date.now() - t0, 'ms');
}
await b.close();
