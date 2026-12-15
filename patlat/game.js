'use strict';
const $ = id => document.getElementById(id);
const cv = $('c'), ctx = cv.getContext('2d');
const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), TAU = Math.PI * 2;
const mb = a => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const store = (k, d) => { try { const v = JSON.parse(localStorage.getItem(k)); return v == null ? d : v; } catch (e) { return d; } };
const save = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} };

/* ---------- veri ---------- */
const NLV = 10000, C = 7, R = 9;
const COL = ['#ff4d6a', '#4d9bff', '#4de07a', '#ffd23a', '#c070ff'];
let LP = Object.assign({ u: 1, s: {}, b: {} }, store('pat-lv', {}));
let INV = Object.assign({ ham: 2, kar: 2 }, store('pat-inv', {}));
let GIFT = Object.assign({ day: '' }, store('pat-gift', {}));
let LIFE = Object.assign({ n: 5, t: 0 }, store('pat-life', {}));
let soundOn = localStorage.getItem('pat-snd') !== '0';
const lpSave = () => save('pat-lv', LP), invSave = () => save('pat-inv', INV), giftSave = () => save('pat-gift', GIFT), lifeSave = () => save('pat-life', LIFE);
const totalStars = () => Object.values(LP.s).reduce((a, b) => a + b, 0);
const totalScore = () => Object.values(LP.b).reduce((a, b) => a + b, 0);
const dayKey = (d = new Date()) => d.getFullYear() + '-' + (d.getMonth() + 1) + '-' + d.getDate();
const DIFFN = ['Kolay', 'Normal', 'Dikkat', 'Zor!', 'Çok Zor!'];

function lvCfg(n){
  const r = mb(n * 2654435761 >>> 0), ramp = 1 - Math.exp(-n / 60), late = Math.min(1, n / 4000);
  const tenth = n % 10 === 0, fifth = n % 5 === 0 && !tenth;
  const diff = tenth ? 4 : fifth ? 3 : n >= 8 && (n % 7 === 0 || n % 10 === 4) ? 2 : n <= 6 ? 0 : 1;
  const dm = [.9, 1, 1.08, 1.2, 1.36][diff] * (1 + .2 * late), ease = n <= 5 ? .7 : 1;
  const colors = n < 4 ? 3 : n < 14 ? 4 : 5;
  const moves = Math.max(12, Math.round((27 - Math.min(7, ramp * 8)) / (1 + (dm - 1) * .8)));
  const type = n <= 2 ? 'col' : n >= 4 && n % 4 === 0 ? 'crate' : n % 3 === 0 ? 'score' : 'col';
  const nc = type === 'crate' ? Math.min(22, Math.round(5 + ramp * 15)) : n >= 9 && n % 2 === 1 ? Math.round(Math.min(22, 4 + ramp * 14) * .5) : 0;
  const goals = [];
  if (type === 'col'){
    const g2 = n >= 20 && r() < .5, c1 = Math.floor(r() * colors); let c2 = (c1 + 1 + Math.floor(r() * (colors - 1))) % colors;
    const tot = moves * (.85 + .5 * ramp) * dm * ease; goals.push({ t: 'col', k: c1, n: Math.round((g2 ? tot * .6 : tot) / 1) });
    if (g2) goals.push({ t: 'col', k: c2, n: Math.round(tot * .6) });
  } else if (type === 'score') goals.push({ t: 'score', n: Math.round(moves * (40 + 40 * ramp) * dm * ease / 10) * 10 });
  else goals.push({ t: 'crate', n: nc });
  return { n, diff, tenth, fifth, colors, moves, type, nc, hp2: n >= 30, goals, seed: n * 7919 + 13 };
}

/* ---------- ses ---------- */
let ac, audioLoading = false, musicG = null, musicS = null, _m = null; const buf = {};
function out(){ if (!_m){ const c = ac.createDynamicsCompressor(); c.threshold.value = -16; c.ratio.value = 5; const m = ac.createGain(); m.gain.value = .9; m.connect(c); c.connect(ac.destination); _m = m; } return _m; }
function unlock(){
  try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); } catch (e) {}
  if (ac && !audioLoading){ audioLoading = true; for (const n of ['ui', 'kill', 'hurt', 'big_kill', 'level_up', 'revive', 'music']) fetch('sfx/' + n + '.mp3').then(r => r.arrayBuffer()).then(b => ac.decodeAudioData(b)).then(d => { buf[n] = d; if (n === 'music') startMusic(); }).catch(() => {}); }
}
function sfx(n, v = .6, rate = 1){ if (!ac || !soundOn || !buf[n]) return false; const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = buf[n]; s.playbackRate.value = rate; g.gain.value = v; s.connect(g); g.connect(out()); s.start(); return true; }
function startMusic(){ if (!ac || !buf.music || musicS) return; musicS = ac.createBufferSource(); musicG = ac.createGain(); musicS.buffer = buf.music; musicS.loop = true; musicG.gain.value = soundOn ? .16 : 0; musicS.connect(musicG); musicG.connect(out()); musicS.start(); }
function tone(f, d, type = 'sine', v = .08, delay = 0, to = 0){
  if (!ac || !soundOn) return; const o = ac.createOscillator(), g = ac.createGain(), t0 = ac.currentTime + delay;
  o.type = type; o.frequency.setValueAtTime(f, t0); if (to) o.frequency.exponentialRampToValueAtTime(to, t0 + d);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .006); g.gain.exponentialRampToValueAtTime(.0005, t0 + d); o.connect(g); g.connect(out()); o.start(t0); o.stop(t0 + d + .02);
}
function popSnd(n){ const r = Math.pow(2, Math.min(12, n) / 12 * .9); if (!sfx('kill', .5, r)) tone(300 * r, .12, 'triangle', .1, 0, 600 * r); }
const buzz = ms => { try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {} };
const ui = () => { unlock(); sfx('ui', .6); };
function setSound(on){ soundOn = on; localStorage.setItem('pat-snd', on ? '1' : '0'); if (musicG && ac) musicG.gain.setTargetAtTime(on ? .16 : 0, ac.currentTime, .1); $('sndimg').src = on ? 'ic-snd.webp' : 'ic-sndoff.webp'; }

