/* PRİZMA — ışın savunması.
   Prizma, dokunduğun yöne ışın yollar; ışın duvarlardan sekerek aşağı inen kristal dalgasını biçer. */
(() => {
'use strict';
const $ = id => document.getElementById(id);
const DEMO = new URLSearchParams(location.search).has('demo');
const cv = $('cv'), ctx = cv.getContext('2d');
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const rnd = (a, b) => a + Math.random() * (b - a);

/* ---------- yerleşim (S = ölçek) ---------- */
let W, H, DPR, S, BX, BY, PX, PY, LW, RW;
const bc = document.createElement('canvas'), bc2 = document.createElement('canvas'), bctx = bc.getContext('2d'), bc2ctx = bc2.getContext('2d');
function resize(){
  DPR = Math.min(devicePixelRatio || 1, 2); W = innerWidth; H = innerHeight;
  cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR); cv.style.width = W + 'px'; cv.style.height = H + 'px';
  bc.width = Math.ceil(cv.width / 6); bc.height = Math.ceil(cv.height / 6); bc2.width = Math.ceil(cv.width / 16); bc2.height = Math.ceil(cv.height / 16);
  S = Math.min(W / 400, H / 780);
  BX = W / 2; BY = H - 92 * S; PX = W / 2; PY = BY - 176 * S; LW = 10; RW = W - 10;
}
addEventListener('resize', resize); resize();

/* ---------- ses ---------- */
let ac, soundOn = localStorage.getItem('prz2-snd') !== '0', hum, humG;
const buf = {}; let audioLoading = false, musicG = null, musicS = null;
function unlock(){
  try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); } catch (e) {}
  if (ac && !audioLoading){ audioLoading = true; loadAudio(); }
}
async function loadAudio(){
  for (const n of ['kill', 'big_kill', 'hurt', 'boss', 'level_up', 'hit', 'gem', 'ui', 'revive', 'music']){
    try { const r = await fetch('sfx/' + n + '.mp3'); buf[n] = await ac.decodeAudioData(await r.arrayBuffer()); if (n === 'music' && state !== 'over') startMusic(); } catch (e) {}
  }
}
function sfx(n, v = .6, rate = 1){          // gerçek ses efekti; yoksa false döner (yedek: sentez)
  if (!ac || !soundOn || !buf[n]) return false;
  const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = buf[n]; s.playbackRate.value = rate; g.gain.value = v;
  s.connect(g); g.connect(ac.destination); s.start(); return true;
}
function startMusic(){
  if (!ac || !buf.music || musicS) return;
  musicS = ac.createBufferSource(); musicG = ac.createGain(); musicS.buffer = buf.music; musicS.loop = true; musicG.gain.value = soundOn ? .2 : 0;
  musicS.connect(musicG); musicG.connect(ac.destination); musicS.start();
}
function setMusic(){ if (musicG && ac) musicG.gain.setTargetAtTime(soundOn ? (state === 'menu' ? .26 : .2) : 0, ac.currentTime, .15); }
function tone(f, d, type = 'sine', v = .08, delay = 0, to = 0){
  if (!ac || !soundOn) return;
  const o = ac.createOscillator(), g = ac.createGain(), t0 = ac.currentTime + delay;
  o.type = type; o.frequency.setValueAtTime(f, t0); if (to) o.frequency.exponentialRampToValueAtTime(to, t0 + d);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .006); g.gain.exponentialRampToValueAtTime(.0005, t0 + d);
  o.connect(g); g.connect(ac.destination); o.start(t0); o.stop(t0 + d + .02);
}
function noise(d = .35, v = .2){
  if (!ac || !soundOn) return;
  const n = ac.sampleRate * d, b = ac.createBuffer(1, n, ac.sampleRate), c = b.getChannelData(0);
  for (let i = 0; i < n; i++) c[i] = (Math.random() * 2 - 1) * (1 - i / n);
  const s = ac.createBufferSource(), g = ac.createGain(); g.gain.value = v; s.buffer = b; s.connect(g); g.connect(ac.destination); s.start();
}
function startHum(){
  if (!ac || hum) return;
  hum = ac.createOscillator(); humG = ac.createGain(); const f = ac.createBiquadFilter();
  hum.type = 'sawtooth'; hum.frequency.value = 70; f.type = 'lowpass'; f.frequency.value = 380; humG.gain.value = 0;
  hum.connect(f); f.connect(humG); humG.connect(ac.destination); hum.start();
}
function stopHum(){ try { hum && hum.stop(); } catch (e) {} hum = humG = null; }
const buzz = ms => { try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {} };

/* ---------- durum ---------- */
let state = 'menu', t = 0, score = 0, best = +localStorage.getItem('prz2-best') || 0, combo = 0, comboT = 0, maxCombo = 0, kills = 0;
let core = 3, power = 0, shake = 0, redFlash = 0, slow = 1, overT = 0, spawnT = 1, goldT = 18, waveT = 5, moved = false;
let bossT = 34, waveNo = 1, freeze = 0, impacts = [];
let enemies = [], parts = [], rings = [], texts = [], sparks = [], stars = [];
let aim = { x: 0, y: 0 }, ang = 0, beams = [];
for (let i = 0; i < 70; i++) stars.push({ x: Math.random(), y: Math.random(), z: Math.random() });

