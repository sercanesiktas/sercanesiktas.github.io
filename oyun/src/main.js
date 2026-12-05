// BLOK DÜŞÜŞ — Block Blast bloklarıyla Helix Jump mekaniği (three.js)
// Derleme: oyun/build.sh  →  oyun/game.js
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';

const $ = id => document.getElementById(id);
const qs = new URLSearchParams(location.search);
const DEMO = qs.has('demo');            // ?demo → oyun kendi kendine oynar (reklam kaydı için)

// ---------- sabitler ----------
const N = 12, STEP = Math.PI * 2 / N;
const GAPY = 3.2, RMID = 2.8, RIN = 1.85, ROUT = 3.75, TH = 0.7;
const BR = 0.4, G = 34, BOUNCE = 10.8, VMAX = 26;
const mod = (a, n) => ((a % n) + n) % n;
const rnd = (a, b) => a + Math.random() * (b - a);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

const THEMES = [
  { top: '#2f6fe0', bot: '#9bd2ff', block: 0xffc928, pole: 0xf3ead0 },   // peynir
  { top: '#4a2d8c', bot: '#c58cf0', block: 0xb9c2d6, pole: 0xe3def2 },   // taş
  { top: '#d9407e', bot: '#ffc58a', block: 0xff62ab, pole: 0xffe6f1 },   // şeker
  { top: '#0d5ca3', bot: '#86ecff', block: 0x8fe6ff, pole: 0xeafcff },   // buz
];
const DANGER = 0xf0353a;

// ---------- renderer / sahne ----------
const canvas = $('gl');
let renderer;
try {
  renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
} catch (e) {
  document.body.insertAdjacentHTML('beforeend', '<p style="color:#fff;padding:24px">Bu cihaz WebGL desteklemiyor.</p>');
  throw e;
}
renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;

const scene = new THREE.Scene();
scene.fog = new THREE.Fog(0x9bd2ff, 16, 46);
const camera = new THREE.PerspectiveCamera(46, 1, 0.1, 120);

const hemi = new THREE.HemisphereLight(0xffffff, 0x8fa0c8, 1.15);
scene.add(hemi);
const sun = new THREE.DirectionalLight(0xffffff, 1.6);
sun.castShadow = true;
sun.shadow.mapSize.set(1024, 1024);
Object.assign(sun.shadow.camera, { left: -8, right: 8, top: 10, bottom: -10, near: 1, far: 50 });
sun.shadow.bias = -0.0005;
scene.add(sun, sun.target);

const tower = new THREE.Group(); scene.add(tower);

const pole = new THREE.Mesh(
  new THREE.CylinderGeometry(RIN - 0.35, RIN - 0.35, 160, 32),
  new THREE.MeshStandardMaterial({ color: THEMES[0].pole, roughness: .6 })
);
pole.receiveShadow = true; scene.add(pole);

// top
const ball = new THREE.Mesh(
  new THREE.SphereGeometry(BR, 32, 24),
  new THREE.MeshStandardMaterial({ color: 0xff3b4e, roughness: .22, metalness: .08, emissive: 0x440008 })
);
ball.castShadow = true; scene.add(ball);

// tavan (ezici)
const crusher = new THREE.Group();
{
  const mat = new THREE.MeshStandardMaterial({ color: 0x6b0f1e, roughness: .5, emissive: 0x3a0008 });
  const disc = new THREE.Mesh(new THREE.CylinderGeometry(5.2, 5.2, .7, 40), mat);
  disc.position.y = .35; crusher.add(disc);
  const spikeMat = new THREE.MeshStandardMaterial({ color: 0xff4048, roughness: .35, emissive: 0x5a0a10 });
  const cone = new THREE.ConeGeometry(.34, 1.0, 10);
  for (const [r, n] of [[4.3, 18], [2.6, 11], [.9, 4]])
    for (let k = 0; k < n; k++){
      const m = new THREE.Mesh(cone, spikeMat), a = k / n * Math.PI * 2;
      m.position.set(Math.sin(a) * r, -.5, Math.cos(a) * r); m.rotation.x = Math.PI; crusher.add(m);
    }
  scene.add(crusher);
}

