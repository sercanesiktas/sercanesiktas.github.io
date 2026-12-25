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
let W, H, DPR, S, BX, BY, PX, PY, TY, LW, RW;
const bc = document.createElement('canvas'), bc2 = document.createElement('canvas'), bctx = bc.getContext('2d'), bc2ctx = bc2.getContext('2d');
function resize(){
  const iw = innerWidth || document.documentElement.clientWidth || (window.screen && screen.width) || 0, ih = innerHeight || document.documentElement.clientHeight || (window.screen && screen.height) || 0;
  if (!iw || !ih) return; // WebView ilk anda 0x0 olabilir; sonraki resize'da dolar
  DPR = Math.min(devicePixelRatio || 1, 2); W = iw; H = ih;
  cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR); cv.style.width = W + 'px'; cv.style.height = H + 'px';
  bc.width = Math.ceil(cv.width / 6); bc.height = Math.ceil(cv.height / 6); bc2.width = Math.ceil(cv.width / 16); bc2.height = Math.ceil(cv.height / 16);
  S = Math.min(W / 400, H / 780);
  BX = W / 2; BY = H - 92 * S; TY = BY - 150 * S; PX = W / 2; PY = TY; LW = 10; RW = W - 10;
}
addEventListener('resize', resize); resize();

/* ---------- ses ---------- */
let ac, soundOn = localStorage.getItem('prz2-snd') !== '0', musicOn = localStorage.getItem('prz2-mus') !== '0', vibOn = localStorage.getItem('prz2-vib') !== '0', hum, humG;
const APP_VER = '3.0.0';
const buf = {}; let audioLoading = false, musicG = null, musicS = null;
let _m = null;
function out(){ if (!_m){ const c = ac.createDynamicsCompressor(); c.threshold.value = -16; c.ratio.value = 5; c.attack.value = .004; c.release.value = .15; const m = ac.createGain(); m.gain.value = .9; m.connect(c); c.connect(ac.destination); _m = m; } return _m; }
function unlock(){
  try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); } catch (e) {}
  if (ac && !audioLoading){ audioLoading = true; loadAudio(); }
}
function loadAudio(){
  for (const n of ['ui', 'kill', 'hurt', 'big_kill', 'boss', 'level_up', 'hit', 'gem', 'revive', 'music'])
    fetch('sfx/' + n + '.mp3').then(r => r.arrayBuffer()).then(b => ac.decodeAudioData(b)).then(d => { buf[n] = d; if (n === 'music' && state !== 'over') startMusic(); }).catch(() => {});
}
const SC = [0, 2, 4, 7, 9]; let lastKillSnd = 0, lastHitSnd = 0;
function killRate(c){ const i = Math.max(0, c - 1), semi = SC[i % 5] + 12 * Math.min(2, Math.floor(i / 5)); return Math.pow(2, semi / 12) * (1 + (Math.random() - .5) * .02); }
function sfx(n, v = .6, rate = 1){          // gerçek ses efekti; yoksa false döner (yedek: sentez)
  if (!ac || !soundOn || !buf[n]) return false;
  const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = buf[n]; s.playbackRate.value = rate; g.gain.value = v;
  s.connect(g); g.connect(out()); s.start(); return true;
}
function startMusic(){
  if (!ac || !buf.music || musicS) return;
  musicS = ac.createBufferSource(); musicG = ac.createGain(); musicS.buffer = buf.music; musicS.loop = true; musicG.gain.value = musicOn ? .2 : 0;
  musicS.connect(musicG); musicG.connect(out()); musicS.start();
}
function setMusic(){ if (musicG && ac) musicG.gain.setTargetAtTime(musicOn ? (state === 'menu' ? .26 : state === 'dying' || state === 'over' || state === 'revive' ? .08 : .2) : 0, ac.currentTime, .15); }
function tone(f, d, type = 'sine', v = .08, delay = 0, to = 0){
  if (!ac || !soundOn) return;
  const o = ac.createOscillator(), g = ac.createGain(), t0 = ac.currentTime + delay;
  o.type = type; o.frequency.setValueAtTime(f, t0); if (to) o.frequency.exponentialRampToValueAtTime(to, t0 + d);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .006); g.gain.exponentialRampToValueAtTime(.0005, t0 + d);
  o.connect(g); g.connect(out()); o.start(t0); o.stop(t0 + d + .02);
}
function noise(d = .35, v = .2){
  if (!ac || !soundOn) return;
  const n = ac.sampleRate * d, b = ac.createBuffer(1, n, ac.sampleRate), c = b.getChannelData(0);
  for (let i = 0; i < n; i++) c[i] = (Math.random() * 2 - 1) * (1 - i / n);
  const s = ac.createBufferSource(), g = ac.createGain(); g.gain.value = v; s.buffer = b; s.connect(g); g.connect(out()); s.start();
}
function startHum(){
  if (!ac || hum) return;
  hum = ac.createOscillator(); humG = ac.createGain(); const f = ac.createBiquadFilter();
  hum.type = 'sawtooth'; hum.frequency.value = 70; f.type = 'lowpass'; f.frequency.value = 380; humG.gain.value = 0;
  hum.connect(f); f.connect(humG); humG.connect(out()); hum.start();
}
function stopHum(){ try { hum && hum.stop(); } catch (e) {} hum = humG = null; }
let lastHap = 0;
const buzz = ms => {
  if (!vibOn) return;
  if (window.PrizmaHaptic){ const n = performance.now(); if (n - lastHap < 70) return; lastHap = n; const t = Array.isArray(ms) ? ms.reduce((a, b) => a + b, 0) : ms; window.PrizmaHaptic(t <= 25 ? 'l' : t <= 90 ? 'm' : 'h'); return; }
  try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {}
};

/* ---------- durum ---------- */
let state = 'menu', t = 0, score = 0, best = +localStorage.getItem('prz2-best') || 0, combo = 0, comboT = 0, maxCombo = 0, kills = 0;
let chainQ = [], bstreak = 0, bstreakT = 0, lastBN = 1, shieldN = 0, inv = 0, lastScore = -1, seen = +localStorage.getItem('prz2-seen'), core = 3, power = 0, shake = 0, redFlash = 0, slow = 1, overT = 0, spawnT = 1, goldT = 18, waveT = 5, moved = false;
let bossT = 34, waveNo = 1, freeze = 0, impacts = [];
/* ---------- bölümler ---------- */
const NLV = 50000, NW = NLV / 10;
const mb = a => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const WA = ['Kristal', 'Neon', 'Prizma', 'Işık', 'Yıldız', 'Safir', 'Zümrüt', 'Yakut', 'Opal', 'Kuvars', 'Aurora', 'Nova', 'Kozmik', 'Buz', 'Ateş'], WB = ['Ovası', 'Mağarası', 'Vadisi', 'Kalesi', 'Köprüsü', 'Tapınağı', 'Çölü', 'Denizi', 'Ormanı', 'Zirvesi', 'Kalbi', 'Geçidi'];
const worldName = w => w === 0 ? 'Kristal Ovası' : w === 1 ? 'Neon Mağara' : w === 2 ? 'Prizma Kalbi' : WA[w % WA.length] + ' ' + WB[(w * 7 + Math.floor(w / 15)) % WB.length] + (w >= 180 ? ' ' + (Math.floor(w / 180) + 1) : '');
const worldPal = w => w === 0 ? ['#141a6a', '#1f1878', '#0a1348'] : w === 1 ? ['#0e4a6e', '#143a86', '#08203f'] : w === 2 ? ['#4a1466', '#2d1580', '#180a40'] : (h => [`hsl(${h},62%,24%)`, `hsl(${(h + 28) % 360},58%,22%)`, `hsl(${h},60%,11%)`])((w * 47 + 200) % 360);
let mode = 'endless', curLv = 1, LV = null, winT = 0, wonAt = 0;
let revTok = false; const PRE = { sel: {} }; const ARM = { triple: false, shield: false };
let GIFT = { day: '', t: { triple: 0, shield: 0, revive: 0 } }; try { const q = JSON.parse(localStorage.getItem('prz2-gift')); if (q) GIFT = Object.assign(GIFT, q, { t: Object.assign(GIFT.t, q.t) }); } catch (e) {}
const giftSave = () => localStorage.setItem('prz2-gift', JSON.stringify(GIFT));
let LP = { u: 1, s: {} }; try { LP = Object.assign(LP, JSON.parse(localStorage.getItem('prz2-lv'))); } catch (e) {}
const lpSave = () => localStorage.setItem('prz2-lv', JSON.stringify(LP));
const totalStars = () => Object.values(LP.s).reduce((a, b) => a + b, 0);
const MODS = [null, 'Hızlı Dalga', 'Kristal Yağmuru', 'Zırhlı Kristaller', 'Bölünenler', 'Sıkı Sıralar'], DIFFN = ['Kolay', 'Normal', 'Dikkat', 'Zor!', 'Çok Zor!'];
function lvCfg(n){
  const boss = n % 5 === 0, w = Math.floor((n - 1) / 10), r = mb(n * 2654435761 >>> 0), ramp = 1 - Math.exp(-n / 45), mod = n >= 6 && !boss ? 1 + Math.floor(r() * 5) : 0, lap = (n - 1) % 10;
  const tenth = n % 10 === 0, late = Math.min(1, n / 4000), diff = tenth ? 4 : boss ? 3 : n >= 8 && n % 7 === 0 || n >= 24 && n % 10 === 4 || n >= 60 && n % 10 === 7 ? 2 : n <= 7 ? 0 : 1, dm = [.82, .92, 1.0, 1.1, 1.24][diff] * (1 + .22 * late);
  return { n, boss, mod, diff, tag: MODS[mod], ch: w, goal: boss ? 0 : Math.round((10 + Math.round(44 * ramp) + Math.min(30, Math.floor(n / 200)) + (mod === 2 ? 8 : 0) + Math.floor(lap / 3) + diff * 3) * .96),
    spd: (54 + 104 * ramp * (mod === 1 ? 1.2 : 1) + lap * 1) * dm * .86, gap: Math.max(.42, 1.05 - .67 * ramp) * (mod === 2 ? .72 : 1) / dm * 1.18,
    brute: n >= 3 ? Math.min(.4, (.07 + .24 * ramp) * (mod === 3 ? 1.5 : 1) + diff * .015) : 0, split: n >= 7 ? Math.min(.4, (.05 + .22 * ramp) * (mod === 4 ? 1.7 : 1)) : 0,
    rows: n >= 2, rowGap: Math.max(4.6, 10 - 5.6 * ramp) * (mod === 5 ? .65 : 1) / dm * 1.22, rowN: Math.min(7, 3 + Math.floor(ramp * 5) + (mod === 5 ? 1 : 0)), gold: n >= 4, bossHp: (14 + 34 * ramp + Math.floor(n / 25)) * (n % 25 === 0 ? 1.3 : 1) * (tenth ? 1.5 : 1.15) * .75 };
}
let enemies = [], parts = [], rings = [], texts = [], sparks = [], stars = [];
let aim = { x: 0, y: 0 }, ang = 0, beams = [], tier = 1, pickups = [], en = 1, overheat = false, firing = true, fireK = 1;
for (let i = 0; i < 70; i++) stars.push({ x: Math.random(), y: Math.random(), z: Math.random() });

const TYPES = {
  drone: { r: 17, hp: 1, spd: 1, c: '#ff6b9a', h: 340, s: 80, pts: 10 },
  brute: { r: 27, hp: 5, spd: .62, c: '#ff9d5e', h: 24, s: 84, pts: 40 },
  split: { r: 28, hp: 4, spd: .8, c: '#b08cff', h: 300, s: 72, pts: 25 },
  gold:  { r: 22, hp: 3, spd: .55, c: '#ffd45e', h: 46, s: 88, pts: 50 },
  boss:  { r: 46, hp: 30, spd: .26, c: '#ff4d6d', h: 350, s: 82, pts: 500 },
};

function reset(){
  chainQ = []; winT = 0; revived = false; inv = 0; shieldN = 0; bstreak = 0; bstreakT = 0; lastBN = 1; lastScore = -1; score = 0; combo = 0; comboT = 0; maxCombo = 0; kills = 0; core = 3; power = 0; shake = 0; redFlash = 0; slow = 1; t = 0; spawnT = 1; goldT = 18; waveT = 2.5; bossT = 34; waveNo = 1; freeze = 0; impacts = [];
  enemies = []; parts = []; rings = []; texts = []; sparks = []; pickups = []; moved = false; en = 1; overheat = false; calcTier(); if (wevId() === 'shield') shieldN = 3;
  aim = { x: BX, y: 0 }; PX = BX; PY = TY; ang = 0;
  hud();
}
const bossPct = () => { const b = enemies.find(e => e.type === 'boss'); return b ? Math.max(1, Math.ceil(b.hp / b.max * 100)) : -1; };
const scoreVal = () => mode === 'level' ? (LV.boss ? Math.ceil(bossPct() / 5) : kills) : score;
const scoreTxt = () => mode === 'level' ? (LV.boss ? (bossPct() < 0 ? 'PATRON' : '%' + bossPct()) : kills + '/' + LV.goal) : score;
function hud(){
  $('score').textContent = scoreTxt(); $('best').textContent = state === 'menu' ? best : score;
  [...$('pips').children].forEach((el, i) => el.classList.toggle('off', i >= core));
  const c = $('combo'); c.textContent = 'KOMBO x' + combo; c.classList.toggle('on', combo >= 3);
}
let plays = +localStorage.getItem('prz2-plays') || 0;
function dayKey(d = new Date()){ return d.getFullYear() + '-' + (d.getMonth() + 1) + '-' + d.getDate(); }
const QUESTS = [
  { id: 'combo', text: 'Tek turda 12 kombo yap', goal: 12, name: 'Altın', hue: 46 },
  { id: 'boss', text: '3 patron yen', goal: 3, name: 'Pembe', hue: 330 },
  { id: 'score', text: 'Tek turda 1000 puan yap', goal: 1000, name: 'Yeşil', hue: 140 }];
let Q = {}; try { Q = JSON.parse(localStorage.getItem('prz2-q')) || {}; } catch (e) {}
Q.done = Q.done || {}; Q.boss = Q.boss || 0; Q.bc = Q.bc || 0; Q.bs = Q.bs || 0; if (Q.theme === undefined) Q.theme = null;
const qProg = q => q.id === 'combo' ? Math.max(Q.bc, maxCombo) : q.id === 'boss' ? Q.boss : Math.max(Q.bs, score);
function qSave(){ Q.bc = Math.max(Q.bc, maxCombo); Q.bs = Math.max(Q.bs, score); localStorage.setItem('prz2-q', JSON.stringify(Q)); }
function checkQuests(){
  for (const q of QUESTS) if (!Q.done[q.id] && qProg(q) >= q.goal){
    Q.done[q.id] = 1; Q.theme = q.hue; qSave();
    addText(W / 2, TY - 160 * S, 'Görev Tamam: ' + q.name + ' Işın', '#6ee07a', 32); sfx('level_up', .7);
  }
}
function questText(){ const q = QUESTS.find(q => !Q.done[q.id]); return q ? `Görev: ${q.text} · ${Math.min(qProg(q), q.goal)}/${q.goal}` : 'Tüm görevler tamam. Bir usta!'; }
function updateStreak(){
  let s = {}; try { s = JSON.parse(localStorage.getItem('prz2-streak')) || {}; } catch (e) {}
  const today = dayKey(), y = new Date(); y.setDate(y.getDate() - 1);
  if (s.last !== today){ s = { last: today, n: s.last === dayKey(y) ? (s.n || 0) + 1 : 1 }; localStorage.setItem('prz2-streak', JSON.stringify(s)); }
  return s.n || 0;
}
function streakText(){ let s = {}; try { s = JSON.parse(localStorage.getItem('prz2-streak')) || {}; } catch (e) {} const y = new Date(); y.setDate(y.getDate() - 1); return s.n && (s.last === dayKey() || s.last === dayKey(y)) ? s.n : 0; }
function startLevel(n){ mode = 'level'; curLv = clamp(n, 1, NLV); LV = lvCfg(curLv); start(); }
function startEndless(){ mode = 'endless'; LV = null; start(); }
let scoreTm = 0;
function popScore(){ const b = $('scorebox'), sc = $('score'); b.style.opacity = 1; sc.classList.remove('pop'); void sc.offsetWidth; sc.classList.add('pop'); clearTimeout(scoreTm); scoreTm = setTimeout(() => { if (state === 'play') b.style.opacity = 0; }, 1100); }
let lvlTimer = 0;
function lvlUI(){ document.body.classList.toggle('lvl', mode === 'level'); const lv = $('lvl'); lv.classList.remove('gone'); clearTimeout(lvlTimer); if (mode === 'level'){ lv.textContent = 'Bölüm ' + curLv; lvlTimer = setTimeout(() => lv.classList.add('gone'), 10000); } $('score').style.fontSize = ''; }
function start(){
  if (mode === 'level' && !LV) LV = lvCfg(curLv);
  unlock(); reset(); state = 'play'; dq('plays', 1); stBump('p', 1); updateStreak(); lvlUI(); document.body.classList.add('playing'); $('win').classList.remove('on'); $('map').classList.remove('on'); $('pre').classList.remove('on'); $('rank').classList.remove('on'); $('gift').classList.remove('on');
  if (mode === 'level'){ if (LV.tag){ $('toast').textContent = LV.tag; $('toast').style.opacity = 1; setTimeout(() => { if (!seen || LV) $('toast').style.opacity = 0; }, 2200); }
    revTok = false; ARM.triple = !!(PRE.sel.triple && GIFT.t.triple > 0); ARM.shield = !!(PRE.sel.shield && GIFT.t.shield > 0); armUI(); revTok = !!(PRE.sel.revive && GIFT.t.revive > 0); PRE.sel = {}; giftSave(); }
  $('menu').classList.remove('on'); $('over').classList.remove('on');
  $('hud').style.opacity = 1; $('scorebox').style.opacity = 0; $('snd').classList.add('on');
  if (!+localStorage.getItem('prz2-seen') && !DEMO){ $('toast').textContent = 'Parmağını basılı tut: ışın çıkar. Bırakınca dolar.'; $('toast').style.opacity = 1; }
  startHum(); setMusic();
}