const TYPES = {
  drone: { r: 17, hp: 1, spd: 1, c: '#ff6b9a', h: 340, s: 92, pts: 10 },
  brute: { r: 27, hp: 4, spd: .62, c: '#ff9d5e', h: 24, s: 96, pts: 40 },
  split: { r: 21, hp: 2, spd: .85, c: '#b08cff', h: 262, s: 90, pts: 25 },
  gold:  { r: 22, hp: 2, spd: .55, c: '#ffd45e', h: 46, s: 98, pts: 50 },
  boss:  { r: 46, hp: 30, spd: .26, c: '#ff4d6d', h: 350, s: 95, pts: 500 },
};

function reset(){
  score = 0; combo = 0; comboT = 0; maxCombo = 0; kills = 0; core = 3; power = 0; shake = 0; redFlash = 0; slow = 1; t = 0; spawnT = 1; goldT = 18; waveT = 5; bossT = 34; waveNo = 1; freeze = 0; impacts = [];
  enemies = []; parts = []; rings = []; texts = []; sparks = []; moved = false;
  aim = { x: PX, y: 0 }; ang = 0;
  hud();
}
function hud(){
  $('score').textContent = score; $('best').textContent = best;
  [...$('pips').children].forEach((el, i) => el.classList.toggle('off', i >= core));
  const c = $('combo'); c.textContent = 'KOMBO x' + combo; c.classList.toggle('on', combo >= 3);
}
let bnT = 0, wdT = 0;
function word(s){ const el = $('word'); el.textContent = s; el.classList.remove('on'); void el.offsetWidth; el.classList.add('on'); }
function banner(a, b, cls){ const el = $('banner'); el.className = cls; el.querySelector('b').textContent = a; el.querySelector('span').textContent = b; void el.offsetWidth; el.classList.add('on'); clearTimeout(bnT); bnT = setTimeout(() => el.classList.remove('on'), 1700); }
function countUp(el, to){ const t0 = performance.now(), d = Math.min(1100, 300 + to * 2); (function f(n){ const k = Math.min(1, (n - t0) / d); el.textContent = Math.round(to * (1 - Math.pow(1 - k, 3))); if (k < 1) requestAnimationFrame(f); })(t0); }
function setPause(v){ if (v && state === 'play'){ state = 'pause'; $('pause').classList.add('on'); } else if (!v && state === 'pause'){ state = 'play'; $('pause').classList.remove('on'); last = performance.now(); } }
function start(){
  unlock(); reset(); state = 'play';
  $('menu').classList.remove('on'); $('over').classList.remove('on');
  $('wbar').style.opacity = 1; $('w1').textContent = 1; $('w2').textContent = 2; $('wf').style.width = 0; $('hud').style.opacity = 1; $('scorebox').style.opacity = 1; $('snd').classList.add('on'); $('pbtn').classList.add('on'); $('pause').classList.remove('on');
  if (!+localStorage.getItem('prz2-seen') && !DEMO){ $('toast').textContent = 'Parmağını sürükle. Işın seni takip eder.'; $('toast').style.opacity = 1; }
  startHum(); setMusic();
}
function die(){
  state = 'dying'; overT = 0; slow = .25; if (!sfx('big_kill', .9)){ noise(.8, .3); tone(160, .8, 'sawtooth', .12, 0, 40); } buzz(200); stopHum();
}
function showOver(){
  state = 'over';
  const rec = score > best && score > 0; if (score > best){ best = score; localStorage.setItem('prz2-best', best); }
  countUp($('fscore'), score); $('fk').textContent = kills; $('fc').textContent = maxCombo; $('best').textContent = best;
  $('rec').classList.toggle('on', rec);
  $('pbtn').classList.remove('on'); $('over').classList.add('on'); $('wbar').style.opacity = 0; $('hud').style.opacity = 0; $('scorebox').style.opacity = 0;
}

/* ---------- ışın ---------- */
function trace(a){
  const pts = [[PX, PY]]; let x = PX, y = PY, dx = Math.sin(a), dy = -Math.cos(a);
  for (let i = 0; i < 4; i++){
    let tt = 1e9, wall = 0;
    if (dx > 1e-4){ const k = (RW - x) / dx; if (k < tt){ tt = k; wall = 1; } }
    if (dx < -1e-4){ const k = (LW - x) / dx; if (k < tt){ tt = k; wall = 1; } }
    const k2 = (-30 - y) / dy; if (dy < 0 && k2 < tt){ tt = k2; wall = 2; }
    x += dx * tt; y += dy * tt; pts.push([x, y]);
    if (wall !== 1) break;
    dx = -dx;
  }
  return pts;
}
function segDist(px, py, x1, y1, x2, y2){
  const vx = x2 - x1, vy = y2 - y1, l = vx * vx + vy * vy;
  const k = l ? clamp(((px - x1) * vx + (py - y1) * vy) / l, 0, 1) : 0;
  const cx = x1 + vx * k, cy = y1 + vy * k;
  return [Math.hypot(px - cx, py - cy), cx, cy];
}

