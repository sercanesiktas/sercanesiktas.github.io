'use strict';
const $ = id => document.getElementById(id);
const cv = $('c'), ctx = cv.getContext('2d');
const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), TAU = Math.PI * 2, rnd = (a, b) => a + Math.random() * (b - a);
const mb = a => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const store = (k, d) => { try { const v = JSON.parse(localStorage.getItem(k)); return v == null ? d : v; } catch (e) { return d; } };
const save = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} };
const dayKey = (d = new Date()) => d.getFullYear() + '-' + (d.getMonth() + 1) + '-' + d.getDate();

/* ---------- veri ---------- */
let best = store('zp-best', 0), gems = store('zp-gems', 0), SK = Object.assign({ own: [0], sel: 0 }, store('zp-skin', {})), GIFT = Object.assign({ day: '' }, store('zp-gift', {}));
let soundOn = localStorage.getItem('zp-snd') !== '0';
const PRICES = [0, 60, 120, 180, 260, 350, 450, 600], SKN = ['Buz', 'Gül', 'Altın', 'Zümrüt', 'Kor', 'Prizma', 'Kar', 'Lav'];
const saveAll = () => { save('zp-best', best); save('zp-gems', gems); save('zp-skin', SK); save('zp-gift', GIFT); };

/* ---------- ses ---------- */
let ac, audioLoading = false, musicG = null, musicS = null, _m = null; const buf = {};
function out(){ if (!_m){ const c = ac.createDynamicsCompressor(); c.threshold.value = -16; c.ratio.value = 5; const m = ac.createGain(); m.gain.value = .9; m.connect(c); c.connect(ac.destination); _m = m; } return _m; }
function unlock(){
  try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); } catch (e) {}
  if (ac && !audioLoading){ audioLoading = true; for (const n of ['ui', 'kill', 'hurt', 'big_kill', 'level_up', 'revive', 'music']) fetch('sfx/' + n + '.mp3').then(r => r.arrayBuffer()).then(b => ac.decodeAudioData(b)).then(d => { buf[n] = d; if (n === 'music') startMusic(); }).catch(() => {}); }
}
function sfx(n, v = .6, rate = 1){ if (!ac || !soundOn || !buf[n]) return false; const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = buf[n]; s.playbackRate.value = rate; g.gain.value = v; s.connect(g); g.connect(out()); s.start(); return true; }
function startMusic(){ if (!ac || !buf.music || musicS) return; musicS = ac.createBufferSource(); musicG = ac.createGain(); musicS.buffer = buf.music; musicS.loop = true; musicG.gain.value = soundOn ? .14 : 0; musicS.connect(musicG); musicG.connect(out()); musicS.start(); }
function tone(f, d, type = 'sine', v = .08, delay = 0, to = 0){
  if (!ac || !soundOn) return; const o = ac.createOscillator(), g = ac.createGain(), t0 = ac.currentTime + delay;
  o.type = type; o.frequency.setValueAtTime(f, t0); if (to) o.frequency.exponentialRampToValueAtTime(to, t0 + d);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .006); g.gain.exponentialRampToValueAtTime(.0005, t0 + d); o.connect(g); g.connect(out()); o.start(t0); o.stop(t0 + d + .02);
}
const buzz = ms => { try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {} };
const ui = () => { unlock(); sfx('ui', .6); };
function setSound(on){ soundOn = on; localStorage.setItem('zp-snd', on ? '1' : '0'); if (musicG && ac) musicG.gain.setTargetAtTime(on ? .14 : 0, ac.currentTime, .1); $('sndimg').src = on ? 'ic-snd.webp' : 'ic-sndoff.webp'; }

/* ---------- görseller ---------- */
const IMG = {}; let loaded = 0; const NEED = ['pillars', 'orbs', 'gem', 'bg'];
for (const n of NEED){ const im = new Image(); im.onload = () => { loaded++; }; im.src = n + '.webp'; IMG[n] = im; }