/* ---------- görseller ---------- */
const TL = new Image(), BG = new Image(); let tlOK = false, bgOK = false;
TL.onload = () => { tlOK = true; }; BG.onload = () => { bgOK = true; }; TL.src = 'tiles.webp'; BG.src = 'bg.webp';

/* ---------- ekran ---------- */
let W, H, DPR, cell = 50, ox = 0, oy = 0;
function layout(){
  const playing = document.body.classList.contains('playing');
  const top = playing ? $('hud').getBoundingClientRect().bottom + 6 : 150, bot = playing ? $('boost').getBoundingClientRect().top - 12 : H - 120;
  cell = Math.floor(Math.max(30, Math.min((W - 24) / C, (bot - top) / R)));
  ox = Math.round((W - C * cell) / 2); oy = Math.round(top + Math.max(0, (bot - top - R * cell) / 2));
}
function resize(){ DPR = Math.min(2, devicePixelRatio || 1); W = innerWidth; H = innerHeight; cv.width = W * DPR; cv.height = H * DPR; layout(); }
addEventListener('resize', resize); resize();

/* ---------- oyun durumu ---------- */
let state = 'menu', grid = [], parts = [], rings = [], texts = [], shake = 0, t = 0;
let cur = 1, L = null, moves = 0, score = 0, collected = {}, cratesLeft = 0, acting = false, hammer = false, bonusRun = false, revivedTimes = 0, hue = 220;
const tyOf = r => oy + r * cell + cell / 2, txOf = c => ox + c * cell + cell / 2;
const tileAt = (c, r) => c >= 0 && c < C && r >= 0 && r < R ? grid[c][r] : null;
function mk(k, py){ return { k, hp: k === 9 ? 1 : 0, mx: 1, py, v: 0, sc: 1, fl: 0 }; }

function buildLevel(n){
  cur = n; L = lvCfg(n); moves = L.moves; score = 0; collected = {}; revivedTimes = 0; acting = false; hammer = false; bonusRun = false; parts = []; rings = []; texts = []; shake = 0;
  hue = (Math.floor((n - 1) / 50) * 47 + 215) % 360;
  const r = mb(L.seed); grid = [];
  for (let c = 0; c < C; c++){ grid[c] = []; for (let rr = 0; rr < R; rr++) grid[c][rr] = mk(Math.floor(r() * L.colors), tyOf(rr)); }
  let placed = 0, guard = 0;
  while (placed < L.nc && guard++ < 300){ const c = Math.floor(r() * C), rr = Math.floor(r() * (R - 2)); const tl = grid[c][rr]; if (tl.k === 9) continue; tl.k = 9; tl.hp = tl.mx = L.hp2 && r() < .5 ? 2 : 1; placed++; }
  cratesLeft = placed; if (L.goals[0].t === 'crate') L.goals[0].n = placed;
  if (!hasMove()) shuffle(false);
  for (let c = 0; c < C; c++) for (let rr = 0; rr < R; rr++){ const tl = grid[c][rr]; tl.py = tyOf(rr) - (R + 2 + (R - rr) * .7 + c * .5) * cell; tl.v = 0; }
}
function hasMove(){
  for (let c = 0; c < C; c++) for (let r = 0; r < R; r++){ const a = grid[c][r]; if (!a) continue; if (a.k >= 5 && a.k < 9) return true; if (a.k < 5){ const b = tileAt(c + 1, r), d = tileAt(c, r + 1); if ((b && b.k === a.k) || (d && d.k === a.k)) return true; } }
  return false;
}
function shuffle(anim){
  const cells = []; for (let c = 0; c < C; c++) for (let r = 0; r < R; r++){ const a = grid[c][r]; if (a && a.k < 5) cells.push(a); }
  const ks = cells.map(a => a.k);
  for (let tries = 0; tries < 30; tries++){
    for (let i = ks.length - 1; i > 0; i--){ const j = Math.floor(Math.random() * (i + 1)); [ks[i], ks[j]] = [ks[j], ks[i]]; }
    cells.forEach((a, i) => a.k = ks[i]); if (hasMove()) break;
    if (tries === 29 && cells.length > 1){ cells[0].k = cells[1].k = cells[0].k; }
  }
  if (anim) for (const a of cells) a.sc = .2;
}
function nbrs(c, r){ return [[c + 1, r], [c - 1, r], [c, r + 1], [c, r - 1]]; }
function group(c, r){
  const k = grid[c][r].k, seen = new Set([c * 16 + r]), q = [[c, r]], out = [];
  while (q.length){ const [x, y] = q.pop(); out.push([x, y]); for (const [a, b] of nbrs(x, y)){ const tl = tileAt(a, b); if (tl && tl.k === k && !seen.has(a * 16 + b)){ seen.add(a * 16 + b); q.push([a, b]); } } }
  return out;
}

/* ---------- patlatma ---------- */
function burst(c, r, k, n = 7){
  const x = txOf(c), y = tyOf(r), col = COL[k] || (k === 9 ? '#c47a3c' : '#ffffff');
  for (let i = 0; i < n; i++){ const a = Math.random() * TAU, sp = 120 + Math.random() * 260; parts.push({ x, y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 120, life: .55 + Math.random() * .35, col, sz: cell * (.08 + Math.random() * .1), rot: Math.random() * 6, vr: (Math.random() - .5) * 14 }); }
}
function addText(x, y, s, size = 26, col = '#fff'){ texts.push({ x, y, s, size, col, life: 1 }); }
function msg(s){ const m = $('msg'); m.textContent = s; m.style.transition = 'none'; m.style.opacity = 1; m.style.transform = 'scale(.6)'; requestAnimationFrame(() => { m.style.transition = 'transform .35s cubic-bezier(.2,1.6,.4,1),opacity .6s .5s'; m.style.transform = 'scale(1)'; m.style.opacity = 0; }); }