/* ---------- oyun mantığı ---------- */
function spawn(type, x){
  const T = TYPES[type], r = T.r * S;
  const hp = type === 'boss' ? 22 + waveNo * 9 : T.hp;
  const e = { type, x: x ?? rnd(LW + r + 6, RW - r - 6), y: -r - 10, r, hp, max: hp, ph: Math.random() * 6.28, hit: 0, vx: 0 };
  enemies.push(e); return e;
}
function director(dt){
  spawnT -= dt; goldT -= dt; waveT -= dt;
  if (state === 'play'){
    const w = 1 + Math.floor(t / 26);
    $('wf').style.width = ((t % 26) / 26 * 100).toFixed(1) + '%';
    if (w !== waveNo){ waveNo = w; $('w1').textContent = w; $('w2').textContent = w + 1; banner('DALGA ' + waveNo, 'Hazır ol', ''); sfx('ui', .6, .8); }
    bossT -= dt;
    if (bossT <= 0){ bossT = 40; spawn('boss', W / 2); banner('PATRON', 'Dev kristal yaklaşıyor', 'boss'); sfx('boss', .8); shake = Math.max(shake, .5); }
  }
  if (waveT <= 0){          // yan yana dizilmiş kristal sırası: sekmeli ışının asıl işi
    waveT = Math.max(4.5, 8 - t * .03);
    const n = Math.min(7, 4 + Math.floor(t / 45)), gap = (RW - LW - 40 * S) / (n - 1);
    for (let i = 0; i < n; i++) spawn('drone', LW + 20 * S + i * gap);
  }
  if (spawnT <= 0){
    spawnT = Math.max(.5, 1.25 - t * .011);
    const r = Math.random();
    const type = t > 28 && r < .16 ? 'split' : t > 14 && r < .3 ? 'brute' : 'drone';
    spawn(type);
    if (t > 22 && Math.random() < .3) spawn('drone');
    if (t > 45 && Math.random() < .25) spawn('drone');
  }
  if (goldT <= 0){ goldT = 30 + Math.random() * 10; spawn('gold'); }
}
function addText(x, y, s, c = '#fff', size = 22){ texts.push({ x, y, s, c, size, life: .9 }); }
function burst(x, y, c, n = 14, sp = 1){
  for (let i = 0; i < n; i++){ const a = Math.random() * 6.283, v = rnd(.3, 1) * 260 * S * sp;
    parts.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: rnd(.4, .9), c, s: rnd(1.8, 4.2) * S, sq: Math.random() < .6, r: rnd(0, 6), vr: rnd(-12, 12) }); }
  rings.push({ x, y, t: 0, c });
}
function kill(e){
  const T = TYPES[e.type]; kills++;
  combo = comboT > 0 ? combo + 1 : 1; comboT = 1.5; maxCombo = Math.max(maxCombo, combo);
  const pts = T.pts * (1 + Math.min(9, Math.floor(combo / 3))); score += pts;
  const WD = { 5: 'Harika!', 10: 'Müthiş!', 18: 'Efsane!', 30: 'İnanılmaz!' }; if (state === 'play' && WD[combo]) word(WD[combo]);
  burst(e.x, e.y, T.c, 16 + e.max * 3); if (state !== 'menu') addText(e.x, e.y - e.r, '+' + pts, T.c, 18 + Math.min(10, combo));
  if (state !== 'menu'){ if (!sfx('kill', .55, 1 + Math.min(combo, 18) * .035)) tone(420 + Math.min(combo, 20) * 38, .12, 'triangle', .09); buzz(6); }
  if (e.max >= 4){ freeze = .06; shake = Math.max(shake, .35); }
  if (e.type === 'boss'){
    freeze = .22; shake = 1; burst(e.x, e.y, '#ffd45e', 50, 1.5); burst(e.x, e.y, '#ffffff', 30, 1.1);
    if (core < 3){ core++; sfx('revive', .8); addText(W / 2, PY - 90 * S, 'KALKAN +1', '#6cefff', 30); } else addText(W / 2, PY - 90 * S, 'PATRON YENİLDİ', '#ffd45e', 32);
    sfx('big_kill', .8); buzz(60);
  }
  if (e.type === 'split'){
    const a = spawn('drone', e.x - 22 * S), b = spawn('drone', e.x + 22 * S);
    a.y = b.y = e.y; a.vx = -70 * S; b.vx = 70 * S;
  }
  if (e.type === 'gold'){
    power = 9; addText(W / 2, PY - 90 * S, 'ÜÇLÜ IŞIN', '#ffd45e', 34);
    if (!sfx('level_up', .8)) [523, 659, 784, 1047].forEach((f, i) => tone(f, .35, 'sine', .08, i * .07)); burst(e.x, e.y, '#ffd45e', 30, 1.4);
  }
  hud();
}