/* ---------- can sistemi (çevrimdışı çalışır) ---------- */
let COINS = +localStorage.getItem('prz2-coins'); if (!(COINS >= 0)) COINS = 0; if (localStorage.getItem('prz2-coins') === null) COINS = 50;
let dispCoins = COINS, coinAnim = 0;
function setCoins(n){ COINS = Math.max(0, Math.round(n)); localStorage.setItem('prz2-coins', COINS); dispCoins = COINS; renderCoins(); }
function earnCoins(n){ COINS = Math.max(0, Math.round(COINS + n)); localStorage.setItem('prz2-coins', COINS); }   // ekranda sonra animasyonla artar
function renderCoins(){ document.querySelectorAll('.cn').forEach(e => e.textContent = Math.round(dispCoins)); }
function animCoins(){
  if (dispCoins === COINS) return; cancelAnimationFrame(coinAnim);
  const from = dispCoins, to = COINS, t0 = performance.now(), D = Math.min(1600, 500 + Math.abs(to - from) * 8);
  document.querySelectorAll('.coinchip').forEach(c => c.classList.add('gain'));
  const step = t => { const k = Math.min(1, (t - t0) / D), e = 1 - Math.pow(1 - k, 3); dispCoins = from + (to - from) * e; renderCoins();
    if (k < 1) coinAnim = requestAnimationFrame(step); else { dispCoins = to; renderCoins(); document.querySelectorAll('.coinchip').forEach(c => c.classList.remove('gain')); } };
  coinAnim = requestAnimationFrame(step);
}
function coinGo(){ setTimeout(animCoins, 450); }
/* günlük reklam hakkı: can ve güçlendirici günde 1 kez reklamla, gerisi para ile */
let ADD = {}; try { ADD = JSON.parse(localStorage.getItem('prz2-adday')) || {}; } catch (e) {}
const adLeft = k => ADD.day !== dayKey() || !ADD[k];
function adUse(k){ if (ADD.day !== dayKey()) ADD = { day: dayKey() }; ADD[k] = 1; localStorage.setItem('prz2-adday', JSON.stringify(ADD)); }
function dblMult(){ let s = {}; try { s = JSON.parse(localStorage.getItem('prz2-streak')) || {}; } catch (e) {} const n = s.n || 1; return n >= 3 ? 5 : n === 2 ? 3 : 2; }
let lastReward = 0, rewardId = '';
function showReward(id, rw){ lastReward = rw; rewardId = id; const el = $(id), d = $(id === 'wcoin' ? 'wdbl' : 'odbl'); el.querySelector('b').textContent = '+' + rw; el.hidden = rw <= 0; d.hidden = rw <= 0; d.disabled = false; d.textContent = 'Reklam İzle · ×' + dblMult(); }
const LIFE_MAX = 5, LIFE_MS = 20 * 60 * 1000;
let LIFE = { n: LIFE_MAX, t: 0 }; try { const q = JSON.parse(localStorage.getItem('prz2-life')); if (q && typeof q.n === 'number') LIFE = q; } catch (e) {}
const lifeSave = () => localStorage.setItem('prz2-life', JSON.stringify(LIFE));
function lifeTick(){
  if (LIFE.n >= LIFE_MAX){ LIFE.n = LIFE_MAX; LIFE.t = 0; return; }
  const now = Date.now(); if (!LIFE.t || LIFE.t > now) LIFE.t = now;
  const k = Math.floor((now - LIFE.t) / LIFE_MS);
  if (k > 0){ LIFE.n = Math.min(LIFE_MAX, LIFE.n + k); LIFE.t = LIFE.n >= LIFE_MAX ? 0 : LIFE.t + k * LIFE_MS; lifeSave(); }
}
function lifeLose(){ lifeTick(); if (LIFE.n >= LIFE_MAX) LIFE.t = Date.now(); LIFE.n = Math.max(0, LIFE.n - 1); lifeSave(); }
function lifeAdd(k){ lifeTick(); LIFE.n = Math.min(LIFE_MAX, LIFE.n + k); if (LIFE.n >= LIFE_MAX) LIFE.t = 0; lifeSave(); }
const fmtT = ms => { const s = Math.max(0, Math.ceil(ms / 1000)); return Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0'); };
function lifeNext(){ return LIFE.n >= LIFE_MAX || !LIFE.t ? 0 : LIFE.t + LIFE_MS - Date.now(); }
function renderHearts(){
  lifeTick(); const nx = lifeNext();
  document.querySelectorAll('.hrt').forEach(h => { h.querySelector('b').textContent = LIFE.n; h.querySelector('small').textContent = LIFE.n >= LIFE_MAX ? 'DOLU' : fmtT(nx); h.classList.toggle('zero', LIFE.n === 0); });
  if ($('nolife').classList.contains('on')) renderNoLife();
}
let NLMODE = 'life';
function openNoLife(mode){ NLMODE = mode || 'life'; renderNoLife(); $('nolife').classList.add('on'); }
function renderNoLife(){
  const ad = $('nl-ad'), all = $('nl-all'), end = $('nl-end'), S = window.PRIZMA_SHOP || { packs: [] };
  if (NLMODE === 'coin'){
    $('nl-h').innerHTML = '<img src="ui-coin.svg" alt="" class="bigcoin">';
    $('nl-t').textContent = 'Para Al'; $('nl-p').textContent = 'Bakiyen: ' + COINS + ' para';
    ad.style.display = ''; ad.textContent = adLeft('coin') ? 'Reklam İzle · +25 Para' : 'Yarın tekrar gel'; ad.classList.toggle('off', !adLeft('coin'));
    const p = payOK() ? S.packs[0] : null; all.style.display = p ? '' : 'none'; if (p) all.textContent = p.coins + ' Para · ' + p.price;
    end.style.display = ''; end.textContent = 'Mağazayı Aç'; return;
  }
  $('nl-h').innerHTML = Array.from({ length: LIFE_MAX }, (_, i) => `<img src="ui-heart.webp" alt="" class="${i < LIFE.n ? '' : 'off'}">`).join('');
  const full = LIFE.n >= LIFE_MAX;
  $('nl-t').textContent = LIFE.n === 0 ? 'Canların Bitti' : 'Canların';
  $('nl-p').textContent = full ? 'Canların dolu!' : 'Yeni can: ' + fmtT(lifeNext());
  ad.classList.remove('off'); ad.style.display = full ? 'none' : ''; ad.textContent = adLeft('life') ? 'Reklam İzle · +1 Can' : 'Can Al · 🪙 40';
  all.style.display = full ? 'none' : ''; all.textContent = 'Tüm Canlar · 🪙 120';
  end.style.display = LIFE.n === 0 ? '' : 'none'; end.textContent = 'Sonsuz Modda Oyna';
}
setInterval(renderHearts, 1000); setTimeout(renderHearts, 50);
document.addEventListener('click', e => {
  if (e.target.closest('.hrt')){ ui(); openNoLife('life'); }
  else if (e.target.closest('.coinchip i')){ e.stopPropagation(); ui(); openNoLife('coin'); }
  else if (e.target.closest('#nl-no')){ ui(); $('nolife').classList.remove('on'); }
  else if (e.target.closest('#nl-end')){ ui(); $('nolife').classList.remove('on'); if (NLMODE === 'coin') openShop(); else startEndless(); }
  else if (e.target.closest('#nl-all')){ ui();
    if (NLMODE === 'coin'){ const p = payOK() ? (window.PRIZMA_SHOP || { packs: [] }).packs[0] : null; if (p) buy(p.id, p.coins); }
    else if (COINS >= 120){ setCoins(COINS - 120); lifeAdd(LIFE_MAX); renderHearts(); renderNoLife(); say('Tüm canlar doldu'); }
    else { say('Yetersiz para'); $('nolife').classList.remove('on'); openShop(); } }
  else if (e.target.closest('#nl-ad')){ ui();
    if (NLMODE === 'coin'){ if (!adLeft('coin')){ say('Yarın tekrar gel'); return; } watchAd(() => { adUse('coin'); setCoins(COINS + 25); renderNoLife(); say('+25 para'); }, () => {}); return; }
    if (adLeft('life')) watchAd(() => { adUse('life'); lifeAdd(1); renderHearts(); renderNoLife(); }, () => {}); else if (COINS >= 40){ setCoins(COINS - 40); lifeAdd(1); renderHearts(); renderNoLife(); } else { say('Yetersiz para'); $('nolife').classList.remove('on'); openShop(); } }
});
let revived = false, reviveT = 0;
function offerRevive(){ $('rv-yes').textContent = revTok && GIFT.t.revive > 0 ? 'Ücretsiz Devam' : '▶  Reklamla Devam Et'; state = 'revive'; reviveT = 4.5; $('revive').classList.add('on'); setMusic(); }
function closeRevive(){ $('revive').classList.remove('on'); }
function reviveGo(){
  closeRevive(); revived = true; core = 2; inv = 2.5; state = 'play'; slow = 1; combo = 0; comboT = 0; overT = 0;
  for (const e of enemies.slice()) if (e.y > BY - 280 * S){ enemies.splice(enemies.indexOf(e), 1); burst(e.x, e.y, TYPES[e.type].c, 14); }
  sfx('revive', .8); buzz(30); startHum(); setMusic(); hud(); lastScore = -1;
  rings.push({ x: BX, y: BY, t: 0, c: '#ff7a9a' }); burst(BX, BY - 20 * S, '#ff7a9a', 30, 1.3);
}
function acceptRevive(){
  if (state !== 'revive') return;
  if (revTok && GIFT.t.revive > 0){ GIFT.t.revive--; revTok = false; giftSave(); reviveGo(); return; }
  reviveT = 99; watchAd(() => { if (state === 'revive') reviveGo(); }, declineRevive);
}
function autoRevive(){          // Devam Hakkı seçiliyse ekran çıkmadan, hemen devam
  GIFT.t.revive = Math.max(0, GIFT.t.revive - 1); revTok = false; giftSave(); state = 'revive'; reviveGo();
  addText(W / 2, TY - 110 * S, 'Devam Hakkı kullanıldı!', '#ff9ab3', 32); shake = Math.max(shake, .5);
}
function declineRevive(){ if (state !== 'revive') return; closeRevive(); showOver(); }
function die(){
  state = 'dying'; overT = 0; slow = .25; if (!sfx('big_kill', .9)){ noise(.8, .3); tone(160, .8, 'sawtooth', .12, 0, 40); } buzz(200); stopHum();
}
function winLevel(){
  state = 'win'; winT = 1.5; stopHum(); const stars = core >= 3 ? 3 : core === 2 ? 2 : 1; LV.stars = stars;
  for (const e of enemies.slice()){ enemies.splice(enemies.indexOf(e), 1); burst(e.x, e.y, TYPES[e.type].c, 14); }
  addText(W / 2, TY - 160 * S, 'Bölüm Tamam!', '#ffd45e', 40); shake = Math.max(shake, .4); buzz([40, 50, 80]);
  if (!sfx('level_up', .9)) [523, 659, 784, 1047].forEach((f, i) => tone(f, .35, 'sine', .08, i * .09));
  stBump('w', 1); dq('wins', 1); dq('stars', stars); if (stars === 3) dq('tri', 1); wkRecord(score); wevWin(); if (DCACT) dcWin(); else { LP.s[curLv] = Math.max(LP.s[curLv] || 0, stars); if (curLv >= LP.u) LP.u = Math.min(NLV, curLv + 1); lpSave(); } setMusic(); cloudPush();
}
function showWin(){
  { const st = LV.stars || 1; for (let i = 0; i < st; i++) setTimeout(() => { sfx('gem', .7, 1 + i * .25); buzz(i === st - 1 ? [30, 40, 50] : 18); }, 450 + i * 330); }
  { const rw = (Math.floor(kills * .5) + 10 * (LV.stars || 1)) * (wevId() === 'coin' ? 2 : 1); earnCoins(rw); showReward('wcoin', rw); }
  state = 'won'; wonAt = performance.now(); plays++; localStorage.setItem('prz2-plays', plays); qSave(); checkQuests();
  $('w-t').innerHTML = 'Bölüm<span class="lvn' + (curLv > 9999 ? ' l5' : '') + '">' + curLv + '</span>'; $('wk').textContent = kills; $('wc').textContent = maxCombo;
  $('next').textContent = curLv >= NLV ? 'Harita' : 'Sonraki Bölüm';
  const st = $('w-stars'); [...st.children].forEach(i => i.classList.remove('on')); $('win').classList.add('on');
  setTimeout(() => [...st.children].forEach((i, k) => i.classList.toggle('on', k < LV.stars)), 350);
  $('hud').style.opacity = 0; $('scorebox').style.opacity = 0; document.body.classList.remove('playing');
}
function showOver(){
  state = 'over'; document.body.classList.remove('playing');
  if (mode === 'level'){
    lifeLose(); renderHearts(); wkRecord(score); cloudPush();
    plays++; localStorage.setItem('prz2-plays', plays); $('over').classList.add('on', 'lv'); $('over').querySelector('h2').innerHTML = 'Bölüm<span class="lvn' + (curLv > 9999 ? ' l5' : '') + '">' + curLv + '</span>'; $('o-d').style.display = '';
    { const bs = enemies.find(e => e.type === 'boss'), pc = LV.boss ? (bs ? 1 - bs.hp / bs.max : 0) : Math.min(1, kills / LV.goal), pct = Math.round(pc * 100);
      $('op-l').textContent = LV.boss ? 'Patron Canı' : 'Kristal Hedefi'; $('op-v').textContent = LV.boss ? '%' + pct : kills + ' / ' + LV.goal;
      $('op-f').style.width = '0'; setTimeout(() => { $('op-f').style.width = Math.max(4, pct) + '%'; }, 60);
      $('op-s').textContent = pct >= 75 ? 'Çok yaklaştın, bir deneme daha!' : pct >= 40 ? 'İyi gidiyorsun, tekrar dene.' : 'Işını hedefe odakla, kombo yap.'; }
    { const bs = enemies.find(e => e.type === 'boss'); $('fscore').textContent = LV.boss ? (bs ? Math.round((1 - bs.hp / bs.max) * 100) : 0) + '%' : kills + '/' + LV.goal; } $('fk').textContent = kills; $('fc').textContent = maxCombo; $('rec').classList.remove('on'); { const rw = Math.floor(kills * .25); earnCoins(rw); showReward('ocoin', rw); } $('qline').textContent = 'Kalan can: ' + LIFE.n + '/' + LIFE_MAX;
    $('again').textContent = LIFE.n > 0 ? 'Tekrar Dene' : 'Can Al'; $('hud').style.opacity = 0; $('scorebox').style.opacity = 0; return;
  }
  { const rw = Math.min(100, Math.floor(score / 120)); earnCoins(rw); showReward('ocoin', rw); }
  $('over').classList.remove('lv'); $('over').querySelector('h2').textContent = 'Skor'; $('o-d').style.display = 'none'; $('again').textContent = 'Tekrar';
  qSave(); checkQuests(); $('qline').textContent = questText();
  const prev = best, rec = score > best && score > 0; if (score > best){ best = score; localStorage.setItem('prz2-best', best); } wkRecord(score); cloudPush();
  $('fscore').textContent = score; $('fk').textContent = kills; $('fc').textContent = maxCombo; $('best').textContent = best;
  const rc = $('rec'); rc.classList.toggle('near', !rec); rc.textContent = rec ? 'YENİ REKOR' : prev > 0 && score > 0 ? `REKORA ${prev - score} PUAN KALDI` : '';
  rc.classList.toggle('on', rec || !!rc.textContent); plays++; localStorage.setItem('prz2-plays', plays);
  $('over').classList.add('on'); $('hud').style.opacity = 0; $('scorebox').style.opacity = 0;
}

/* ---------- ışın ---------- */
function trace(a){
  let dx = Math.sin(a), dy = -Math.cos(a); const ML = 86 * S; let x = PX + dx * ML, y = PY + dy * ML; const pts = [[x, y]];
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
const spdOf = e => e.type === 'boss' ? TYPES.boss.spd : clamp(Math.pow(26 / (TYPES[e.type].r * (e.sz === 2 ? .78 : 1)), .95), .6, 1.5) * (e.type === 'gold' ? .8 : 1);   // küçük hızlı, büyük yavaş
function spawn(type, x, sz){
  const T = TYPES[type], r = T.r * S * 1.28 * (sz === 2 ? .78 : 1);
  const hp = type === 'boss' ? (mode === 'level' ? Math.round(LV.bossHp) : 22 + waveNo * 9) : sz === 2 ? 2 : T.hp;
  const e = { type, sz, x: x ?? rnd(LW + r + 6, RW - r - 6), y: -r - 10, r, hp, max: hp, ph: Math.random() * 6.28, hit: 0, vx: 0 };
  enemies.push(e); return e;
}
// tek düz sıra yerine kademeli diziliş: zikzak, çapraz, V veya yay (her seferinde rastgele)
function spawnWave(n){
  const gap = (RW - LW - 40 * S) / (n - 1), mid = (n - 1) / 2, p = Math.floor(Math.random() * 4), flip = Math.random() < .5;
  for (let i = 0; i < n; i++){
    const e = spawn('drone', LW + 20 * S + i * gap + rnd(-7, 7) * S);
    const off = p === 0 ? (i % 2) * 58 : p === 1 ? (flip ? i : n - 1 - i) * 40 : p === 2 ? Math.abs(i - mid) * 46 : (1 - Math.pow((i - mid) / Math.max(1, mid), 2)) * 90;
    e.y -= off * S + rnd(0, 10) * S;
  }
}
function levelDirector(dt){
  spawnT -= dt; goldT -= dt; waveT -= dt;
  if (state !== 'play') return;
  const pot = e => e.type === 'split' ? 7 : e.type === 'brute' && e.sz === 2 ? 3 : 1, alive = enemies.filter(e => e.type !== 'boss').reduce((n, e) => n + pot(e), 0);
  if (LV.boss){
    if (!enemies.some(e => e.type === 'boss') && !LV.bossDone && (kills >= 6 || t > 28)){ LV.bossDone = true; spawn('boss', W / 2); addText(W / 2, TY - 130 * S, 'Patron geliyor!', '#ff6b8a', 38); sfx('boss', .8); buzz([60, 40, 90]); shake = Math.max(shake, .5); }
    if (spawnT <= 0){ spawnT = 1.5 + Math.random(); if (alive < 6) spawn(Math.random() < .25 ? 'brute' : 'drone'); }
    return;
  }
  const need = LV.goal - kills;
  if (waveT <= 0 && LV.rows && need > LV.rowN + 2 && t > 2){ waveT = LV.rowGap; spawnWave(LV.rowN); }
  if (spawnT <= 0){
    spawnT = LV.gap;
    if (alive < need){ const r = Math.random(); spawn(r < LV.split && need - alive >= 7 ? 'split' : r < LV.split + LV.brute ? 'brute' : 'drone'); }
  }
  if (LV.gold && goldT <= 0){ goldT = 22 + Math.random() * 8; if (need > 8) { spawn('gold'); sfx('gem', .5); } }
}
function director(dt){
  if (mode === 'level' && state !== 'menu') return levelDirector(dt);
  spawnT -= dt; goldT -= dt; waveT -= dt;
  if (state === 'play'){
    const w = 1 + Math.floor(t / 26);
    if (w !== waveNo){ waveNo = w; addText(W / 2, TY - 130 * S, 'Dalga ' + waveNo, '#ffffff', 38); sfx('ui', .6, .8); }
    bossT -= dt;
    if (bossT <= 0){ bossT = 40; spawn('boss', W / 2); addText(W / 2, TY - 130 * S, 'Patron geliyor!', '#ff6b8a', 38); sfx('boss', .8); buzz([60, 40, 90]); shake = Math.max(shake, .5); }
  }
  if (waveT <= 0){          // yan yana dizilmiş kristal sırası: sekmeli ışının asıl işi
    waveT = Math.max(4, 6.5 - t * .03);
    spawnWave(Math.min(7, 4 + Math.floor(t / 45)));
  }
  if (spawnT <= 0){
    spawnT = Math.max(.45, 1.0 - t * .01);
    const r = Math.random();
    const type = t > 28 && r < .16 ? 'split' : t > 14 && r < .3 ? 'brute' : 'drone';
    spawn(type);
    if (t > 22 && Math.random() < .3) spawn('drone');
    if (t > 45 && Math.random() < .25) spawn('drone');
  }
  if (goldT <= 0){ goldT = 30 + Math.random() * 10; spawn('gold'); sfx('gem', .5); }
}
function addText(x, y, s, c = '#fff', size = 22){ s = tr(s); const big = size >= 28 && !/^[+\-]?\d/.test(s);
  if (big){ if (texts.some(q => q.big && q.life > q.max - .7)) return; for (const q of texts) if (q.big) q.life = Math.min(q.life, .25); } texts.push({ x, y: Math.max(y, 220 * S), s, c, size, big, max: big ? 1.4 : .8, life: big ? 1.4 : .8 }); }
function burst(x, y, c, n = 14, sp = 1){
  if (parts.length > 380) parts.splice(0, 120);
  for (let i = 0; i < n; i++){ const a = Math.random() * 6.283, v = rnd(.3, 1) * 260 * S * sp;
    parts.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: rnd(.4, .9), c, s: rnd(1.8, 4.2) * S, sq: Math.random() < .6, r: rnd(0, 6), vr: rnd(-12, 12) }); }
  rings.push({ x, y, t: 0, c });
}

const PKT = { heart: ['#ff4d6d', 'Can +1'], bolt: ['#4de0ff', 'Enerji'], tri: ['#ffd45e', 'Üçlü!'] };
function dropPickup(x, y){
  if (state !== 'play') return; const r = Math.random(), ph = core < 3 ? .03 : 0, pb = en < .6 ? .07 : .03, pt = .02;
  const ty = r < ph ? 'heart' : r < ph + pb ? 'bolt' : r < ph + pb + pt ? 'tri' : null; if (ty) pickups.push({ x, y, ty, ph: Math.random() * 6, life: 0 });
}
function updatePickups(dt){          // düşen güçlendirici: hızla iner, yere değince otomatik aktif olur
  for (const p of pickups.slice()){
    p.life += dt; p.vy = Math.min(900 * S, (p.vy || 160 * S) + 1500 * S * dt); p.y += p.vy * dt; p.x += Math.sin(t * 2 + p.ph) * 6 * S * dt;
    if (p.y >= BY - 24 * S){
      pickups.splice(pickups.indexOf(p), 1); p.y = BY - 24 * S; burst(p.x, p.y, PKT[p.ty][0], 16, 1.1); rings.push({ x: p.x, y: p.y, t: 0, c: PKT[p.ty][0] }); sfx('revive', .5, 1.3); buzz([15, 30, 25]); addText(p.x, p.y - 30 * S, PKT[p.ty][1], PKT[p.ty][0], 26);
      dq('pickups', 1); if (p.ty === 'heart'){ core = Math.min(3, core + 1); hud(); } else if (p.ty === 'bolt'){ en = Math.min(1, en + .6); overheat = false; } else power = 9;
    }
  }
}
const PKG = { heart: ['#ff7a8e', '#e11d48', '#7a0a26'], bolt: ['#9af0ff', '#1ab6ee', '#0a5a9a'], tri: ['#ffe58a', '#ffb300', '#a86200'] };
const PKI = new Image(); let pkiOK = false; PKI.onload = () => { pkiOK = true; }; PKI.src = 'pick.webp'; const PKX = { bolt: 0, heart: 1, tri: 2 };
function drawPickups(){
  for (const p of pickups){ const [c] = PKT[p.ty], [c1, c2, c3] = PKG[p.ty], r = 14 * S * (1 + Math.sin(t * 5 + p.ph) * .05), fade = 1;
    ctx.save(); ctx.translate(p.x, p.y); ctx.globalAlpha = Math.min(1, fade + .3);
    ctx.globalCompositeOperation = 'lighter'; const g = ctx.createRadialGradient(0, 0, r * .5, 0, 0, r * 2.6); g.addColorStop(0, c + "33"); g.addColorStop(1, c + "00"); ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, r * 2.1, 0, TAU); ctx.fill(); ctx.globalCompositeOperation = 'source-over';
    if (pkiOK){ ctx.shadowColor = 'rgba(0,0,40,.5)'; ctx.shadowBlur = 8 * S; ctx.shadowOffsetY = 3 * S; const d = r * 3.1; ctx.drawImage(PKI, PKX[p.ty] * 192, 0, 192, 192, -d / 2, -d / 2, d, d); ctx.restore(); continue; }
    ctx.shadowColor = 'rgba(0,0,40,.5)'; ctx.shadowBlur = 8 * S; ctx.shadowOffsetY = 3 * S;
    ctx.beginPath(); ctx.arc(0, 0, r, 0, TAU); ctx.fillStyle = goldGrad(-r, -r, r, r); ctx.fill(); ctx.shadowBlur = 0; ctx.shadowOffsetY = 0; ctx.lineWidth = 1.5 * S; ctx.strokeStyle = '#5a3606'; ctx.stroke();
    const ig = ctx.createRadialGradient(-r * .25, -r * .35, r * .1, 0, 0, r * .8); ig.addColorStop(0, c1); ig.addColorStop(.55, c2); ig.addColorStop(1, c3); ctx.beginPath(); ctx.arc(0, 0, r * .76, 0, TAU); ctx.fillStyle = ig; ctx.fill();
    ctx.fillStyle = 'rgba(255,255,255,.4)'; ctx.beginPath(); ctx.ellipse(0, -r * .38, r * .5, r * .24, 0, 0, TAU); ctx.fill();
    ctx.fillStyle = '#fff'; ctx.strokeStyle = '#fff'; ctx.lineJoin = 'round'; ctx.lineCap = 'round'; ctx.shadowColor = 'rgba(0,0,0,.45)'; ctx.shadowBlur = 3 * S; const k = S * 1.45;
    if (p.ty === 'bolt'){ ctx.beginPath(); ctx.moveTo(2 * k, -9 * k); ctx.lineTo(-5 * k, 2 * k); ctx.lineTo(0, 2 * k); ctx.lineTo(-2 * k, 9 * k); ctx.lineTo(6 * k, -3 * k); ctx.lineTo(1 * k, -3 * k); ctx.closePath(); ctx.fill(); }
    else if (p.ty === 'heart'){ ctx.beginPath(); ctx.moveTo(0, 8 * k); ctx.bezierCurveTo(-11 * k, 0, -8 * k, -8 * k, 0, -3 * k); ctx.bezierCurveTo(8 * k, -8 * k, 11 * k, 0, 0, 8 * k); ctx.fill(); }
    else { ctx.lineWidth = 2.6 * k; ctx.beginPath(); ctx.moveTo(0, 8 * k); ctx.lineTo(0, -8 * k); ctx.moveTo(0, 6 * k); ctx.lineTo(-7 * k, -6 * k); ctx.moveTo(0, 6 * k); ctx.lineTo(7 * k, -6 * k); ctx.stroke(); }
    ctx.restore(); }
}