/* ---------- ekran ---------- */
const LH = 780; let W, H, DPR, S, LW;
function resize(){ DPR = Math.min(2, devicePixelRatio || 1); W = innerWidth; H = innerHeight; cv.width = W * DPR; cv.height = H * DPR; S = H / LH; LW = W / S; }
addEventListener('resize', resize); resize();

/* ---------- oyun ---------- */
const GROUND = LH - 70, BX = () => LW * .3, BR = 15, PW = 74, G = 1750, FLAP = -520;
let state = 'menu', bird, pipes, parts, texts, score, runGems, t = 0, speed, shake = 0, flash = 0, usedRevive = false, theme = 0, motes = [], gscroll = 0, inv = 0, lastGy = 300, nextX = 0, deadT = 0, rvIv = 0;
for (let i = 0; i < 40; i++) motes.push({ x: Math.random(), y: Math.random(), z: Math.random() });

function reset(){
  bird = { x: BX(), y: LH * .42, vy: 0, rot: 0, flap: 0 }; pipes = []; parts = []; texts = []; score = 0; runGems = 0; speed = 170; usedRevive = false; theme = 0; inv = 0; shake = 0; flash = 0;
  lastGy = LH * .42; nextX = LW + 120;
  while (nextX < LW * 2) spawnPipe();
}
function spawnPipe(){
  const sc = score + pipes.length, gap = clamp(210 - sc * 1.0, 156, 210), lo = 90 + gap / 2, hi = GROUND - 80 - gap / 2;
  const gy = clamp(lastGy + rnd(-175, 175), lo, hi); lastGy = gy;
  const mv = sc >= 10 && Math.random() < .55 ? Math.min(52, 14 + (sc - 10) * 2) : 0;
  pipes.push({ x: nextX, base: gy, gy, gap, mv, ph: Math.random() * 6, passed: false, gem: Math.random() < .5 && sc > 1 });
  nextX += clamp(250 - sc * .4, 215, 250);
}
function start(){ unlock(); reset(); state = 'ready'; document.body.classList.add('playing', 'waiting'); showOnly(null); renderHud(); }
function flap(){
  if (state === 'ready'){ state = 'play'; document.body.classList.remove('waiting'); }
  if (state !== 'play') return;
  bird.vy = FLAP; bird.flap = 1; tone(520, .12, 'triangle', .08, 0, 820);
  for (let i = 0; i < 4; i++) parts.push({ x: bird.x - 6, y: bird.y + 8, vx: rnd(-90, -30), vy: rnd(10, 90), life: .35, sz: rnd(2, 4), col: '255,255,255' });
}
function die(){
  if (state !== 'play') return; state = 'dead'; deadT = 0; shake = 14; flash = 1; sfx('big_kill', .8); buzz(120);
  const col = ORBC[SK.sel]; for (let i = 0; i < 26; i++){ const a = rnd(0, TAU), sp = rnd(120, 420); parts.push({ x: bird.x, y: bird.y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 100, life: rnd(.5, 1), sz: rnd(3, 7), col, g: 1 }); }
}
function afterDeath(){
  if (!usedRevive && score >= 4){ state = 'revive'; let n = 5; $('rv-n').textContent = n; $('revive').classList.add('on'); clearInterval(rvIv); rvIv = setInterval(() => { n--; $('rv-n').textContent = Math.max(0, n); if (n <= 0){ clearInterval(rvIv); declineRevive(); } }, 1000); }
  else gameOver();
}
function declineRevive(){ if (state !== 'revive') return; clearInterval(rvIv); $('revive').classList.remove('on'); gameOver(); }
function acceptRevive(){
  if (state !== 'revive') return; clearInterval(rvIv); $('revive').classList.remove('on'); usedRevive = true;
  const nx = pipes.find(p => p.x + PW > bird.x - 40); bird.y = nx ? nx.gy : LH * .4; bird.vy = 0; bird.rot = 0;
  for (const p of pipes) if (p.x - PW < bird.x + 140 && p.x + PW > bird.x - 140) p.x += 200;
  inv = 1.8; state = 'ready'; document.body.classList.add('waiting'); sfx('revive', .7);
}
function gameOver(){
  state = 'over'; document.body.classList.remove('playing', 'waiting');
  const rec = score > best; if (rec) best = score; gems += runGems; saveAll();
  $('o-sc').textContent = score; $('o-best').textContent = best; $('o-gm').textContent = runGems; $('o-rec').textContent = rec && score > 0 ? 'Yeni rekor!' : best - score > 0 && best - score <= 5 ? `Rekora ${best - score} puan kaldı` : '';
  $('o-x2').style.display = runGems > 0 ? '' : 'none'; $('o-x2').disabled = false; $('over').classList.add('on');
}