function step(dt){
  t += dt;
  if (comboT > 0){ comboT -= dt; if (comboT <= 0 && combo){ combo = 0; hud(); } }
  power = Math.max(0, power - dt); shake = Math.max(0, shake - dt * 2.5); redFlash = Math.max(0, redFlash - dt * 1.6);

  impacts = [];
  if ((DEMO && state === 'play') || state === 'menu'){            // reklam kaydı / menü arka planı için otomatik nişan
    let tgt = null, by = -1;
    for (const e of enemies) if (e.y > by && e.y > 60 * S){ by = e.y; tgt = e; }
    aim = tgt ? { x: tgt.x + Math.sin(t * 3) * 40 * S, y: tgt.y } : { x: PX + Math.sin(t) * 120 * S, y: 0 };
    moved = true;
  }
  const ta = clamp(Math.atan2(aim.x - PX, PY - aim.y), -1.3, 1.3);
  ang += (ta - ang) * Math.min(1, dt * 16);
  beams = [trace(ang)];
  if (power > 0) beams.push(trace(ang - .26), trace(ang + .26));

  if (state === 'play' || state === 'menu') director(dt);

  const base = (38 + Math.min(t, 90) * .85) * S;
  let hitAny = 0;
  for (const e of enemies){
    const T = TYPES[e.type];
    e.y += base * T.spd * dt; e.x += (Math.sin(t * 1.6 + e.ph) * 16 * S + e.vx) * dt; e.vx *= .96;
    e.x = clamp(e.x, LW + e.r, RW - e.r); e.hit = Math.max(0, e.hit - dt * 6);
    let dmg = 0;
    for (const b of beams){
      for (let i = 0; i < b.length - 1; i++){
        const [d, cx, cy] = segDist(e.x, e.y, b[i][0], b[i][1], b[i + 1][0], b[i + 1][1]);
        if (d < e.r + 5 * S){ dmg++; impacts.push([cx, cy]); if (Math.random() < dt * 30) sparks.push({ x: cx + rnd(-4, 4), y: cy, vx: rnd(-80, 80) * S, vy: rnd(-120, 20) * S, life: .3 }); break; }
      }
    }
    if (dmg){ e.hp -= dmg * (e.type === 'boss' ? 2.6 : 3.2) * dt; e.hit = 1; hitAny++; }
  }
  for (const e of enemies.slice()) if (e.hp <= 0){ enemies.splice(enemies.indexOf(e), 1); kill(e); }
  if (state === 'menu') for (const e of enemies.slice()) if (e.y + e.r >= BY - 26 * S){ enemies.splice(enemies.indexOf(e), 1); burst(e.x, BY - 20 * S, '#ff4060', 10); }
  if (state === 'play') for (const e of enemies.slice()) if (e.y + e.r >= BY - 26 * S){
    enemies.splice(enemies.indexOf(e), 1); core = Math.max(0, core - (e.type === 'boss' ? 2 : 1)); shake = 1; redFlash = 1; combo = 0; comboT = 0;
    burst(e.x, BY - 20 * S, '#ff4060', 22); if (!sfx('hurt', .8)){ noise(.35, .22); tone(130, .3, 'sawtooth', .12, 0, 60); } buzz(80); hud();
    if (core <= 0 && state === 'play'){ die(); break; }
  }
  if (humG && ac) humG.gain.setTargetAtTime(soundOn && state === 'play' ? .012 + Math.min(hitAny, 4) * .006 : 0, ac.currentTime, .05);
  if (hum && ac) hum.frequency.setTargetAtTime(62 + (ang + 1.3) * 18 + (power > 0 ? 40 : 0), ac.currentTime, .05);

  for (const p of parts){ p.r += (p.vr || 0) * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vx *= .985; p.vy = p.vy * .985 + 260 * S * dt; p.life -= dt; }
  parts = parts.filter(p => p.life > 0);
  for (const s of sparks){ s.x += s.vx * dt; s.y += s.vy * dt; s.life -= dt; }
  sparks = sparks.filter(s => s.life > 0);
  for (const r of rings) r.t += dt;
  rings = rings.filter(r => r.t < .45);
  for (const x of texts){ x.y -= 36 * S * dt; x.life -= dt; }
  texts = texts.filter(x => x.life > 0);

  if (state === 'play') $('score').textContent = score;
  if (state === 'dying'){ overT += dt; if (overT > .22){ slow = 1; showOver(); } }
  if (moved && state === 'play' && !+localStorage.getItem('prz2-seen')){ localStorage.setItem('prz2-seen', 1); $('toast').style.opacity = 0; }
}

/* ---------- çizim ---------- */
const TAU = Math.PI * 2;
let shooters = [];
function rr(x, y, w, h, r){ ctx.beginPath(); ctx.roundRect ? ctx.roundRect(x, y, w, h, r) : ctx.rect(x, y, w, h); }
function poly(cx, cy, r, n, rot){ ctx.beginPath(); for (let k = 0; k < n; k++){ const a = rot + k * TAU / n; ctx[k ? 'lineTo' : 'moveTo'](cx + Math.cos(a) * r, cy + Math.sin(a) * r); } ctx.closePath(); }