// patlatılacak kümeyi (zincir dahil) hesapla ve uygula
function execute(seed, origin){
  const rem = new Set(), dmg = new Set(), queue = [], trig = new Set(); let n = 0;
  const add = (c, r) => {
    const tl = tileAt(c, r); if (!tl) return; const key = c * 16 + r; if (rem.has(key)) return;
    if (tl.k === 9){ if (dmg.has(key)) return; dmg.add(key); tl.hp--; tl.fl = 1; if (tl.hp > 0){ burst(c, r, 9, 4); return; } }
    rem.add(key); if (tl.k >= 5 && tl.k < 9 && !trig.has(key)){ trig.add(key); queue.push([c, r, tl.k]); }
  };
  for (const [c, r] of seed) add(c, r);
  let big = 0;
  while (queue.length){
    const [c, r, k] = queue.shift(); big++;
    if (k === 5){ for (let dc = -2; dc <= 2; dc++) for (let dr = -2; dr <= 2; dr++) if (Math.max(Math.abs(dc), Math.abs(dr)) <= 1 || (dc === 0 || dr === 0)) add(c + dc, r + dr); rings.push({ x: txOf(c), y: tyOf(r), r: 0, life: .5, col: '#ffb030' }); }
    else if (k === 6){ for (let cc = 0; cc < C; cc++) add(cc, r); rings.push({ x: txOf(c), y: tyOf(r), r: 0, life: .4, col: '#ffffff', h: 1 }); }
    else if (k === 7){ for (let rr = 0; rr < R; rr++) add(c, rr); rings.push({ x: txOf(c), y: tyOf(r), r: 0, life: .4, col: '#ffffff', v: 1 }); }
    else if (k === 8){ const cnt = [0, 0, 0, 0, 0]; for (let cc = 0; cc < C; cc++) for (let rr = 0; rr < R; rr++){ const a = grid[cc][rr]; if (a && a.k < 5) cnt[a.k]++; } let best = 0; cnt.forEach((v, i) => { if (v > cnt[best]) best = i; }); for (let cc = 0; cc < C; cc++) for (let rr = 0; rr < R; rr++){ const a = grid[cc][rr]; if (a && a.k === best) add(cc, rr); } rings.push({ x: txOf(c), y: tyOf(r), r: 0, life: .6, col: '#c070ff' }); }
  }
  // grup çevresindeki sandıklar
  if (origin) for (const [c, r] of seed) for (const [a, b] of nbrs(c, r)){ const tl = tileAt(a, b); if (tl && tl.k === 9) add(a, b); }
  let sx = 0, sy = 0;
  for (const key of rem){
    const c = key >> 4, r = key & 15, tl = grid[c][r]; if (!tl) continue; n++;
    if (tl.k < 5){ collected[tl.k] = (collected[tl.k] || 0) + 1; burst(c, r, tl.k, 6); } else if (tl.k === 9){ cratesLeft--; burst(c, r, 9, 10); } else burst(c, r, 3, 10);
    sx += txOf(c); sy += tyOf(r); grid[c][r] = null;
  }
  const pts = n * (10 + Math.min(n, 12) * 2) + big * 120; score += pts;
  if (n){ addText(sx / n, sy / n, '+' + pts, clamp(22 + n * 1.6, 22, 44)); popSnd(n); if (big){ shake = Math.min(14, 6 + big * 3); sfx('big_kill', .8); buzz(40); } else buzz(12); }
  return n;
}
function gravity(){
  for (let c = 0; c < C; c++){
    const col = []; for (let r = R - 1; r >= 0; r--) if (grid[c][r]) col.push(grid[c][r]);
    const need = R - col.length; let top = tyOf(0);
    for (let i = 0; i < need; i++){ const nt = mk(Math.floor(Math.random() * L.colors), top - (i + 1) * cell * 1.05); col.push(nt); }
    for (let r = R - 1, i = 0; r >= 0; r--, i++) grid[c][r] = col[i];
  }
}
function tap(c, r){
  if (state !== 'play' || acting || bonusRun) return; const tl = grid[c][r]; if (!tl) return;
  if (hammer){
    hammer = false; $('b-ham').classList.remove('act'); INV.ham--; invSave(); renderBoost(); acting = true;
    const wasCrate = tl.k === 9; if (wasCrate){ tl.hp = 1; } execute([[c, r]], false); if (tl.k < 9) {} gravity(); shake = 6; sfx('big_kill', .6); return;
  }
  if (tl.k === 9){ bump(c, r); return; }
  if (tl.k < 5){
    const g = group(c, r); if (g.length < 2){ bump(c, r); sfx('hurt', .3, 1.4); return; }
    moves--; acting = true; const n = g.length;
    let make = null; if (n >= 9) make = 8; else if (n >= 7) make = (c + r) % 2 ? 6 : 7; else if (n >= 5) make = 5;
    const seed = make ? g.filter(([a, b]) => !(a === c && b === r)) : g;
    execute(seed, true);
    if (make){ const keep = grid[c][r]; keep.k = make; keep.hp = 0; keep.sc = .3; rings.push({ x: txOf(c), y: tyOf(r), r: 0, life: .35, col: '#fff' }); addText(txOf(c), tyOf(r) - cell, make === 8 ? 'GÖKKUŞAĞI!' : make === 5 ? 'BOMBA!' : 'ROKET!', 22, '#ffe27a'); }
    else if (n >= 5) { const k = grid[c][r]; }
    if (n >= 11) msg('Efsane!'); else if (n >= 8) msg('Muhteşem!'); else if (n >= 6) msg('Süper!');
    gravity(); return;
  }
  // özel parça
  moves--; acting = true; execute([[c, r]], false); gravity();
}
function bump(c, r){ const tl = grid[c][r]; if (tl) tl.sc = .85; }