// ---------- blok malzemeleri ----------
const blockGeo = new RoundedBoxGeometry(1.28, TH, ROUT - RIN, 4, .14);
const inlayGeo = new RoundedBoxGeometry(.92, .08, 1.35, 3, .04);
const spikeGeo = new THREE.ConeGeometry(.2, .62, 10);
const mats = THEMES.map(t => ({
  base: new THREE.MeshStandardMaterial({ color: t.block, roughness: .42 }),
  inlay: new THREE.MeshStandardMaterial({ color: new THREE.Color(t.block).lerp(new THREE.Color(0xffffff), .45), roughness: .35 }),
}));
const dangerMat = new THREE.MeshStandardMaterial({ color: DANGER, roughness: .4, emissive: 0x3a0508 });
const dangerInlay = new THREE.MeshStandardMaterial({ color: 0xff8a8a, roughness: .35 });
const spikeMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: .3 });

// ---------- parçacıklar ----------
const PMAX = 700;
const pMesh = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshStandardMaterial({ roughness: .45 }), PMAX);
pMesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
pMesh.frustumCulled = false; scene.add(pMesh);
const parts = Array.from({ length: PMAX }, () => ({ life: 0, p: new THREE.Vector3(), v: new THREE.Vector3(), r: new THREE.Euler(), vr: new THREE.Vector3(), s: 0 }));
let pHead = 0;
const dummy = new THREE.Object3D(), tmpC = new THREE.Color();
function spawn(x, y, z, color, n, speed = 5, size = .3){
  for (let i = 0; i < n; i++){
    const p = parts[pHead], idx = pHead; pHead = (pHead + 1) % PMAX;
    p.life = rnd(.7, 1.2); p.s = size * rnd(.6, 1.2);
    p.p.set(x, y, z);
    p.v.set(rnd(-1, 1) * speed, rnd(.3, 1) * speed, rnd(-1, 1) * speed);
    p.vr.set(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9));
    tmpC.set(color).offsetHSL(0, 0, rnd(-.06, .08)); pMesh.setColorAt(idx, tmpC);
  }
  if (pMesh.instanceColor) pMesh.instanceColor.needsUpdate = true;
}
function updateParts(dt){
  for (let i = 0; i < PMAX; i++){
    const p = parts[i];
    if (p.life > 0){
      p.life -= dt; p.v.y -= 22 * dt; p.p.addScaledVector(p.v, dt);
      p.r.x += p.vr.x * dt; p.r.y += p.vr.y * dt; p.r.z += p.vr.z * dt;
      dummy.position.copy(p.p); dummy.rotation.copy(p.r);
      dummy.scale.setScalar(p.s * Math.min(1, p.life * 3));
    } else dummy.scale.setScalar(0);
    dummy.updateMatrix(); pMesh.setMatrixAt(i, dummy.matrix);
  }
  pMesh.instanceMatrix.needsUpdate = true;
}

// ---------- oyun durumu ----------
let state = 'menu', psi = 0, camY = 0, shake = 0, fovPunch = 0, ceilY = 0, t = 0;
let b = { y: 2, vy: 0 }, rows = [], nextI = 0, score = 0, combo = 0, passed = 0, revived = false, moved = 0, overAt = 0;
let best = +localStorage.getItem('bd3-best') || 0;
const cur = { top: new THREE.Color(THEMES[0].top), bot: new THREE.Color(THEMES[0].bot), pole: new THREE.Color(THEMES[0].pole) };
const tgt = { top: new THREE.Color(), bot: new THREE.Color(), pole: new THREE.Color() };