function drawBg(){
  const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, '#7b3ff2'); g.addColorStop(.5, '#4a63f0'); g.addColorStop(1, '#1f9bff'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  // yumuşak ışık lekeleri
  for (const s of stars){ s.y += (.008 + s.z * .02) * .016; if (s.y > 1.1) s.y = -.1;
    const r = (10 + s.z * 46) * S, x = s.x * W, y = s.y * H, bg = ctx.createRadialGradient(x, y, 0, x, y, r); bg.addColorStop(0, `rgba(255,255,255,${.05 + s.z * .08})`); bg.addColorStop(1, 'transparent'); ctx.fillStyle = bg; ctx.fillRect(x - r, y - r, r * 2, r * 2); }
  // oyun şeridi
  const lw = RW - LW, lg = ctx.createLinearGradient(0, 0, 0, H); lg.addColorStop(0, 'rgba(255,255,255,.22)'); lg.addColorStop(1, 'rgba(255,255,255,.34)');
  ctx.fillStyle = lg; ctx.fillRect(LW, 0, lw, H);
  ctx.save(); ctx.beginPath(); ctx.rect(LW, 0, lw, H); ctx.clip();
  ctx.strokeStyle = 'rgba(255,255,255,.17)'; ctx.lineWidth = 26 * S; ctx.lineJoin = 'miter';
  const step = 120 * S, off = (t * 40 * S) % step;
  for (let y = -step + off; y < H + step; y += step){ ctx.beginPath(); ctx.moveTo(LW - 4, y); ctx.lineTo((LW + RW) / 2, y + 62 * S); ctx.lineTo(RW + 4, y); ctx.stroke(); }
  // şeridin alt kısmı: çekirdek platformu
  const pg = ctx.createLinearGradient(0, BY - 70 * S, 0, H); pg.addColorStop(0, 'rgba(20,30,120,0)'); pg.addColorStop(1, 'rgba(20,30,120,.38)'); ctx.fillStyle = pg; ctx.fillRect(LW, BY - 70 * S, lw, H);
  ctx.restore();
  // ray (kalın, 3D)
  for (const [x0, w0] of [[LW - 13 * S, 13 * S], [RW, 13 * S]]){
    ctx.fillStyle = 'rgba(14,20,90,.35)'; ctx.fillRect(x0 + (x0 < LW ? -9 * S : 9 * S), 0, w0, H);
    const rg = ctx.createLinearGradient(x0, 0, x0 + w0, 0); rg.addColorStop(0, '#e6f6ff'); rg.addColorStop(.45, '#8fd0ff'); rg.addColorStop(1, '#4f9bff'); ctx.fillStyle = rg; ctx.fillRect(x0, 0, w0, H);
    ctx.fillStyle = 'rgba(255,255,255,.7)'; ctx.fillRect(x0 + (x0 < LW ? 2 * S : 3 * S), 0, 2.5 * S, H);
  }
  ctx.setLineDash([8 * S, 10 * S]); ctx.strokeStyle = 'rgba(255,255,255,.55)'; ctx.lineWidth = 3 * S; ctx.lineCap = 'round'; ctx.beginPath(); ctx.moveTo(LW + 6 * S, BY - 30 * S); ctx.lineTo(RW - 6 * S, BY - 30 * S); ctx.stroke(); ctx.setLineDash([]);
  ctx.lineCap = 'round';
  if (Math.random() < .003) shooters.push({ x: Math.random() * W, y: -10, vx: -rnd(200, 360) * S, vy: rnd(300, 520) * S, life: .8 });
  for (const m of shooters){ m.x += m.vx * .016; m.y += m.vy * .016; m.life -= .016; ctx.strokeStyle = `rgba(255,255,255,${clamp(m.life, 0, 1) * .5})`; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(m.x, m.y); ctx.lineTo(m.x - m.vx * .07, m.y - m.vy * .07); ctx.stroke(); }
  shooters = shooters.filter(m => m.life > 0);
}

function polyLen(b){ let L = 0; for (let i = 0; i < b.length - 1; i++) L += Math.hypot(b[i + 1][0] - b[i][0], b[i + 1][1] - b[i][1]); return L; }
function pointAt(b, d){ for (let i = 0; i < b.length - 1; i++){ const l = Math.hypot(b[i + 1][0] - b[i][0], b[i + 1][1] - b[i][1]); if (d <= l){ const k = d / l; return [b[i][0] + (b[i + 1][0] - b[i][0]) * k, b[i][1] + (b[i + 1][1] - b[i][1]) * k]; } d -= l; } return b[b.length - 1]; }
function drawBeams(){
  ctx.save(); ctx.lineCap = 'round'; ctx.lineJoin = 'round';
  for (const b of [[[BX, BY], [PX, PY]], ...beams]){ ctx.strokeStyle = 'rgba(18,28,120,.42)'; ctx.lineWidth = 15 * S; ctx.beginPath(); b.forEach((p, i) => ctx[i ? 'lineTo' : 'moveTo'](p[0], p[1])); ctx.stroke(); }
  ctx.globalCompositeOperation = 'lighter';
  const fl = .92 + Math.sin(t * 40) * .05, k = S * (1 + Math.min(.35, combo * .02));
  const all = [[[BX, BY], [PX, PY]], ...beams];
  all.forEach((b, bi) => {
    const hue = power > 0 ? (t * 160 + bi * 120) % 360 : 190;
    // gökkuşağı kenarı (ışık kırılması): kırmızı ve mavi kaymış kopyalar
    if (bi > 0) for (const [off, col] of [[-2.8, 'rgba(255,70,120,.32)'], [2.8, 'rgba(70,150,255,.32)']]){
      ctx.strokeStyle = col; ctx.lineWidth = 3.4 * k; ctx.beginPath();
      for (let i = 0; i < b.length - 1; i++){ const dx = b[i + 1][0] - b[i][0], dy = b[i + 1][1] - b[i][1], l = Math.hypot(dx, dy) || 1, nx = -dy / l * off * k, ny = dx / l * off * k;
        ctx.moveTo(b[i][0] + nx, b[i][1] + ny); ctx.lineTo(b[i + 1][0] + nx, b[i + 1][1] + ny); }
      ctx.stroke();
    }
    for (const [w, a] of [[22 * k, .05], [12 * k, .16], [6.5 * k, .4], [3.4 * k, .98]]){
      ctx.lineWidth = w;
      ctx.strokeStyle = w < 6 * k ? `rgba(255,255,255,${a * fl})` : bi === 0 ? `rgba(200,225,255,${a * fl})` : `hsla(${hue},95%,62%,${a * fl})`;
      ctx.beginPath(); b.forEach((p, i) => ctx[i ? 'lineTo' : 'moveTo'](p[0], p[1])); ctx.stroke();
    }
    // akan ışık atımları
    const L = polyLen(b); if (L > 10) for (let i = 0; i < 6; i++){
      const d = ((t * 780 * S + i * L / 6) % L), [x, y] = pointAt(b, d), r = 7 * k, g = ctx.createRadialGradient(x, y, 0, x, y, r);
      g.addColorStop(0, 'rgba(255,255,255,.95)'); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(x - r, y - r, r * 2, r * 2);
    }
  });
  for (const [ix, iy] of impacts){
    const r = (18 + Math.random() * 8) * k, g = ctx.createRadialGradient(ix, iy, 0, ix, iy, r);
    g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.35, 'rgba(140,225,255,.55)'); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(ix - r, iy - r, r * 2, r * 2);
  }
  for (const b of beams) for (let i = 1; i < b.length - 1; i++){
    const [ix, iy] = b[i], r = 24 * k, g = ctx.createRadialGradient(ix, iy, 0, ix, iy, r); g.addColorStop(0, 'rgba(255,255,255,.9)'); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(ix - r, iy - r, r * 2, r * 2);
  }
  ctx.restore();
}

