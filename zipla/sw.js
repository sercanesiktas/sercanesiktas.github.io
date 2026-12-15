const V = 'zipla-v2';
const FILES = ["./", "index.html", "game.js", "rocks.webp", "ground.webp", "planes.webp", "puffs.webp", "orbs.webp", "gem.webp", "bg.webp", "manifest.webmanifest", "icon-192.png", "icon-512.png", "icon-maskable.png", "apple-touch-icon.png", "fonts/baloo-latin.woff2", "fonts/baloo-latin-ext.woff2", "ic-star.webp", "ic-heart.webp", "ic-trophy.webp", "ic-lock.webp", "ic-snd.webp", "ic-sndoff.webp", "ic-back.webp", "ic-close.webp", "ic-plus.webp", "ic-gift.webp", "ic-flag.webp", "sfx/kill.mp3", "sfx/big_kill.mp3", "sfx/level_up.mp3", "sfx/ui.mp3", "sfx/hurt.mp3", "sfx/revive.mp3", "sfx/music.mp3"];
self.addEventListener('install', e => { e.waitUntil(caches.open(V).then(c => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  // önce önbellek (hızlı + çevrimdışı), arka planda yenile: bir sonraki açılışta güncel sürüm gelir
  e.respondWith(caches.open(V).then(c => c.match(e.request, { ignoreSearch: true }).then(hit => {
    const net = fetch(e.request).then(r => { if (r && r.ok) c.put(e.request, r.clone()); return r; }).catch(() => hit || c.match('index.html'));
    return hit || net;
  })));
});