function update(dt){
  t += dt; gscroll += dt * (state === 'play' || state === 'ready' ? speed : 40);
  if (state === 'ready' || state === 'menu'){ bird.y = LH * .42 + Math.sin(t * 3) * 10; }
  if (state === 'play'){
    speed = 170 + Math.min(80, score * 1.7); inv = Math.max(0, inv - dt);
    bird.vy = Math.min(820, bird.vy + G * dt); bird.y += bird.vy * dt; bird.rot += (clamp(bird.vy / 650, -.5, 1.1) - bird.rot) * Math.min(1, dt * 14); bird.flap = Math.max(0, bird.flap - dt * 5);
    if (bird.y < BR){ bird.y = BR; bird.vy = 0; }
    for (const p of pipes){ p.x -= speed * dt; p.gy = p.base + (p.mv ? Math.sin(t * 1.5 + p.ph) * p.mv : 0); }
    nextX -= speed * dt; if (pipes.length && pipes[0].x < -PW * 2) pipes.shift(); while (nextX < LW + 300) spawnPipe();
    for (const p of pipes){
      if (!p.passed && p.x + PW / 2 < bird.x){ p.passed = true; score++; theme = Math.floor(score / 15) % 4; renderHud(); tone(660 + Math.min(score, 30) * 8, .1, 'sine', .08); if (!sfx('ui', .35, 1.4 + Math.min(score, 30) * .02)) {} }
      if (p.gem && !p.got && Math.abs(p.x - bird.x) < 26 && Math.abs(p.gy - bird.y) < 30){ p.got = true; runGems++; renderHud(); tone(1040, .18, 'triangle', .09, 0, 1560); texts.push({ x: p.x, y: p.gy - 20, s: '+1', life: 1 }); for (let i = 0; i < 8; i++) parts.push({ x: p.x, y: p.gy, vx: rnd(-130, 130), vy: rnd(-160, 60), life: .5, sz: rnd(2, 4), col: '120,240,255' }); }
      if (!inv && Math.abs(p.x - bird.x) < PW / 2 + BR - 3 && (bird.y - BR + 3 < p.gy - p.gap / 2 || bird.y + BR - 3 > p.gy + p.gap / 2)) die();
    }
    if (bird.y + BR > GROUND && state === 'play'){ bird.y = GROUND - BR; die(); }
  }
  if (state === 'dead'){ deadT += dt; bird.vy += G * dt; bird.y = Math.min(GROUND - 6, bird.y + bird.vy * dt * .0); if (deadT > .75) afterDeath(); }
  shake *= .9; flash = Math.max(0, flash - dt * 3);
}