function drawGem(e){
  const T = TYPES[e.type], n = e.type === 'brute' ? 8 : e.type === 'boss' ? 10 : e.type === 'gold' ? 4 : 6;
  const rot = Math.sin(t * 1.2 + e.ph) * .25 + (n === 4 ? Math.PI / 4 : Math.PI / 6), r = e.r, hit = e.hit > .05;
  ctx.fillStyle = 'rgba(15,20,110,.32)'; ctx.beginPath(); ctx.ellipse(e.x + r * .12, e.y + r * 1.02, r * .95, r * .34, 0, 0, TAU); ctx.fill();
  // dış ışıma
  const gl = ctx.createRadialGradient(e.x, e.y, r * .4, e.x, e.y, r * 2.2); gl.addColorStop(0, `hsla(${T.h},${T.s}%,60%,.38)`); gl.addColorStop(1, 'transparent');
  ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = gl; ctx.fillRect(e.x - r * 2.2, e.y - r * 2.2, r * 4.4, r * 4.4); ctx.globalCompositeOperation = 'source-over';
  // yüzeyler
  const lightA = -2.3 + Math.sin(t * .9 + e.ph) * .5;
  for (let k = 0; k < n; k++){
    const a0 = rot + k * TAU / n, a1 = a0 + TAU / n, mid = (a0 + a1) / 2, lt = Math.cos(mid - lightA);
    ctx.beginPath(); ctx.moveTo(e.x, e.y); ctx.lineTo(e.x + Math.cos(a0) * r, e.y + Math.sin(a0) * r); ctx.lineTo(e.x + Math.cos(a1) * r, e.y + Math.sin(a1) * r); ctx.closePath();
    ctx.fillStyle = `hsl(${T.h + lt * 8},${T.s}%,${clamp(44 + lt * 22 + (hit ? 38 : 0), 16, 92)}%)`; ctx.fill();
  }
  // üst yüzey (masa)
  poly(e.x, e.y, r * .56, n, rot + TAU / n / 2);
  const tg = ctx.createLinearGradient(e.x - r * .5, e.y - r * .5, e.x + r * .5, e.y + r * .5); tg.addColorStop(0, 'rgba(255,255,255,.55)'); tg.addColorStop(1, `hsla(${T.h},${T.s}%,70%,.2)`);
  ctx.fillStyle = tg; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,.55)'; ctx.lineWidth = 1; ctx.stroke();
  // parıltı çizgisi
  ctx.save(); poly(e.x, e.y, r, n, rot); ctx.clip(); ctx.translate(e.x, e.y); ctx.rotate(.6);
  const gx = (((t * .55 + e.ph) % 1.7) - .35) * 2.2 * r - r * 1.1; ctx.fillStyle = 'rgba(255,255,255,.38)'; ctx.fillRect(gx, -r * 2, r * .26, r * 4); ctx.restore();
  poly(e.x, e.y, r, n, rot); ctx.strokeStyle = hit ? '#fff' : 'rgba(255,255,255,.85)'; ctx.lineWidth = 1.6; ctx.lineJoin = 'round'; ctx.stroke();
}
function bubble(x, y, n, col, sz){
  const s = String(n); ctx.font = `800 ${sz * S}px Baloo, Outfit, system-ui`; const w = Math.max(sz * 1.25 * S, ctx.measureText(s).width + 16 * S), h = sz * 1.15 * S;
  ctx.fillStyle = '#17276b'; rr(x - w / 2 - 3 * S, y - h / 2 - 3 * S, w + 6 * S, h + 6 * S, h / 2 + 3 * S); ctx.fill();
  ctx.beginPath(); ctx.moveTo(x - 6 * S, y + h / 2 + 2 * S); ctx.lineTo(x, y + h / 2 + 9 * S); ctx.lineTo(x + 6 * S, y + h / 2 + 2 * S); ctx.fill();
  ctx.fillStyle = col; rr(x - w / 2, y - h / 2, w, h, h / 2); ctx.fill();
  ctx.fillStyle = 'rgba(255,255,255,.28)'; rr(x - w / 2 + 4 * S, y - h / 2 + 2 * S, w - 8 * S, h * .26, h / 6); ctx.fill();
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillStyle = '#fff'; ctx.lineJoin = 'round'; ctx.lineWidth = 4 * S; ctx.strokeStyle = 'rgba(80,0,20,.55)'; ctx.strokeText(s, x, y + sz * .1 * S); ctx.fillText(s, x, y + sz * .1 * S);
}
function drawEnemies(){
  for (const e of enemies){
    const T = TYPES[e.type]; ctx.save(); drawGem(e);
    if (e.type === 'boss'){
      const rot = t * .6;
      ctx.strokeStyle = 'rgba(255,255,255,.4)'; ctx.lineWidth = 1.5; ctx.setLineDash([5 * S, 7 * S]); poly(e.x, e.y, e.r * 1.22, 10, rot); ctx.stroke(); ctx.setLineDash([]);
      ctx.strokeStyle = 'rgba(255,77,109,.55)'; ctx.lineWidth = 2; poly(e.x, e.y, e.r * 1.4, 10, -rot * .7); ctx.stroke();
      bubble(e.x, e.y - e.r - 22 * S, Math.ceil(e.hp), '#ff3d5f', 34);
    } else if (e.max > 1){
      bubble(e.x, e.y - e.r - 14 * S, Math.ceil(e.hp), e.type === 'gold' ? '#ffb02e' : '#ff3d5f', 26);
    }
    ctx.restore();
  }
}

