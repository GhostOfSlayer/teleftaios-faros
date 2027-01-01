// node film/build.mjs: puts the parts together in one page, film/faros-film.html
import { readFileSync, writeFileSync } from 'node:fs';
const dir = new URL('.', import.meta.url), js = ['1_math', '2_mesh', '3_world', '4_glsl', '5_film', '6_player'].map(f => readFileSync(new URL(`src/${f}.js`, dir), 'utf8')).join('\n');
writeFileSync(new URL('faros-film.html', dir), `<!DOCTYPE html>
<html lang="el"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Τελευταίος Φάρος, το φιλμ</title>
<style>html,body{margin:0;height:100%;background:#000;overflow:hidden}body{display:grid;place-items:center}canvas{display:block;aspect-ratio:16/9;grid-area:1/1}#n{grid-area:1/1;color:#b9a67e;font:16px/1.5 Georgia,serif;text-align:center;padding:2em}</style></head>
<body><canvas id="c"></canvas><div id="n">Το φιλμ ετοιμάζεται…</div>
<script>setTimeout(() => { try { (0, eval)(document.getElementById('film').textContent); } catch (e) { const n = document.getElementById('n'); if (n) n.textContent = 'Κάτι δεν δούλεψε σε αυτή τη συσκευή. Δες το βίντεο.'; window.filmError = String(e && e.message || e); console.error(e); } }, 60);</script>
<script type="text/plain" id="film">
${js}
</script></body></html>
`);