/* ---------- akış ---------- */
const goalLeft = g => g.t === 'col' ? Math.max(0, g.n - (collected[g.k] || 0)) : g.t === 'crate' ? Math.max(0, cratesLeft) : Math.max(0, g.n - score);
const goalsDone = () => L.goals.every(g => goalLeft(g) === 0);
function renderHud(){
  $('mv').textContent = moves; $('mvb').classList.toggle('low', moves <= 3 && state === 'play'); $('lvt').textContent = 'Bölüm ' + cur;
  $('goals').innerHTML = L.goals.map(g => { const left = goalLeft(g), k = g.t === 'col' ? g.k : g.t === 'crate' ? 9 : -1;
    const ic = k >= 0 ? `<i class="tl" style="background-position:${-k * 40}px 0"></i>` : '<img src="ic-star.webp" width="34" height="34" alt="">';
    return `<div class="gc${left === 0 ? ' done' : ''}">${ic}<b>${g.t === 'score' ? score + '/' + g.n : left}</b><svg class="ck" viewBox="0 0 24 24"><circle cx="12" cy="12" r="11" fill="#2fbf3a"/><path d="M6 12.5l4 4 8-9" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg></div>`; }).join('');
}
function renderBoost(){
  for (const [id, n, k] of [['ham', 'n-ham', 'ham'], ['kar', 'n-kar', 'kar']]){ const el = $(n); if (INV[k] > 0){ el.className = 'n'; el.textContent = INV[k]; } else { el.className = 'n pl'; el.innerHTML = '<img src="ic-plus.webp" alt="">'; } }
}
function startLevel(n){
  document.body.classList.add('playing'); showOnly(null); layout(); buildLevel(n); state = 'play'; renderHud(); renderBoost(); setSnd();
  addText(W / 2, oy - 6, L.tenth || L.fifth ? 'Zor Bölüm!' : 'Hazır!', 30, '#ffe27a');
}
function checkEnd(){
  if (goalsDone()){ winLevel(); return; }
  if (moves <= 0){ state = 'fail'; $('f-p').textContent = L.goals.some(g => goalLeft(g) < Math.max(6, g.n * .25)) ? 'Hedefe az kaldı! 5 hamle daha ister misin?' : '5 hamle daha ister misin?'; $('fail').classList.add('on'); sfx('hurt', .7); return; }
  if (!hasMove()){ shuffle(true); msg('Karıştırıldı!'); }
}
function winLevel(){
  state = 'bonus'; bonusRun = true; sfx('level_up', .9); buzz(60);
  const left = moves; let i = 0;
  const step = () => {
    if (i >= left || i >= 12){ setTimeout(showWin, 450); return; }
    i++; const cs = []; for (let c = 0; c < C; c++) for (let r = 0; r < R; r++){ const a = grid[c][r]; if (a && a.k < 9) cs.push([c, r]); }
    if (cs.length){ const [c, r] = cs[Math.floor(Math.random() * cs.length)]; const a = grid[c][r]; burst(c, r, a.k < 5 ? a.k : 3, 8); grid[c][r] = null; score += 60; popSnd(i); rings.push({ x: txOf(c), y: tyOf(r), r: 0, life: .3, col: '#ffe27a' }); }
    setTimeout(step, 110);
  };
  setTimeout(step, 400);
  const ratio = moves / L.moves; L.stars = ratio >= .3 ? 3 : ratio >= .12 ? 2 : 1;
}
function showWin(){
  state = 'won'; document.body.classList.remove('playing');
  const prev = LP.b[cur] || 0, rec = score > prev;
  LP.s[cur] = Math.max(LP.s[cur] || 0, L.stars); LP.b[cur] = Math.max(prev, score); if (cur >= LP.u) LP.u = Math.min(NLV, cur + 1); lpSave();
  $('w-sc').textContent = score.toLocaleString('tr-TR'); $('w-rec').textContent = rec && prev ? 'Yeni rekor!' : '';
  $('w-next').style.display = cur >= NLV ? 'none' : ''; const st = $('w-stars'); [...st.children].forEach(i => i.classList.remove('on')); $('win').classList.add('on');
  [...st.children].forEach((i, k) => setTimeout(() => { if (k < L.stars){ i.classList.add('on'); sfx('revive', .4, 1 + k * .2); } }, 350 + k * 260));
}
function loseLife(){ lifeTick(); if (LIFE.n >= LIFE_MAX) LIFE.t = Date.now(); LIFE.n = Math.max(0, LIFE.n - 1); lifeSave(); renderHearts(); }
function giveUp(){ $('fail').classList.remove('on'); $('quit').classList.remove('on'); loseLife(); document.body.classList.remove('playing'); state = 'menu'; openMap(Math.floor((cur - 1) / 50)); }