function drawCore(){
  ctx.save(); ctx.translate(BX, BY);
  const R = 40 * S;
  ctx.setLineDash([3 * S, 9 * S]); ctx.strokeStyle = 'rgba(94,231,255,.35)'; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.arc(0, 0, R * 1.42, t * .5, t * .5 + TAU); ctx.stroke(); ctx.setLineDash([]);
  for (let i = 0; i < 3; i++){
    const a0 = -Math.PI / 2 + i * 2.0944 + .14, a1 = a0 + 2.0944 - .28, on = i < core;
    ctx.lineCap = 'round'; ctx.lineWidth = 12 * S; ctx.strokeStyle = '#17276b'; ctx.beginPath(); ctx.arc(0, 0, R, a0, a1); ctx.stroke(); ctx.lineWidth = 7 * S; ctx.strokeStyle = on ? '#6cefff' : 'rgba(255,255,255,.28)';
    if (on){ ctx.shadowColor = 'rgba(94,231,255,.9)'; ctx.shadowBlur = 14 * S; }
    ctx.beginPath(); ctx.arc(0, 0, R, a0, a1); ctx.stroke(); ctx.shadowBlur = 0;
  }
  ctx.strokeStyle = 'rgba(190,235,255,.75)'; ctx.lineWidth = 1.6; poly(0, 0, 17 * S, 6, t * .8); ctx.stroke();
  const g = ctx.createRadialGradient(0, 0, 0, 0, 0, 26 * S); g.addColorStop(0, '#fff'); g.addColorStop(.45, 'rgba(60,200,255,.85)'); g.addColorStop(1, 'rgba(60,200,255,0)');
  ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, 26 * S * (1 + Math.sin(t * 5) * .07), 0, 7); ctx.fill();
  ctx.restore();
  // prizma (cam)
  ctx.save(); ctx.translate(PX, PY); ctx.rotate(ang * .5);
  const r = 31 * S, tri = () => { ctx.beginPath(); ctx.moveTo(0, -r); ctx.lineTo(r * .9, r * .62); ctx.lineTo(-r * .9, r * .62); ctx.closePath(); };
  const halo = ctx.createRadialGradient(0, 0, 0, 0, 0, r * 1.8); halo.addColorStop(0, 'rgba(180,215,255,.28)'); halo.addColorStop(1, 'transparent'); ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = halo; ctx.fillRect(-r * 2, -r * 2, r * 4, r * 4); ctx.globalCompositeOperation = 'source-over';
  tri(); const g2 = ctx.createLinearGradient(-r, -r, r, r); g2.addColorStop(0, 'rgba(120,150,255,.85)'); g2.addColorStop(.5, 'rgba(70,100,230,.8)'); g2.addColorStop(1, 'rgba(150,120,255,.85)'); ctx.fillStyle = g2; ctx.fill();
  ctx.save(); tri(); ctx.clip();
  const rb = ctx.createLinearGradient(-r, r * .1, r, -r * .1); ['#ff4d6d', '#ffb347', '#fff36b', '#6dff9b', '#5ee7ff', '#8b6bff'].forEach((c, i, A) => rb.addColorStop(i / (A.length - 1), c));
  ctx.globalAlpha = .38 + Math.sin(t * 2) * .06; ctx.fillStyle = rb; ctx.fillRect(-r, -r * .1, r * 2, r * .5); ctx.restore();
  tri(); ctx.strokeStyle = '#17276b'; ctx.lineWidth = 6; ctx.stroke(); ctx.strokeStyle = '#fff'; ctx.lineWidth = 2.4; ctx.lineJoin = 'round'; ctx.stroke();
  ctx.globalCompositeOperation = 'lighter'; const fg = ctx.createRadialGradient(0, 0, 0, 0, 0, r); fg.addColorStop(0, 'rgba(255,255,255,.5)'); fg.addColorStop(1, 'transparent'); ctx.fillStyle = fg; ctx.beginPath(); ctx.arc(0, 0, r * .75, 0, 7); ctx.fill();
  ctx.restore();
}
function drawFx(){
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  for (const p of parts){ ctx.globalAlpha = clamp(p.life * 2, 0, 1); ctx.fillStyle = p.c;
    if (p.sq){ ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.r || 0); ctx.beginPath(); ctx.moveTo(0, -p.s * 1.6); ctx.lineTo(p.s * 1.3, p.s); ctx.lineTo(-p.s * 1.3, p.s); ctx.closePath(); ctx.fill(); ctx.restore(); }
    else { ctx.beginPath(); ctx.arc(p.x, p.y, p.s, 0, 7); ctx.fill(); } }
  ctx.fillStyle = '#fff'; for (const s of sparks){ ctx.globalAlpha = clamp(s.life * 4, 0, 1); ctx.fillRect(s.x - 1.2, s.y - 1.2, 2.4, 2.4); }
  for (const r of rings){ const k = r.t / .45; ctx.globalAlpha = (1 - k) * .85; ctx.strokeStyle = r.c; ctx.lineWidth = 3.5 * (1 - k) + 1; ctx.beginPath(); ctx.arc(r.x, r.y, (10 + k * 54) * S, 0, 7); ctx.stroke(); }
  ctx.restore();
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  for (const x of texts){ ctx.globalAlpha = clamp(x.life * 2.2, 0, 1); ctx.font = `800 ${x.size * S * 1.12}px Baloo, Outfit, system-ui`; ctx.lineWidth = 6 * S; ctx.strokeStyle = '#17276b'; ctx.lineJoin = 'round'; ctx.strokeText(x.s, x.x, x.y); ctx.fillStyle = x.c; ctx.fillText(x.s, x.x, x.y); }
  ctx.globalAlpha = 1;
  if (!moved && state === 'play'){
    const hx = PX + Math.sin(t * 2.2) * 110 * S, hy = PY - 150 * S;
    ctx.fillStyle = 'rgba(255,255,255,.9)'; ctx.beginPath(); ctx.arc(hx, hy, 17 * S, 0, 7); ctx.fill();
    ctx.strokeStyle = 'rgba(255,255,255,.35)'; ctx.lineWidth = 6 * S; ctx.beginPath(); ctx.arc(hx, hy, 17 * S, 0, 7); ctx.stroke();
  }
}
function draw(){
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
  ctx.save();
  if (shake > 0) ctx.translate(rnd(-1, 1) * shake * 8 * S, rnd(-1, 1) * shake * 8 * S);
  drawBg(); drawBeams(); drawEnemies(); drawCore(); drawFx();
  ctx.restore();
  // parlama (bloom): küçültülmüş kopyayı üst üste bindir
  bctx.drawImage(cv, 0, 0, bc.width, bc.height); bc2ctx.drawImage(bc, 0, 0, bc2.width, bc2.height);
  ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalCompositeOperation = 'lighter'; ctx.imageSmoothingQuality = 'high';
  ctx.globalAlpha = .16; ctx.drawImage(bc, 0, 0, cv.width, cv.height); ctx.globalAlpha = .2; ctx.drawImage(bc2, 0, 0, cv.width, cv.height); ctx.restore();
  // vinyet
  const vg = ctx.createRadialGradient(W / 2, H / 2, Math.min(W, H) * .45, W / 2, H / 2, Math.max(W, H) * .78); vg.addColorStop(0, 'transparent'); vg.addColorStop(1, 'rgba(10,10,70,.38)');
  ctx.save(); ctx.setTransform(DPR, 0, 0, DPR, 0, 0); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H); ctx.restore();
  if (redFlash > 0){ ctx.save(); ctx.setTransform(DPR, 0, 0, DPR, 0, 0); const g = ctx.createRadialGradient(W / 2, H, 0, W / 2, H, H * .8); g.addColorStop(0, `rgba(255,50,80,${redFlash * .55})`); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H); ctx.restore(); }
}