function mkRow(i){
  const gapW = i === 0 ? 3 : Math.max(1, 3 - Math.floor(i / 14));
  const cells = Array(N).fill(1), st = Math.floor(Math.random() * N);
  for (let k = 0; k < gapW; k++) cells[(st + k) % N] = 0;
  const nd = i < 3 ? 0 : Math.min(4, 1 + Math.floor(i / 8));
  for (let k = 0, tr = 0; k < nd && tr < 30; tr++){
    const j = Math.floor(Math.random() * N);
    if (cells[j] === 1){ cells[j] = 2; k++; }
  }
  const th = Math.floor(i / 10) % THEMES.length, g = new THREE.Group();
  for (let j = 0; j < N; j++){
    if (!cells[j]) continue;
    const a = j * STEP, dg = cells[j] === 2, m = mats[th];
    const blk = new THREE.Mesh(blockGeo, dg ? dangerMat : m.base);
    blk.position.set(Math.sin(a) * RMID, 0, Math.cos(a) * RMID); blk.rotation.y = a;
    blk.castShadow = blk.receiveShadow = true;
    const inl = new THREE.Mesh(inlayGeo, dg ? dangerInlay : m.inlay); inl.position.y = TH / 2 - .005; blk.add(inl);
    if (dg) for (let s = -1; s <= 1; s++){
      const sp = new THREE.Mesh(spikeGeo, spikeMat); sp.position.set(0, TH / 2 + .28, s * .5); sp.castShadow = true; blk.add(sp);
    }
    g.add(blk);
  }
  g.position.y = -i * GAPY; tower.add(g);
  return { i, y: -i * GAPY, cells, group: g, passed: false, th };
}

function resetWorld(){
  for (const r of rows) tower.remove(r.group);
  rows = []; nextI = 0; psi = Math.random() * 6.28; b = { y: 2, vy: 0 }; camY = 2;
  score = 0; combo = 0; passed = 0; revived = false; moved = 0; shake = 0; fovPunch = 0;
  ceilY = b.y + 14; ball.visible = true;
  for (const p of parts) p.life = 0;
  hud();
}
function setState(s){
  state = s;
  $('menu').classList.toggle('on', s === 'menu');
  $('over').classList.toggle('on', s === 'over');
  $('hud').classList.toggle('on', s === 'play');
  $('hint').classList.toggle('on', s === 'play' && !moved && !DEMO);
}
function start(){ resetWorld(); setState('play'); unlock(); }
function toMenu(){ resetWorld(); setState('menu'); }

// ---------- ses ----------
let ac;
function unlock(){ try{ ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); }catch(e){} }
function tone(f, d = .1, type = 'sine', vol = .12, slide = 0){
  if (!ac) return;
  const o = ac.createOscillator(), g = ac.createGain(), n = ac.currentTime;
  o.type = type; o.frequency.setValueAtTime(f, n); if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(30, f + slide), n + d);
  g.gain.setValueAtTime(vol, n); g.gain.exponentialRampToValueAtTime(.001, n + d);
  o.connect(g); g.connect(ac.destination); o.start(); o.stop(n + d);
}
function noise(d = .35, vol = .2){
  if (!ac) return;
  const len = ac.sampleRate * d, buf = ac.createBuffer(1, len, ac.sampleRate), ch = buf.getChannelData(0);
  for (let i = 0; i < len; i++) ch[i] = (Math.random() * 2 - 1) * (1 - i / len);
  const s = ac.createBufferSource(), g = ac.createGain(); g.gain.value = vol; s.buffer = buf; s.connect(g); g.connect(ac.destination); s.start();
}
const buzz = ms => { try{ navigator.vibrate && navigator.vibrate(ms); }catch(e){} };

// ---------- arayüz ----------
function hud(){
  $('score').textContent = score;
  $('best').textContent = best;
  const lvl = Math.floor(passed / 25) + 1;
  $('lvl').textContent = lvl; $('lvl2').textContent = lvl + 1;
  $('fill').style.width = (passed % 25) / 25 * 100 + '%';
  const c = $('combo'); c.textContent = combo >= 2 ? 'x' + combo : ''; c.classList.toggle('on', combo >= 2);
}
function pop(text, cls = ''){
  const el = document.createElement('div'); el.className = 'pop ' + cls; el.textContent = text;
  $('pops').appendChild(el); setTimeout(() => el.remove(), 1100);
}

let why = '';
function die(w = 'test'){
  why = w; state = 'over'; overAt = performance.now();
  spawn(BR * 0, b.y, RMID, 0xff3b4e, 26, 7, .22); spawn(0, b.y, RMID, 0xffffff, 10, 6, .16);
  ball.visible = false; shake = 1; noise(.4, .25); tone(220, .5, 'sawtooth', .14, -170); buzz(140);
  if (score > best){ best = score; localStorage.setItem('bd3-best', best); }
  $('hint').classList.remove('on'); $('hud').classList.remove('on');
  $('fscore').textContent = score; $('fbest').textContent = best;
  $('newrec').style.display = score > 0 && score >= best ? 'block' : 'none';
  $('revive').style.display = revived ? 'none' : 'block';
  setTimeout(() => { if (state === 'over') $('over').classList.add('on'); }, 550);
}