function kill(e){
  const T = TYPES[e.type]; shatterFx(e); if (e.type === 'gold') fxAdd(e.x - e.r * .6, e.y - e.r * .4, 3, e.r * 2.6, .7, true); kills++; dq('kills', 1); stBump('k', 1); if (e.type !== 'boss') dropPickup(e.x, e.y);
  bstreak++; bstreakT = 0; combo = comboT > 0 ? combo + 1 : 1; comboT = 1.5; maxCombo = Math.max(maxCombo, combo); if (state === 'play'){ checkQuests(); dq('combo', maxCombo); stBump('c', maxCombo, 1); if (mode === 'endless') dq('score', score); }
  const pts = T.pts * (1 + Math.min(9, Math.floor(combo / 3))); score += pts;
  burst(e.x, e.y, T.c, 16 + e.max * 3); if (state !== 'menu') addText(e.x, e.y - e.r, '+' + pts, T.c, 18 + Math.min(10, combo));
  if (state !== 'menu'){ const nw = performance.now(); if (nw - lastKillSnd > 38){ lastKillSnd = nw; if (!sfx('kill', .5, killRate(combo))) tone(420 + Math.min(combo, 20) * 38, .12, 'triangle', .09); } buzz(6); }
  if (state === 'play') freeze = Math.max(freeze, e.max >= 4 ? .06 : .03);
  if (e.max >= 4 && state === 'play') shake = Math.max(shake, .35);
  const CW = { 5: 'Kombo 5', 10: 'Kombo 10', 20: 'Kombo 20', 35: 'Efsane Kombo!' }; if (state === 'play' && CW[combo]){ addText(W / 2, TY - 130 * S, CW[combo], '#ffd45e', 32); shake = Math.max(shake, .3); }
  if (e.type === 'boss'){
    if (state === 'play'){ Q.boss++; qSave(); checkQuests(); dq('boss', 1); stBump('b', 1); achCheck(); }
    freeze = .22; shake = 1; burst(e.x, e.y, '#ffd45e', 50, 1.5); burst(e.x, e.y, '#ffffff', 30, 1.1);
    if (core < 3){ core++; sfx('revive', .8); addText(W / 2, TY - 90 * S, 'Kalkan +1', '#6cefff', 30); } else addText(W / 2, TY - 90 * S, 'Patron Yenildi!', '#ffd45e', 32);
    sfx('big_kill', .8); buzz(60);
  }
  if (e.type === 'split' || (e.type === 'brute' && e.sz === 2)){
    const kid = e.type === 'split' ? ['brute', 2] : ['drone', 1], a = spawn(kid[0], clamp(e.x - 24 * S, LW + 20 * S, RW - 20 * S), kid[1]), b = spawn(kid[0], clamp(e.x + 24 * S, LW + 20 * S, RW - 20 * S), kid[1]);
    a.y = b.y = e.y; a.vx = -90 * S; b.vx = 90 * S; a.vy = b.vy = 0; burst(e.x, e.y, '#ffffff', 10, .8);
  }
  if (e.type === 'gold'){
    power = 9; addText(W / 2, TY - 90 * S, 'Üçlü Işın!', '#ffd45e', 34);
    if (!sfx('level_up', .8)) [523, 659, 784, 1047].forEach((f, i) => tone(f, .35, 'sine', .08, i * .07)); burst(e.x, e.y, '#ffd45e', 30, 1.4);
  }
  if (state === 'play' && e.type !== 'boss' && (e.cd || 0) < 2){      // zincirleme patlama (en fazla 2 halka): yakındaki kristaller hasar alır
    const R = 78 * S; rings.push({ x: e.x, y: e.y, t: 0, c: T.c });          // sabit yarıçap; en fazla 2 komşu, kısa gecikmeyle (dalga gibi) patlar
    enemies.filter(o => o !== e && o.hp > 0 && !o.chained && Math.hypot(o.x - e.x, o.y - e.y) < R).sort((a, b) => Math.hypot(a.x - e.x, a.y - e.y) - Math.hypot(b.x - e.x, b.y - e.y)).slice(0, 2).forEach((o, i) => { o.chained = true; chainQ.push({ o, t: .14 + i * .08, cd: (e.cd || 0) + 1 }); });
  }
  hud();
  if (state === 'play' && mode === 'level' && (LV.boss ? e.type === 'boss' : kills >= LV.goal)) winLevel();
}