/* ---------- çizim ---------- */
function rr(x, y, w, h, r){ ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r); ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath(); }
function drawBg(){
  ctx.fillStyle = '#0f1250'; ctx.fillRect(0, 0, W, H);
  if (bgOK){ const sc = Math.max(W / BG.width, H / BG.height), w = BG.width * sc, h = BG.height * sc; ctx.drawImage(BG, (W - w) / 2, (H - h) / 2, w, h); }
  ctx.save(); ctx.globalCompositeOperation = 'color'; ctx.fillStyle = `hsla(${hue},70%,52%,.5)`; ctx.fillRect(0, 0, W, H); ctx.restore();
  const vg = ctx.createRadialGradient(W / 2, H * .5, W * .2, W / 2, H * .5, H * .75); vg.addColorStop(0, 'rgba(0,0,40,0)'); vg.addColorStop(1, 'rgba(0,0,40,.45)'); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H);
}
function drawBoard(){
  const x = ox - 8, y = oy - 8, w = C * cell + 16, h = R * cell + 16;
  ctx.save(); ctx.shadowColor = 'rgba(0,0,40,.55)'; ctx.shadowBlur = 24; ctx.shadowOffsetY = 8; rr(x, y, w, h, 26); ctx.fillStyle = '#1b2270'; ctx.fill(); ctx.restore();
  rr(x, y, w, h, 26); ctx.fillStyle = 'rgba(14,18,84,.92)'; ctx.fill(); ctx.lineWidth = 4; ctx.strokeStyle = '#ffc933'; ctx.stroke();
  ctx.save(); rr(x + 3, y + 3, w - 6, h - 6, 23); ctx.clip();
  for (let c = 0; c < C; c++) for (let r = 0; r < R; r++){ ctx.fillStyle = (c + r) % 2 ? 'rgba(90,110,255,.16)' : 'rgba(90,110,255,.07)'; ctx.fillRect(ox + c * cell, oy + r * cell, cell, cell); }
  ctx.restore();
}
function drawTiles(dt){
  if (!tlOK) return; ctx.save(); rr(ox - 6, oy - 6, C * cell + 12, R * cell + 12, 22); ctx.clip();
  for (let c = 0; c < C; c++) for (let r = 0; r < R; r++){
    const a = grid[c] && grid[c][r]; if (!a) continue;
    const ty = tyOf(r); if (a.py < ty){ a.v += 2800 * dt; a.py += a.v * dt; if (a.py >= ty){ a.py = ty; a.v = a.v > 300 ? -a.v * .24 : 0; } } else if (a.v < 0){ a.v += 2800 * dt; a.py += a.v * dt; if (a.v >= 0){ a.v = 0.0001; } if (a.py > ty){ a.py = ty; } } else a.py = ty;
    if (a.v > 0 && a.py >= ty - .3 && a.v < 1){ a.py = ty; a.v = 0; }
    a.sc += (1 - a.sc) * Math.min(1, dt * 12); a.fl = Math.max(0, a.fl - dt * 4);
    let idx = a.k === 9 ? (a.mx === 2 && a.hp === 1 ? 10 : 9) : a.k, s = a.sc; const x = txOf(c) + (a.fl ? Math.sin(t * 60) * 3 * a.fl : 0);
    if (a.k >= 5 && a.k < 9) s *= 1 + Math.sin(t * 5 + c) * .05;
    const d = cell * 1.18 * s; ctx.drawImage(TL, idx * 160, 0, 160, 160, x - d / 2, a.py - d / 2, d, d);
    if (a.k >= 5 && a.k < 9){ ctx.save(); ctx.globalCompositeOperation = 'lighter'; const g = ctx.createRadialGradient(x, a.py, 0, x, a.py, cell * .6); g.addColorStop(0, 'rgba(255,230,140,.25)'); g.addColorStop(1, 'rgba(255,230,140,0)'); ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, a.py, cell * .6, 0, TAU); ctx.fill(); ctx.restore(); }
  }
  ctx.restore();
}
function drawFx(dt){
  for (const p of parts){ p.life -= dt; p.vy += 900 * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.rot += p.vr * dt; ctx.globalAlpha = clamp(p.life * 2, 0, 1); ctx.fillStyle = p.col; ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.rot); ctx.fillRect(-p.sz, -p.sz, p.sz * 2, p.sz * 2); ctx.restore(); }
  ctx.globalAlpha = 1; parts = parts.filter(p => p.life > 0);
  for (const q of rings){ q.life -= dt; q.r += dt * 900; ctx.globalAlpha = clamp(q.life * 2.5, 0, 1); ctx.strokeStyle = q.col; ctx.lineWidth = 6; ctx.beginPath(); if (q.h){ ctx.moveTo(ox, q.y); ctx.lineTo(ox + C * cell, q.y); ctx.lineWidth = cell * .6 * clamp(q.life * 3, 0, 1); } else if (q.v){ ctx.moveTo(q.x, oy); ctx.lineTo(q.x, oy + R * cell); ctx.lineWidth = cell * .6 * clamp(q.life * 3, 0, 1); } else ctx.arc(q.x, q.y, q.r * .5, 0, TAU); ctx.stroke(); }
  ctx.globalAlpha = 1; rings = rings.filter(q => q.life > 0);
  for (const s of texts){ s.life -= dt * 1.1; s.y -= 50 * dt; ctx.globalAlpha = clamp(s.life * 2, 0, 1); ctx.font = `800 ${s.size}px Baloo, system-ui`; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.lineJoin = 'round'; ctx.lineWidth = s.size * .28; ctx.strokeStyle = '#1a1250'; ctx.strokeText(s.s, s.x, s.y); ctx.fillStyle = s.col; ctx.fillText(s.s, s.x, s.y); }
  ctx.globalAlpha = 1; texts = texts.filter(s => s.life > 0);
}
function settled(){ for (let c = 0; c < C; c++) for (let r = 0; r < R; r++){ const a = grid[c][r]; if (a && (Math.abs(a.py - tyOf(r)) > .6 || a.v)) return false; } return true; }
let last = performance.now();
function frame(now){
  const dt = Math.min(.04, (now - last) / 1000); last = now; t += dt;
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0); drawBg();
  const live = (state === 'play' || state === 'bonus' || state === 'won' || state === 'fail') && grid.length;
  if (live){
    ctx.save(); if (shake > .3){ ctx.translate((Math.random() - .5) * shake, (Math.random() - .5) * shake); shake *= .88; }
    drawBoard(); drawTiles(dt); drawFx(dt); ctx.restore();
    if (hammer){ ctx.fillStyle = 'rgba(255,210,74,.12)'; ctx.fillRect(ox, oy, C * cell, R * cell); }
    if (acting && state === 'play' && settled()){ acting = false; renderHud(); checkEnd(); }
  }
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
setInterval(() => { if (state === 'play') renderHud(); }, 250);