/* ---------- giriş ---------- */
function setAim(e){ aim = { x: e.clientX, y: e.clientY }; moved = true; }
let down = false;
addEventListener('pointerdown', e => { if (e.target.closest('button')) return; unlock(); down = true; if (state === 'play') setAim(e); });
addEventListener('pointermove', e => { if (state === 'play' && (down || e.pointerType === 'mouse')) setAim(e); });
addEventListener('pointerup', () => down = false);
$('play').addEventListener('click', () => { unlock(); sfx('ui', .6); start(); });
$('again').addEventListener('click', start);
function setSnd(){ $('snd').classList.toggle('off', !soundOn); }
$('snd').addEventListener('click', () => { soundOn = !soundOn; localStorage.setItem('prz2-snd', soundOn ? 1 : 0); setSnd(); unlock(); setMusic(); sfx('ui', .6) || tone(660, .08); });
setSnd();
$('pbtn').addEventListener('click', () => { sfx('ui', .5); setPause(true); });
$('resume').addEventListener('click', () => { sfx('ui', .5); setPause(false); });
addEventListener('visibilitychange', () => { if (document.hidden) setPause(true); });
$('cont').textContent = best ? `En yüksek skor  ${best}` : '';

let last = performance.now();
function loop(now){
  let dt = Math.min(.033, (now - last) / 1000) * (state === 'dying' ? slow : 1); last = now;
  if (freeze > 0){ freeze -= dt; dt *= .08; }
  if (state !== 'pause') step(dt); draw(); requestAnimationFrame(loop);
}
reset(); state = 'menu';
if (DEMO) start();
requestAnimationFrame(loop);
window.__p = { banner, setPause, get state(){ return state; }, get score(){ return score; }, get kills(){ return kills; }, get core(){ return core; }, get power(){ return power; }, start, spawn, die, setAim: (x, y) => { aim = { x, y }; moved = true; }, get enemies(){ return enemies; } };
})();