// ---------- fizik ----------
const cellAt = a => Math.floor(mod(a - psi + STEP / 2, Math.PI * 2) / STEP) % N;
const SIDE = BR * .8 / RMID;

function shatter(r){
  r.passed = true; tower.remove(r.group);
  const col = THEMES[r.th].block;
  for (let j = 0; j < N; j++) if (r.cells[j]){
    const a = j * STEP + psi;
    spawn(Math.sin(a) * RMID, r.y, Math.cos(a) * RMID, r.cells[j] === 2 ? DANGER : col, 2, 5.5, .32);
  }
}

function step(dt){
  // gösteri / bot
  if (DEMO && state === 'play'){
    const r = rows.find(r => !r.passed && r.y <= b.y);
    if (r){
      let k = 0; for (let j = 0; j < N; j++) if (!r.cells[j] && r.cells[(j + N - 1) % N]) k = j;
      let n = 0; while (!r.cells[(k + n) % N]) n++;
      const want = -(k + (n - 1) / 2) * STEP, d = mod(want - psi + Math.PI, Math.PI * 2) - Math.PI;
      const top = r.y + TH / 2, near = b.vy < 0 && b.y - BR - top < 1.1;
      const under = r.cells[cellAt(0)], aligned = !under && !r.cells[cellAt(-SIDE)] && !r.cells[cellAt(SIDE)];
      if (!(near && under === 1 && !aligned)) psi += clamp(d, -9 * dt, 9 * dt);   // inerken güvenli bloğun üstünde dur
      moved = 1;
    }
  }
  if (state === 'menu') psi += dt * .55;

  while (-nextI * GAPY > b.y - 52) rows.push(mkRow(nextI++));

  const crush = state === 'play' ? Math.min(2.3, .65 + passed * .02) : 0;
  ceilY = Math.min(ceilY - crush * dt, b.y + 16);

  if (state !== 'over'){
    const prevBottom = b.y - BR;
    b.vy = Math.max(-VMAX, b.vy - G * dt); b.y += b.vy * dt;
    if (b.vy < 0) for (const r of rows){
      if (r.passed) continue;
      const top = r.y + TH / 2;
      if (prevBottom >= top - .001 && b.y - BR <= top){
        const c = r.cells[cellAt(0)], l = r.cells[cellAt(-SIDE)], rt = r.cells[cellAt(SIDE)];
        if (!c && !l && !rt){
          shatter(r); passed++; combo++; score += combo;
          tone(520 * Math.pow(2, Math.min(combo, 14) / 12), .13, 'triangle', .13); buzz(8);
          if (combo === 3) pop('HARİKA!', 'gold'); else if (combo === 5) pop('EFSANE!', 'pink'); else if (combo === 8) pop('İNANILMAZ!', 'cyan');
          if (combo === 4){
            let k = 0;
            for (const q of rows) if (!q.passed && q.y < r.y && k < 3){ shatter(q); passed++; score += 2; k++; }
            combo += k; shake = Math.max(shake, .5); fovPunch = 1; pop('PATLAMA!', 'white');
            noise(.35, .2); tone(110, .35, 'sawtooth', .16, 160); buzz(40);
          }
          hud();
        } else if (c === 2){
          die('diken'); break;
        } else {
          b.y = top + BR; b.vy = BOUNCE; if (combo) { combo = 0; hud(); }
          ball.scale.set(1.35, .6, 1.35);
          spawn(0, top, RMID, THEMES[r.th].block, 5, 3.2, .17);
          tone(210, .09, 'sine', .14, -60);
        }
        break;
      }
    }
    if (state === 'play' && b.y + BR > ceilY - 1.0) die('tavan');
    if (state === 'menu' && b.y < -GAPY * 2) toMenu();
  }

  // kamera: sadece aşağı doğru takip
  if (b.y < camY || state === 'menu') camY += (b.y - camY) * Math.min(1, dt * 9);
  if (state === 'menu' && b.y > camY) camY = Math.min(camY, b.y);

  // görsel
  ball.position.set(0, b.y, RMID);
  ball.scale.lerp(new THREE.Vector3(1, 1, 1), Math.min(1, dt * 12));
  ball.material.emissive.setHex(combo >= 3 ? 0x6a4a00 : 0x440008);
  tower.rotation.y = psi;
  crusher.position.y = ceilY;
  pole.position.y = camY;

  const ti = Math.floor(passed / 10) % THEMES.length, T = THEMES[ti];
  tgt.top.set(T.top); tgt.bot.set(T.bot); tgt.pole.set(T.pole);
  const k = Math.min(1, dt * 2.2);
  cur.top.lerp(tgt.top, k); cur.bot.lerp(tgt.bot, k); cur.pole.lerp(tgt.pole, k);
  pole.material.color.copy(cur.pole); scene.fog.color.copy(cur.bot);
  document.body.style.background = `linear-gradient(${cur.top.getStyle()},${cur.bot.getStyle()})`;

  shake = Math.max(0, shake - dt * 2.2); fovPunch = Math.max(0, fovPunch - dt * 3);
  const dist = camDist;
  camera.position.set(rnd(-shake, shake) * .4, camY + 3.4 + rnd(-shake, shake) * .4, dist + RMID * .3);
  camera.lookAt(0, camY - 2.3, 0);
  camera.fov = 46 + fovPunch * 7; camera.updateProjectionMatrix();
  sun.position.set(6, camY + 12, 9); sun.target.position.set(0, camY - 2, 0);

  const danger = state === 'play' ? clamp(1 - (ceilY - b.y - 1) / 7, 0, 1) : 0;
  $('danger').style.opacity = danger * .75;

  updateParts(dt);
}