function step(dt){
  t += dt;
  if (comboT > 0){ comboT -= dt; if (comboT <= 0 && combo){ if (combo >= 8 && state === 'play'){ addText(W / 2, TY - 100 * S, 'Kombo ' + combo + ' bitti', '#9fb4ff', 30); tone(320, .28, 'triangle', .08, 0, 110); } combo = 0; hud(); } }
  if (state === 'play'){ bstreakT += dt; if (bstreakT > 4 && bstreak > 0) bstreak = Math.max(0, bstreak - dt); const bn = beamN(); if (bn !== lastBN){ if (bn > lastBN && power <= 0) addText(W / 2, TY - 165 * S, bn + (bn === 2 ? "'li ışın!" : "'lü ışın!"), '#6cefff', 30); lastBN = bn; } }
  if (chainQ.length){ for (const c of chainQ) c.t -= dt; for (const c of chainQ.filter(c => c.t <= 0)){ const o = c.o; o.chained = false; if (o.hp > 0 && enemies.includes(o)){ o.cd = Math.max(o.cd || 0, c.cd); o.hp -= o.type === 'boss' ? .5 : 1; o.hit = 1; rings.push({ x: o.x, y: o.y, t: 0, c: '#ffffff' }); } } chainQ = chainQ.filter(c => c.t > 0); }
  inv = Math.max(0, inv - dt); power = Math.max(0, power - dt); shake = Math.max(0, shake - dt * 2.5); redFlash = Math.max(0, redFlash - dt * 1.6); shieldFlash = Math.max(0, shieldFlash - dt * 3);

  impacts = [];
  if ((DEMO && state === 'play') || state === 'menu'){            // reklam kaydı / menü arka planı için otomatik nişan
    let tgt = null, by = -1;
    for (const e of enemies) if (e.y > by && e.y > 60 * S){ by = e.y; tgt = e; }
    const wide = DEMO && Math.sin(t * .55) > .35; aim = wide ? { x: BX + Math.sin(t * 1.3) * W * .9, y: TY - 260 * S } : tgt ? { x: tgt.x + Math.sin(t * 3) * 40 * S, y: tgt.y } : { x: BX + Math.sin(t) * 120 * S, y: 0 };
    moved = true;
  }
  let ta = clamp(Math.atan2(aim.x - PX, Math.max(PY - aim.y, 60 * S)), -1.3, 1.3);
  if (state === 'play' && down){            // nişan yardımı: ışına yakın kristale yumuşakça kilitlenir
    let bd = 52 * S, ba = null;
    for (const e of enemies){ const dy = PY - e.y; if (dy < 80 * S || e.y < 30 * S) continue; const ae = Math.atan2(e.x - PX, dy), dist = Math.abs(ae - ta) * dy; if (dist < bd + e.r * .5){ bd = dist; ba = ae; } }
    if (ba !== null) ta += (ba - ta) * .55;
  }
  ang += (ta - ang) * Math.min(1, dt * 28);
  beams = beamOffs().map(o => trace(ang + o));
  if (state === 'play'){
    const want = (down || DEMO) && !overheat;
    if (want && en > 0){ en = Math.max(0, en - dt * .085); firing = true; } else { firing = false; en = Math.min(1, en + dt * (overheat ? .5 : .7)); }
    if (en <= 0){ overheat = true; firing = false; } if (overheat && en >= .22) overheat = false;
  } else { firing = true; en = Math.min(1, en + dt); overheat = false; }
  fireK += ((firing ? 1 : 0) - fireK) * Math.min(1, dt * 18);

  if (state === 'play' || state === 'menu') director(dt);

  const base = mode === 'level' && state !== 'menu' ? (LV.spd * (.7 + .3 * Math.min(1, t / 12))) * S : (50 + Math.min(t, 90) * .85) * S;
  let hitAny = 0;
  const beamHit = new Map();           // her ışın yalnızca yoluna ilk çıkan kristale vurur ve orada biter
  if (firing) for (const b of beams){
    let best = null;
    for (const e of enemies){ if (e.hp <= 0) continue;
      for (let i = 0; i < b.length - 1; i++){
        const [d, cx, cy] = segDist(e.x, e.y, b[i][0], b[i][1], b[i + 1][0], b[i + 1][1]);
        if (d < e.r + 5 * S){ const k = i * 1e5 + Math.hypot(cx - b[i][0], cy - b[i][1]); if (!best || k < best.k) best = { e, k, i, cx, cy }; break; }
      }
    }
    if (best){ beamHit.set(best.e, (beamHit.get(best.e) || 0) + 1); impacts.push([best.cx, best.cy]); b.length = best.i + 1; b.push([best.cx, best.cy]); if (Math.random() < dt * 30) sparks.push({ x: best.cx + rnd(-4, 4), y: best.cy, vx: rnd(-80, 80) * S, vy: rnd(-120, 20) * S, life: .3 }); }
  }
  for (const e of enemies){
    const T = TYPES[e.type];
    e.y += base * spdOf(e) * dt; e.x += (Math.sin(t * 1.6 + e.ph) * 16 * S + e.vx) * dt; e.vx *= .96;
    e.x = clamp(e.x, LW + e.r, RW - e.r); e.hit = Math.max(0, e.hit - dt * 6);
    const dmg = beamHit.get(e) || 0;
    if (dmg && e.hit < .1 && performance.now() - lastHitSnd > 110){ lastHitSnd = performance.now(); sfx('hit', .22, .9 + Math.random() * .3); }
    if (dmg){ e.hp -= dmg * (e.type === 'boss' ? 2 : 2.4) * dt; e.hit = 1; hitAny++; if ((e.fxT = (e.fxT || 0) - dt) <= 0){ e.fxT = .12; fxAdd(e.x, e.y + e.r * .1, 1, e.r * 1.7, .18, true); } }
  }
  for (const e of enemies.slice()) if (e.hp <= 0){ enemies.splice(enemies.indexOf(e), 1); kill(e); }
  updatePickups(dt);
  if (state === 'menu') for (const e of enemies.slice()) if (e.y + e.r >= BY - 26 * S){ enemies.splice(enemies.indexOf(e), 1); burst(e.x, BY - 20 * S, '#ff4060', 10); }
  if (state === 'play') for (const e of enemies.slice()) if (e.y + e.r >= BY - 26 * S){
    enemies.splice(enemies.indexOf(e), 1);
    if (e.type === 'gold'){ addText(e.x, BY - 60 * S, 'Kaçtı', '#ffd45e', 30); continue; }
    if (inv > 0){ burst(e.x, BY - 20 * S, '#ff4060', 10); continue; }
    if (shieldN > 0){ shieldN--; inv = .5; shieldFlash = 1; burst(e.x, BY - 60 * S, '#bff6ff', 26, 1.2); if (!shieldN) burst(BX, BY - 6 * S, '#6cefff', 40, 1.5); rings.push({ x: BX, y: BY, t: 0, c: '#6cefff' }); sfx('hit', .8); buzz(40); addText(BX, TY - 90 * S, shieldN > 0 ? 'Engellendi!' : 'Kalkan bitti', '#9ff3ff', 28); continue; }
    bstreak = Math.floor(bstreak / 2); inv = .9; core = Math.max(0, core - (e.type === 'boss' ? 2 : 1)); shake = 1; redFlash = 1; combo = Math.floor(combo / 2); comboT = Math.min(comboT, .6);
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
  for (const x of texts){ x.y -= (x.big ? 14 : 44) * S * dt; x.life -= dt; }
  texts = texts.filter(x => x.life > 0);

  if (state === 'play' && scoreVal() !== lastScore){ lastScore = scoreVal(); $('score').textContent = scoreTxt(); popScore(); }
  if (state === 'win'){ winT -= dt; if (winT <= 0) showWin(); }
  if (state === 'dying'){ overT += dt; if (overT > .22){ slow = 1; if (!revived && revTok && GIFT.t.revive > 0 && mode === 'level'){ autoRevive(); } else if (!revived && (mode === 'level' ? kills >= 3 : score >= 60)){ offerRevive(); } else showOver(); } }
  if (moved && state === 'play' && !seen){ seen = 1; localStorage.setItem('prz2-seen', 1); $('toast').style.opacity = 0; }
}

/* ---------- çizim ---------- */
const TAU = Math.PI * 2;
let shooters = [];
function rr(x, y, w, h, r){ ctx.beginPath(); ctx.roundRect ? ctx.roundRect(x, y, w, h, r) : ctx.rect(x, y, w, h); }
function poly(cx, cy, r, n, rot){ ctx.beginPath(); for (let k = 0; k < n; k++){ const a = rot + k * TAU / n; ctx[k ? 'lineTo' : 'moveTo'](cx + Math.cos(a) * r, cy + Math.sin(a) * r); } ctx.closePath(); }

const BGC = new Image(); let bgcOK = false; BGC.onload = () => { bgcOK = true; }; BGC.src = 'bgcrystals.webp';
const BGI = [[.14, .12, 96, 0, .018], [.86, .3, 128, 1, .013], [.1, .58, 120, 2, .015], [.9, .78, 88, 0, .02], [.2, .92, 110, 1, .012], [.78, .02, 80, 2, .017]].map((a, i) => ({ x: a[0], y: a[1], s: a[2], k: a[3], v: a[4], r: i * 1.7 }));
function drawBgCrystals(dt){
  if (!bgcOK) return; ctx.save(); ctx.globalAlpha = .24;
  for (const c of BGI){ c.y += c.v * dt; if (c.y > 1.18) c.y = -.18; const sz = c.s * S, x = c.x * W, y = c.y * H;
    ctx.save(); ctx.translate(x, y); ctx.rotate(Math.sin(t * .3 + c.r) * .12 + (c.k - 1) * .15); ctx.drawImage(BGC, c.k * 256, 0, 256, 256, -sz / 2, -sz / 2, sz, sz); ctx.restore(); }
  ctx.restore();
  const dk = ctx.createLinearGradient(0, 0, 0, H); dk.addColorStop(0, 'rgba(10,12,60,.35)'); dk.addColorStop(1, 'rgba(10,12,60,.1)'); ctx.fillStyle = dk; ctx.fillRect(0, 0, W, H);
}
const BGW = [0, 1, 2, 3, 4, 5, 6, 7].map(i => { const im = new Image(); im.src = 'bg-w' + i + '.webp'; return im; });
// arka plan: aşağı süzülen taş ve kristal parçaları (3 derinlik katmanı)
const DEB = Array.from({ length: 26 }, (_, i) => { const z = i % 3, shape = []; const n = 5 + (i * 7) % 3; for (let k = 0; k < n; k++){ const a = k / n * TAU + ((i * 13 + k * 31) % 10) / 10 * .5, rr = .55 + ((i * 17 + k * 29) % 10) / 10 * .45; shape.push([Math.cos(a) * rr, Math.sin(a) * rr * (.7 + (i % 4) * .1)]); }
  return { x: Math.random(), y: Math.random(), z, sz: [7, 12, 20][z] * (.7 + Math.random() * .7), vy: [14, 26, 46][z] * (.8 + Math.random() * .5), sw: Math.random() * 6, rot: Math.random() * TAU, vr: (Math.random() - .5) * [.6, 1, 1.6][z], cry: i % 3 === 0, shape }; });
const DBI = new Image(); let dbOK = false; DBI.onload = () => { dbOK = true; }; DBI.src = 'debris.webp';
function drawDebris(dt = .016){
  const hue = [262, 200, 150, 320, 40, 8, 270, 185][(mode === 'level' && LV ? LV.ch : 0) % 8], cnt = lowQ ? 12 : DEB.length;
  for (let i = 0; i < cnt; i++){ const d = DEB[i]; d.y += d.vy * dt / H * S * 1.1; d.rot += d.vr * dt; if (d.y > 1.06){ d.y = -.06; d.x = Math.random(); }
    const x = d.x * W + Math.sin(t * .7 + d.sw) * 10 * S * (d.z + 1) / 3, y = d.y * H, sz = d.sz * S; if (x < -30 || x > W + 30) continue;
    ctx.save(); ctx.translate(x, y); ctx.rotate(d.rot); ctx.globalAlpha = [.5, .75, 1][d.z];
    if (dbOK){ const ci = d.cry ? 6 + (DEB.indexOf(d) * 5) % 6 : DEB.indexOf(d) % 6, ds = sz * 2.7; ctx.drawImage(DBI, ci * 128, 0, 128, 128, -ds / 2, -ds / 2, ds, ds); ctx.restore(); continue; }
    ctx.beginPath(); d.shape.forEach(([px, py], k) => k ? ctx.lineTo(px * sz, py * sz) : ctx.moveTo(px * sz, py * sz)); ctx.closePath();
    const g = ctx.createLinearGradient(-sz, -sz, sz, sz);
    if (d.cry){ g.addColorStop(0, `hsl(${hue},80%,75%)`); g.addColorStop(1, `hsl(${hue},75%,38%)`); ctx.shadowColor = `hsla(${hue},100%,70%,.7)`; ctx.shadowBlur = 8 * S; } else { g.addColorStop(0, `hsl(${hue},22%,56%)`); g.addColorStop(1, `hsl(${hue},28%,22%)`); }
    ctx.fillStyle = g; ctx.fill(); ctx.shadowBlur = 0; ctx.lineWidth = 1; ctx.strokeStyle = d.cry ? 'rgba(255,255,255,.5)' : 'rgba(255,255,255,.28)'; ctx.stroke(); ctx.restore(); }
  ctx.globalAlpha = 1;
}
function drawBg(){
  const g = ctx.createLinearGradient(0, 0, 0, H); const pal = worldPal(mode === 'level' && LV ? LV.ch : 0); g.addColorStop(0, pal[0]); g.addColorStop(.55, pal[1]); g.addColorStop(1, pal[2]); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  const BGS = BGW[(mode === 'level' && LV ? LV.ch : 0) % 8];
  if (BGS.complete && BGS.naturalWidth){
    const sc = Math.max(W / BGS.width, H / BGS.height), w = BGS.width * sc, h = BGS.height * sc;
    ctx.drawImage(BGS, (W - w) / 2, (H - h) / 2, w, h);
    // orta alanı hafif koyult: ışın okunaklı kalsın
    const vg = ctx.createRadialGradient(W / 2, H * .45, W * .1, W / 2, H * .45, W * .85); vg.addColorStop(0, 'rgba(4,6,40,.25)'); vg.addColorStop(1, 'rgba(14,20,90,0)'); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H);
  }
  // canlı ışık huzmeleri
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  for (let i = 0; i < 3; i++){ const x0 = W * (.2 + i * .3) + Math.sin(t * .25 + i * 2) * W * .06, w0 = W * (.07 + .03 * Math.sin(t * .4 + i)), g = ctx.createLinearGradient(0, 0, 0, H * .85); g.addColorStop(0, `rgba(${i === 1 ? '120,200,255' : '170,130,255'},${.06 + .03 * Math.sin(t * .8 + i)})`); g.addColorStop(1, 'rgba(120,160,255,0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(x0 - w0 * .3, 0); ctx.lineTo(x0 + w0 * .3, 0); ctx.lineTo(x0 + w0 * 1.6 + W * .1, H * .85); ctx.lineTo(x0 - w0 * 1.6 + W * .1, H * .85); ctx.closePath(); ctx.fill(); }
  ctx.restore();
  // yıldızlar (parıldayan) + kayan yıldız
  for (const s of stars){ s.y += (.012 + s.z * .03) * .016; if (s.y > 1) s.y = 0;
    ctx.globalAlpha = (.15 + s.z * .45) * (.7 + .3 * Math.sin(t * (1 + s.z * 3) + s.x * 20)); ctx.fillStyle = s.z > .8 ? '#bfe6ff' : '#fff';
    ctx.beginPath(); ctx.arc(s.x * W, s.y * H, .6 + s.z * 1.5, 0, 7); ctx.fill(); }
  ctx.globalAlpha = 1;
  if (Math.random() < .0012) shooters.push({ x: Math.random() * W, y: -10, vx: -rnd(200, 360) * S, vy: rnd(300, 520) * S, life: .8 });
  ctx.lineCap = 'round';
  for (const m of shooters){ m.x += m.vx * .016; m.y += m.vy * .016; m.life -= .016; ctx.strokeStyle = `rgba(190,230,255,${clamp(m.life, 0, 1) * .6})`; ctx.lineWidth = 1.6; ctx.beginPath(); ctx.moveTo(m.x, m.y); ctx.lineTo(m.x - m.vx * .07, m.y - m.vy * .07); ctx.stroke(); }
  shooters = shooters.filter(m => m.life > 0);
}

function polyLen(b){ let L = 0; for (let i = 0; i < b.length - 1; i++) L += Math.hypot(b[i + 1][0] - b[i][0], b[i + 1][1] - b[i][1]); return L; }
function pointAt(b, d){ for (let i = 0; i < b.length - 1; i++){ const l = Math.hypot(b[i + 1][0] - b[i][0], b[i + 1][1] - b[i][1]); if (d <= l){ const k = d / l; return [b[i][0] + (b[i + 1][0] - b[i][0]) * k, b[i][1] + (b[i + 1][1] - b[i][1]) * k]; } d -= l; } return b[b.length - 1]; }
const BN_NEED = [null, [6, 16], [4, 14], [3, 10]];   // [2. ışın, 3. ışın] için gereken seri (bölüm kademesine göre)
const beamN = () => power > 0 || wevId() === 'beam' ? 3 : bstreak >= BN_NEED[tier][1] ? 3 : bstreak >= BN_NEED[tier][0] ? 2 : 1, beamOffs = () => [[0], [-.13, .13], [-.26, 0, .26]][beamN() - 1];
function calcTier(){ tier = LP.u >= 31 ? 3 : LP.u >= 9 ? 2 : 1; }
function beamHue(){ { const sh = skinHue(); if (sh != null) return sh; } if (Q.theme != null) return Q.theme; if (mode === 'level' && LV){ const n = curLv; return n % 10 === 0 ? 350 : n % 5 === 0 ? 22 : [190, 150, 55][Math.min(2, Math.floor(n / 15) % 3)]; } return score > 400 ? 350 : score > 220 ? 22 : score > 100 ? 55 : score > 40 ? 150 : 190; }
function drawBeams(){
  ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.lineCap = 'round'; ctx.lineJoin = 'round';
  const fl0 = .92 + Math.sin(t * 40) * .05, k = S * (1 + Math.min(.35, combo * .02));
  const all = [[[BX, BY], [PX, PY]], ...beams];
  all.forEach((b, bi) => {
    const fl = fl0 * (bi === 0 ? .35 + .65 * fireK : fireK); if (fl < .02) return;
    const hue = power > 0 ? (t * 160 + bi * 120) % 360 : beamHue();
    // gökkuşağı kenarı (ışık kırılması): kırmızı ve mavi kaymış kopyalar
    if (bi > 0 && power > 0) for (const [off, col] of [[-2.8, 'rgba(255,70,120,.16)'], [2.8, 'rgba(70,150,255,.16)']]){
      ctx.strokeStyle = col; ctx.lineWidth = 3.4 * k; ctx.beginPath();
      for (let i = 0; i < b.length - 1; i++){ const dx = b[i + 1][0] - b[i][0], dy = b[i + 1][1] - b[i][1], l = Math.hypot(dx, dy) || 1, nx = -dy / l * off * k, ny = dx / l * off * k;
        ctx.moveTo(b[i][0] + nx, b[i][1] + ny); ctx.lineTo(b[i + 1][0] + nx, b[i + 1][1] + ny); }
      ctx.stroke();
    }
    const pw = power > 0 ? .5 : 1, skOn = power <= 0 && skinHue() != null;
    for (const [w, a0] of [[18 * k, .04], [8 * k, .14], [2.8 * k, .92]]){ const a = w < 6 * k ? a0 : a0 * pw;
      ctx.lineWidth = w;
      if (skOn) ctx.strokeStyle = w < 6 * k ? `hsla(${hue},100%,60%,${Math.min(1, a * 2.2) * fl})` : `hsla(${hue},100%,78%,${a * fl})`;
      else ctx.strokeStyle = w < 6 * k ? (bi > 0 && power > 0 ? `hsla(${hue},100%,84%,${a * fl})` : `rgba(255,255,255,${a * fl})`) : bi === 0 ? `rgba(200,225,255,${a * fl})` : `hsla(${hue},95%,62%,${a * fl})`;
      ctx.beginPath(); b.forEach((p, i) => ctx[i ? 'lineTo' : 'moveTo'](p[0], p[1])); ctx.stroke();
    }
    // akan ışık atımları
    const L = polyLen(b); if (L > 10) for (let i = 0; i < 3; i++){
      const d = ((t * 780 * S + i * L / 3) % L), [x, y] = pointAt(b, d), r = 5 * k, g = ctx.createRadialGradient(x, y, 0, x, y, r);
      g.addColorStop(0, 'rgba(255,255,255,.38)'); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(x - r, y - r, r * 2, r * 2);
    }
  });
  for (const [ix, iy] of impacts){
    const r = 12 * k, g = ctx.createRadialGradient(ix, iy, 0, ix, iy, r);
    g.addColorStop(0, 'rgba(255,255,255,.4)'); g.addColorStop(.35, 'rgba(140,225,255,.15)'); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(ix - r, iy - r, r * 2, r * 2);
  }
  for (const b of beams) for (let i = 1; i < b.length - 1; i++){
    const [ix, iy] = b[i], r = 11 * k, g = ctx.createRadialGradient(ix, iy, 0, ix, iy, r); g.addColorStop(0, 'rgba(255,255,255,.25)'); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(ix - r, iy - r, r * 2, r * 2);
  }
  ctx.restore();
}

const GEMS = new Image(); let gemsOK = false; GEMS.onload = () => { gemsOK = true; }; GEMS.src = 'gems.webp';
const GEMS2 = new Image(); let gems2OK = false; GEMS2.onload = () => { gems2OK = true; }; GEMS2.src = 'gems3.webp'; const G2 = { split: 0, brute: 1, drone: 2, gold: 3, boss: 4 }, shat = [];
const GROW = { drone: 0, brute: 1, split: 2, gold: 3, boss: 4 }, GF = 16, GS = 192;
function drawGemSprite(e){
  if (gems2OK && G2[e.type] !== undefined){ const d = e.r * 2.45, sq = 1 + e.hit * .1, row = G2[e.type] * 256, col = e.max > 1 && e.hp <= e.max * .55 ? 256 : 0; ctx.save(); ctx.translate(e.x + d * .043, e.y + d * .039); ctx.rotate(Math.sin(t * 1.3 + e.ph) * .07); ctx.scale(sq, 1 / sq); ctx.drawImage(GEMS2, col, row, 256, 256, -d / 2, -d / 2, d, d);
    if (e.hit > .02){ ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = Math.min(.55, e.hit * .5); ctx.drawImage(GEMS2, col, row, 256, 256, -d / 2, -d / 2, d, d); } ctx.restore(); return; }
  const row = GROW[e.type], f = Math.floor(((t * .9 + e.ph) % 1 + 1) % 1 * GF) % GF, d = e.r * 2.8, hit = e.hit > .05;
  const sq = 1 + e.hit * .1, w = d * sq, h = d / sq, x = e.x - w / 2, y = e.y - h * .54;
  ctx.drawImage(GEMS, f * GS, row * GS, GS, GS, x, y, w, h);
  if (e.hit > .02){ ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = Math.min(.55, e.hit * .5); ctx.drawImage(GEMS, f * GS, row * GS, GS, GS, x, y, w, h); ctx.restore(); }
}
function drawGem(e){
  const T = TYPES[e.type], n = e.type === 'brute' ? 8 : e.type === 'boss' ? 10 : e.type === 'gold' ? 4 : 6;
  const rot = Math.sin(t * 1.2 + e.ph) * .25 + (n === 4 ? Math.PI / 4 : Math.PI / 6), r = e.r, hit = e.hit > .05;
  // dış ışıma
  const gl = ctx.createRadialGradient(e.x, e.y, r * .4, e.x, e.y, r * 1.7); gl.addColorStop(0, `hsla(${T.h},${T.s}%,58%,.07)`); gl.addColorStop(1, 'transparent');
  ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = gl; ctx.fillRect(e.x - r * 1.7, e.y - r * 1.7, r * 3.4, r * 3.4); ctx.globalCompositeOperation = 'source-over';
  if (gemsOK){ drawGemSprite(e); return; }
  // yüzeyler
  const lightA = -2.3;
  for (let k = 0; k < n; k++){
    const a0 = rot + k * TAU / n, a1 = a0 + TAU / n, mid = (a0 + a1) / 2, lt = Math.cos(mid - lightA);
    ctx.beginPath(); ctx.moveTo(e.x, e.y); ctx.lineTo(e.x + Math.cos(a0) * r, e.y + Math.sin(a0) * r); ctx.lineTo(e.x + Math.cos(a1) * r, e.y + Math.sin(a1) * r); ctx.closePath();
    ctx.fillStyle = `hsl(${T.h + lt * 6},${T.s - 10}%,${clamp(50 + lt * 17 + (hit ? 9 : 0), 26, 80)}%)`; ctx.fill();
  }
  // üst yüzey (masa)
  poly(e.x, e.y, r * .56, n, rot + TAU / n / 2);
  const tg = ctx.createLinearGradient(e.x - r * .5, e.y - r * .5, e.x + r * .5, e.y + r * .5); tg.addColorStop(0, 'rgba(255,255,255,.18)'); tg.addColorStop(1, `hsla(${T.h},${T.s}%,66%,.12)`);
  ctx.fillStyle = tg; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,.35)'; ctx.lineWidth = 1; ctx.stroke();
  // parıltı çizgisi
  ctx.save(); poly(e.x, e.y, r, n, rot); ctx.clip(); ctx.translate(e.x, e.y); ctx.rotate(.6);
  const gx = (((t * .3 + e.ph) % 1.7) - .35) * 2.2 * r - r * 1.1; ctx.fillStyle = 'rgba(255,255,255,.10)'; ctx.fillRect(gx, -r * 2, r * .26, r * 4); ctx.restore();
  poly(e.x, e.y, r, n, rot); ctx.strokeStyle = hit ? 'rgba(255,255,255,.95)' : `hsla(${T.h},${T.s - 20}%,86%,.6)`; ctx.lineWidth = 1.2; ctx.lineJoin = 'round'; ctx.stroke();
}
function drawFace(e){
  const r = e.r, ex = r * .27, ey = e.y - r * .2, er = r * (e.type === 'boss' ? .2 : .23);
  const hit = e.hit > .15, ang = e.type === 'brute' || e.type === 'boss' || e.type === 'drone';
  const bl = ((t * .45 + (e.ph || 0) * 3.7) % 1) > .94;
  let dx = BX - e.x, dy = BY - e.y; const dl = Math.hypot(dx, dy) || 1; dx = dx / dl * er * .34; dy = dy / dl * er * .34;
  ctx.save(); ctx.lineCap = 'round'; ctx.lineJoin = 'round';
  for (const sg of [-1, 1]){
    const x = e.x + sg * ex;
    if (hit || bl){ ctx.strokeStyle = '#2a0f3a'; ctx.lineWidth = er * .42; ctx.beginPath(); if (hit){ ctx.moveTo(x - sg * er * .7, ey - er * .5); ctx.lineTo(x + sg * er * .2, ey); ctx.lineTo(x - sg * er * .7, ey + er * .5); } else { ctx.moveTo(x - er * .8, ey); ctx.lineTo(x + er * .8, ey); } ctx.stroke(); }
    else {
      ctx.fillStyle = '#fff'; ctx.strokeStyle = 'rgba(40,10,60,.85)'; ctx.lineWidth = er * .22; ctx.beginPath(); ctx.ellipse(x, ey, er * .85, er * 1.05, 0, 0, TAU); ctx.fill(); ctx.stroke();
      ctx.fillStyle = '#1b0830'; ctx.beginPath(); ctx.arc(x + dx, ey + dy + er * .1, er * .5, 0, TAU); ctx.fill();
      ctx.fillStyle = '#fff'; ctx.beginPath(); ctx.arc(x + dx - er * .16, ey + dy - er * .08, er * .17, 0, TAU); ctx.fill();
    }
    if (ang && !hit){ ctx.strokeStyle = '#2a0f3a'; ctx.lineWidth = er * .42; ctx.beginPath(); ctx.moveTo(x - sg * er * 1.1, ey - er * 1.55 - sg * er * .0); ctx.lineTo(x + sg * er * .6, ey - er * 1.0); ctx.stroke(); }
  }
  ctx.restore();
}
const FXI = new Image(); let fxOK = false; FXI.onload = () => { fxOK = true; }; FXI.src = 'fx.webp'; const fxq = [];
function fxAdd(x, y, cell, size, life, add){ if (fxq.length < 40) fxq.push({ x, y, cell, size, life, a: 0, add }); }
function drawFxq(){ if (!fxOK) return; ctx.save(); for (let i = fxq.length - 1; i >= 0; i--){ const f = fxq[i]; f.a += .016 / f.life; if (f.a >= 1){ fxq.splice(i, 1); continue; } const k = f.a, d = f.size * (.6 + .8 * Math.sqrt(k));
  ctx.globalCompositeOperation = f.add ? 'lighter' : 'source-over'; ctx.globalAlpha = (1 - k) * (1 - k * .3); ctx.drawImage(FXI, f.cell * 256, 0, 256, 256, f.x - d / 2, f.y - d / 2, d, d); } ctx.restore(); }
const SPK = Array.from({ length: 16 }, (_, i) => ({ x: Math.random(), y: Math.random(), ph: Math.random() * 6.28, v: .01 + Math.random() * .02, sz: 10 + Math.random() * 16, c: 3 + (i % 2) }));
function drawSparkles(){ if (!fxOK) return; ctx.save(); ctx.globalCompositeOperation = 'lighter'; const n = lowQ ? 6 : SPK.length;
  for (let i = 0; i < n; i++){ const p = SPK[i]; p.y -= p.v * .016; if (p.y < -.05){ p.y = 1.05; p.x = Math.random(); } const tw = .5 + .5 * Math.sin(t * 2.2 + p.ph), d = p.sz * S * (.6 + .5 * tw);
    ctx.globalAlpha = .12 + .5 * tw * tw; ctx.drawImage(FXI, p.c * 256, 0, 256, 256, p.x * W - d / 2, p.y * H - d / 2, d, d); } ctx.restore(); }
function shatterFx(e){
  const T = TYPES[e.type], boss = e.type === 'boss', n = boss ? 22 : e.type === 'drone' ? 10 : 13, sp = boss ? 1.5 : 1;
  shat.push({ f: 1, x: e.x, y: e.y, r: e.r * (boss ? 1.9 : 1.25), h: T.h, a: 0, life: boss ? .5 : .3 });
  rings.push({ x: e.x, y: e.y, t: 0, c: T.c });
  for (let i = 0; i < n; i++){ const a = TAU * i / n + rnd(-.3, .3), v = rnd(.6, 1) * e.r * 6 * sp;
    shat.push({ x: e.x, y: e.y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - e.r * 1.4, sz: e.r * rnd(.3, .52) * (boss ? 1.2 : 1), rot: rnd(0, 6.28), vr: rnd(-10, 10), h: T.h, s: 92, g: e.r * 9, a: 0, life: rnd(.42, .7) }); }
}
function drawShat(){ ctx.save(); for (let i = shat.length - 1; i >= 0; i--){ const h = shat[i]; h.a += .016 / h.life; if (h.a >= 1){ shat.splice(i, 1); continue; }
  if (h.f){ const rr2 = h.r * (.5 + 1.2 * Math.sqrt(h.a)), gr = ctx.createRadialGradient(h.x, h.y, 0, h.x, h.y, rr2); gr.addColorStop(0, `rgba(255,255,255,${.9 * (1 - h.a)})`); gr.addColorStop(.35, `hsla(${h.h},95%,70%,${.55 * (1 - h.a)})`); gr.addColorStop(1, `hsla(${h.h},95%,60%,0)`); ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = gr; ctx.beginPath(); ctx.arc(h.x, h.y, rr2, 0, TAU); ctx.fill(); continue; }
  h.vy += h.g * .016; h.x += h.vx * .016; h.y += h.vy * .016; h.vx *= .985; h.rot += h.vr * .016;
  ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = Math.min(1, (1 - h.a) * 1.4); ctx.save(); ctx.translate(h.x, h.y); ctx.rotate(h.rot);
  ctx.beginPath(); ctx.moveTo(h.sz, 0); ctx.lineTo(-h.sz * .6, h.sz * .75); ctx.lineTo(-h.sz * .45, -h.sz * .8); ctx.closePath();
  ctx.fillStyle = `hsl(${h.h},${h.s}%,54%)`; ctx.fill(); ctx.lineWidth = Math.max(1, h.sz * .16); ctx.strokeStyle = `hsl(${h.h},95%,86%)`; ctx.stroke(); ctx.restore(); }
  ctx.restore(); }
function drawEnemies(){
  for (const e of enemies){
    const T = TYPES[e.type]; ctx.save(); drawGem(e);
    if (e.type === 'boss'){
      const rot = t * .6;
      ctx.strokeStyle = 'rgba(255,255,255,.4)'; ctx.lineWidth = 1.5; ctx.setLineDash([5 * S, 7 * S]); poly(e.x, e.y, e.r * 1.22, 10, rot); ctx.stroke(); ctx.setLineDash([]);
      ctx.strokeStyle = 'rgba(255,77,109,.55)'; ctx.lineWidth = 2; poly(e.x, e.y, e.r * 1.4, 10, -rot * .7); ctx.stroke();
      const w = e.r * 2.5, h = 8 * S, y0 = e.y - e.r - 24 * S;
      ctx.fillStyle = 'rgba(0,0,0,.35)'; rr(e.x - w / 2 - 2, y0 - 2, w + 4, h + 4, h); ctx.fill();
      const g = ctx.createLinearGradient(e.x - w / 2, 0, e.x + w / 2, 0); g.addColorStop(0, '#ff9d5e'); g.addColorStop(1, '#ff4d6d');
      ctx.fillStyle = g; rr(e.x - w / 2, y0, Math.max(h, w * clamp(e.hp / e.max, 0, 1)), h, h / 2); ctx.fill();
    }
    if (e.max > 1){
      const tx = String(Math.ceil(e.hp)), dd = e.r * 2.45; let f = e.type === 'boss' ? e.r * .56 : e.r * .74;
      ctx.font = `800 ${f}px Baloo, Rubik, system-ui`; ctx.textAlign = 'center'; ctx.textBaseline = 'alphabetic';
      let m = ctx.measureText(tx); const wmax = dd * (e.type === 'boss' ? .36 : .32); if (m.width > wmax){ f *= wmax / m.width; ctx.font = `800 ${f}px Baloo, Rubik, system-ui`; m = ctx.measureText(tx); }
      const tx0 = e.x - ((m.actualBoundingBoxRight || m.width / 2) - (m.actualBoundingBoxLeft || m.width / 2)) / 2, ty0 = e.y + ((m.actualBoundingBoxAscent || f * .36) - (m.actualBoundingBoxDescent || 0)) / 2;
      ctx.lineJoin = 'round'; ctx.lineWidth = f * .26; ctx.strokeStyle = ({ drone: '#6a1030', brute: '#6a2a08', split: '#32146a', gold: '#6a4400', boss: '#5a0a18' })[e.type] || '#2a0a3a';
      ctx.strokeText(tx, tx0, ty0 + 2.4 * S); ctx.fillStyle = ctx.strokeStyle; ctx.fillText(tx, tx0, ty0 + 2.4 * S); ctx.strokeText(tx, tx0, ty0); ctx.fillStyle = '#fff'; ctx.fillText(tx, tx0, ty0);
    }
    ctx.restore();
  }
}

const EMT = new Image(); let EMT_OK = false; EMT.onload = () => { EMT_OK = true; }; EMT.src = 'emit.webp';
const PRISM = new Image(); let prismOK = false; PRISM.onload = () => { prismOK = true; }; PRISM.src = 'prism.webp';
const ORB = new Image(); let orbOK = false; ORB.onload = () => { orbOK = true; }; ORB.src = 'orb.webp';
const ORBR = { im: new Image(), ok: false }; ORBR.im.onload = () => { ORBR.ok = true; }; ORBR.im.src = 'orb-ring.webp';
const MUZ = { im: new Image(), ok: false }; MUZ.im.onload = () => { MUZ.ok = true; }; MUZ.im.src = 'muz.webp';
const PAD = { im: new Image(), ok: false }; PAD.im.onload = () => { PAD.ok = true; }; PAD.im.src = 'pad.webp';
function goldGrad(x0, y0, x1, y1){ const g = ctx.createLinearGradient(x0, y0, x1, y1); g.addColorStop(0, '#fff1b0'); g.addColorStop(.35, '#e8b34a'); g.addColorStop(.7, '#9a6420'); g.addColorStop(1, '#f2cf7a'); return g; }
function armRing(R, rot, tilt, part){ // yarım halka (part 0: arka, 1: ön)
  ctx.save(); ctx.rotate(rot); ctx.scale(1, tilt); ctx.beginPath(); ctx.arc(0, 0, R, part ? 0 : Math.PI, part ? Math.PI : TAU); ctx.restore();
}
const EMI = {}; for (const n of ['body', 'tower']){ const im = new Image(); im.src = 'emit-' + n + '.webp'; EMI[n] = im; }
const imOK = n => EMI[n].complete && EMI[n].naturalWidth;
function drawPrism(){
  const u = 34 * S, hue = power > 0 ? (t * 160) % 360 : beamHue(), nb = beamN(), offs = beamOffs();
  { ctx.save(); ctx.globalCompositeOperation = 'lighter'; const og = ctx.createRadialGradient(0, 0, u * .6, 0, 0, u * 2.6); og.addColorStop(0, `hsla(${hue},100%,70%,${.12 + .22 * fireK})`); og.addColorStop(1, `hsla(${hue},100%,60%,0)`); ctx.fillStyle = og; ctx.beginPath(); ctx.arc(0, 0, u * 2.6, 0, TAU); ctx.fill(); ctx.restore(); }
  ctx.save(); ctx.globalCompositeOperation = 'lighter'; const pr = u * (1.6 + .7 * fireK);
  const cg = ctx.createRadialGradient(0, 0, 0, 0, 0, pr); cg.addColorStop(0, `rgba(255,255,255,${.08 + .18 * fireK})`); cg.addColorStop(.5, `hsla(${hue},100%,72%,${.1 + .2 * fireK})`); cg.addColorStop(1, `hsla(${hue},100%,60%,0)`); ctx.fillStyle = cg; ctx.beginPath(); ctx.arc(0, 0, pr, 0, TAU); ctx.fill();
  if (fireK > .1){ ctx.globalAlpha = fireK; ctx.rotate(t * .8); for (let i = 0; i < 4; i++){ ctx.rotate(Math.PI / 4); const rg = ctx.createLinearGradient(-pr * 1.7, 0, pr * 1.7, 0); rg.addColorStop(0, 'rgba(255,255,255,0)'); rg.addColorStop(.5, `hsla(${hue},100%,88%,.55)`); rg.addColorStop(1, 'rgba(255,255,255,0)'); ctx.fillStyle = rg; ctx.fillRect(-pr * 1.7, -1.1 * S, pr * 3.4, 2.2 * S); } }
  ctx.restore();
  const k = 86 * S / 324;
  if (imOK('body')){
    ctx.save(); ctx.shadowColor = 'rgba(4,10,60,.5)'; ctx.shadowBlur = 10 * S; ctx.shadowOffsetY = 4 * S; ctx.drawImage(EMI.body, -264 * k, -380 * k, 528 * k, 552 * k); ctx.restore();
    if (fireK > .05){ ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = .28 * fireK; ctx.drawImage(EMI.body, -264 * k, -380 * k, 528 * k, 552 * k); ctx.restore(); }
  }
  // 1-2-3 ışın memesi (dönen kule)
  if (imOK('tower')) for (const o of offs){ const xs = nb > 2 ? .62 : nb > 1 ? .78 : 1;
    ctx.save(); ctx.rotate(ang + o); ctx.shadowColor = 'rgba(4,10,60,.5)'; ctx.shadowBlur = 8 * S; ctx.shadowOffsetY = 3 * S; ctx.drawImage(EMI.tower, -68 * k * xs, -340 * k, 136 * k * xs, 188 * k); ctx.restore(); }
  // lens parlaması
  ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = .2 + .8 * fireK;
  for (const o of offs){ const a = ang + o, x = Math.sin(a) * 86 * S, y = -Math.cos(a) * 86 * S, fg = ctx.createRadialGradient(x, y, 0, x, y, 20 * S); fg.addColorStop(0, 'rgba(255,255,255,.95)'); fg.addColorStop(.3, `hsla(${hue},100%,75%,.6)`); fg.addColorStop(1, `hsla(${hue},100%,60%,0)`); ctx.fillStyle = fg; ctx.beginPath(); ctx.arc(x, y, 20 * S, 0, TAU); ctx.fill(); }
  ctx.restore();
}
function drawPad(){
  if (!PAD.ok) return; const w = 180 * S, h = w * 404 / 738; ctx.drawImage(PAD.im, BX - w / 2, BY - h * .52 + 10 * S, w, h);
  ctx.save(); ctx.globalCompositeOperation = 'lighter'; const gg = ctx.createRadialGradient(BX, BY + 8 * S, 0, BX, BY + 8 * S, 46 * S); gg.addColorStop(0, 'rgba(160,240,255,.5)'); gg.addColorStop(1, 'rgba(70,200,255,0)'); ctx.fillStyle = gg; ctx.beginPath(); ctx.arc(BX, BY + 8 * S, 46 * S, 0, TAU); ctx.fill(); ctx.restore();
}
function drawEnergy(){
  const bw = 72 * S, bh = 7 * S, bx = BX - bw / 2, by = H - 20 * S - (parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--safe-b')) || 0), pulse = overheat ? .5 + .5 * Math.sin(t * 12) : 0;
  const rr = (x, y, w, h, r) => { ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r); ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath(); };
  ctx.save(); rr(bx - 3 * S, by - 3 * S, bw + 6 * S, bh + 6 * S, 9 * S); ctx.fillStyle = goldGrad(bx, by, bx + bw, by + bh); ctx.fill(); ctx.lineWidth = 1.2 * S; ctx.strokeStyle = '#4a2a08'; ctx.stroke();
  rr(bx, by, bw, bh, 6 * S); ctx.fillStyle = '#0b1230'; ctx.fill();
  if (en > .005){ ctx.save(); rr(bx, by, bw, bh, 6 * S); ctx.clip(); const fw = bw * clamp(en, 0, 1), fg = ctx.createLinearGradient(0, by, 0, by + bh);
    if (overheat || en < .2){ fg.addColorStop(0, '#ff9a9a'); fg.addColorStop(.5, '#ff3b4e'); fg.addColorStop(1, '#a00a22'); } else { fg.addColorStop(0, '#d4f8ff'); fg.addColorStop(.5, '#3fd0ff'); fg.addColorStop(1, '#1a7fe0'); }
    ctx.fillStyle = fg; ctx.fillRect(bx, by, fw, bh); ctx.fillStyle = 'rgba(255,255,255,.35)'; ctx.fillRect(bx, by + 1.2 * S, fw, bh * .35); ctx.restore(); }
  if (overheat){ ctx.globalCompositeOperation = 'lighter'; rr(bx - 3 * S, by - 3 * S, bw + 6 * S, bh + 6 * S, 9 * S); ctx.strokeStyle = `rgba(255,60,80,${.2 + pulse * .6})`; ctx.lineWidth = 2.5 * S; ctx.stroke(); }
  ctx.restore();
}
let shieldFlash = 0;
function drawShield(){
  // altlığı (180*S genişlik) ve çekirdeği tamamen saran oval kubbe
  const R = 108 * S * (1 + Math.sin(t * 3) * .012), sy = .68, cy = 18 * S;
  ctx.save(); ctx.translate(0, cy); ctx.scale(1, sy);
  const gr = ctx.createRadialGradient(0, 0, R * .3, 0, 0, R); gr.addColorStop(0, 'rgba(110,225,255,0)'); gr.addColorStop(.72, 'rgba(90,205,255,.09)'); gr.addColorStop(.94, 'rgba(130,240,255,.30)'); gr.addColorStop(1, 'rgba(210,252,255,.8)');
  ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = gr; ctx.beginPath(); ctx.arc(0, 0, R, 0, 6.2832); ctx.fill();
  if (shieldFlash > 0){ ctx.fillStyle = 'rgba(200,250,255,' + (shieldFlash * .5) + ')'; ctx.beginPath(); ctx.arc(0, 0, R, 0, 6.2832); ctx.fill(); }
  ctx.save(); ctx.beginPath(); ctx.arc(0, 0, R - 2 * S, 0, 6.2832); ctx.clip(); ctx.strokeStyle = 'rgba(170,245,255,' + (.10 + .06 * Math.sin(t * 2.4)) + ')'; ctx.lineWidth = 1.4 * S;
  const hs = 16 * S, hh = hs * Math.sqrt(3);
  for (let row = -7; row <= 7; row++) for (let col = -8; col <= 8; col++){ const cx = col * hs * 1.5, cyy = row * hh + (col & 1 ? hh / 2 : 0); ctx.beginPath(); for (let k = 0; k < 6; k++){ const a = k * Math.PI / 3; ctx.lineTo(cx + Math.cos(a) * hs, cyy + Math.sin(a) * hs); } ctx.closePath(); ctx.stroke(); }
  const sx = ((t * .35) % 1) * R * 3 - R * 1.5; const sg = ctx.createLinearGradient(sx - 36 * S, -R, sx + 36 * S, R); sg.addColorStop(0, 'rgba(255,255,255,0)'); sg.addColorStop(.5, 'rgba(255,255,255,.16)'); sg.addColorStop(1, 'rgba(255,255,255,0)'); ctx.fillStyle = sg; ctx.fillRect(-R, -R, R * 2, R * 2);
  ctx.restore();
  // dış halka: her hak için bir yay; kullanılan yay sönük
  ctx.lineCap = 'round'; const rot = t * .5, seg = 6.2832 / 3;
  for (let k = 0; k < 3; k++){
    const a0 = rot + k * seg + .12, a1 = rot + (k + 1) * seg - .12, on = k < shieldN;
    ctx.beginPath(); ctx.arc(0, 0, R + 4 * S, a0, a1); ctx.lineWidth = on ? 7 * S : 3 * S; ctx.strokeStyle = on ? 'rgba(190,250,255,.95)' : 'rgba(120,190,215,.25)'; ctx.stroke();
    if (on){ ctx.beginPath(); ctx.arc(0, 0, R + 4 * S, a0, a1); ctx.lineWidth = 14 * S; ctx.strokeStyle = 'rgba(80,220,255,.2)'; ctx.stroke(); }
  }
  ctx.globalCompositeOperation = 'source-over'; ctx.beginPath(); ctx.arc(0, 0, R - 9 * S, 3.5, 4.4); ctx.lineWidth = 5 * S; ctx.strokeStyle = 'rgba(255,255,255,.5)'; ctx.stroke();
  ctx.restore();
}
function drawCore(){
  drawPad(); drawEnergy();
  ctx.save(); ctx.translate(BX, BY);
  if (shieldN > 0 && state === 'play') drawShield();
  const R = 40 * S;
  if (orbOK){ const os = 74 * S * (1 + Math.sin(t * 3) * .03); ctx.drawImage(ORB, -os / 2, -os / 2, os, os); ctx.globalCompositeOperation = 'lighter'; const og = ctx.createRadialGradient(0, 0, 0, 0, 0, 22 * S); og.addColorStop(0, 'rgba(255,255,255,.7)'); og.addColorStop(.5, 'rgba(94,231,255,.35)'); og.addColorStop(1, 'transparent'); ctx.fillStyle = og; ctx.beginPath(); ctx.arc(0, 0, 22 * S, 0, 7); ctx.fill(); } else {
  ctx.strokeStyle = 'rgba(190,235,255,.75)'; ctx.lineWidth = 1.6; poly(0, 0, 17 * S, 6, t * .8); ctx.stroke();
  const g = ctx.createRadialGradient(0, 0, 0, 0, 0, 26 * S); g.addColorStop(0, '#fff'); g.addColorStop(.4, 'rgba(94,231,255,.9)'); g.addColorStop(1, 'rgba(94,231,255,0)');
  ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, 26 * S * (1 + Math.sin(t * 5) * .07), 0, 7); ctx.fill(); }
  ctx.restore();
  // prizma (3D cam)
  ctx.save(); ctx.translate(PX, PY);
  { const dg = ctx.createRadialGradient(0, 0, 4 * S, 0, 0, 70 * S); dg.addColorStop(0, 'rgba(12,24,120,.62)'); dg.addColorStop(1, 'rgba(12,24,120,0)'); ctx.fillStyle = dg; ctx.beginPath(); ctx.arc(0, 0, 70 * S, 0, TAU); ctx.fill(); }
  if (prismOK){
    // ışığın prizmadan çıkışında gökkuşağı yayılımı
    ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.lineCap = 'round'; ctx.rotate(ang);
    [['255,77,109', -.09], ['255,200,70', -.03], ['94,231,255', .04], ['139,107,255', .1]].forEach(([c, da], i) => {
      const gr = ctx.createLinearGradient(0, -14 * S, 0, -92 * S); gr.addColorStop(0, `rgba(${c},.55)`); gr.addColorStop(1, `rgba(${c},0)`); ctx.strokeStyle = gr; ctx.lineWidth = 3 * S;
      ctx.beginPath(); ctx.moveTo(0, -14 * S); ctx.lineTo(Math.sin(da) * 92 * S, -Math.cos(da) * 92 * S); ctx.stroke(); });
    ctx.restore();
    drawPrism(); 
    ctx.restore(); return;
  }
  ctx.rotate(ang * .5);
  const r = 31 * S, tri = () => { ctx.beginPath(); ctx.moveTo(0, -r); ctx.lineTo(r * .9, r * .62); ctx.lineTo(-r * .9, r * .62); ctx.closePath(); };
  tri(); const pf = ctx.createLinearGradient(-r, -r, r, r); pf.addColorStop(0, 'rgba(170,205,255,.85)'); pf.addColorStop(.5, 'rgba(70,110,245,.8)'); pf.addColorStop(1, 'rgba(36,52,190,.9)'); ctx.fillStyle = pf; ctx.fill(); ctx.shadowColor = 'rgba(255,255,255,.9)'; ctx.shadowBlur = 8 * S; ctx.strokeStyle = '#ffffff'; ctx.lineWidth = 3; ctx.lineJoin = 'round'; ctx.stroke();
  ctx.restore();
}
function drawFx(){
  ctx.save(); ctx.globalCompositeOperation = 'lighter';
  for (const p of parts){ ctx.globalAlpha = clamp(p.life * 1.4, 0, .75); ctx.fillStyle = p.c;
    if (p.sq){ ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.r || 0); ctx.beginPath(); ctx.moveTo(0, -p.s * 1.6); ctx.lineTo(p.s * 1.3, p.s); ctx.lineTo(-p.s * 1.3, p.s); ctx.closePath(); ctx.fill(); ctx.restore(); }
    else { ctx.beginPath(); ctx.arc(p.x, p.y, p.s, 0, 7); ctx.fill(); } }
  ctx.fillStyle = '#fff'; for (const s of sparks){ ctx.globalAlpha = clamp(s.life * 4, 0, 1); ctx.fillRect(s.x - 1.2, s.y - 1.2, 2.4, 2.4); }
  for (const r of rings){ const k = r.t / .45; ctx.globalAlpha = (1 - k) * .85; ctx.strokeStyle = r.c; ctx.lineWidth = 3.5 * (1 - k) + 1; ctx.beginPath(); ctx.arc(r.x, r.y, (10 + k * 54) * S, 0, 7); ctx.stroke(); }
  ctx.restore();
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  ctx.letterSpacing = '0px';
  for (const x of texts){
    const age = x.max - x.life, pop = 1 + .22 * Math.max(0, 1 - age * 7), a = clamp(x.life * 3, 0, 1) * clamp(age * 10, 0, 1);
    ctx.save(); ctx.translate(x.x, x.y); ctx.scale(pop, pop); ctx.globalAlpha = a;
    if (x.big){
      const fs = 17 * S * 1.5; ctx.font = `800 ${fs}px Baloo, Rubik, system-ui`; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.lineJoin = 'round';
      ctx.lineWidth = fs * .26; ctx.strokeStyle = '#1a1470'; ctx.strokeText(x.s, 0, 0);
      ctx.shadowColor = x.c; ctx.shadowBlur = 12 * S; ctx.fillStyle = '#fff'; ctx.fillText(x.s, 0, 0); ctx.shadowBlur = 0; ctx.globalAlpha = a * .55; ctx.fillStyle = x.c; ctx.fillText(x.s, 0, 0); ctx.globalAlpha = a;
    } else {
      const fs = Math.min(24, x.size) * S; ctx.font = `800 ${fs*1.1}px Baloo, Rubik, system-ui`;
      ctx.shadowColor = 'rgba(8,10,60,.7)'; ctx.shadowBlur = 8 * S; ctx.shadowOffsetY = 2 * S; ctx.fillStyle = '#fff'; ctx.fillText(x.s, 0, 0);
    }
    ctx.restore();
  }
  ctx.letterSpacing = '0px';
  ctx.globalAlpha = 1;
  if (!moved && state === 'play'){
    const hx = BX + Math.sin(t * 2.2) * 110 * S, hy = TY - 150 * S;
    ctx.fillStyle = 'rgba(255,255,255,.9)'; ctx.beginPath(); ctx.arc(hx, hy, 17 * S, 0, 7); ctx.fill();
    ctx.strokeStyle = 'rgba(255,255,255,.35)'; ctx.lineWidth = 6 * S; ctx.beginPath(); ctx.arc(hx, hy, 17 * S, 0, 7); ctx.stroke();
  }
}
function draw(){
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
  ctx.save();
  if (shake > 0) ctx.translate(rnd(-1, 1) * shake * 8 * S, rnd(-1, 1) * shake * 8 * S);
  drawBg(); drawDebris(); drawSparkles(); drawBeams(); drawEnemies(); drawShat(); drawFxq(); drawPickups(); drawCore(); drawFx();
  ctx.restore();
  // parlama (bloom): küçültülmüş kopyayı üst üste bindir
  if (!lowQ){ bctx.drawImage(cv, 0, 0, bc.width, bc.height); bc2ctx.drawImage(bc, 0, 0, bc2.width, bc2.height); }
  ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalCompositeOperation = 'lighter'; ctx.imageSmoothingQuality = 'high';
  if (!lowQ){ ctx.globalAlpha = .05; ctx.drawImage(bc, 0, 0, cv.width, cv.height); ctx.globalAlpha = .06; ctx.drawImage(bc2, 0, 0, cv.width, cv.height); } ctx.restore();
  const sg = ctx.createLinearGradient(0, 0, 0, 200 * S); sg.addColorStop(0, 'rgba(12,12,70,.4)'); sg.addColorStop(1, 'transparent'); ctx.save(); ctx.setTransform(DPR, 0, 0, DPR, 0, 0); ctx.fillStyle = sg; ctx.fillRect(0, 0, W, 200 * S); ctx.restore();
  // vinyet
  const vg = ctx.createRadialGradient(W / 2, H / 2, Math.min(W, H) * .45, W / 2, H / 2, Math.max(W, H) * .78); vg.addColorStop(0, 'transparent'); vg.addColorStop(1, 'rgba(2,4,16,.55)');
  ctx.save(); ctx.setTransform(DPR, 0, 0, DPR, 0, 0); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H); ctx.restore();
  if (redFlash > 0){ ctx.save(); ctx.setTransform(DPR, 0, 0, DPR, 0, 0); const g = ctx.createRadialGradient(W / 2, H, 0, W / 2, H, H * .8); g.addColorStop(0, `rgba(255,50,80,${redFlash * .55})`); g.addColorStop(1, 'transparent'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H); ctx.restore(); }
}