/* ---------- giriş ---------- */
cv.addEventListener('pointerdown', e => { unlock(); if (state !== 'play') return; const c = Math.floor((e.clientX - ox) / cell), r = Math.floor((e.clientY - oy) / cell); if (c < 0 || c >= C || r < 0 || r >= R) return; tap(c, r); renderHud(); });
$('b-ham').addEventListener('click', () => { ui(); if (state !== 'play' || acting) return; if (INV.ham <= 0){ watchAd(() => { INV.ham++; invSave(); renderBoost(); }); return; } hammer = !hammer; $('b-ham').classList.toggle('act', hammer); if (hammer) toast('Kırmak istediğin parçaya dokun'); });
$('b-kar').addEventListener('click', () => { ui(); if (state !== 'play' || acting) return; if (INV.kar <= 0){ watchAd(() => { INV.kar++; invSave(); renderBoost(); }); return; } INV.kar--; invSave(); renderBoost(); shuffle(true); sfx('revive', .4); });
$('hx').addEventListener('click', () => { ui(); if (state === 'play' && !acting) $('quit').classList.add('on'); });
$('q-stay').addEventListener('click', () => { ui(); $('quit').classList.remove('on'); });
$('q-out').addEventListener('click', () => { ui(); giveUp(); });
$('f-ad').addEventListener('click', () => { ui(); watchAd(() => { $('fail').classList.remove('on'); moves += 5; state = 'play'; revivedTimes++; sfx('revive', .6); renderHud(); }); });
$('f-no').addEventListener('click', () => { ui(); giveUp(); });
$('w-next').addEventListener('click', () => { ui(); $('win').classList.remove('on'); openPre(Math.min(NLV, cur + 1)); });
$('w-map').addEventListener('click', () => { ui(); $('win').classList.remove('on'); openMap(Math.floor((cur - 1) / 50)); });
function toast(s){ const el = $('toast'); el.textContent = s; el.style.opacity = 1; clearTimeout(toast.h); toast.h = setTimeout(() => el.style.opacity = 0, 2200); }

/* ---------- reklam ---------- */
function watchAd(ok, no){
  if (window.PrizmaAds && window.PrizmaAds.rewarded){
    if (navigator.onLine === false){ toast('Reklam için internet gerekli'); no && no(); return; }
    window.PrizmaAds.rewarded(g => g ? ok() : no && no()); return;
  }
  const el = $('adl'); el.classList.add('on'); let n = 3; $('ad-n').textContent = n;
  const iv = setInterval(() => { n--; $('ad-n').textContent = n; if (n <= 0){ clearInterval(iv); el.classList.remove('on'); ok(); } }, 1000);
}

