// Keeps the whole game on the device, so it opens without internet. Filled in by tools/build_web.sh.
const CACHE = 'faros-1.1.0-a743edf8';
const FILES = ["GFSDidot-Regular.ttf","OFL.txt","config.js","icon-192.png","icon-512.png","index.audio.position.worklet.js","index.audio.worklet.js","./","index.js","index.pck","index.png","index.wasm","manifest.webmanifest","menu.css","menu.js"];
self.addEventListener('install', e => e.waitUntil(
  caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' }))))));
self.addEventListener('activate', e => e.waitUntil(
  caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('faros-') && k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim())));
self.addEventListener('message', e => { if (e.data === 'skip') self.skipWaiting(); });
self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;
  e.respondWith(caches.open(CACHE).then(c =>
    c.match(e.request.mode === 'navigate' ? './' : e.request, { ignoreSearch: true }).then(hit => hit || fetch(e.request))));
});
