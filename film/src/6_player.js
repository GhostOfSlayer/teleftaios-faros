// ---- player: tap to pause, tap again to go on ----------------------------
(() => {
  const note = document.getElementById('n'), q = new URLSearchParams(location.search);
  if (!film) { note.textContent = 'Αυτή η συσκευή δεν μπορεί να δείξει το φιλμ. Δες το βίντεο.'; return; }
  if (q.has('still')) { note.remove(); window.film = film; window.ready = true; return; } // used by the tool that films it frame by frame
  let t = 0, last = 0, playing = true, scale = Math.min(1, 1280 / innerWidth), N = 1, slow = 0, fast = 0, rest = 0;
  const fit = () => { const w = Math.min(innerWidth, innerHeight * 16 / 9), d = Math.min(devicePixelRatio || 1, 1.5), px = Math.max(480, Math.round(w * d * scale / 16) * 16); film.size(px, Math.round(px * 9 / 16)); film.canvas.style.width = w + 'px'; };
  const tick = now => {
    const dt = Math.min((now - last) / 1000, .1); last = now;
    if (playing) { t += dt; if (t > DUR) { rest += dt; t = DUR; if (rest > 1.2) { t = 0; rest = 0; } } }
    // keep it moving: more eyes when the machine is fast, fewer pixels when it is not
    if (dt > .045) { slow++; fast = 0; } else if (dt < .022) { fast++; slow = Math.max(0, slow - 1); } if (slow > 8) { slow = 0; if (N > 1) N >>= 1; else if (scale > .35) { scale *= .8; fit(); } } if (fast > 50) { fast = 0; if (N < 8) N <<= 1; }
    film.render(Math.min(t, DUR), N, { live: N < 8, vpl: 5, steps: N > 1 ? 14 : 22 }); requestAnimationFrame(tick);
  };
  addEventListener('resize', fit); addEventListener('pointerdown', () => { playing = !playing; }); addEventListener('keydown', e => { if (e.code === 'Space') playing = !playing; if (e.key === 'r') t = 0; });
  fit(); note.remove(); requestAnimationFrame(n => { last = n; tick(n); });
})();