/* ---------- can sistemi ---------- */
const LIFE_MAX = 5, LIFE_MS = 20 * 60 * 1000;
function lifeTick(){
  if (LIFE.n >= LIFE_MAX){ LIFE.n = LIFE_MAX; LIFE.t = 0; return; }
  const now = Date.now(); if (!LIFE.t || LIFE.t > now) LIFE.t = now; const k = Math.floor((now - LIFE.t) / LIFE_MS);
  if (k > 0){ LIFE.n = Math.min(LIFE_MAX, LIFE.n + k); LIFE.t = LIFE.n >= LIFE_MAX ? 0 : LIFE.t + k * LIFE_MS; lifeSave(); }
}
function lifeAdd(k){ lifeTick(); LIFE.n = Math.min(LIFE_MAX, LIFE.n + k); if (LIFE.n >= LIFE_MAX) LIFE.t = 0; lifeSave(); }
const fmtT = ms => { const s = Math.max(0, Math.ceil(ms / 1000)); return Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0'); };
const lifeNext = () => LIFE.n >= LIFE_MAX || !LIFE.t ? 0 : LIFE.t + LIFE_MS - Date.now();
function renderHearts(){
  lifeTick(); const nx = lifeNext();
  document.querySelectorAll('.hrt').forEach(h => { h.querySelector('b').textContent = LIFE.n; h.querySelector('small').textContent = LIFE.n >= LIFE_MAX ? 'DOLU' : fmtT(nx); });
  if ($('nolife').classList.contains('on')) renderNoLife();
}
function renderNoLife(){
  $('nl-h').innerHTML = Array.from({ length: LIFE_MAX }, (_, i) => `<img src="ic-heart.webp" alt="" class="${i < LIFE.n ? '' : 'off'}">`).join('');
  const full = LIFE.n >= LIFE_MAX; $('nl-t').textContent = LIFE.n === 0 ? 'Canların Bitti' : 'Canların';
  $('nl-p').textContent = full ? 'Canların dolu!' : 'Yeni can: ' + fmtT(lifeNext()) + ' · İnternet olmasa da dolar.'; $('nl-ad').style.display = full ? 'none' : '';
}
setInterval(renderHearts, 1000);
document.addEventListener('click', e => {
  if (e.target.closest('.hrt')){ ui(); renderNoLife(); $('nolife').classList.add('on'); }
  else if (e.target.closest('#nl-no')){ ui(); $('nolife').classList.remove('on'); }
  else if (e.target.closest('#nl-ad')){ ui(); watchAd(() => { lifeAdd(1); renderHearts(); renderNoLife(); }); }
});

/* ---------- katmanlar ---------- */
const LAYERS = ['menu', 'map', 'rank', 'gift', 'pre', 'win', 'fail', 'quit'];
function showOnly(id){ for (const l of LAYERS) $(l).classList.toggle('on', l === id); }
function toMenu(){ state = 'menu'; document.body.classList.remove('playing'); showOnly('menu'); refreshMenu(); }
function refreshMenu(){ $('cont').textContent = `Bölüm ${Math.min(NLV, LP.u)}` + (totalStars() ? ` · ${totalStars()} yıldız` : ''); $('giftlink').classList.toggle('ready', GIFT.day !== dayKey()); renderHearts(); }
function setSnd(){ $('sndimg').src = soundOn ? 'ic-snd.webp' : 'ic-sndoff.webp'; }

/* ---------- bölüm kartı ---------- */
let preN = 1, preFrom = 'menu';
function openPre(n, from){
  state = 'menu'; preN = clamp(n, 1, NLV); if (from) preFrom = from; const c = lvCfg(preN);
  $('p-t').textContent = 'Bölüm ' + preN; $('p-d').className = 'tag ol d' + c.diff; $('p-d').textContent = DIFFN[c.diff];
  $('p-g').innerHTML = c.goals.map(g => g.t === 'col' ? `<span style="display:flex;align-items:center"><i class="tl" style="background-position:${-g.k * 40}px 0;width:48px;height:48px;background-size:576px 48px;background-position:${-g.k * 48}px 0"></i>${g.n}</span>` : g.t === 'crate' ? `<span style="display:flex;align-items:center"><i class="tl" style="width:48px;height:48px;background-size:576px 48px;background-position:${-9 * 48}px 0"></i>${g.n || c.nc}</span>` : `<span style="display:flex;align-items:center"><img src="ic-star.webp" width="40" alt="">${g.n}</span>`).join('');
  $('p-m').textContent = c.moves + ' hamle' + (c.diff >= 3 ? ' · Dikkatli oyna!' : '');
  showOnly('pre'); renderHearts();
}
$('p-go').addEventListener('click', () => { ui(); lifeTick(); if (LIFE.n <= 0){ renderNoLife(); $('nolife').classList.add('on'); return; } startLevel(preN); });
$('pclose').addEventListener('click', () => { ui(); if (preFrom === 'map') openMap(Math.floor((preN - 1) / 50)); else toMenu(); });
$('play').addEventListener('click', () => { ui(); openPre(Math.min(NLV, LP.u), 'menu'); });

/* ---------- harita ---------- */
const PG = 50, NP = Math.ceil(NLV / PG); let mapPg = 0;
function openMap(pg){
  const u = Math.min(NLV, LP.u); mapPg = clamp(pg == null ? Math.floor((u - 1) / PG) : pg, 0, NP - 1); let h = '';
  for (let n = mapPg * PG + 1; n <= Math.min(NLV, (mapPg + 1) * PG); n++){
    const cls = n < u ? 'done' : n === u ? 'cur' : 'lock', k = n % 10 === 0 ? ' vhard' : n % 5 === 0 ? ' hard' : '', stars = LP.s[n] || 0;
    h += n > u ? `<button class="nd lock${k}" data-n="${n}"><img src="ic-lock.webp" alt=""></button>` : `<button class="nd ${cls}${k}${n >= 1000 ? ' big' : ''}" data-n="${n}" ${n === u ? 'id="curnode"' : ''}>${n}${n < u ? `<span class="st ol">${[0, 1, 2].map(i => `<i class="${i < stars ? 'on' : ''}"></i>`).join('')}</span>` : ''}</button>`;
  }
  $('mgrid').innerHTML = h; $('mst').textContent = totalStars(); $('mpg').textContent = `${mapPg * PG + 1}-${Math.min(NLV, (mapPg + 1) * PG)}`;
  showOnly('map'); const cn = $('curnode'); $('mgrid').scrollTop = cn ? Math.max(0, cn.offsetTop - 200) : 0;
}
$('mgrid').addEventListener('click', e => { const b = e.target.closest('.nd'); if (!b || b.classList.contains('lock')) return; ui(); openPre(+b.dataset.n, 'map'); });
$('mprev').addEventListener('click', () => { ui(); openMap(mapPg - 1); }); $('mnext').addEventListener('click', () => { ui(); openMap(mapPg + 1); }); $('mcur').addEventListener('click', () => { ui(); openMap(); });
$('mback').addEventListener('click', () => { ui(); toMenu(); }); $('maplink').addEventListener('click', () => { ui(); openMap(); });

/* ---------- sıralama ---------- */
const RN = ['Ahmet', 'Mehmet', 'Elif', 'Zeynep', 'Burak', 'Emre', 'Selin', 'Can', 'Deniz', 'Ece', 'Kaan', 'Merve', 'Oğuz', 'Defne', 'Yiğit', 'Ayşe', 'Mert', 'Cem', 'İrem', 'Berk', 'Aslı', 'Onur', 'Naz', 'Arda', 'Sude', 'Barış', 'Hakan', 'Buse', 'Tuna', 'Ada', 'Kerem', 'Ceren', 'Efe', 'Gizem', 'Umut', 'Pelin', 'Ozan', 'Dilara', 'Eren', 'Melis'], RH = ['Pro', 'TR', 'Kral', 'Ninja', 'Star', 'Gölge', 'Kaplan', 'Şahin', 'Oyuncu', 'Usta', 'Efsane', 'X'];
function rivals(kind){
  const wk = Math.floor(Date.now() / 6048e5), r = mb(wk * 977 + (kind === 'lv' ? 1 : 2)), out = [];
  for (let i = 0; i < 100; i++){ const q = Math.pow(1 - i / 100, 2.3), v = kind === 'lv' ? Math.round(40 + (NLV - 140) * q * (.9 + r() * .1)) : Math.round((3000 + 600000 * q) * (.9 + r() * .15) / 10) * 10;
    const nm = RN[Math.floor(r() * RN.length)], nm2 = r() < .5 ? RH[Math.floor(r() * RH.length)] : String(Math.floor(r() * 99) + 1); out.push({ n: nm + (r() < .5 ? '_' : '') + nm2, v, c: Math.floor(r() * 360) }); }
  return out;
}
let rankKind = 'lv';
function openRank(kind){
  rankKind = kind || rankKind; const mine = rankKind === 'lv' ? Math.min(NLV, LP.u) : totalScore();
  const list = rivals(rankKind); list.push({ n: 'Sen', v: mine, me: true }); list.sort((a, b) => b.v - a.v || (a.me ? 1 : -1));
  const fmt = v => rankKind === 'lv' ? 'Bölüm ' + v : v.toLocaleString('tr-TR');
  $('rlist').innerHTML = list.map((p, i) => `<div class="row${p.me ? ' me' : ''}"><div class="rk${i < 3 ? ' m' : ''}">${i + 1}</div><div class="av" style="background:${p.me ? 'linear-gradient(#6cefff,#2189d8)' : `hsl(${p.c},60%,48%)`}">${p.n[0]}</div><div class="rn">${p.n}</div><div class="rv2">${fmt(p.v)}</div></div>`).join('') + '<div class="rnote">Çevrimdışı rakipler · her hafta yenilenir</div>';
  document.querySelectorAll('#rank .tab').forEach(x => x.classList.toggle('on', x.dataset.k === rankKind)); showOnly('rank');
  const me = $('rlist').querySelector('.me'); $('rlist').scrollTop = me ? Math.max(0, me.offsetTop - 260) : 0;
}
$('ranklink').addEventListener('click', () => { ui(); openRank('lv'); }); $('rback').addEventListener('click', () => { ui(); toMenu(); });
document.querySelectorAll('#rank .tab').forEach(x => x.addEventListener('click', () => { ui(); openRank(x.dataset.k); }));

/* ---------- hediye ---------- */
const ICO = { ham: '<svg viewBox="0 0 48 48" fill="none" stroke-linecap="round"><rect x="20" y="6" width="22" height="14" rx="3" fill="#ffd24a" stroke="#6e3b00" stroke-width="3" transform="rotate(35 31 13)"/><path d="M22 22L8 40" stroke="#c47a3c" stroke-width="5"/></svg>', kar: '<svg viewBox="0 0 48 48" fill="none" stroke="#3347d8" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"><path d="M8 16h22l-6-6M40 32H18l6 6"/></svg>', life: '<img src="ic-heart.webp" width="44" alt="">' };
const PRIZES = [{ ham: 1 }, { kar: 1 }, { ham: 2 }, { kar: 2 }, { life: 1 }, { ham: 1, kar: 1 }, { ham: 1 }, { kar: 1 }, { life: 1 }];
const prizeHtml = p => Object.keys(p).map(k => ICO[k]).join('') + '<span>' + Object.keys(p).map(k => (k === 'ham' ? 'Çekiç' : k === 'kar' ? 'Karıştır' : 'Can') + ' x' + p[k]).join(' + ') + '</span>';
function openGift(){
  const claimed = GIFT.day === dayKey(); $('gcards').innerHTML = Array.from({ length: 9 }, (_, i) => `<button class="gcard${claimed ? ' dim' : ''}" data-i="${i}">?</button>`).join('');
  showOnly('gift'); $('gmsg').textContent = claimed ? 'Bugünkü hediyeni aldın. Yarın tekrar gel!' : 'Kartını seç ve ödülünü al!';
}
$('gcards').addEventListener('click', e => {
  const c = e.target.closest('.gcard'); if (!c || GIFT.day === dayKey()) return; ui();
  const bag = PRIZES.slice().sort(() => Math.random() - .5), won = bag[+c.dataset.i];
  GIFT.day = dayKey(); giftSave(); if (won.ham) INV.ham += won.ham; if (won.kar) INV.kar += won.kar; invSave(); if (won.life) lifeAdd(won.life);
  document.querySelectorAll('#gcards .gcard').forEach((el, i) => { el.innerHTML = prizeHtml(bag[i]); el.classList.add('flip'); if (el !== c) el.classList.add('dim'); });
  $('gmsg').textContent = 'Ödülün hesabına eklendi!'; sfx('level_up', .7); refreshMenu();
});
$('giftlink').addEventListener('click', () => { ui(); openGift(); }); $('gclose').addEventListener('click', () => { ui(); toMenu(); });
$('sndlink').addEventListener('click', () => { unlock(); setSound(!soundOn); sfx('ui', .6); });

/* ---------- açılış ---------- */
try { document.fonts && document.fonts.load('800 24px Baloo', 'Bölüm Başla İş'); } catch (e) {}
const t0 = performance.now(), bar = document.querySelector('#splash .sbar i');
const poll = setInterval(() => {
  const k = (tlOK ? 1 : 0) + (bgOK ? 1 : 0); bar.style.width = Math.max(8, k * 40 + Math.min(20, (performance.now() - t0) / 60)) + '%';
  if (k === 2 && performance.now() - t0 > 900){ clearInterval(poll); bar.style.width = '100%'; setTimeout(() => { $('splash').classList.add('out'); setTimeout(() => $('splash').classList.remove('on'), 450); }, 150); }
}, 80);
setSnd(); refreshMenu(); resize();
window.__p = { startLevel, tap, get state(){ return state; }, get grid(){ return grid; }, get moves(){ return moves; }, set moves(v){ moves = v; }, get score(){ return score; }, get L(){ return L; }, get LP(){ return LP; }, lvCfg, get cratesLeft(){ return cratesLeft; }, get collected(){ return collected; }, get acting(){ return acting; }, get cell(){ return cell; }, get ox(){ return ox; }, get oy(){ return oy; } };