/* ---------- çizim ---------- */
const ORBC = ['94,240,255', '255,90,165', '255,207,58', '58,224,138', '255,50,70', '170,140,255', '190,215,255', '255,122,28'];
const THUE = [225, 320, 160, 25];
function drawBg(){
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0); ctx.fillStyle = '#0f1250'; ctx.fillRect(0, 0, W, H);
  const bg = IMG.bg; if (bg.complete && bg.width){ const sc = Math.max(W / bg.width, H / bg.height) * 1.04, w = bg.width * sc, h = bg.height * sc; ctx.drawImage(bg, (W - w) / 2 - Math.sin(gscroll * .002) * 8, (H - h) / 2, w, h); }
  ctx.save(); ctx.globalCompositeOperation = 'color'; ctx.fillStyle = `hsla(${THUE[theme]},70%,50%,.5)`; ctx.fillRect(0, 0, W, H); ctx.restore();
  ctx.fillStyle = 'rgba(2,4,36,.42)'; ctx.fillRect(0, 0, W, H); const vg = ctx.createRadialGradient(W / 2, H * .45, W * .2, W / 2, H * .45, H * .8); vg.addColorStop(0, 'rgba(0,0,40,0)'); vg.addColorStop(1, 'rgba(0,0,40,.5)'); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H);
  for (const m of motes){ m.x -= (.01 + m.z * .03) * .016 * (state === 'play' ? 2 : 1); if (m.x < 0) m.x = 1; ctx.globalAlpha = .15 + m.z * .4; ctx.fillStyle = '#cfe8ff'; ctx.beginPath(); ctx.arc(m.x * W, m.y * H, .8 + m.z * 1.8, 0, TAU); ctx.fill(); }
  ctx.globalAlpha = 1;
}
function pillarUp(x, edge, len){ // gövde yukarı doğru uzanır, başlık edge'de
  const im = IMG.pillars, col = theme * 160, bw = PW, cw = bw * 160 / 146, ch = cw * 101 / 160;
  ctx.drawImage(im, col + 7, 0, 146, 826, x - bw / 2, edge - ch - len, bw, len + 2);
  ctx.drawImage(im, col, 826, 160, 101, x - cw / 2, edge - ch, cw, ch);
}
function drawWorld(){
  ctx.setTransform(DPR * S, 0, 0, DPR * S, 0, 0);
  if (shake > .3) ctx.translate((Math.random() - .5) * shake, (Math.random() - .5) * shake);
  const lit = IMG.pillars.complete && IMG.pillars.width;
  if (lit && state !== 'menu') for (const p of pipes){
    const top = p.gy - p.gap / 2, bot = p.gy + p.gap / 2;
    ctx.save(); ctx.shadowColor = `hsla(${THUE[theme] + 25},100%,70%,.9)`; ctx.shadowBlur = 30;
    pillarUp(p.x, top, Math.max(0, top - 60)); ctx.restore();
    ctx.save(); ctx.translate(0, bot); ctx.scale(1, -1); ctx.shadowColor = `hsla(${THUE[theme] + 25},100%,70%,.9)`; ctx.shadowBlur = 30; pillarUp(p.x, 0, LH); ctx.restore();
    if (p.gem && !p.got){ const f = Math.floor(t * 9) % 8, d = 44 + Math.sin(t * 4) * 3; ctx.save(); ctx.shadowColor = '#5ef0ff'; ctx.shadowBlur = 18; ctx.drawImage(IMG.gem, f * 96, 0, 96, 96, p.x - d / 2, p.gy - d / 2, d, d); ctx.restore(); }
  }
  // zemin
  const gg = ctx.createLinearGradient(0, GROUND, 0, LH); gg.addColorStop(0, '#2a2f9a'); gg.addColorStop(1, '#0c0f48'); ctx.fillStyle = gg; ctx.fillRect(-20, GROUND, LW + 40, LH - GROUND + 20);
  ctx.fillStyle = `hsl(${THUE[theme] + 20},95%,66%)`; ctx.fillRect(-20, GROUND, LW + 40, 4);
  ctx.globalAlpha = .18; ctx.strokeStyle = '#fff'; ctx.lineWidth = 2; ctx.beginPath(); for (let x = -((gscroll * 1) % 44); x < LW + 44; x += 44){ ctx.moveTo(x, GROUND + 6); ctx.lineTo(x - 22, LH); } ctx.stroke(); ctx.globalAlpha = 1;
  // parçacıklar
  for (const p of parts){ p.life -= .016; if (p.g) p.vy += 900 * .016; p.x += p.vx * .016; p.y += p.vy * .016; ctx.globalAlpha = clamp(p.life * 2, 0, 1); ctx.fillStyle = `rgb(${p.col})`; ctx.beginPath(); ctx.arc(p.x, p.y, p.sz, 0, TAU); ctx.fill(); }
  ctx.globalAlpha = 1; parts = parts.filter(p => p.life > 0);
  // top
  if (state !== 'menu' && (state !== 'dead' || deadT < .05)){ if (!(inv > 0 && Math.floor(t * 14) % 2)) drawBird(); }
  for (const s of texts){ s.life -= .02; s.y -= 40 * .016; ctx.globalAlpha = clamp(s.life * 2, 0, 1); ctx.font = '800 26px Baloo, system-ui'; ctx.textAlign = 'center'; ctx.lineJoin = 'round'; ctx.lineWidth = 6; ctx.strokeStyle = '#1a1250'; ctx.strokeText(s.s, s.x, s.y); ctx.fillStyle = '#7ff4ff'; ctx.fillText(s.s, s.x, s.y); }
  ctx.globalAlpha = 1; texts = texts.filter(s => s.life > 0);
  if (flash > 0){ ctx.setTransform(DPR, 0, 0, DPR, 0, 0); ctx.fillStyle = `rgba(255,255,255,${flash * .6})`; ctx.fillRect(0, 0, W, H); }
}
function drawBird(){
  const d = 56 * (1 + bird.flap * .12);
  ctx.save(); ctx.translate(bird.x, bird.y); ctx.rotate(bird.rot);
  const gl = ctx.createRadialGradient(0, 0, 4, 0, 0, 46); gl.addColorStop(0, `rgba(${ORBC[SK.sel]},.45)`); gl.addColorStop(1, `rgba(${ORBC[SK.sel]},0)`); ctx.fillStyle = gl; ctx.beginPath(); ctx.arc(0, 0, 46, 0, TAU); ctx.fill();
  ctx.drawImage(IMG.orbs, SK.sel * 128, 0, 128, 128, -d / 2, -d / 2, d, d); ctx.restore();
}
function renderHud(){ $('scr').textContent = score; $('gm').textContent = gems + runGems; }
let last = performance.now();
function frame(now){
  const dt = Math.min(.033, (now - last) / 1000); last = now;
  if (!bird) reset(); if (state === 'menu' && !pipes.length) reset();
  update(dt); drawBg(); if (state !== 'menu' || true) drawWorld();
  requestAnimationFrame(frame);
}
reset(); requestAnimationFrame(frame);

