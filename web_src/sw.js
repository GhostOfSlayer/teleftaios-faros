// Keeps the whole game on the device, so it opens without internet. Filled in by tools/build_web.sh.
const CACHE = 'faros-__BUILD__';
const FILES = __FILES__;
self.addEventListener('install', e => e.waitUntil(
  caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' }))))));
self.addEventListener('activate', e => e.waitUntil(
  caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('faros-') && k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim())));
self.addEventListener('message', e => { if (e.data === 'skip') self.skipWaiting(); });
self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;
  const night = /film_n\d\.pck$/.test(url.pathname);      // a night is kept once it has been played
  e.respondWith(caches.open(CACHE).then(c =>
    c.match(e.request.mode === 'navigate' ? './' : e.request, { ignoreSearch: true }).then(hit => hit || fetch(e.request).then(r => { if (night && r.ok) c.put(e.request, r.clone()); return r; }))));
});