/* ---------- giriş ---------- */
function setAim(e){ const off = e.pointerType === 'mouse' ? 0 : 70; aim = { x: e.clientX, y: Math.max(0, e.clientY - off) }; moved = true; }   // dokunmatikte hedef parmağın üstünde (parmak görüşü kapatmasın)
let down = false;
addEventListener('pointerdown', e => { if (e.target.closest('button')) return; unlock(); down = true; if (state === 'play') setAim(e); });
addEventListener('pointermove', e => { if (state === 'play' && (down || e.pointerType === 'mouse')) setAim(e); });
addEventListener('pointerup', () => down = false); addEventListener('pointercancel', () => down = false); addEventListener('blur', () => down = false);
try { document.fonts && document.fonts.load('800 24px Baloo', 'Bölüm Başla İş'); } catch (e) {}
const ui = () => { unlock(); sfx('ui', .6); buzz(8); };
/* ---------- sıralama ---------- */
const RN = ['Ahmet', 'Mehmet', 'Elif', 'Zeynep', 'Burak', 'Emre', 'Selin', 'Can', 'Deniz', 'Ece', 'Kaan', 'Merve', 'Oğuz', 'Defne', 'Yiğit', 'Ayşe', 'Mert', 'Cem', 'İrem', 'Berk', 'Aslı', 'Onur', 'Naz', 'Arda', 'Sude', 'Barış', 'Hakan', 'Buse', 'Tuna', 'Ada', 'Kerem', 'Ceren', 'Efe', 'Gizem', 'Umut', 'Pelin', 'Ozan', 'Dilara', 'Eren', 'Melis'], RH = ['Pro', 'TR', 'Kral', 'Ninja', 'Star', 'Gölge', 'Kaplan', 'Şahin', 'Oyuncu', 'Usta', 'Efsane', 'X'];
function rivals(kind){
  const wk = Math.floor(Date.now() / 6048e5), r = mb(wk * 977 + (kind === 'lv' ? 1 : 2)), out = [];
  for (let i = 0; i < 100; i++){
    const q = Math.pow(1 - i / 100, 2.3), v = kind === 'lv' ? Math.round(40 + (NLV - 140) * q * (.9 + r() * .1)) : Math.round((600 + 52000 * q) * (.9 + r() * .15) / 10) * 10;
    const nm = RN[Math.floor(r() * RN.length)], nm2 = r() < .5 ? RH[Math.floor(r() * RH.length)] : String(Math.floor(r() * 99) + 1);
    out.push({ n: nm + (r() < .5 ? '_' : '') + nm2, v, c: Math.floor(r() * 360) });
  }
  return out;
}

/* ---------- bulut: gerçek sıralama + yedek (Firebase Realtime Database REST) ---------- */
const CLOUD_DEFAULT = 'https://prizma-f2dae-default-rtdb.europe-west1.firebasedatabase.app';
const CLOUD = (localStorage.getItem('prz2-cloud') || CLOUD_DEFAULT).replace(/\/+$/, '');
const CODE_CH = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
function myCode(){ let c = localStorage.getItem('prz2-code'); if (!c || !/^[A-Z2-9]{8}$/.test(c)){ c = ''; for (let i = 0; i < 8; i++) c += CODE_CH[Math.floor(Math.random() * CODE_CH.length)]; localStorage.setItem('prz2-code', c); } return c; }
const fmtCode = c => c.slice(0, 4) + '-' + c.slice(4);
function cloudReq(path, method, body, ms){
  const ac = typeof AbortController === 'function' ? new AbortController() : null, to = setTimeout(() => ac && ac.abort(), ms || 7000);
  return fetch(CLOUD + path, { method: method || 'GET', body: body == null ? undefined : JSON.stringify(body), signal: ac ? ac.signal : undefined })
    .then(r => { clearTimeout(to); if (!r.ok) throw new Error('http ' + r.status); return r.json(); }).catch(e => { clearTimeout(to); throw e; });
}
const starsStr = () => { let s = ''; const u = Math.min(NLV, LP.u); for (let i = 1; i < u; i++) s += (LP.s[i] || 0); return s; };
let cloudT = 0;
function cloudPush(){          // oyun sonlarında: ilerleme yedeği + sıralama skorları (3 sn'de bir)
  if (!CLOUD || !getName()) return; clearTimeout(cloudT);
  cloudT = setTimeout(() => {
    const code = myCode(), n = getName(), a = getAv(), w = weekId();
    cloudReq('/saves/' + code + '.json', 'PUT', { n, a, u: LP.u, st: starsStr(), c: COINS, b: best, w: WK.w, ws: WK.s, t: Date.now() }).catch(() => {});
    if (WK.s > 0 && WK.w === w) cloudReq('/lb/w' + w + '/' + code + '.json', 'PUT', { n, a, s: Math.round(WK.s) }).catch(() => {});
    if (LP.u > 1) cloudReq('/lb/lv/' + code + '.json', 'PUT', { n, a, s: Math.min(NLV, LP.u - 1) }).catch(() => {});
    if (best > 0) cloudReq('/lb/en/' + code + '.json', 'PUT', { n, a, s: Math.round(best) }).catch(() => {});
  }, 3000);
}
function cloudBoard(kind){
  const id = kind === 'wk' ? 'w' + weekId() : kind === 'lv' ? 'lv' : 'en';
  return cloudReq('/lb/' + id + '.json?orderBy=%22s%22&limitToLast=10000', 'GET', undefined, 20000).then(o => Object.keys(o || {}).map(k => ({ id: k, n: String(o[k].n || 'Oyuncu').slice(0, 14), v: +o[k].s || 0, c: +o[k].a || 0 })).sort((a, b) => b.v - a.v));
}
function cloudRestore(codeRaw){
  const code = (codeRaw || '').toUpperCase().replace(/[^A-Z2-9]/g, ''); if (code.length !== 8) return Promise.reject(new Error('kod'));
  return cloudReq('/saves/' + code + '.json').then(d => {
    if (!d || typeof d.u !== 'number') throw new Error('yok');
    const s = {}; String(d.st || '').split('').forEach((ch, i) => { if (+ch > 0) s[i + 1] = +ch; });
    localStorage.setItem('prz2-lv', JSON.stringify({ u: Math.max(1, Math.min(NLV, d.u)), s })); localStorage.setItem('prz2-coins', Math.max(0, d.c | 0));
    localStorage.setItem('prz2-best', Math.max(0, d.b | 0)); if (d.n) localStorage.setItem('prz2-name', cleanName(d.n) || 'Oyuncu'); if (d.a >= 0) localStorage.setItem('prz2-av', d.a | 0);
    localStorage.setItem('prz2-wk', JSON.stringify({ w: d.w | 0, s: Math.max(0, d.ws | 0) })); localStorage.setItem('prz2-code', code);
  });
}
let LIVE = null;

