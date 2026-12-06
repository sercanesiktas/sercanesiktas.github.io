/* PRİZMA — ışığı aynalarla yönlendir, tüm kristalleri yak.
   Seviyeler deterministik üretilir ve çözülebilirliği tüm ayna durumları denenerek doğrulanır. */
(() => {
'use strict';
const $ = id => document.getElementById(id);
const qs = new URLSearchParams(location.search);
const DEMO = qs.has('demo');
const COLS = 6, ROWS = 8;
const DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]];           // 0 sağ, 1 aşağı, 2 sol, 3 yukarı
const MAP0 = [3, 2, 1, 0];                                  // "/" ayna
const MAP1 = [1, 0, 3, 2];                                  // "\" ayna
const GEM = ['#5ee7ff', '#ff6b9a', '#ffd45e', '#7dff9b', '#b08cff'];
const NOTES = [523.25, 587.33, 659.25, 783.99, 880];

/* ---------- yardımcılar ---------- */
function rng(seed){ let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
const pop = n => { let c = 0; while (n) { c += n & 1; n >>= 1; } return c; };
const ease = t => 1 - Math.pow(1 - t, 3);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/* ---------- ışın izleme ---------- */
function trace(L, mask){
  const segs = [], lit = new Set(), touched = new Set(), seen = new Set();
  const stack = [{ x: L.ex, y: L.ey, d: L.ed }];
  while (stack.length){
    let { x, y, d } = stack.pop(), sx = x + .5, sy = y + .5;
    for (let guard = 0; guard < 200; guard++){
      const nx = x + DIRS[d][0], ny = y + DIRS[d][1];
      const edge = [x + .5 + DIRS[d][0] * .5, y + .5 + DIRS[d][1] * .5];
      if (nx < 0 || ny < 0 || nx >= COLS || ny >= ROWS){ segs.push([sx, sy, edge[0], edge[1]]); break; }
      const it = L.cell[ny * COLS + nx];
      if (!it){ x = nx; y = ny; continue; }
      if (it.t === 'w' || it.t === 'e'){ segs.push([sx, sy, edge[0], edge[1]]); break; }
      if (it.t === 'c'){ lit.add(it.id); x = nx; y = ny; continue; }   // kristal ışığı geçirir ve yanar
      const key = (ny * COLS + nx) * 4 + d;
      segs.push([sx, sy, nx + .5, ny + .5]);
      if (seen.has(key)) break;
      seen.add(key); touched.add(it.mi);
      const nd = ((mask >> it.mi) & 1 ? MAP1 : MAP0)[d];
      if (it.t === 's') stack.push({ x: nx, y: ny, d: nd });  // yansıyan kol, düz kol devam eder
      else d = nd;
      x = nx; y = ny; sx = nx + .5; sy = ny + .5;
    }
  }
  return { segs, lit, touched };
}

/* ---------- seviye üretimi ---------- */
function params(n){
  const m = Math.min(8, 1 + Math.ceil((n - 1) * .7));
  const c = n === 1 ? 1 : Math.min(5, 2 + Math.floor(n / 4));
  const s = n >= 4 ? Math.min(3, Math.floor((n - 2) / 3), m - 1) : 0;
  const w = n >= 6 ? Math.min(5, 1 + Math.floor((n - 6) / 3)) : 0;
  return { m, c, s, w };
}
function gen(n){
  const P = params(n), R = rng(n * 7919 + 13);
  const ri = k => Math.floor(R() * k);
  for (let attempt = 0; attempt < 600; attempt++){
    const cell = Array(COLS * ROWS).fill(null), free = [];
    // yayıcı: kenarda, içeri bakar
    let ex, ey, ed;
    const side = ri(4);
    if (side === 0){ ex = 0; ey = 1 + ri(ROWS - 2); ed = 0; }
    else if (side === 1){ ex = COLS - 1; ey = 1 + ri(ROWS - 2); ed = 2; }
    else if (side === 2){ ex = 1 + ri(COLS - 2); ey = 0; ed = 1; }
    else { ex = 1 + ri(COLS - 2); ey = ROWS - 1; ed = 3; }
    cell[ey * COLS + ex] = { t: 'e' };
    for (let i = 0; i < COLS * ROWS; i++) if (!cell[i]) free.push(i);
    const take = () => free.splice(ri(free.length), 1)[0];
    // aynaları ışının izlediği yol boyunca yerleştir (her ayna çözümde kullanılır)
    const items = []; let cx = ex, cy = ey, cd = ed, sol = 0, ok = true;
    for (let i = 0; i < P.m && ok; i++){
      const ahead = []; let ax = cx + DIRS[cd][0], ay = cy + DIRS[cd][1];
      while (ax >= 0 && ay >= 0 && ax < COLS && ay < ROWS && !cell[ay * COLS + ax]){ ahead.push([ax, ay]); ax += DIRS[cd][0]; ay += DIRS[cd][1]; }
      if (!ahead.length){ ok = false; break; }
      const [mx, my] = ahead[ri(ahead.length)], o = ri(2), idx = my * COLS + mx;
      const it = { t: i < P.s ? 's' : 'm', mi: i, x: mx, y: my };
      cell[idx] = it; items.push(it); free.splice(free.indexOf(idx), 1);
      sol |= o << i; cd = (o ? MAP1 : MAP0)[cd]; cx = mx; cy = my;
    }
    if (!ok) continue;
    const L = { ex, ey, ed, cell, items, crystals: [], n };
    const path = trace(L, sol), cand = new Set();
    for (const [x1, y1, x2, y2] of path.segs){
      const x0 = Math.ceil(Math.min(x1, x2) - .5 - 1e-6), xe = Math.floor(Math.max(x1, x2) - .5 + 1e-6);
      const y0 = Math.ceil(Math.min(y1, y2) - .5 - 1e-6), ye = Math.floor(Math.max(y1, y2) - .5 + 1e-6);
      for (let yy = y0; yy <= ye; yy++) for (let xx = x0; xx <= xe; xx++)
        if (xx >= 0 && yy >= 0 && xx < COLS && yy < ROWS && !cell[yy * COLS + xx]) cand.add(yy * COLS + xx);
    }
    const cl = [...cand];
    if (cl.length < P.c) continue;
    for (let i = 0; i < P.c; i++){
      const k = ri(cl.length), idx = cl.splice(k, 1)[0], it = { t: 'c', id: i, x: idx % COLS, y: (idx / COLS) | 0 };
      cell[idx] = it; L.crystals.push(it);
      const fi = free.indexOf(idx); if (fi >= 0) free.splice(fi, 1);
    }
    for (let i = 0; i < P.w && free.length; i++){ const idx = take(); cell[idx] = { t: 'w', x: idx % COLS, y: (idx / COLS) | 0 }; }
    // tüm durumları dene
    const solved = [];
    for (let mk = 0; mk < 1 << P.m; mk++) if (trace(L, mk).lit.size === P.c) solved.push(mk);
    if (!solved.length) continue;
    let init = ri(1 << P.m), tries = 0;
    while (solved.includes(init) && tries++ < 20) init = ri(1 << P.m);
    if (solved.includes(init)) continue;
    let par = 99, best = 0;
    for (const s of solved){ const d = pop(s ^ init); if (d < par){ par = d; best = s; } }
    if (par < Math.min(2, P.m) || (n === 1 && par !== 1)) continue;
    L.init = init; L.par = par; L.best = best; L.m = P.m;
    return L;
  }
  throw new Error('seviye üretilemedi: ' + n);
}

/* ---------- durum ---------- */
let L, mask, moves, level, state = 'menu', won = false, T = 0, hintOn = true, soundOn = localStorage.getItem('prz-snd') !== '0';
let progress = +localStorage.getItem('prz-lvl') || 1;
let stars = JSON.parse(localStorage.getItem('prz-stars') || '{}');
let tr, ang = [], lights = [], parts = [], ripples = [], flash = 0, introT = 0;

function load(n){
  level = n; L = gen(n); mask = L.init; moves = 0; won = false; hintOn = n === 1;
  ang = []; for (let i = 0; i < L.m; i++) ang[i] = ((mask >> i) & 1) ? Math.PI / 4 : -Math.PI / 4;
  lights = L.crystals.map(() => 0); parts = []; ripples = []; flash = 0; introT = 0;
  retrace();
  hud();
  $('toast').textContent = n === 1 ? 'Aynaya dokun. Işını kristale yönlendir.' : n === 4 ? 'Mor aynalar ışığı ikiye böler.' : n === 6 ? 'Koyu bloklar ışığı durdurur.' : '';
  $('toast').style.opacity = $('toast').textContent ? 1 : 0;
}
function retrace(){ tr = trace(L, mask); }
function starsFor(m){ return m <= L.par ? 3 : m <= L.par + 2 ? 2 : 1; }
function hud(){
  $('lvn').textContent = level; $('mv').textContent = moves; $('par').textContent = L.par;
  const s = starsFor(moves);
  [...$('stars').children].forEach((el, i) => el.classList.toggle('on', i < s));
}

/* ---------- ses ---------- */
let ac;
function unlock(){ try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); } catch (e) {} }
function tone(f, d, type = 'sine', v = .09, delay = 0, to = 0){
  if (!ac || !soundOn) return;
  const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime + delay;
  o.type = type; o.frequency.setValueAtTime(f, t); if (to) o.frequency.exponentialRampToValueAtTime(to, t + d);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + .008); g.gain.exponentialRampToValueAtTime(.0005, t + d);
  o.connect(g); g.connect(ac.destination); o.start(t); o.stop(t + d + .02);
}
const buzz = ms => { try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {} };