/* ---------- giriş ---------- */
const down = e => { if (e.target.closest('button') || e.target.closest('.layer.on') && state !== 'ready' && state !== 'play') return; unlock(); if (state === 'ready' || state === 'play') flap(); };
addEventListener('pointerdown', down);
addEventListener('keydown', e => { if (e.code === 'Space' || e.code === 'ArrowUp'){ e.preventDefault(); if (state === 'ready' || state === 'play') flap(); else if (state === 'menu') $('play').click(); } });

/* ---------- reklam ---------- */
function watchAd(ok, no){
  if (window.PrizmaAds && window.PrizmaAds.rewarded){ if (navigator.onLine === false){ toast('Reklam için internet gerekli'); no && no(); return; } window.PrizmaAds.rewarded(g => g ? ok() : no && no()); return; }
  const el = $('adl'); el.classList.add('on'); let n = 3; $('ad-n').textContent = n;
  const iv = setInterval(() => { n--; $('ad-n').textContent = n; if (n <= 0){ clearInterval(iv); el.classList.remove('on'); ok(); } }, 1000);
}
function toast(s){ const el = $('toast'); el.textContent = s; el.style.opacity = 1; clearTimeout(toast.h); toast.h = setTimeout(() => el.style.opacity = 0, 2200); }
$('rv-yes').addEventListener('click', () => { ui(); clearInterval(rvIv); watchAd(acceptRevive, () => { state = 'revive'; declineRevive(); }); });
$('rv-no').addEventListener('click', () => { ui(); declineRevive(); });
$('o-again').addEventListener('click', () => { ui(); $('over').classList.remove('on'); start(); });
$('o-menu').addEventListener('click', () => { ui(); toMenu(); });
$('o-x2').addEventListener('click', () => { ui(); watchAd(() => { gems += runGems; $('o-gm').textContent = runGems * 2; $('o-x2').style.display = 'none'; saveAll(); sfx('level_up', .6); }); });