/* ---------- haftalik sıralama + ödül ---------- */
const WK_MS = 6048e5, weekId = () => Math.floor((Date.now() + 3 * 36e5 - 4 * 864e5) / WK_MS);   // Pazartesi 00:00 (TR) başlar
const weekLeft = () => { const ms = (weekId() + 1) * WK_MS - (Date.now() + 3 * 36e5 - 4 * 864e5); const d = Math.floor(ms / 864e5), h = Math.floor(ms % 864e5 / 36e5); return d > 0 ? d + ' gün ' + h + ' sa' : h + ' sa ' + Math.floor(ms % 36e5 / 6e4) + ' dk'; };
const WK_TIERS = [[1, 500, '1.'], [3, 300, '2-3.'], [10, 150, '4-10.'], [30, 80, '11-30.'], [100, 40, '31-100.']];
const wkReward = (rank, s) => s <= 0 ? 0 : (WK_TIERS.find(t => rank <= t[0]) || [0, 20])[1];
function wkRivals(w){
  const r = mb(w * 7919 + 3), out = [];
  for (let i = 0; i < 100; i++){
    const q = Math.pow(1 - i / 100, 2.2), v = Math.round((260 + 9000 * q) * (.85 + r() * .3) / 10) * 10;
    const nm = RN[Math.floor(r() * RN.length)], nm2 = r() < .5 ? RH[Math.floor(r() * RH.length)] : String(Math.floor(r() * 99) + 1);
    out.push({ n: nm + (r() < .5 ? '_' : '') + nm2, v, c: Math.floor(r() * 360) });
  }
  return out;
}
let WK = { w: weekId(), s: 0 }; try { const x = JSON.parse(localStorage.getItem('prz2-wk')); if (x && typeof x.w === 'number') WK = x; } catch (e) {}
const wkSave = () => localStorage.setItem('prz2-wk', JSON.stringify(WK));
function wkRecord(sc){ if (WK.w !== weekId()) wkRoll(); if (sc > WK.s){ WK.s = sc; wkSave(); } }
let wkPending = null;
function wkRoll(){   // hafta değiştiyse geçen haftanın sonucunu hesapla, ödülü beklemeye al
  const cur = weekId(); if (WK.w >= cur) return;
  if (WK.s > 0 && CLOUD){
    const old = WK; WK = { w: cur, s: 0 }; wkSave();
    cloudReq('/lb/w' + old.w + '.json?orderBy=%22s%22&limitToLast=10000', 'GET', undefined, 20000).then(o => { const rank = 1 + Object.keys(o || {}).filter(k => k !== myCode() && (+o[k].s || 0) > old.s).length; wkPending = { rank, reward: wkReward(rank, old.s), s: old.s }; localStorage.setItem('prz2-wkp', JSON.stringify(wkPending)); }).catch(() => {});
    return;
  }
  if (WK.s > 0){ const list = wkRivals(WK.w); const rank = 1 + list.filter(p => p.v > WK.s).length; wkPending = { rank, reward: wkReward(rank, WK.s), s: WK.s }; localStorage.setItem('prz2-wkp', JSON.stringify(wkPending)); }
  WK = { w: cur, s: 0 }; wkSave();
}
try { wkPending = JSON.parse(localStorage.getItem('prz2-wkp')); } catch (e) {}
wkRoll();
function wkShowPending(){
  if (!wkPending || !wkPending.reward) { if (wkPending){ wkPending = null; localStorage.removeItem('prz2-wkp'); } return; }
  $('wk-t').textContent = 'Geçen hafta ' + wkPending.rank + '. oldun!'; $('wk-r').textContent = '+' + wkPending.reward; $('wkbox').classList.add('on');
}
$('wk-ok').addEventListener('click', () => { ui(); if (wkPending){ earnCoins(wkPending.reward); sfx('gem', .6); wkPending = null; localStorage.removeItem('prz2-wkp'); } $('wkbox').classList.remove('on'); if (typeof renderCoins === 'function') renderCoins(); openRank(rankKind); });
let rankKind = 'wk';
const AVS = ['ui-star.webp', 'ui-heart.webp', 'ui-shield.webp', 'ic-beam.webp', 'ic-trophy.webp', 'ic-gift.webp', 'ic-flag.webp', 'ic-inf.webp', 'ui-coin.svg', 'pw-beam.webp'];
const getAv = () => { const a = parseInt(localStorage.getItem('prz2-av'), 10); return a >= 0 && a < AVS.length ? a : 0; };
const avBg = i => `linear-gradient(hsl(${(i * 47 + 200) % 360},70%,62%),hsl(${(i * 47 + 200) % 360},65%,40%))`;
let pickAv = 0;
function renderAvPick(){ $('av-grid').innerHTML = AVS.map((a, i) => `<button type="button" class="avp${i === pickAv ? ' on' : ''}" data-i="${i}" style="background:${avBg(i)}"><img src="${a}" alt=""></button>`).join(''); }
$('av-grid').addEventListener('click', e => { const b = e.target.closest('.avp'); if (!b) return; ui(); pickAv = +b.dataset.i; renderAvPick(); });
const getName = () => localStorage.getItem('prz2-name') || '';
const cleanName = s => (s || '').replace(/[^0-9A-Za-zÇĞİÖŞÜçğıöşü_ .-]/g, '').trim().slice(0, 14);
function askName(first){
  const box = $('nmbox'), inp = $('nm-in'); inp.value = getName(); pickAv = getAv(); renderAvPick(); $('nm-t').textContent = first ? 'Profilini seç' : 'Profilini düzenle';
  box.classList.add('on'); setTimeout(() => { try { inp.focus(); inp.select(); } catch (e) {} }, 120);
}
function saveName(){
  const n = cleanName($('nm-in').value) || 'Oyuncu'; localStorage.setItem('prz2-name', n); localStorage.setItem('prz2-av', pickAv); $('nmbox').classList.remove('on'); cloudPush(); if ($('prof').classList.contains('on')) openProf(); else openRank(rankKind);
}
$('nm-ok').addEventListener('click', () => { ui(); saveName(); });
$('nm-in').addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); saveName(); } });
$('nm-skip').addEventListener('click', () => { ui(); if (!getName()) localStorage.setItem('prz2-name', 'Oyuncu'); $('nmbox').classList.remove('on'); if ($('prof').classList.contains('on')) openProf(); else openRank(rankKind); });
function openRank(kind, fetched){
  rankKind = kind || rankKind; wkRoll();
  if (CLOUD && !fetched){ const k = rankKind; LIVE = null; cloudBoard(k).then(l => { LIVE = { kind: k, list: l }; }).catch(() => { LIVE = { kind: k, list: null }; }).then(() => { if ($('rank').classList.contains('on') && rankKind === k) openRank(k, true); }); }
  const live = CLOUD && LIVE && LIVE.kind === rankKind && LIVE.list, loading = CLOUD && !fetched;
  const wk = rankKind === 'wk', lvk = rankKind === 'lv', mine = wk ? WK.s : lvk ? Math.min(NLV, Math.max(0, LP.u - 1)) : best;
  const list = loading ? [] : live ? LIVE.list.filter(p => p.id !== myCode()).map(p => Object.assign({}, p)) : (wk ? wkRivals(weekId()) : rivals(lvk ? 'lv' : 'en')); list.push({ n: getName() || 'Sen', v: mine, me: true }); list.sort((a, b) => b.v - a.v || (a.me ? 1 : -1));
  const fmt = v => v.toLocaleString(window.PRZ_LOCALE);
  const myRank = list.findIndex(p => p.me) + 1, need = list[99] ? list[99].v : 0; list.forEach((p, i) => p.rk = i + 1); const meRow = list.find(p => p.me); const top = list.slice(0, 100);  list.length = 0; top.forEach(p => list.push(p));
  const info = wk ? `<div class="wkinfo"><div class="wkh"><b>Haftalık Ödüller</b><span>Yenilenmesine ${weekLeft()}</span></div><div class="wkt">${WK_TIERS.map(t => `<div><i>${t[2]}</i><em><img src="ui-coin.svg" alt="">${t[1]}</em></div>`).join('')}</div><p>Bu hafta bölümlerde ve Sonsuz modda yaptığın en yüksek skor sayılır. ${mine > 0 ? (myRank <= 100 ? 'Şu an <b>' + myRank + '.</b> sıradasın' + (wkReward(myRank, mine) ? ' · ödülün <b>' + wkReward(myRank, mine) + ' Para</b>' : '') + '.' : 'İlk 100\'e girmek için <b>' + fmt(need + 10) + '</b> puan gerek. Sıran: ' + myRank + '.') : 'Henüz skorun yok, Sonsuz modda oyna!'}</p></div>` : '';
const rowH = p => `<div class="row${p.me ? ' me' : ''}"><div class="rk${p.rk < 4 ? ' m m' + p.rk : ''}">${p.rk}</div><div class="av" style="background:${avBg(p.me ? getAv() : p.c % AVS.length)}"><img src="${AVS[p.me ? getAv() : p.c % AVS.length]}" alt=""></div><div class="rn">${p.n.replace(/</g, '&lt;')}</div><div class="rv2">${fmt(p.v)}</div></div>`;
  $('rlist').innerHTML = info + list.slice(0, 100).map(rowH).join('') + '<div class="rnote">' + (loading ? 'Sıralama yükleniyor…' : live ? (lvk ? 'Gerçek oyuncular · bitirilen bölüm sayısı' : 'Gerçek oyuncular · her hafta yenilenir') : CLOUD ? 'Bağlantı yok · örnek oyuncular gösteriliyor' : 'Örnek oyuncular') + '</div>'; $('rme').innerHTML = myRank > 10 ? rowH(meRow) : '';
  $('rprof').innerHTML = `<img src="${AVS[getAv()]}" alt="">`; $('rprof').style.background = avBg(getAv());
  document.querySelectorAll('#rank .tab').forEach(t => t.classList.toggle('on', t.dataset.k === rankKind)); showLayer('rank');
  if (!getName() && !$('nmbox').classList.contains('on')) askName(true); else if (wkPending) wkShowPending();
  const me = $('rlist').querySelector('.me'); $('rlist').scrollTop = 0; if (me && !wk) $('rlist').scrollTop = Math.max(0, me.offsetTop - 260);
}
$('rprof').addEventListener('click', () => { ui(); askName(false); });
$('rme').addEventListener('click', () => { ui(); askName(false); });
$('rlist').addEventListener('click', e => { if (e.target.closest('.row.me')) { ui(); askName(false); } });
$('ranklink').addEventListener('click', () => { ui(); openRank('wk'); });
$('rback').addEventListener('click', () => { ui(); toMenu(); });
document.querySelectorAll('#rank .tab').forEach(t => t.addEventListener('click', () => { ui(); openRank(t.dataset.k); }));
$('cd-no').addEventListener('click', () => { ui(); $('cdbox').classList.remove('on'); });
$('cd-ok').addEventListener('click', () => { ui(); const b = $('cd-ok'); b.disabled = true; cloudRestore($('cd-in').value).then(() => { say('İlerleme geri yüklendi'); setTimeout(() => location.reload(), 700); }).catch(e => { b.disabled = false; say(e && e.message === 'kod' ? 'Kod 8 karakter olmalı' : 'Bu kodla kayıt bulunamadı'); }); });
/* ---------- günlük görevler + giriş ödülü ---------- */
const DQ_POOL = [
  { k: 'kills', t: n => n + ' kristal kır', g: [40, 60, 90], r: 30 },
  { k: 'wins', t: n => n + ' bölüm bitir', g: [1, 2, 3], r: 40 },
  { k: 'combo', t: n => 'Tek turda ' + n + ' kombo yap', g: [8, 12, 16], r: 35, max: 1 },
  { k: 'boss', t: n => n + ' patron yen', g: [1, 2], r: 45 },
  { k: 'score', t: n => 'Sonsuz modda ' + n + ' puan yap', g: [600, 1000, 1500], r: 40, max: 1 },
  { k: 'stars', t: n => n + ' yıldız topla', g: [3, 5, 6], r: 40 },
  { k: 'plays', t: n => n + ' tur oyna', g: [3, 5], r: 25 },
  { k: 'pickups', t: n => n + ' güçlendirici topla', g: [3, 5], r: 30 },
  { k: 'tri', t: () => 'Bir bölümü 3 yıldızla bitir', g: [1], r: 50 }];
let DQ = null;
function dqRoll(){
  const d = dayKey(); if (DQ && DQ.d === d) return DQ;
  try { DQ = JSON.parse(localStorage.getItem('prz2-dq')); } catch (e) { DQ = null; }
  if (DQ && DQ.d === d) return DQ;
  const r = mb(d.split('-').reduce((a, b) => a * 37 + +b, 7)), pool = DQ_POOL.slice(), list = [];
  for (let i = 0; i < 3; i++){ const t = pool.splice(Math.floor(r() * pool.length), 1)[0]; list.push({ k: t.k, g: t.g[Math.floor(r() * t.g.length)], p: 0, c: 0 }); }
  DQ = { d, list, b: 0 }; dqSave(); return DQ;
}
const dqSave = () => localStorage.setItem('prz2-dq', JSON.stringify(DQ));
const dqDef = k => DQ_POOL.find(t => t.k === k);
function dq(k, n){
  if (state !== 'play') return; dqRoll(); let hit = false;
  for (const q of DQ.list){ if (q.k !== k || q.p >= q.g) continue; const was = q.p; q.p = dqDef(k).max ? Math.max(q.p, n) : q.p + n; if (q.p >= q.g){ q.p = q.g; hit = true; } if (q.p !== was) dqSave(); }
  if (hit){ addText(W / 2, TY - 190 * S, 'Günlük Görev Tamam!', '#6ee07a', 28); sfx('level_up', .6); dqDot(); }
}
const dqDone = () => dqRoll().list.filter(q => q.c).length;
const dqClaimable = () => { dqRoll(); return DQ.list.some(q => !q.c && q.p >= q.g) || (!DQ.b && DQ.list.every(q => q.c)); };
function dqDot(){ const el = $('rquest'); if (el) el.classList.toggle('ready', dqClaimable()); const l = $('rq-l'); if (l) l.textContent = 'Görev ' + dqDone() + '/3'; }
const BONUS_COIN = 75;
function openDq(){
  dqRoll(); const all = DQ.list.every(q => q.c);
  $('q-list').innerHTML = DQ.list.map((q, i) => { const d = dqDef(q.k), ok = q.p >= q.g, pc = Math.round(q.p / q.g * 100);
    return `<div class="qrow${q.c ? ' cl' : ''}"><div class="qt"><b>${d.t(q.g.toLocaleString(window.PRZ_LOCALE))}</b><div class="qbar"><i style="width:${pc}%"></i><span>${q.p.toLocaleString(window.PRZ_LOCALE)}/${q.g.toLocaleString(window.PRZ_LOCALE)}</span></div></div>` +
      (q.c ? '<div class="qok">✓</div>' : ok ? `<button class="qget" data-i="${i}"><img src="ui-coin.svg" alt="">+${d.r}</button>` : `<div class="qrw"><img src="ui-coin.svg" alt="">${d.r}</div>`) + '</div>'; }).join('');
  $('q-bonus').className = 'qbonus' + (DQ.b ? ' cl' : all ? ' go' : '');
  $('q-bonus').innerHTML = `<div class="qt"><b>Hepsini bitir, bonus kazan</b><small>${BONUS_COIN} Para + Üçlü Işın</small></div>` + (DQ.b ? '<div class="qok">✓</div>' : all ? '<button class="qget" id="q-bget">Al</button>' : `<div class="qrw">${dqDone()}/3</div>`);
  const o = QUESTS.find(q => !Q.done[q.id]); $('q-old').textContent = o ? 'Işın rengi görevi: ' + o.text + ' · ' + Math.min(qProg(o), o.goal) + '/' + o.goal : 'Tüm ışın renkleri görevleri tamam';
  dcRender(); $('qbox').classList.add('on'); dqDot();
}
$('rquest').addEventListener('click', () => { ui(); openDq(); });
$('q-x').addEventListener('click', () => { ui(); $('qbox').classList.remove('on'); });
$('qbox').addEventListener('click', e => {
  const b = e.target.closest('.qget'); if (!b) return; ui(); dqRoll();
  if (b.id === 'q-bget'){ if (!DQ.b && DQ.list.every(q => q.c)){ DQ.b = 1; dqSave(); setCoins(COINS + BONUS_COIN); GIFT.t.triple++; giftSave(); sfx('gem', .7); say('Bonus: ' + BONUS_COIN + ' Para + Üçlü Işın'); } }
  else { const q = DQ.list[+b.dataset.i]; if (q && !q.c && q.p >= q.g){ q.c = 1; stBump('q', 1); dqSave(); setCoins(COINS + dqDef(q.k).r); sfx('gem', .7); } }
  openDq();
});
/* giriş ödülü: 7 günlük seri, kaçırırsan başa döner */
const LG_R = [20, 30, 40, 60, 80, 100, 150];
let LG = { last: '', n: 0 }; try { LG = Object.assign(LG, JSON.parse(localStorage.getItem('prz2-login'))); } catch (e) {}
const lgReady = () => LG.last !== dayKey();
const lgIdx = () => { const y = new Date(); y.setDate(y.getDate() - 1); return LG.last === dayKey(y) ? LG.n % 7 : 0; };
function openLogin(){
  const ready = lgReady(), idx = ready ? lgIdx() : Math.max(0, (LG.n - 1) % 7), streak = idx + 1, tk = i => ready ? i < idx : i <= idx;
  $('lg-grid').innerHTML = LG_R.map((c, i) => `<div class="lgd${tk(i) ? ' got' : i === idx ? ' now' : ''}${!ready && i === idx + 1 ? ' nxt' : ''}${i === 6 ? ' big' : ''}"><em>${i + 1}. gün</em><img src="${i === 6 ? 'pw-beam.webp' : 'ui-coin.svg'}" alt=""><b>${c}</b>${tk(i) ? '<s>✓</s>' : ''}</div>`).join('');
  $('lg-d').textContent = ready ? (idx === 0 ? 'Her gün gir, ödülün büyüsün!' : streak + '. gün üst üste. Seriyi bozma!') : 'Bugünkü ödülünü aldın. Yarın ' + LG_R[(idx + 1) % 7] + ' Para' + ((idx + 1) % 7 === 6 ? ' + Üçlü Işın + Kalkan' : '') + ' seni bekliyor!';
  $('lg-ok').textContent = ready ? 'Ödülü Al' : 'Tamam'; $('lg-2x').style.display = ready ? '' : 'none'; $('lgbox').classList.add('on'); lgDot();
}
function lgDot(){ const b = $('rlogin'); if (b) b.classList.toggle('ready', lgReady()); const l = $('rl-l'); if (l) l.textContent = lgReady() ? 'Seri' : (LG.n % 7 || 7) + '. gün'; }
$('rlogin').addEventListener('click', () => { ui(); openLogin(); });
$('rgift').addEventListener('click', () => { ui(); openGift(); });
function lgClaim(mult){
  const idx = lgIdx(), c = LG_R[idx] * mult;
  LG = { last: dayKey(), n: idx + 1 }; localStorage.setItem('prz2-login', JSON.stringify(LG)); stBump('d', idx + 1, 1);
  setCoins(COINS + c); if (idx === 6){ GIFT.t.triple += mult; GIFT.t.shield += mult; giftSave(); } sfx('gem', .8); say('+' + c + ' Para' + (idx === 6 ? ' + Üçlü Işın + Kalkan' : ''));
  $('lgbox').classList.remove('on'); lgDot(); achCheck();
  if (window.PrizmaNotif){ if (NOTIF() === null) setTimeout(() => $('nfbox').classList.add('on'), 900); else if (NOTIF() === '1') notifSync(true, false); }
}
$('lg-ok').addEventListener('click', () => { if (!lgReady()){ ui(); $('lgbox').classList.remove('on'); return; } ui(); lgClaim(1); });
$('lg-2x').addEventListener('click', () => { if (!lgReady()) return; ui(); watchAd(() => lgClaim(2), () => {}); });
setTimeout(() => { if (lgReady() && state === 'menu' && !document.querySelector('.nmbox.on')) openLogin(); }, 3200);
dqRoll(); dqDot(); lgDot();

/* ---------- istatistik + başarımlar ---------- */
let ST = { k: 0, w: 0, b: 0, p: 0, c: 0, q: 0, d: 0 }; try { ST = Object.assign(ST, JSON.parse(localStorage.getItem('prz2-st'))); } catch (e) {}
let ACH = {}; try { ACH = JSON.parse(localStorage.getItem('prz2-ach')) || {}; } catch (e) {}
let stT = 0;
function stSave(){ localStorage.setItem('prz2-st', JSON.stringify(ST)); localStorage.setItem('prz2-ach', JSON.stringify(ACH)); }
function stBump(k, n, max){ const v = max ? Math.max(ST[k], n) : ST[k] + n; if (v === ST[k]) return; ST[k] = v; if (!stT) stT = setTimeout(() => { stT = 0; stSave(); }, 2500); }
const ACHS = [
  { id: 'k1', n: 'İlk Kırıklar', d: '100 kristal kır', g: 100, r: 30, v: () => ST.k },
  { id: 'k2', n: 'Kristal Avcısı', d: '1.000 kristal kır', g: 1000, r: 80, v: () => ST.k },
  { id: 'k3', n: 'Kristal Yok Edici', d: '10.000 kristal kır', g: 10000, r: 300, v: () => ST.k },
  { id: 'l1', n: 'Yolcu', d: '5 bölüm bitir', g: 5, r: 30, v: () => Math.max(0, LP.u - 1) },
  { id: 'l2', n: 'Kaşif', d: '25 bölüm bitir', g: 25, r: 80, v: () => Math.max(0, LP.u - 1) },
  { id: 'l3', n: 'Usta', d: '100 bölüm bitir', g: 100, r: 250, v: () => Math.max(0, LP.u - 1) },
  { id: 'b1', n: 'Patron Avcısı', d: '10 patron yen', g: 10, r: 80, v: () => ST.b },
  { id: 'c1', n: 'Kombo Ustası', d: 'Tek turda 30 kombo yap', g: 30, r: 80, v: () => ST.c },
  { id: 's1', n: 'Yıldız Toplayıcı', d: '50 yıldız topla', g: 50, r: 80, v: () => totalStars() },
  { id: 'e1', n: 'Sonsuz Yolcu', d: 'Sonsuz modda 5.000 puan yap', g: 5000, r: 100, v: () => best },
  { id: 'd1', n: 'Sadık Oyuncu', d: '7 gün üst üste gir', g: 7, r: 100, v: () => Math.max(ST.d, LG.n) },
  { id: 'q1', n: 'Görev Adamı', d: '20 günlük görev tamamla', g: 20, r: 100, v: () => ST.q }];
function achCheck(){
  let any = false;
  for (const a of ACHS){ if (!ACH[a.id] && a.v() >= a.g){ ACH[a.id] = 1; any = true; say('Başarım: ' + a.n); } }
  if (any){ stSave(); achDot(); }
}
const achReady = () => ACHS.filter(a => ACH[a.id] === 1).length;
const achDone = () => ACHS.filter(a => ACH[a.id]).length;
function achDot(){ const el = $('pf-ach'); if (el) el.classList.toggle('ready', achReady() > 0); const t = $('proflink'); if (t) t.classList.toggle('ready', achReady() > 0); }
function openAch(){
  achCheck();
  $('a-list').innerHTML = ACHS.map(a => { const v = Math.min(a.g, a.v()), ok = v >= a.g, st = ACH[a.id], pc = Math.round(v / a.g * 100);
    return `<div class="qrow${st === 2 ? ' cl' : ''}"><div class="qt"><b>${a.n}</b><small>${a.d}</small><div class="qbar"><i style="width:${pc}%"></i><span>${v.toLocaleString(window.PRZ_LOCALE)}/${a.g.toLocaleString(window.PRZ_LOCALE)}</span></div></div>` +
      (st === 2 ? '<div class="qok">✓</div>' : ok ? `<button class="qget" data-id="${a.id}"><img src="ui-coin.svg" alt="">+${a.r}</button>` : `<div class="qrw"><img src="ui-coin.svg" alt="">${a.r}</div>`) + '</div>'; }).join('');
  $('a-sum').textContent = achDone() + '/' + ACHS.length + ' başarım';
  $('abox').classList.add('on'); achDot();
}
$('a-x').addEventListener('click', () => { ui(); $('abox').classList.remove('on'); if ($('prof').classList.contains('on')) openProf(); });
$('abox').addEventListener('click', e => {
  const b = e.target.closest('.qget'); if (!b) return; ui(); const a = ACHS.find(x => x.id === b.dataset.id);
  if (a && ACH[a.id] === 1){ ACH[a.id] = 2; stSave(); setCoins(COINS + a.r); sfx('gem', .7); } openAch();
});
setInterval(() => { if (state !== 'play') achCheck(); }, 3000);

