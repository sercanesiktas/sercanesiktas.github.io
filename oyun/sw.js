const V = 'prizma-v179';
const FILES = ['./', 'index.html', 'game.js', 'i18n.js', 'ads.js', 'gems.webp', 'emit-body.webp', 'emit-tower.webp', 'gems3.webp', 'logo-full.webp', 'logo-free.webp', 'rb-map.webp', 'logo-text.webp', 'pick.webp', 'ui-shield.webp', 'ui-shield-off.webp', 'ui-heart.webp', 'ui-heart-off.webp', 'ui-pause.webp', 'pad.webp', 'prism.webp', 'logo-mark.webp','emit.webp','pnl.webp', 'ui-star.webp', 'ui-coin.svg', 'ui-noads.svg', 'ui-star-off.webp', 'rb-replay.webp', 'rb-home.webp', 'rb-share.webp', 'bg-win.webp', 'bg-over.webp', 'bg-map.webp', 'bg-rank.webp', 'bg-splash.webp', 'tl-flag.webp', 'tl-quest.webp', 'tl-cal.webp', 'tl-trophy.webp', 'tl-gift.webp', 'tl-inf.webp', 'tl-snd.webp', 'tl-sndoff.webp', 'bg-w0.webp', 'bg-w1.webp', 'bg-w2.webp', 'bg-w3.webp', 'bg-w4.webp', 'bg-w5.webp', 'bg-w6.webp', 'bg-w7.webp', 'debris.webp', 'fx.webp', 'orb.webp', 'ic-back.webp', 'ic-warn.webp','ic-gift.webp','ic-flag.webp','ic-inf.webp', 'ic-plus.webp', 'fonts/paytone2-latin.woff2', 'fonts/paytone2-latin-ext.woff2', 'ic-beam.webp', 'pw-beam.webp', 'ic-close.webp', 'ic-heart.webp', 'ic-lock.webp', 'ic-shield.webp', 'ic-snd.webp', 'ic-sndoff.webp', 'ic-star.webp', 'ic-trophy.webp', 'bgcrystals.webp', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png', 'apple-touch-icon.png',
  'fonts/rubik-500.woff2', 'fonts/rubik-700.woff2', 'fonts/rubik-900.woff2',
  ...['big_kill', 'boss', 'gem', 'hit', 'hurt', 'kill', 'level_up', 'music', 'revive', 'ui'].map(n => `sfx/${n}.mp3`)];
self.addEventListener('install', e => { e.waitUntil(caches.open(V).then(c => Promise.all(FILES.map(f => c.add(new Request(f, { cache: 'reload' }))))).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  // önce önbellek (hızlı + çevrimdışı), arka planda yenile: bir sonraki açılışta güncel sürüm gelir
  e.respondWith(caches.open(V).then(c => c.match(e.request, { ignoreSearch: true }).then(hit => {
    const net = fetch(e.request).then(r => { if (r && r.ok) c.put(e.request, r.clone()); return r; }).catch(() => hit || c.match('index.html'));
    return hit || net;
  })));
});