/* ---------- menü / katmanlar ---------- */
const LAYERS = ['menu', 'shop', 'rank', 'gift', 'over'];
function showOnly(id){ for (const l of LAYERS) $(l).classList.toggle('on', l === id); }
function toMenu(){ state = 'menu'; document.body.classList.remove('playing', 'waiting'); showOnly('menu'); refreshMenu(); reset(); }
function refreshMenu(){ $('bestl').textContent = best ? 'Rekor: ' + best : 'Dokun ve zıpla!'; $('giftlink').classList.toggle('ready', GIFT.day !== dayKey()); $('hero').style.backgroundPosition = -SK.sel * 128 + 'px 0'; $('gm').textContent = gems; }
$('play').addEventListener('click', () => { ui(); start(); });
$('sndlink').addEventListener('click', () => { unlock(); setSound(!soundOn); sfx('ui', .6); });

/* ---------- mağaza ---------- */
function openShop(){
  $('sgm').textContent = gems;
  $('sgrid').innerHTML = SKN.map((n, i) => { const own = SK.own.includes(i), sel = SK.sel === i;
    return `<button class="sk${sel ? ' sel' : ''}" data-i="${i}"><div class="o" style="background-position:${-i * 84}px 0"></div><span>${n}</span>` + (sel ? '<div class="pr ok">Seçili</div>' : own ? '<div class="pr ok">Seç</div>' : `<div class="pr${gems < PRICES[i] ? ' no' : ''}"><i class="gi" style="width:22px;height:22px;background-size:176px 22px"></i>${PRICES[i]}</div>`) + '</button>'; }).join('');
  showOnly('shop');
}
$('sgrid').addEventListener('click', e => {
  const b = e.target.closest('.sk'); if (!b) return; const i = +b.dataset.i; ui();
  if (SK.own.includes(i)) SK.sel = i; else if (gems >= PRICES[i]){ gems -= PRICES[i]; SK.own.push(i); SK.sel = i; sfx('level_up', .6); } else { toast('Yeterli elmasın yok. Reklam izle!'); return; }
  saveAll(); openShop();
});
$('sad').addEventListener('click', () => { ui(); watchAd(() => { gems += 25; saveAll(); openShop(); sfx('level_up', .6); }); });
$('shoplink').addEventListener('click', () => { ui(); openShop(); }); $('sback').addEventListener('click', () => { ui(); toMenu(); });