/* ---------- ayarlar + bildirim ---------- */
const NOTIF = () => localStorage.getItem('prz2-notif');
function notifSync(on, ask, cb){
  if (!window.PrizmaNotif){ cb && cb(false); return; }
  window.PrizmaNotif.sync(on, !lgReady(), !!ask, g => { cb && cb(g); });
}
function notifSet(on){
  if (!on){ localStorage.setItem('prz2-notif', '0'); notifSync(false, false); sRender(); return; }
  notifSync(true, true, g => { localStorage.setItem('prz2-notif', g ? '1' : '0'); if (!g) say('Bildirim izni verilmedi. Telefon ayarlarından açabilirsin'); sRender(); });
}
function sRender(){
  const rows = [['mus', 'Müzik', musicOn], ['sfx', 'Efekt sesleri', soundOn], ['vib', 'Titreşim', vibOn]];
  if (window.PrizmaNotif) rows.push(['ntf', 'Günlük hatırlatma', NOTIF() === '1']);
  $('s-list').innerHTML = rows.map(([k, t, on]) => `<button class="srow" data-k="${k}"><span>${t}</span><i class="sw${on ? ' on' : ''}"></i></button>`).join('') + `<button class="srow" data-k="lng"><span>${window.PRZ_LANG === 'tr' ? 'Dil / Language' : 'Language / Dil'}</span><b style="color:#2a1a90;font:700 16px Rubik,sans-serif">${window.PRZ_LANG === 'tr' ? 'English' : 'Türkçe'}</b></button>`;
  $('s-ver').textContent = 'Prizma ' + APP_VER;
}
function openSet(){ sRender(); $('sbox').classList.add('on'); }
$('s-x').addEventListener('click', () => { ui(); $('sbox').classList.remove('on'); });
$('s-list').addEventListener('click', e => {
  const b = e.target.closest('.srow'); if (!b) return; const k = b.dataset.k;
  if (k === 'mus'){ musicOn = !musicOn; localStorage.setItem('prz2-mus', musicOn ? 1 : 0); setMusic(); }
  else if (k === 'sfx'){ soundOn = !soundOn; localStorage.setItem('prz2-snd', soundOn ? 1 : 0); }
  else if (k === 'vib'){ vibOn = !vibOn; localStorage.setItem('prz2-vib', vibOn ? 1 : 0); if (vibOn) buzz(30); }
  else if (k === 'ntf'){ notifSet(NOTIF() !== '1'); return; }
  else if (k === 'lng'){ window.prizmaSetLang(window.PRZ_LANG === 'tr' ? 'en' : 'tr'); return; }
  setSnd(); unlock(); sRender(); if (soundOn) sfx('ui', .6);
});
$('nf-yes').addEventListener('click', () => { ui(); $('nfbox').classList.remove('on'); notifSet(true); });
$('nf-no').addEventListener('click', () => { ui(); $('nfbox').classList.remove('on'); localStorage.setItem('prz2-notif', '0'); });
setTimeout(() => { if (NOTIF() === '1') notifSync(true, false); }, 4000);

/* ---------- ana sayfada haftalık sıra ---------- */
let rkAt = 0;
function menuRank(){
  const el = $('tag'); if (!el) return;
  const base = 'Işını yönlendir, kristal dalgasını durdur.' + wevLine();
  if (!CLOUD || !getName() || WK.s <= 0){ el.innerHTML = base; return; }
  if (Date.now() - rkAt < 300000 && el.dataset.r){ el.innerHTML = base + '<br><b>' + el.dataset.r + '</b>'; return; }
  rkAt = Date.now();
  cloudBoard('wk').then(l => { const me = myCode(), n = 1 + l.filter(p => p.id !== me && p.v > WK.s).length; el.dataset.r = 'Haftalık sıran: ' + n + '.'; if (state === 'menu') el.innerHTML = base + '<br><b>' + el.dataset.r + '</b>'; }).catch(() => { rkAt = 0; });
}
setTimeout(menuRank, 3800);


/* ---------- günün meydan okuması: her gün herkese aynı bölüm, ilk tamamlayışta ödül + seri ---------- */
const dcKey = (off = 0) => { const d = new Date(Date.now() - off * 864e5); return d.getFullYear() + '-' + (d.getMonth() + 1) + '-' + d.getDate(); };
const dcLevel = () => { let h = 7; for (const ch of dcKey()) h = (h * 31 + ch.charCodeAt(0)) >>> 0; let n = 25 + h % 150; if (n % 5 === 0) n++; return n; };
let DC; try { DC = JSON.parse(localStorage.getItem('prz2-dc')) || {}; } catch (e) { DC = {} }
const dcSave = () => localStorage.setItem('prz2-dc', JSON.stringify(DC));
const dcDone = () => DC.d === dcKey();
const dcReward = () => 80 + Math.min(dcDone() ? DC.s || 0 : (DC.last === dcKey(1) ? DC.s || 0 : 0), 5) * 20;
let DCACT = false, DCPEND = false;
function dcWin(){
  if (dcDone()) return;
  const rw = dcReward(); DC.s = DC.last === dcKey(1) ? (DC.s || 0) + 1 : 1; DC.d = dcKey(); DC.last = dcKey(); dcSave(); earnCoins(rw);
  setTimeout(() => say('Günün meydan okuması tamam! +' + rw + ' para'), 1800);
}
function dcRender(){
  const el = $('q-dc'); if (!el) return;
  const done = dcDone(), s = DC.last === dcKey(1) || done ? DC.s || 0 : 0;
  el.className = 'qbonus' + (done ? ' cl' : ' go');
  el.innerHTML = `<div class="qt"><b>Günün Meydan Okuması</b><small>Bölüm ${dcLevel()} · +${dcReward()} Para${s ? ' · ' + s + ' günlük seri' : ''}</small></div>` + (done ? '<div class="qok">✓</div>' : '<button class="qget" id="dc-go">Oyna</button>');
}
$('q-dc').addEventListener('click', e => { if (!e.target.closest('#dc-go')) return; e.stopPropagation(); ui(); $('qbox').classList.remove('on'); lifeTick(); if (LIFE.n <= 0){ openNoLife(); return; } DCPEND = true; openPre(dcLevel(), 'menu'); });