/* ---------- yerleşim ---------- */
const cv = $('cv'), ctx = cv.getContext('2d');
let W, H, DPR, cell, ox, oy;
function resize(){
  DPR = Math.min(devicePixelRatio || 1, 2); W = innerWidth; H = innerHeight;
  cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
  cv.style.width = W + 'px'; cv.style.height = H + 'px';
  const top = 128, bottom = 112;
  cell = Math.floor(Math.min((W - 24) / COLS, (H - top - bottom) / ROWS, 92));
  ox = Math.round((W - cell * COLS) / 2); oy = Math.round(top + (H - top - bottom - cell * ROWS) / 2);
}
addEventListener('resize', resize); resize();
const px = x => ox + x * cell, py = y => oy + y * cell;

/* ---------- parçacıklar ---------- */
function burst(x, y, color, n = 16, sp = 3){
  for (let i = 0; i < n; i++){
    const a = Math.random() * 6.283, v = (.4 + Math.random()) * sp * cell * .6;
    parts.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: .5 + Math.random() * .5, max: 1, c: color, s: 1.5 + Math.random() * 2.5 });
  }
}

/* ---------- çizim ---------- */
function rr(x, y, w, h, r){ ctx.beginPath(); ctx.roundRect ? ctx.roundRect(x, y, w, h, r) : ctx.rect(x, y, w, h); }
function drawBg(){
  const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, '#0b1230'); g.addColorStop(1, '#050816');
  ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  const a = T * .12;
  for (const [cx, cy, r, col] of [[.2 + Math.sin(a) * .08, .25, .6, 'rgba(94,231,255,.10)'], [.85, .7 + Math.cos(a * .8) * .06, .7, 'rgba(139,107,255,.12)']]){
    const rg = ctx.createRadialGradient(cx * W, cy * H, 0, cx * W, cy * H, r * Math.max(W, H));
    rg.addColorStop(0, col); rg.addColorStop(1, 'transparent'); ctx.fillStyle = rg; ctx.fillRect(0, 0, W, H);
  }
}
function drawTiles(){
  const pad = cell * .06;
  for (let y = 0; y < ROWS; y++) for (let x = 0; x < COLS; x++){
    rr(px(x) + pad, py(y) + pad, cell - pad * 2, cell - pad * 2, cell * .16);
    ctx.fillStyle = 'rgba(255,255,255,.035)'; ctx.fill();
    ctx.strokeStyle = 'rgba(255,255,255,.055)'; ctx.lineWidth = 1; ctx.stroke();
  }
}
function drawEmitter(){
  const cx = px(L.ex + .5), cy = py(L.ey + .5), d = DIRS[L.ed], r = cell * .3;
  ctx.save(); ctx.translate(cx, cy);
  rr(-cell * .38, -cell * .38, cell * .76, cell * .76, cell * .2);
  const g = ctx.createLinearGradient(0, -cell * .4, 0, cell * .4); g.addColorStop(0, '#26335f'); g.addColorStop(1, '#141c3d');
  ctx.fillStyle = g; ctx.fill(); ctx.strokeStyle = 'rgba(94,231,255,.5)'; ctx.lineWidth = 1.5; ctx.stroke();
  ctx.rotate(Math.atan2(d[1], d[0]));
  ctx.fillStyle = '#d9fbff'; rr(r * .1, -cell * .09, cell * .27, cell * .18, cell * .06); ctx.fill();
  const rg = ctx.createRadialGradient(0, 0, 0, 0, 0, r); rg.addColorStop(0, '#ffffff'); rg.addColorStop(.45, 'rgba(94,231,255,.9)'); rg.addColorStop(1, 'rgba(94,231,255,0)');
  ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = rg; ctx.beginPath(); ctx.arc(0, 0, r * (1 + Math.sin(T * 4) * .06), 0, 7); ctx.fill();
  ctx.restore();
}
function drawWall(it){
  const x = px(it.x) + cell * .1, y = py(it.y) + cell * .1, s = cell * .8;
  rr(x, y, s, s, cell * .16);
  const g = ctx.createLinearGradient(x, y, x, y + s); g.addColorStop(0, '#2a2f4a'); g.addColorStop(1, '#171a2e');
  ctx.fillStyle = g; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,.12)'; ctx.lineWidth = 1.2; ctx.stroke();
  ctx.strokeStyle = 'rgba(255,255,255,.07)'; ctx.beginPath();
  ctx.moveTo(x + s * .22, y + s * .78); ctx.lineTo(x + s * .78, y + s * .22); ctx.stroke();
}
function drawMirror(it, i){
  const cx = px(it.x + .5), cy = py(it.y + .5), split = it.t === 's';
  const tgt = ((mask >> i) & 1) ? Math.PI / 4 : -Math.PI / 4;
  ang[i] += (tgt - ang[i]) * .28;
  const hot = tr.touched.has(i);
  // soket
  ctx.beginPath(); ctx.arc(cx, cy, cell * .36, 0, 7);
  ctx.fillStyle = 'rgba(255,255,255,.04)'; ctx.fill();
  ctx.strokeStyle = split ? 'rgba(139,107,255,.45)' : 'rgba(94,231,255,.35)'; ctx.lineWidth = 1.4; ctx.stroke();
  ctx.save(); ctx.translate(cx, cy); ctx.rotate(ang[i]);
  const len = cell * .72, th = cell * .13;
  if (hot){
    ctx.globalCompositeOperation = 'lighter';
    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, cell * .55); g.addColorStop(0, split ? 'rgba(139,107,255,.35)' : 'rgba(94,231,255,.32)'); g.addColorStop(1, 'transparent');
    ctx.fillStyle = g; ctx.fillRect(-cell, -cell, cell * 2, cell * 2); ctx.globalCompositeOperation = 'source-over';
  }
  rr(-len / 2, -th / 2, len, th, th / 2);
  const g = ctx.createLinearGradient(0, -th / 2, 0, th / 2);
  if (split){ g.addColorStop(0, 'rgba(210,198,255,.95)'); g.addColorStop(.5, 'rgba(139,107,255,.55)'); g.addColorStop(1, 'rgba(210,198,255,.9)'); }
  else { g.addColorStop(0, '#ffffff'); g.addColorStop(.5, '#bfe9ff'); g.addColorStop(1, '#6fb5e8'); }
  ctx.fillStyle = g; ctx.fill();
  ctx.strokeStyle = 'rgba(255,255,255,.7)'; ctx.lineWidth = 1; ctx.stroke();
  if (split){ ctx.fillStyle = '#fff'; ctx.beginPath(); ctx.arc(0, 0, th * .55, 0, 7); ctx.fill(); }
  ctx.restore();
}
function gemPath(cx, cy, r){
  ctx.beginPath();
  for (let k = 0; k < 6; k++){ const a = k * Math.PI / 3 - Math.PI / 2; ctx[k ? 'lineTo' : 'moveTo'](cx + Math.cos(a) * r, cy + Math.sin(a) * r); }
  ctx.closePath();
}
function drawCrystal(it){
  const cx = px(it.x + .5), cy = py(it.y + .5), r = cell * .3, col = GEM[it.id % GEM.length], v = lights[it.id];
  ctx.save();
  if (v > .01){
    ctx.globalCompositeOperation = 'lighter';
    const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, cell * (.55 + .12 * Math.sin(T * 5 + it.id)));
    g.addColorStop(0, col + 'cc'); g.addColorStop(1, 'transparent'); ctx.globalAlpha = v; ctx.fillStyle = g;
    ctx.fillRect(cx - cell, cy - cell, cell * 2, cell * 2); ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
  }
  gemPath(cx, cy, r * (1 + v * .08));
  const g = ctx.createLinearGradient(cx - r, cy - r, cx + r, cy + r);
  if (v > .01){ g.addColorStop(0, '#ffffff'); g.addColorStop(.5, col); g.addColorStop(1, col + '99'); }
  else { g.addColorStop(0, col + '40'); g.addColorStop(1, col + '14'); }
  ctx.fillStyle = g; ctx.fill();
  ctx.strokeStyle = v > .01 ? '#fff' : col + '99'; ctx.lineWidth = v > .01 ? 1.6 : 1.4; ctx.stroke();
  ctx.strokeStyle = 'rgba(255,255,255,' + (.2 + v * .5) + ')'; ctx.lineWidth = 1; ctx.beginPath();
  ctx.moveTo(cx, cy - r); ctx.lineTo(cx, cy + r * .1); ctx.moveTo(cx - r * .87, cy - r * .5); ctx.lineTo(cx, cy + r * .1); ctx.moveTo(cx + r * .87, cy - r * .5); ctx.lineTo(cx, cy + r * .1);
  ctx.stroke();
  ctx.restore();
}
function drawBeams(){
  ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.lineCap = 'round'; ctx.lineJoin = 'round';
  const k = cell / 64, fl = .9 + Math.sin(T * 30) * .04 + (flash > 0 ? flash : 0);
  const layers = [[26 * k, .05], [16 * k, .09], [9 * k, .22], [4.2 * k, .95]];
  for (const [w, a] of layers){
    ctx.lineWidth = w; ctx.strokeStyle = w < 5 * k ? `rgba(255,255,255,${a * fl})` : `rgba(94,231,255,${a * fl})`;
    ctx.beginPath();
    for (const [x1, y1, x2, y2] of tr.segs){ ctx.moveTo(px(x1), py(y1)); ctx.lineTo(px(x2), py(y2)); }
    ctx.stroke();
  }
  // akan ışık noktaları
  ctx.fillStyle = 'rgba(255,255,255,.9)';
  for (const [x1, y1, x2, y2] of tr.segs){
    const len = Math.hypot(x2 - x1, y2 - y1); if (len < .2) continue;
    const n = Math.max(1, Math.round(len)), dx = (x2 - x1) / len, dy = (y2 - y1) / len;
    for (let i = 0; i < n; i++){ const t = ((T * .9 + i / n) % 1) * len; ctx.beginPath(); ctx.arc(px(x1 + dx * t), py(y1 + dy * t), 2.2 * k + 1, 0, 7); ctx.fill(); }
  }
  ctx.restore();
}
function drawFx(dt){
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  for (const p of parts){ p.x += p.vx * dt; p.y += p.vy * dt; p.vx *= .985; p.vy = p.vy * .985 + cell * .9 * dt; p.life -= dt;
    ctx.globalAlpha = clamp(p.life * 2, 0, 1); ctx.fillStyle = p.c; ctx.beginPath(); ctx.arc(p.x, p.y, p.s, 0, 7); ctx.fill(); }
  parts = parts.filter(p => p.life > 0);
  for (const r of ripples){ r.t += dt; const k = r.t / .5; ctx.globalAlpha = clamp(1 - k, 0, 1) * .8; ctx.strokeStyle = '#fff'; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.arc(r.x, r.y, cell * (.2 + k * .5), 0, 7); ctx.stroke(); }
  ripples = ripples.filter(r => r.t < .5);
  if (hintOn && moves === 0 && state === 'play'){
    const it = L.items[0], k = (T * 1.1) % 1;
    ctx.globalAlpha = (1 - k) * .9; ctx.strokeStyle = '#fff'; ctx.lineWidth = 2.2;
    ctx.beginPath(); ctx.arc(px(it.x + .5), py(it.y + .5), cell * (.4 + k * .3), 0, 7); ctx.stroke();
  }
  ctx.restore();
}