// ---------- boyut ----------
let camDist = 17;
function resize(){
  const w = innerWidth, h = innerHeight;
  renderer.setSize(w, h, false); canvas.style.width = w + 'px'; canvas.style.height = h + 'px';
  camera.aspect = w / h;
  const fitW = 10.2 / camera.aspect / 2 / Math.tan(THREE.MathUtils.degToRad(46 / 2));
  camDist = Math.max(13, fitW);
  camera.updateProjectionMatrix();
}
addEventListener('resize', resize); resize();

// ---------- girdi ----------
let down = false, lastX = 0;
addEventListener('pointerdown', e => { if (e.target.closest('button')) return; down = true; lastX = e.clientX; unlock(); if (state === 'menu') start(); });
addEventListener('pointermove', e => {
  if (!down || state !== 'play') return;
  const dx = e.clientX - lastX; lastX = e.clientX;
  psi += dx / Math.min(innerWidth, 520) * 4.6; moved += Math.abs(dx);
  if (moved > 30) $('hint').classList.remove('on');
});
addEventListener('pointerup', () => down = false);
addEventListener('keydown', e => {
  if (state === 'menu' && (e.key === ' ' || e.key === 'Enter')) start();
  if (e.key === 'ArrowLeft') { psi += .25; moved = 99; } if (e.key === 'ArrowRight') { psi -= .25; moved = 99; }
});
$('again').addEventListener('click', () => { if (performance.now() - overAt > 500) start(); });
$('revive').addEventListener('click', () => {
  if (performance.now() - overAt < 500) return;
  // NOT: gerçek yayında burada ödüllü reklam SDK'sı oynatılır, bitince aşağıdaki kod çalışır
  revived = true; $('over').classList.remove('on'); ball.visible = true;
  ceilY = b.y + 18; b.vy = BOUNCE; combo = 0; setState('play'); hud();
});
$('dl').textContent = DEMO ? 'ÜCRETSİZ OYNA' : 'OYNA';

// ---------- döngü ----------
let last = performance.now();
resetWorld(); setState(DEMO ? 'play' : 'menu'); if (DEMO) $('hud').classList.add('on');
function loop(now){
  const dt = Math.min(1 / 30, (now - last) / 1000); last = now; t += dt;
  step(dt); renderer.render(scene, camera);
  requestAnimationFrame(loop);
}
requestAnimationFrame(loop);
window.__bd = { get state(){ return state; }, get score(){ return score; }, get passed(){ return passed; }, start, die, rows: () => rows, get ceilY(){ return ceilY; }, get why(){ return why; }, get y(){ return b.y; } };