/* ---------- ışın renkleri (kozmetik, para ile) ---------- */
const SKINS = [
  { id: 'def',  n: 'Klasik',      hue: null,   cost: 0 },
  { id: 'gold', n: 'Altın',       hue: 45,     cost: 400 },
  { id: 'emer', n: 'Zümrüt',      hue: 140,    cost: 400 },
  { id: 'pink', n: 'Pembe',       hue: 320,    cost: 600 },
  { id: 'ice',  n: 'Buz Mavisi',  hue: 205,    cost: 600 },
  { id: 'rain', n: 'Gökkuşağı',   hue: 'rain', cost: 1500 }
];
let SK; try { SK = JSON.parse(localStorage.getItem('prz2-skin')) || {}; } catch (e) { SK = {}; } SK.own = SK.own || {}; SK.sel = SK.sel || 'def';
const skSave = () => localStorage.setItem('prz2-skin', JSON.stringify(SK));
const skinHue = () => { const s = SKINS.find(x => x.id === SK.sel); return !s || s.hue == null ? null : s.hue === 'rain' ? (t * 80) % 360 : s.hue; };
const skinSvg = s => { const c = s.hue == null ? 'hsl(190,90%,62%)' : s.hue === 'rain' ? 'url(#g)' : `hsl(${s.hue},92%,60%)`; return 'data:image/svg+xml,' + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g"><stop offset="0" stop-color="#ff4d6d"/><stop offset=".35" stop-color="#ffd23a"/><stop offset=".65" stop-color="#3be0a0"/><stop offset="1" stop-color="#4d8dff"/></linearGradient></defs><rect x="6" y="6" width="52" height="52" rx="14" fill="#171a63" stroke="#ffd24a" stroke-width="3"/><rect x="28" y="12" width="8" height="40" rx="4" fill="${c}"/><rect x="28" y="12" width="8" height="40" rx="4" fill="#fff" opacity=".35" transform="scale(.4 1) translate(48 0)"/></svg>`); };
function skinRows(){
  return '<div class="shh">Işın Renkleri</div>' + SKINS.map(s => {
    const own = s.cost === 0 || SK.own[s.id], sel = SK.sel === s.id;
    const btn = sel ? '<button class="shb dis" data-act="sk_' + s.id + '">Seçili</button>' : own ? '<button class="shb" data-act="sk_' + s.id + '">Seç</button>' : `<button class="shb gold${COINS < s.cost ? ' dis' : ''}" data-act="sk_${s.id}">${COIN}${s.cost}</button>`;
    return `<div class="shc"><img src="${skinSvg(s)}" alt=""><div class="tx">${s.n}<small>${own ? 'Sahipsin' : 'Işın rengi'}</small></div>${btn}</div>`;
  }).join('');
}
function skinAct(id){
  const s = SKINS.find(x => x.id === id); if (!s) return;
  if (!(s.cost === 0 || SK.own[id])){ if (COINS < s.cost){ say('Yeterli paran yok'); return; } setCoins(COINS - s.cost); SK.own[id] = 1; say(s.n + ' ışın açıldı!'); }
  SK.sel = id; skSave();
}

/* ---------- haftalık etkinlik ---------- */
const WEVS = [
  { id: 'coin',   n: 'Çifte Para Haftası',  d: 'Bölüm ödülleri 2 katı' },
  { id: 'beam',   n: 'Üçlü Işın Haftası',   d: 'Hep 3 ışınla oyna' },
  { id: 'shield', n: 'Kalkan Haftası',      d: 'Her bölüme kalkanla başla' }
];
const WGOAL = 5, WPRIZE = 150;
const wevWeek = () => Math.floor((Date.now() / 86400000 + 3) / 7);       // pazartesi başlar
const wevId = () => WEVS[wevWeek() % WEVS.length].id;
let WEV; try { WEV = JSON.parse(localStorage.getItem('prz2-wev')) || {}; } catch (e) { WEV = {} } if (WEV.w !== wevWeek()) WEV = { w: wevWeek(), n: 0, c: 0 };
const wevSave = () => localStorage.setItem('prz2-wev', JSON.stringify(WEV));
function wevLine(){
  if (WEV.w !== wevWeek()){ WEV = { w: wevWeek(), n: 0, c: 0 }; wevSave(); }
  const e = WEVS[wevWeek() % WEVS.length];
  return '<br><b class="wev">' + tr(e.n) + (WEV.c ? ' · ' + tr('Ödül alındı') : ' · ' + Math.min(WEV.n, WGOAL) + '/' + WGOAL) + '</b>';
}
function wevWin(){
  if (WEV.w !== wevWeek()) WEV = { w: wevWeek(), n: 0, c: 0 };
  WEV.n++; if (WEV.n >= WGOAL && !WEV.c){ WEV.c = 1; earnCoins(WPRIZE); setTimeout(() => say('Haftalık hedef tamam! +' + WPRIZE + ' para'), 1800); } wevSave();
}

/* ---------- ilk oyun rehberi ---------- */
let coachSt = +localStorage.getItem('prz2-coach') || 0, coachT = 0;
const coachSay = (s, ms) => { const tt = $('toast'); tt.textContent = s; tt.style.opacity = 1; clearTimeout(coachSay.h); coachSay.h = setTimeout(() => { tt.style.opacity = 0; }, ms); };
setInterval(() => {
  if (coachSt >= 4 || state !== 'play' || mode !== 'level' || curLv > 2) { if (state !== 'play') coachT = 0; return; }
  coachT += .3;
  if (coachSt === 0 && moved && seen){ coachSt = 1; coachT = 0; coachSay('Işını kristallere doğru yönlendir', 4500); }
  else if (coachSt === 1 && kills >= 1){ coachSt = 2; coachT = 0; coachSay('Harika! Kristaller çekirdeğe ulaşmasın', 3500); }
  else if (coachSt === 2 && (kills >= 4 || coachT > 9)){ coachSt = 3; coachT = 0; coachSay('Peş peşe vurursan ışın sayısı artar', 3800); }
  else if (coachSt === 3 && coachT > 5){ coachSt = 4; }
  else return;
  localStorage.setItem('prz2-coach', coachSt);
}, 300);

/* ---------- skor kartı paylaş ---------- */
async function shareCard(){
  const lv = mode === 'level' ? curLv : 0, c = document.createElement('canvas'); c.width = 1080; c.height = 1350; const x = c.getContext('2d');
  const g = x.createLinearGradient(0, 0, 0, 1350); g.addColorStop(0, '#2a1a90'); g.addColorStop(1, '#0d0f3d'); x.fillStyle = g; x.fillRect(0, 0, 1080, 1350);
  for (let i = 0; i < 70; i++){ x.fillStyle = `rgba(255,255,255,${Math.random() * .5})`; x.beginPath(); x.arc(Math.random() * 1080, Math.random() * 1350, Math.random() * 3 + 1, 0, 7); x.fill(); }
  x.textAlign = 'center'; x.lineJoin = 'round';
  const tx = (s, y, px, col) => { s = tr(s); x.font = `900 ${px}px Baloo, Rubik, sans-serif`; x.lineWidth = px * .2; x.strokeStyle = '#1a1470'; x.strokeText(s, 540, y); x.fillStyle = col; x.fillText(s, 540, y); };
  tx('PRİZMA', 300, 190, '#ffffff'); { const bar = x.createLinearGradient(190, 0, 890, 0); ['#ff4d6d', '#ffd23a', '#3be0a0', '#4d8dff', '#9b6dff'].forEach((c, k) => bar.addColorStop(k / 4, c)); x.fillStyle = bar; x.fillRect(190, 350, 700, 14); }
  tx(lv ? 'Bölüm ' + lv : 'Sonsuz Mod', 640, 96, '#ffd45e'); tx(String(score), 960, 230, '#ffffff'); tx('PUAN', 1040, 56, '#9ff3ff');
  tx('En iyi kombo: ' + maxCombo, 1130, 58, '#ffffff'); tx('Sen geçebilir misin?', 1260, 62, '#ffd45e');
  const txt = tr((lv ? `Prizma Bölüm ${lv}: ` : 'Prizma: ') + `${score} puan yaptım! Sen geçebilir misin?`), url = 'https://apps.apple.com/app/prizma';
  let blob = null; try { blob = await new Promise(r => c.toBlob(r, 'image/png')); } catch (e) {}
  try {
    const f = blob && new File([blob], 'prizma.png', { type: 'image/png' });
    if (f && navigator.canShare && navigator.canShare({ files: [f] })) await navigator.share({ files: [f], text: txt });
    else if (navigator.share) await navigator.share({ title: 'Prizma', text: txt });
    else { await navigator.clipboard.writeText(txt); say('Kopyalandı!'); }
  } catch (e) {}
}

/* ---------- günlük hediye ---------- */
const GI = { coin50: ['50 Para', '<img src="ui-coin.svg" alt="">'], coin100: ['100 Para', '<img src="ui-coin.svg" alt="">'], life: ['+1 Can', '<img src="ic-heart.webp" alt="">'], triple: ['Üçlü Işın', '<img src=\"pw-beam.webp\" alt=\"\">'], shield: ['Kalkan', '<img src=\"ui-shield.webp\" alt=\"\">'], revive: ['Devam Hakkı', '<img src=\"ic-heart.webp\" alt=\"\">'] };
const giftReady = () => GIFT.day !== dayKey();
function giftDot(){ $('shoplink').classList.toggle('ready', giftReady()); const r = $('rgift'); if (r) r.classList.toggle('ready', giftReady()); }
function openGift(){
  const claimed = !giftReady(); let html = ''; for (let i = 0; i < 9; i++) html += `<button class="gcard${claimed ? ' dim' : ''}" data-i="${i}">?</button>`;
  $('gcards').innerHTML = html; showLayer('gift');
  $('gmsg').textContent = claimed ? 'Bugünkü hediyeni aldın. Yarın tekrar gel!' : 'Kartını seç ve ödülünü al!';
}
$('gcards').addEventListener('click', e => {
  const c = e.target.closest('.gcard'); if (!c || !giftReady()) return; ui();
  const bag = ['coin50', 'coin50', 'coin100', 'life', 'triple', 'shield', 'revive', 'coin50', 'life'].sort(() => Math.random() - .5), won = bag[+c.dataset.i];
  GIFT.day = dayKey(); if (won === 'coin50') earnCoins(50); else if (won === 'coin100') earnCoins(100); else if (won === 'life'){ lifeAdd(1); renderHearts(); } else GIFT.t[won]++; giftSave(); giftDot();
  document.querySelectorAll('#gcards .gcard').forEach((el, i) => { const k = bag[i]; el.innerHTML = GI[k][1] + GI[k][0]; el.classList.add('flip'); if (el !== c) el.classList.add('dim'); });
  $('gmsg').textContent = GI[won][0] + ' kazandın!' + (GIFT.t[won] !== undefined && /^(triple|shield|revive)$/.test(won) ? ' Bölüm başında seçebilirsin.' : '');
});

$('gclose').addEventListener('click', () => { ui(); toMenu(); });
const noAds = () => localStorage.getItem('prz2-noads') === '1';
function say(t){ const tt = $('toast'); tt.textContent = t; tt.style.opacity = 1; setTimeout(() => tt.style.opacity = 0, 2400); }
function grantNoAds(){ localStorage.setItem('prz2-noads', '1'); syncNoAds(); say('Reklamlar kaldırıldı. Teşekkürler!'); }
window.PrizmaGrantNoAds = grantNoAds;
function payOK(){ return !!(window.PrizmaPay && window.PrizmaPay.buy); }
function syncNoAds(){ const b = $('noadsbtn'); if (b){ if (payOK()) b.style.removeProperty('display'); else b.style.setProperty('display', 'none', 'important'); b.classList.toggle('own', noAds()); const l = b.querySelector('.lb'); if (l) l.textContent = noAds() ? '★ Aktif' : 'Reklamsız'; } }
function watchAd(ok, no){
  if (noAds()){ ok(); return; }
  if (window.PrizmaAds && window.PrizmaAds.rewarded && navigator.onLine === false){ const tt = $('toast'); tt.textContent = 'Reklam için internet gerekli'; tt.style.opacity = 1; setTimeout(() => tt.style.opacity = 0, 2200); no && no(); return; }
  if (window.PrizmaAds && window.PrizmaAds.rewarded){ window.PrizmaAds.rewarded(g => g ? ok() : no && no()); return; }
  const el = $('ad'); el.classList.add('on'); let n = 3; $('ad-n').textContent = n;
  const iv = setInterval(() => { n--; $('ad-n').textContent = n; if (n <= 0){ clearInterval(iv); el.classList.remove('on'); ok(); } }, 1000);
}
/* ---------- bölüm başlangıç kartı ---------- */
let preN = 1, preFrom = 'menu';
const SLOTS = [['triple', 'Üçlü Işın', 'pw-beam.webp'], ['shield', 'Kalkan', 'ui-shield.webp'], ['revive', 'Devam Hakkı', 'ic-heart.webp']];
const PRICE = { triple: 30, shield: 30, revive: 40 };
function renderSlots(){
  $('p-slots').innerHTML = SLOTS.map(([k, nm, ic]) => { const c = GIFT.t[k] || 0;
    return `<button class="slot${PRE.sel[k] ? ' sel' : ''}" data-k="${k}"><div class="tile"><img src="${ic}" alt="">${c > 0 ? `<span class="bdg">${c}</span>` : '<span class="bdg pl"><img src="ic-plus.webp" alt=""></span>'}</div><div class="nm">${nm}</div>${c > 0 ? '' : adLeft(k) ? '<div class="pr free"><span>Ücretsiz</span></div>' : `<div class="pr"><img src="ui-coin.svg" alt="">${PRICE[k]}</div>`}</button>`; }).join('');
}
function openPre(n, from){
  DCACT = DCPEND; DCPEND = false;
  state = 'menu'; preN = clamp(n, 1, NLV); if (from) preFrom = from; const L = lvCfg(preN); PRE.sel = {};
  $('p-t').innerHTML = 'Bölüm<span class="lvn' + (preN > 9999 ? ' l5' : '') + '">' + preN + '</span>'; $('p-d').className = 'pdiff d' + L.diff; $('p-d').querySelector('span').textContent = DIFFN[L.diff];
  $('p-g').textContent = L.boss ? 'Patron' : L.goal; $('p-g').style.fontSize = ''; $('pre').classList.toggle('boss', !!L.boss);
  $('p-note').textContent = L.diff >= 2 ? 'Zor bir bölüm. Güçlendirici kullanmanı öneririz!' : L.tag ? 'Bu bölümde: ' + L.tag : '';
  renderSlots(); showLayer('pre');
}
$('p-slots').addEventListener('click', e => {
  const b = e.target.closest('.slot'); if (!b) return; const k = b.dataset.k; ui();
  if ((GIFT.t[k] || 0) > 0){ PRE.sel[k] = !PRE.sel[k]; renderSlots(); }
  else openBuy(k);
});
const BDESC = { triple: 'Bölüm başında 3 ışınla başla', shield: 'Bölüm başında kalkanla başla', revive: 'Düşersen kaldığın yerden devam et' };
let BUYK = null;
function openBuy(k){
  BUYK = k; const s = SLOTS.find(x => x[0] === k);
  $('buy-ic').src = s[2]; $('buy-t').textContent = s[1]; $('buy-d').textContent = BDESC[k] || '';
  $('buy-ad').style.display = adLeft(k) ? '' : 'none'; $('buy-ad').classList.toggle('gone', !adLeft(k));
  const ok = COINS >= PRICE[k];
  $('buy-coin').classList.toggle('no', !ok); $('buy-lab').innerHTML = ok ? '<b id="buy-p">' + PRICE[k] + '</b> ile Satın Al' : '<b id="buy-p">' + PRICE[k] + '</b> · Para Yetmiyor';
  $('buy-bal').textContent = COINS; $('buybox').classList.add('on');
}
$('buy-x').addEventListener('click', () => { ui(); $('buybox').classList.remove('on'); });
$('buy-ad').addEventListener('click', () => { const k = BUYK; ui(); $('buybox').classList.remove('on'); watchAd(() => { adUse(k); GIFT.t[k] = (GIFT.t[k] || 0) + 1; PRE.sel[k] = true; giftSave(); renderSlots(); }); });
$('buy-coin').addEventListener('click', () => { const k = BUYK; ui();
  if (COINS >= PRICE[k]){ $('buybox').classList.remove('on'); setCoins(COINS - PRICE[k]); GIFT.t[k] = (GIFT.t[k] || 0) + 1; PRE.sel[k] = true; giftSave(); renderSlots(); say('-' + PRICE[k] + ' para'); }
  else { $('buybox').classList.remove('on'); say('Yetersiz para'); openShop(); } });
$('p-go').addEventListener('click', () => { ui(); lifeTick(); if (LIFE.n <= 0){ openNoLife(); return; } startLevel(preN); });
$('pclose').addEventListener('click', () => { ui(); if (preFrom === 'menu') toMenu(); else openMap(); });
function refreshMenu(){ giftDot(); menuRank();
  const u = Math.min(NLV, LP.u); $('play').textContent = 'Bölüm ' + u;
  { dqDot(); const sn = streakText(); }
  const n = streakText(); $('cont').textContent = totalStars() ? `Bölüm ${u} · ${totalStars()} yıldız` + (n >= 2 ? ` · ${n} günlük seri` : '') : `Bölüm ${u}` + (n >= 2 ? ` · ${n} günlük seri` : '');
}
const STAR = '<s></s>';
const WIN = 6; let mapW0 = 0;
function openMap(from){
  const box = $('mscroll'), u = Math.min(NLV, LP.u), cw = Math.floor((u - 1) / 10);
  mapW0 = from != null ? from : clamp(cw - 1, 0, NW - WIN); let html = '';
  { const cur = clamp(cw - 1, 0, NW - WIN); if (Math.abs(cur - mapW0) >= WIN) html += `<button class="ghost mmore" data-w="${cur}">Bölüm ${u}'e Git</button>`; }
  if (mapW0 > 0) html += `<button class="ghost mmore" data-w="${Math.max(0, mapW0 - WIN)}">▲ Önceki Dünyalar</button>`;
  for (let c = mapW0; c < Math.min(NW, mapW0 + WIN); c++){
    html += `<div class="chap"><span><b>${c + 1}.</b> ${worldName(c)}</span></div><div class="grid">`;
    for (let i = 1; i <= 10; i++){
      const n = c * 10 + i, s = LP.s[n] || 0, lock = n > LP.u, cur = n === u && !s;
      html += `<button class="node${n % 5 === 0 ? ' boss' : ''}${lock ? ' lock' : ''}${cur ? ' cur' : ''}${!lock && s > 0 && s < 3 ? ' retry' : ''}${n > 999 ? ' big' : ''}${n > 9999 ? ' big5' : ''}" data-n="${n}">${lock ? '' : n}${lock ? '<img class="lk" src="ic-lock.webp" alt="">' : ''}${s ? `<span class="ns">${[1, 2, 3].map(k => `<s class="${k <= s ? '' : 'o'}"></s>`).join('')}</span>` : ''}</button>`;
    }
    html += '</div>';
  }
  if (mapW0 + WIN < NW) html += `<button class="ghost mmore" data-w="${Math.min(NW - WIN, mapW0 + WIN)}">▼ Sonraki Dünyalar</button>`;
  box.innerHTML = html; $('mst').textContent = `${totalStars()}/${NLV * 3}`; showLayer('map'); box.scrollTop = 0;
  const cur = box.querySelector('.cur'); if (cur && cur.offsetTop > 420) box.scrollTop = cur.offsetTop - 260;
}
function tabCur(){ const m = { maplink: 'map', ranklink: 'rank', homelink: 'menu', shoplink: 'shop', proflink: 'prof' }; for (const k in m) $(k).classList.toggle('cur', $(m[k]).classList.contains('on') || (k === 'shoplink' && $('gift').classList.contains('on'))); }
new MutationObserver(tabCur).observe(document.body, { subtree: true, attributes: true, attributeFilter: ['class'] });
function showLayer(id){ coinGo();  for (const l of ['map', 'rank', 'gift', 'pre', 'shop', 'prof']) $(l).classList.toggle('on', l === id); $('menu').classList.remove('on'); $('win').classList.remove('on'); $('over').classList.remove('on'); }
function toMenu(){ coinGo(); $('pre').classList.remove('on'); $('map').classList.remove('on'); $('rank').classList.remove('on'); $('gift').classList.remove('on'); $('shop').classList.remove('on'); $('prof').classList.remove('on'); $('win').classList.remove('on'); $('over').classList.remove('on'); $('menu').classList.add('on'); mode = 'endless'; LV = null; lvlUI(); document.body.classList.remove('playing'); state = 'menu'; reset(); state = 'menu'; refreshMenu(); $('hud').style.opacity = 0; $('scorebox').style.opacity = 0; $('snd').classList.remove('on'); setMusic(); }
$('mscroll').addEventListener('click', e => { const m = e.target.closest('.mmore'); if (m){ ui(); openMap(+m.dataset.w); return; } const b = e.target.closest('.node'); if (b && !b.classList.contains('lock')){ ui(); openPre(+b.dataset.n, 'map'); } });
$('mback').addEventListener('click', () => { ui(); toMenu(); });
$('maplink').addEventListener('click', () => { ui(); openMap(); });
$('shoplink').addEventListener('click', () => { ui(); openShop(); });
$('mode-lv').addEventListener('click', () => { ui(); $('modebox').classList.remove('on'); openPre(Math.min(NLV, LP.u), 'menu'); });
$('mode-en').addEventListener('click', () => { ui(); $('modebox').classList.remove('on'); startEndless(); });
$('mode-x').addEventListener('click', () => { ui(); $('modebox').classList.remove('on'); });
$('tomap').addEventListener('click', () => { ui(); $('over').classList.remove('on'); state = 'menu'; openMap(); });
$('wmap').addEventListener('click', () => { ui(); $('win').classList.remove('on'); state = 'menu'; openMap(); });
$('wmenu').addEventListener('click', () => { ui(); toMenu(); });
$('omenu').addEventListener('click', () => { ui(); toMenu(); });
$('wagain').addEventListener('click', () => { ui(); if (DCACT) DCPEND = true; openPre(curLv, DCACT ? 'menu' : 'map'); });
let adTick = 0; function maybeInterstitial(){ if (noAds()) return; const c = window.PRIZMA_ADS_CFG; if (c && window.PrizmaAds && window.PrizmaAds.interstitial && ++adTick % c.interstitialEvery === 0) window.PrizmaAds.interstitial(); }
$('next').addEventListener('click', () => { ui(); maybeInterstitial(); if (DCACT){ DCACT = false; $('win').classList.remove('on'); toMenu(); } else if (curLv >= NLV){ $('win').classList.remove('on'); state = 'menu'; openMap(); } else openPre(curLv + 1, 'map'); });
$('play').addEventListener('click', () => { ui(); $('mode-lv').textContent = 'Bölüm ' + Math.min(NLV, LP.u); $('modebox').classList.add('on'); });
$('again').addEventListener('click', () => { maybeInterstitial(); if (mode === 'level'){ if (DCACT) DCPEND = true; openPre(curLv, DCACT ? 'menu' : 'map'); } else start(); });
$('rv-yes').addEventListener('click', acceptRevive); $('rv-no').addEventListener('click', declineRevive);
let overAt = 0; const _so = showOver; showOver = function(){ _so(); overAt = performance.now(); };
$('over').addEventListener('click', e => { if (state === 'over' && performance.now() - overAt > 600 && !e.target.closest('#share') && !e.target.closest('.gc')) $('again').click(); });
addEventListener('keydown', e => { if ((e.code === 'Space' || e.code === 'Enter') && state === 'over' && performance.now() - overAt > 400) $('again').click(); else if (e.code === 'Space' && state === 'won' && performance.now() - wonAt > 500) $('next').click(); else if (e.code === 'Space' && state === 'menu' && $('menu').classList.contains('on')) $('play').click(); else if (e.code === 'Space' && state === 'revive') acceptRevive(); });
$('share').addEventListener('click', () => shareCard());
function setSnd(){ const off = !soundOn && !musicOn; $('snd').classList.toggle('off', off); $('msnd').classList.toggle('off', off); }
$('snd').addEventListener('click', () => { const any = soundOn || musicOn; soundOn = musicOn = !any; localStorage.setItem('prz2-snd', soundOn ? 1 : 0); localStorage.setItem('prz2-mus', musicOn ? 1 : 0); setSnd(); unlock(); setMusic(); sfx('ui', .6) || tone(660, .08); });
setSnd();
$('quest').textContent = questText();
refreshMenu();

let paused = false, last = performance.now();
function setPause(v){ if (v && state !== 'play') return; paused = v; down = false; $('pausel').classList.toggle('on', v); if (!v) last = performance.now(); }
$('pausebtn').addEventListener('click', () => { ui(); setPause(true); });
$('pz-go').addEventListener('click', () => { ui(); setPause(false); });
$('pz-restart').addEventListener('click', () => { ui(); setPause(false); if (mode === 'level') startLevel(curLv); else startEndless(); });
$('pz-home').addEventListener('click', () => { ui(); setPause(false); toMenu(); });
document.addEventListener('visibilitychange', () => { if (document.hidden) setPause(true); });
addEventListener('keydown', e => { if (e.code === 'Escape') setPause(!paused); });
let avgMs = 16, lowQ = false;
function loop(now){
  if (cv.width < 2 || (innerWidth && (W !== innerWidth || H !== innerHeight))) resize();
  if (!(W > 0 && H > 0 && cv.width >= 2)) { last = now; requestAnimationFrame(loop); return; }
  window.__fr = (window.__fr || 0) + 1; // WebView henuz boyutlanmadi: bekle
  const raw = now - last; avgMs = avgMs * .96 + Math.min(raw, 100) * .04; if (!lowQ && t > 3 && avgMs > 30) lowQ = true;
  let dt = Math.min(.033, raw / 1000) * (state === 'dying' ? slow : 1); last = now;
  if (freeze > 0){ freeze -= dt; dt *= .08; }
  if (state === 'revive'){ reviveT -= Math.min(.033, raw / 1000); const n = Math.max(0, Math.ceil(reviveT)); if ($('rv-n').textContent != n && reviveT < 90) $('rv-n').textContent = n; if (reviveT <= 0) declineRevive(); }
  else if (!paused) step(dt);
  if (cv.width >= 2 && bc.width >= 1) { try { draw(); } catch (e) { if (!window.__drawErr) { window.__drawErr = 1; (window.__errs = window.__errs || []).push('draw: ' + (e && e.message)); } } }
  requestAnimationFrame(loop);
}
{ const sp = $('splash'), bar = sp.querySelector('.sbar i'), t0 = performance.now(); let n = 0;
  const done = () => { if (!sp.classList.contains('off')){ bar.style.width = '100%'; setTimeout(() => sp.classList.add('off'), 250); } };
  const poll = setInterval(() => { const k = (gemsOK ? 1 : 0) + (prismOK ? 1 : 0) + (orbOK ? 1 : 0) + (BGW[0].complete ? 1 : 0); bar.style.width = Math.max(8, k * 22 + Math.min(12, (performance.now() - t0) / 100)) + '%';
    if ((k >= 4 && performance.now() - t0 > 1300) || performance.now() - t0 > 4000){ clearInterval(poll); done(); } }, 120);
  if (DEMO) sp.classList.add('off'); }
reset(); state = 'menu';
if (DEMO){ const dn = +new URLSearchParams(location.search).get('demo'); if (dn) startLevel(dn); else start(); }
requestAnimationFrame(loop);
window.__p = {  startLevel, wave: spawnWave, get bstreak(){ return bstreak; }, set bstreak(v){ bstreak = v; }, get beamN(){ return beamN(); }, addText: (s, c) => addText(W / 2, BY - 150 * S, s, c, 30), say, get LP(){ return LP; }, get mode(){ return mode; }, get lowQ(){ return lowQ; }, get Q(){ return Q; }, acceptRevive, get state(){ return state; }, get score(){ return score; }, get kills(){ return kills; }, get en(){ return en; }, get firing(){ return firing; }, hold(v){ down = v; }, get tier(){ return tier; }, set tier(v){ tier = v; }, drop(ty){ pickups.push({ x: W / 2 + 40, y: 300, ty, ph: 0, life: 0 }); }, get core(){ return core; }, set core(v){ core = v; }, get revTok(){ return revTok; }, set revTok(v){ revTok = v; }, get gift(){ return GIFT; }, get revived(){ return revived; }, get shieldN(){ return shieldN; }, set shieldN(v){ shieldN = v; }, get inv(){ return inv; }, get power(){ return power; }, set power(v){ power = v; }, start, spawn, die, setAim: (x, y) => { aim = { x, y }; moved = true; }, get enemies(){ return enemies; } };
$('noadsbtn').addEventListener('click', () => { ui(); if (noAds()){ say('Reklamsız sürüm aktif'); return; } if (window.PrizmaPay && window.PrizmaPay.buy) window.PrizmaPay.buy('noads', okk => { if (okk) grantNoAds(); else say('Satın alma tamamlanmadı'); }); else say('Satın alma çok yakında açılıyor'); });
syncNoAds();
$('msnd').addEventListener('click', () => { ui(); openSet(); });
$('homelink').addEventListener('click', () => { ui(); if (!$('menu').classList.contains('on')) toMenu(); });

setSnd();

/* ---------- mağaza ---------- */
const COIN = '<img src="ui-coin.svg" alt="">';
function openShop(){ renderShop(); showLayer('shop'); }
function renderShop(){
  renderCoins(); const S = window.PRIZMA_SHOP || { packs: [], noads: '' }, full = LIFE.n >= LIFE_MAX;
  const row = (ic, t, sub, btn) => `<div class="shc"><img src="${ic}" alt=""><div class="tx">${t}<small>${sub}</small></div>${btn}</div>`;
  const adb = (act, k) => adLeft(k) ? `<button class="shb" data-act="${act}">▶ Ücretsiz</button>` : null;
  const cb = (act, cost, extra) => `<button class="shb gold${COINS < cost || (extra === 'dis') ? ' dis' : ''}" data-act="${act}">${COIN}${cost}</button>`;
  let html = `<div class="shc gf"><img src="ic-gift.webp" alt=""><div class="tx">Günlük Hediye<small>${giftReady() ? 'Bugünkü hediyen seni bekliyor!' : 'Yarın yeni hediye gelecek'}</small></div><button class="shb${giftReady() ? '' : ' dis'}" data-act="gift">${giftReady() ? 'Al' : 'Alındı'}</button></div><div class="shh">Canlar</div>`;
  html += row('ui-heart.webp', '+1 Can', adLeft('life') ? 'Günde 1 kez reklamla ücretsiz' : 'Bugünkü ücretsiz hak bitti', full ? cb('life1', 40, 'dis') : (adb('adlife', 'life') || cb('life1', 40)));
  html += row('ui-heart.webp', 'Tüm Canlar', 'Hepsini doldur', cb('lifeall', 120, full ? 'dis' : ''));
  html += '<div class="shh">Güçlendiriciler</div>';
  html += [['triple', 'pw-beam.webp', 'Üçlü Işın'], ['shield', 'ui-shield.webp', 'Kalkan'], ['revive', 'ic-heart.webp', 'Devam Hakkı']].map(([k, ic, nm]) => row(ic, nm, adLeft(k) ? 'Günde 1 kez reklamla ücretsiz' : 'Bölüm başında kullan', adb('adp_' + k, k) || cb('p_' + k, PRICE[k]))).join('');
  html += '<div class="shh">Ücretsiz</div>' + row('ui-coin.svg', '+25 Para', adLeft('coin') ? 'Günde 1 kez' : 'Yarın tekrar gel', '<button class="shb" data-act="adcoin">İzle</button>');
  if (payOK()) html += '<div class="shh">Para Paketleri</div>' + S.packs.map(p => row('ui-coin.svg', p.coins + ' Para', 'Daha fazla güçlendirici', `<button class="shb" data-act="buy:${p.id}:${p.coins}">${p.price}</button>`)).join('');
  if (!noAds() && payOK()) html += '<div class="shh">Özel</div>' + row('ui-noads.svg', 'Reklamları Kaldır', 'Reklamsız oyna', `<button class="shb" data-act="buy:noads:0">${S.noads}</button>`);
  html += skinRows();
  $('shoplist').innerHTML = html;
}
function buy(id, coins){
  if (window.PrizmaPay && window.PrizmaPay.buy) window.PrizmaPay.buy(id, ok => { if (!ok){ say('Satın alma tamamlanmadı'); return; } if (id === 'noads') grantNoAds(); else { setCoins(COINS + coins); say('+' + coins + ' para eklendi'); } renderShop(); });
  else say('Satın alma çok yakında açılıyor');
}
$('shoplist').addEventListener('click', e => {
  const b = e.target.closest('.shb'); if (!b) return; ui(); const a = b.dataset.act;
  if (a === 'gift'){ openGift(); return; }
  if (a === 'adlife'){ watchAd(() => { adUse('life'); lifeAdd(1); renderHearts(); say('+1 can'); renderShop(); }, () => {}); return; }
  else if (a.startsWith('adp_')){ const k = a.slice(4); watchAd(() => { adUse(k); GIFT.t[k] = (GIFT.t[k] || 0) + 1; giftSave(); say('Eklendi'); renderShop(); }, () => {}); return; }
  else if (a === 'life1'){ if (COINS >= 40 && LIFE.n < LIFE_MAX){ setCoins(COINS - 40); lifeAdd(1); renderHearts(); } }
  else if (a === 'lifeall'){ if (COINS >= 120 && LIFE.n < LIFE_MAX){ setCoins(COINS - 120); lifeAdd(LIFE_MAX); renderHearts(); } }
  else if (a.startsWith('p_')){ const k = a.slice(2), c = PRICE[k]; if (COINS >= c){ setCoins(COINS - c); GIFT.t[k] = (GIFT.t[k] || 0) + 1; giftSave(); say('Eklendi: ' + SLOTS.find(s => s[0] === k)[1]); } }
  else if (a === 'adcoin'){ if (!adLeft('coin')){ say('Bugünkü hak bitti'); return; } watchAd(() => { adUse('coin'); setCoins(COINS + 25); say('+25 para'); renderShop(); }, () => {}); return; }
  else if (a.startsWith('sk_')){ skinAct(a.slice(3)); }
  else if (a.startsWith('buy:')){ const [, id, c] = a.split(':'); buy(id, +c); return; }
  renderShop();
});
document.querySelectorAll('.coinchip:not(.st), .prow .coinchip').forEach(c => c.addEventListener('click', e => { if (e.target.closest('i')) return; ui(); openShop(); }));
$('rstreak').addEventListener('click', () => { ui(); openShop(); });
function dbl(btnId){ const b = $(btnId); b.disabled = true; watchAd(() => { const m = dblMult(), extra = lastReward * (m - 1); earnCoins(extra); const el = $(rewardId); el.querySelector('b').textContent = '+' + (lastReward * m); b.hidden = true; say('×' + m + ' para!'); }, () => { b.disabled = false; }); }
$('wdbl').addEventListener('click', () => { ui(); dbl('wdbl'); }); $('odbl').addEventListener('click', () => { ui(); dbl('odbl'); });
$('sback').addEventListener('click', () => { ui(); toMenu(); });
renderCoins();

function armUI(){ ['triple','shield'].forEach(k => { const b = $('pw-' + k); if (!b) return; b.classList.toggle('on', !!ARM[k] && state === 'play'); const n = b.querySelector('.pn'); if (n) n.textContent = GIFT.t[k] || 0; }); }
function usePower(k){
  if (state !== 'play' || !ARM[k] || !(GIFT.t[k] > 0)) return;
  GIFT.t[k]--; ARM[k] = false; giftSave();
  if (k === 'triple') power = 10; else { shieldN = 3; addText(W / 2, TY - 120 * S, 'Kalkan aktif', '#9ff3ff', 30); sfx('revive', .6, 1.2); }
  buzz([20,30,20]); armUI();
}
$('pw-triple').addEventListener('click', e => { e.stopPropagation(); usePower('triple'); });
$('pw-shield').addEventListener('click', e => { e.stopPropagation(); usePower('shield'); });
setInterval(() => { if (state !== 'play') { ['triple','shield'].forEach(k => { const b=$('pw-'+k); if (b) b.classList.remove('on'); }); } const rc = $('rvchip'); if (rc) rc.classList.toggle('on', state === 'play' && revTok && GIFT.t.revive > 0 && !revived); }, 250);
/* ---------- profil ---------- */
function openProf(){
  const n = getName() || 'Oyuncu', a = getAv(), st = (() => { try { return JSON.parse(localStorage.getItem('prz2-streak')) || {}; } catch (e) { return {}; } })();
  const box = (v, l, ic) => `<div class="pf-st"><img src="${ic}" alt=""><div class="pf-t"><b>${v}</b><span>${l}</span></div></div>`;
  $('proflist').innerHTML = `<div class="pf-hero"><div class="pf-av" style="background:${avBg(a)}"><img src="${AVS[a]}" alt=""></div><div class="pf-nm">${n.replace(/</g, '&lt;')}</div><div class="pf-lv">Bölüm ${Math.min(NLV, LP.u)}</div><button class="pf-ed" id="pf-edit">Profili Düzenle</button></div><div class="pf-grid">${box(totalStars(), 'Toplam Yıldız', 'ui-star.webp')}${box(best.toLocaleString(window.PRZ_LOCALE), 'Sonsuz Rekor', 'tl-trophy.webp')}${box(WK.s.toLocaleString(window.PRZ_LOCALE), 'Haftalık Skor', 'ic-trophy.webp')}${box((st.n || 0) + ' gün', 'Günlük Seri', 'ic-beam.webp')}${box(COINS.toLocaleString(window.PRZ_LOCALE), 'Para', 'ui-coin.svg')}${box(Math.max(0, LP.u - 1), 'Biten Bölüm', 'tl-flag.webp')}</div><div class="pf-btns"><button class="pf-ed" id="pf-ach">Başarımlar ${achDone()}/${ACHS.length}</button><button class="pf-ed" id="pf-set">Ayarlar</button></div>${CLOUD ? `<div class="pf-cloud"><div class="pcl"><span>Oyuncu Kodun</span><b>${fmtCode(myCode())}</b></div><p>Telefon değiştirirsen bu kodla ilerlemeni ve sıralamanı geri getirirsin.</p><button class="pf-ed" id="pf-code">Kodla Geri Yükle</button></div>` : ''}`;
  $('pf-edit').addEventListener('click', () => { ui(); askName(false); });
  $('pf-ach').addEventListener('click', () => { ui(); openAch(); }); $('pf-set').addEventListener('click', () => { ui(); openSet(); }); achDot();
  if ($('pf-code')) $('pf-code').addEventListener('click', () => { ui(); $('cd-in').value = ''; $('cdbox').classList.add('on'); setTimeout(() => { try { $('cd-in').focus(); } catch (e) {} }, 120); });
  showLayer('prof');
}
$('proflink').addEventListener('click', () => { ui(); openProf(); });
$('pback').addEventListener('click', () => { ui(); toMenu(); });
setTimeout(cloudPush, 2500);   // açılışta mevcut skor/ilerleme sunucuya
/* sayfa tamamen stillenip yazı tipleri yüklenince göster + uygulamaya "hazır" bildir */
(function(){
  let done = false;
  const go = () => { if (done) return; done = true; requestAnimationFrame(() => requestAnimationFrame(() => {
    const p = document.getElementById('prehide'); if (p) p.remove(); document.body.style.visibility = 'visible';
    try { window.ReactNativeWebView && window.ReactNativeWebView.postMessage(JSON.stringify({ t: 'ready' })); } catch (e) {}
  })); };
  const imgs = ['logo-full.webp', 'bg-splash.webp'].map(s => new Promise(r => { const im = new Image(); im.src = s; (im.decode ? im.decode() : Promise.reject()).then(r, () => { im.onload = im.onerror = r; if (im.complete) r(); }); }));
  const fl = ['900 54px Rubik','700 16px Rubik','500 16px Rubik','800 20px Baloo'].map(f => document.fonts && document.fonts.load ? document.fonts.load(f, 'PRİZMAÇĞŞÖÜ0123 Yükleniyor').catch(() => 0) : 0);
  Promise.all([...fl, document.fonts && document.fonts.ready, ...imgs]).then(go, go); setTimeout(go, 2500);
})();
})();