/* ---------- sıralama ---------- */
const RN = ['Ahmet', 'Mehmet', 'Elif', 'Zeynep', 'Burak', 'Emre', 'Selin', 'Can', 'Deniz', 'Ece', 'Kaan', 'Merve', 'Oğuz', 'Defne', 'Yiğit', 'Ayşe', 'Mert', 'Cem', 'İrem', 'Berk', 'Aslı', 'Onur', 'Naz', 'Arda', 'Sude', 'Barış', 'Hakan', 'Buse', 'Tuna', 'Ada', 'Kerem', 'Ceren', 'Efe', 'Gizem', 'Umut', 'Pelin', 'Ozan', 'Dilara', 'Eren', 'Melis'], RH = ['Pro', 'TR', 'Kral', 'Ninja', 'Star', 'Gölge', 'Kaplan', 'Şahin', 'Oyuncu', 'Usta', 'Efsane', 'X'];
function openRank(){
  const wk = Math.floor(Date.now() / 6048e5), r = mb(wk * 977 + 5), list = [];
  for (let i = 0; i < 100; i++){ const q = Math.pow(1 - i / 100, 2.6), v = Math.round(6 + 190 * q * (.9 + r() * .1)); const nm = RN[Math.floor(r() * RN.length)], nm2 = r() < .5 ? RH[Math.floor(r() * RH.length)] : String(Math.floor(r() * 99) + 1); list.push({ n: nm + (r() < .5 ? '_' : '') + nm2, v, c: Math.floor(r() * 360) }); }
  list.push({ n: 'Sen', v: best, me: true }); list.sort((a, b) => b.v - a.v || (a.me ? 1 : -1));
  $('rlist').innerHTML = list.map((p, i) => `<div class="row${p.me ? ' me' : ''}"><div class="rk${i < 3 ? ' m' : ''}">${i + 1}</div><div class="av" style="background:${p.me ? 'linear-gradient(#6cefff,#2189d8)' : `hsl(${p.c},60%,48%)`}">${p.n[0]}</div><div class="rn">${p.n}</div><div class="rv2">${p.v}</div></div>`).join('') + '<div class="rnote">Çevrimdışı rakipler · her hafta yenilenir</div>';
  showOnly('rank'); const me = $('rlist').querySelector('.me'); $('rlist').scrollTop = me ? Math.max(0, me.offsetTop - 260) : 0;
}
$('ranklink').addEventListener('click', () => { ui(); openRank(); }); $('rback').addEventListener('click', () => { ui(); toMenu(); });

/* ---------- hediye ---------- */
const PRIZES = [10, 15, 20, 25, 30, 40, 50, 75, 100];
function openGift(){ const claimed = GIFT.day === dayKey(); $('gcards').innerHTML = Array.from({ length: 9 }, (_, i) => `<button class="gcard${claimed ? ' dim' : ''}" data-i="${i}">?</button>`).join(''); showOnly('gift'); $('gmsg').textContent = claimed ? 'Bugünkü hediyeni aldın. Yarın tekrar gel!' : 'Kartını seç ve ödülünü al!'; }
$('gcards').addEventListener('click', e => {
  const c = e.target.closest('.gcard'); if (!c || GIFT.day === dayKey()) return; ui();
  const bag = PRIZES.slice().sort(() => Math.random() - .5), won = bag[+c.dataset.i]; GIFT.day = dayKey(); gems += won; saveAll();
  document.querySelectorAll('#gcards .gcard').forEach((el, i) => { el.innerHTML = `<i class="gi"></i><span>${bag[i]}</span>`; el.classList.add('flip'); if (el !== c) el.classList.add('dim'); });
  $('gmsg').textContent = `${won} elmas kazandın!`; sfx('level_up', .7); refreshMenu();
});
$('giftlink').addEventListener('click', () => { ui(); openGift(); }); $('gclose').addEventListener('click', () => { ui(); toMenu(); });

/* ---------- açılış ---------- */
try { document.fonts && document.fonts.load('800 24px Baloo', 'Bölüm Başla İş'); } catch (e) {}
const t0 = performance.now(), bar = document.querySelector('#splash .sbar i');
const poll = setInterval(() => {
  bar.style.width = Math.max(8, loaded / NEED.length * 80 + Math.min(20, (performance.now() - t0) / 60)) + '%';
  if (loaded >= NEED.length && performance.now() - t0 > 900){ clearInterval(poll); bar.style.width = '100%'; setTimeout(() => { $('splash').classList.add('out'); setTimeout(() => $('splash').classList.remove('on'), 450); }, 150); }
}, 80);
$('sndimg').src = soundOn ? 'ic-snd.webp' : 'ic-sndoff.webp'; refreshMenu();
window.__p = { start, flap, get state(){ return state; }, get score(){ return score; }, get bird(){ return bird; }, get pipes(){ return pipes; }, set score(v){ score = v; }, get gems(){ return gems; }, die, acceptRevive };