/* ---------- giriş ---------- */
function flip(i, cx, cy){
  mask ^= 1 << i; moves++;
  const before = tr.lit.size; retrace();
  ripples.push({ x: cx, y: cy, t: 0 });
  tone(mask >> i & 1 ? 760 : 620, .09, 'triangle', .08, 0, 400); buzz(8);
  hintOn = false; $('toast').style.opacity = 0;
  hud();
  tr.lit.forEach(id => { if (lights[id] === 0){ /* yeni yanan kristal */
    const c = L.crystals[id]; burst(px(c.x + .5), py(c.y + .5), GEM[id % GEM.length], 22);
    tone(NOTES[id % NOTES.length], .5, 'sine', .11, .05); buzz(15); } });
  if (tr.lit.size === L.crystals.length) win();
}
function win(){
  won = true; state = 'won'; flash = .6;
  const s = starsFor(moves);
  const key = 'l' + level; if (!stars[key] || stars[key] < s){ stars[key] = s; localStorage.setItem('prz-stars', JSON.stringify(stars)); }
  if (level + 1 > progress){ progress = level + 1; localStorage.setItem('prz-lvl', progress); }
  L.crystals.forEach((c, i) => setTimeout(() => { burst(px(c.x + .5), py(c.y + .5), GEM[i % GEM.length], 36, 4.5); }, 120 * i));
  [523.25, 659.25, 783.99, 1046.5].forEach((f, i) => tone(f, .55, 'sine', .1, .15 + i * .1));
  buzz(60);
  setTimeout(() => {
    $('wt').textContent = s === 3 ? 'Kusursuz' : s === 2 ? 'Harika' : 'Tamamlandı';
    $('wd').textContent = s === 3 ? `${moves} hamlede çözdün` : `${moves} hamlede çözdün · en iyi ${L.par}`;
    const big = [...$('bigstars').children]; big.forEach(el => { el.classList.remove('on'); el.style.animationDelay = ''; });
    $('win').classList.add('on'); $('hud').style.opacity = 0; $('dock').style.opacity = 0;
    big.slice(0, s).forEach((el, i) => setTimeout(() => { el.classList.add('on'); tone(700 + i * 160, .25, 'sine', .08); }, 250 + i * 220));
  }, 900);
}
function next(){
  $('win').classList.remove('on'); $('hud').style.opacity = 1; $('dock').style.opacity = 1;
  state = 'play'; load(level + 1);
}
cv.addEventListener('pointerdown', e => {
  unlock();
  if (state !== 'play') return;
  const gx = Math.floor((e.clientX - ox) / cell), gy = Math.floor((e.clientY - oy) / cell);
  if (gx < 0 || gy < 0 || gx >= COLS || gy >= ROWS) return;
  const it = L.cell[gy * COLS + gx];
  if (it && (it.t === 'm' || it.t === 's')) flip(it.mi, px(gx + .5), py(gy + .5));
});
$('play').addEventListener('click', () => { unlock(); startGame(); });
$('next').addEventListener('click', next);
$('restart').addEventListener('click', () => { if (state === 'play'){ const n = level; load(n); } });
function setSnd(){ $('snd').classList.toggle('off', !soundOn); }
$('snd').addEventListener('click', () => { soundOn = !soundOn; localStorage.setItem('prz-snd', soundOn ? 1 : 0); setSnd(); unlock(); tone(660, .08); });
setSnd();

function startGame(){
  $('menu').classList.remove('on'); $('hud').style.opacity = 1; $('dock').style.opacity = 1; state = 'play'; load(progress > 1 && !stars['l' + progress] ? progress : Math.max(1, progress));
}

/* ---------- gösteri modu (?demo) — reklam kaydı için kendi kendine çözer ---------- */
function demoStep(){
  if (state === 'won'){ setTimeout(demoStep, 1600); return; }
  if (state !== 'play'){ setTimeout(demoStep, 500); return; }
  const diff = mask ^ L.best;
  if (!diff){ setTimeout(demoStep, 400); return; }
  let i = 0; while (!((diff >> i) & 1)) i++;
  const it = L.items[i]; flip(i, px(it.x + .5), py(it.y + .5));
  setTimeout(demoStep, 900);
}

/* ---------- döngü ---------- */
let last = performance.now();
function loop(now){
  const dt = Math.min(.05, (now - last) / 1000); last = now; T += dt;
  if (DEMO && state === 'won' && $('win').classList.contains('on')) next();
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
  drawBg();
  if (L){
    drawTiles(); drawEmitter();
    for (const it of L.cell) if (it && it.t === 'w') drawWall(it);
    drawBeams();
    L.crystals.forEach(c => { const on = tr.lit.has(c.id) ? 1 : 0; lights[c.id] += (on - lights[c.id]) * Math.min(1, dt * 10); });
    for (const it of L.items) drawMirror(it, it.mi);
    for (const c of L.crystals) drawCrystal(c);
    drawFx(dt); flash = Math.max(0, flash - dt * 1.2);
  }
  requestAnimationFrame(loop);
}
load(progress);
$('cont').textContent = progress > 1 ? `Devam: Seviye ${progress}` : '';
if (DEMO){ $('menu').classList.remove('on'); $('hud').style.opacity = 1; $('dock').style.opacity = 1; state = 'play'; load(1); setTimeout(demoStep, 1200); }
requestAnimationFrame(loop);
window.__p = { get state(){ return state; }, get level(){ return level; }, get moves(){ return moves; }, solve(){ const d = mask ^ L.best; for (let i = 0; i < L.m; i++) if ((d >> i) & 1){ const it = L.items[i]; flip(i, px(it.x + .5), py(it.y + .5)); } }, load, gen };
})();
