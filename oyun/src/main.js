// BLOB SÜRÜSÜ — kapılardan geç, sürünü büyüt, düşman sürüsünü ve patronu ez.
// Karakterler: Quaternius (CC0). Derleme: oyun/build.sh → oyun/game.js
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js';
import * as SkeletonUtils from 'three/examples/jsm/utils/SkeletonUtils.js';

const $ = id => document.getElementById(id);
const DEMO = new URLSearchParams(location.search).has('demo');
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const rngMk = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; }; };

/* ---------- sabitler ---------- */
const TW = 3.6, SPEED = 6.6, SEG = 23, START = 10;
const MAXV = 46, MAXE = 34;
const SKINS = ['blob_alien', 'blob_ninja', 'blob_orc', 'blob_wizard'];

/* ---------- renderer / sahne ---------- */
const canvas = $('gl');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
const scene = new THREE.Scene();
scene.fog = new THREE.Fog(0xcdeeff, 26, 78);
const camera = new THREE.PerspectiveCamera(54, 1, .1, 140);
scene.add(new THREE.HemisphereLight(0xffffff, 0x9fc4e8, 1.55));
const sun = new THREE.DirectionalLight(0xffffff, 1.9); sun.position.set(4, 10, 6); scene.add(sun);

/* ---------- yükleme ---------- */
const loader = new GLTFLoader(); loader.setMeshoptDecoder(MeshoptDecoder);
const MODELS = {};
async function loadAll(){
  await document.fonts.load('800 80px Outfit'); await document.fonts.load('700 20px Outfit');
  for (const n of [...SKINS, 'blob_yeti', 'alien_big']){
    const g = await loader.loadAsync('assets/' + n + '.glb');
    const box = new THREE.Box3().setFromObject(g.scene), s = box.getSize(new THREE.Vector3());
    MODELS[n] = { scene: g.scene, clips: g.animations, norm: 1 / Math.max(s.x, s.y, s.z), h: s.y };
  }
}
const clip = (m, name) => m.clips.find(c => c.name.endsWith('|' + name));

/* ---------- gölge dokusu ---------- */
const shadowTex = (() => { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d');
  const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(20,50,90,.38)'); g.addColorStop(1, 'rgba(20,50,90,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); return new THREE.CanvasTexture(c); })();
const shadowGeo = new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2);
const shadowMat = new THREE.MeshBasicMaterial({ map: shadowTex, transparent: true, depthWrite: false });

/* ---------- sürü ---------- */
class Crowd {
  constructor(team){
    this.team = team; this.group = new THREE.Group(); scene.add(this.group);
    this.blobs = []; this.count = 0; this.want = 0; this.vx = 0; this.pose = 'walk'; this.max = team === 'p' ? MAXV : MAXE; this.spread = .44;
  }
  set(n){ this.count = Math.max(0, Math.round(n)); this.want = Math.min(this.count, this.max); }
  makeBlob(i){
    const name = this.team === 'p' ? SKINS[Math.floor(Math.random() * SKINS.length)] : 'blob_yeti', M = MODELS[name];
    const obj = SkeletonUtils.clone(M.scene);
    obj.scale.setScalar(M.norm * (this.team === 'p' ? .92 : 1.02)); obj.rotation.y = Math.PI;
    if (this.team === 'e') obj.traverse(o => { if (o.isMesh){ o.material = o.material.clone(); o.material.emissive = new THREE.Color(0xff1d35); o.material.emissiveIntensity = .38; } });
    const wrap = new THREE.Group(); wrap.add(obj);
    const sh = new THREE.Mesh(shadowGeo, shadowMat); sh.scale.setScalar(.95); sh.position.y = .02; wrap.add(sh);
    const mixer = new THREE.AnimationMixer(obj);
    const walk = mixer.clipAction(clip(M, 'Walk')), dance = mixer.clipAction(clip(M, 'Dance')), idle = mixer.clipAction(clip(M, 'Idle'));
    walk.timeScale = 1.5; const b = { wrap, obj, mixer, walk, dance, idle, cur: null, tx: 0, tz: 0, s: 0 };
    walk.time = Math.random() * .4; dance.time = Math.random() * .6;
    this.play(b, this.pose);
    const a = i * 2.39996, r = Math.sqrt(i + .5) * this.spread;
    wrap.position.set(Math.cos(a) * r, 0, Math.sin(a) * r); wrap.scale.setScalar(.01);
    this.group.add(wrap); return b;
  }
  play(b, pose){
    const next = pose === 'dance' ? b.dance : pose === 'idle' ? b.idle : b.walk;
    if (b.cur === next) return; next.reset().fadeIn(.18).play(); if (b.cur) b.cur.fadeOut(.18); b.cur = next;
  }
  setPose(p){ this.pose = p; for (const b of this.blobs) this.play(b, p); }
  update(dt){
    let k = 0; while (this.blobs.length < this.want && k++ < 3) this.blobs.push(this.makeBlob(this.blobs.length));
    while (this.blobs.length > this.want){ const b = this.blobs.pop(); this.group.remove(b.wrap); }
    const n = this.blobs.length, sp = this.spread * (1 + Math.min(.5, n / 140));
    for (let i = 0; i < n; i++){
      const b = this.blobs[i], a = i * 2.39996, r = Math.sqrt(i + .5) * sp;
      const tx = Math.cos(a) * r, tz = Math.sin(a) * r * .9, f = 1 - Math.exp(-dt * 9);
      b.wrap.position.x = lerp(b.wrap.position.x, tx, f); b.wrap.position.z = lerp(b.wrap.position.z, tz, f);
      b.s = Math.min(1, b.s + dt * 5); const e = b.s < 1 ? 1 + Math.sin(b.s * Math.PI) * .35 : 1; b.wrap.scale.setScalar(b.s * e);
      b.mixer.update(dt);
    }
  }
  radius(){ return Math.sqrt(Math.max(1, this.blobs.length) + .5) * this.spread * (1 + Math.min(.5, this.blobs.length / 140)) + .35; }
  clear(){ for (const b of this.blobs) this.group.remove(b.wrap); this.blobs = []; this.count = this.want = 0; }
  dispose(){ this.clear(); scene.remove(this.group); }
}

/* ---------- parçacıklar ---------- */
const PN = 360, pGeo = new THREE.IcosahedronGeometry(.5, 0);
const pMesh = new THREE.InstancedMesh(pGeo, new THREE.MeshBasicMaterial({ transparent: true }), PN); pMesh.frustumCulled = false; scene.add(pMesh);
const P = Array.from({ length: PN }, () => ({ life: 0, p: new THREE.Vector3(), v: new THREE.Vector3(), s: 0, g: 1 })); let pHead = 0;
const _o = new THREE.Object3D(), _c = new THREE.Color();
function emit(x, y, z, color, n, sp = 4, size = .2, grav = 1, up = 1){
  for (let i = 0; i < n; i++){
    const q = P[pHead], id = pHead; pHead = (pHead + 1) % PN;
    q.life = 0.5 + Math.random() * .6; q.max = q.life; q.s = size * (.6 + Math.random() * .8); q.g = grav;
    q.p.set(x + (Math.random() - .5) * .6, y, z + (Math.random() - .5) * .6);
    q.v.set((Math.random() - .5) * sp, Math.random() * sp * up, (Math.random() - .5) * sp);
    pMesh.setColorAt(id, _c.set(color instanceof Array ? color[Math.floor(Math.random() * color.length)] : color));
  }
  if (pMesh.instanceColor) pMesh.instanceColor.needsUpdate = true;
}
function updP(dt){
  for (let i = 0; i < PN; i++){
    const q = P[i];
    if (q.life > 0){ q.life -= dt; q.v.y -= 9 * q.g * dt; q.p.addScaledVector(q.v, dt); _o.position.copy(q.p); _o.rotation.set(q.life * 6, q.life * 4, 0); _o.scale.setScalar(q.s * Math.min(1, q.life * 3)); }
    else _o.scale.setScalar(0);
    _o.updateMatrix(); pMesh.setMatrixAt(i, _o.matrix);
  }
  pMesh.instanceMatrix.needsUpdate = true;
}

/* ---------- pist ---------- */
const world = new THREE.Group(); scene.add(world);
function stripeTex(){
  const c = document.createElement('canvas'); c.width = 256; c.height = 256; const x = c.getContext('2d');
  x.fillStyle = '#f2faff'; x.fillRect(0, 0, 256, 256); x.fillStyle = '#e1f1ff'; x.fillRect(0, 128, 256, 128);
  x.strokeStyle = '#d3e9fb'; x.lineWidth = 4; x.beginPath(); x.moveTo(128, 0); x.lineTo(128, 256); x.stroke();
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4; return t;
}
const trackTex = stripeTex();
function gateTex(text, good){
  const c = document.createElement('canvas'); c.width = 512; c.height = 256; const x = c.getContext('2d');
  const g = x.createLinearGradient(0, 0, 0, 256);
  if (good){ g.addColorStop(0, '#46a6ff'); g.addColorStop(1, '#2c6cff'); } else { g.addColorStop(0, '#ff6a7e'); g.addColorStop(1, '#ee2d54'); }
  x.fillStyle = g; x.fillRect(0, 0, 512, 256);
  const h = x.createLinearGradient(0, 0, 0, 120); h.addColorStop(0, 'rgba(255,255,255,.38)'); h.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = h; x.fillRect(0, 0, 512, 120);
  x.strokeStyle = 'rgba(255,255,255,.85)'; x.lineWidth = 10; x.strokeRect(5, 5, 502, 246);
  x.fillStyle = '#fff'; x.font = '800 150px Outfit, system-ui'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.shadowColor = 'rgba(0,0,0,.28)'; x.shadowBlur = 0; x.shadowOffsetY = 8;
  x.fillText(text, 256, 140);
  const t = new THREE.CanvasTexture(c); t.anisotropy = 4; return t;
}
const gateLabel = g => ({ '+': '+', '-': '−', 'x': '×', '/': '÷' }[g.op]) + g.v;
const gateApply = (g, n) => g.op === '+' ? n + g.v : g.op === '-' ? Math.max(1, n - g.v) : g.op === 'x' ? n * g.v : Math.max(1, Math.floor(n / g.v));

let level = +localStorage.getItem('blob-lvl') || 1, LV = null;
function buildLevel(n){
  if (LV) { world.clear(); }
  const R = rngMk(n * 9973 + 11), ri = (a, b) => Math.floor(a + R() * (b - a + 1));
  const segs = 5 + Math.min(n, 6), gates = [], enemies = []; let best = START, z = -SEG;
  const good = () => R() < .55 ? { op: '+', v: ri(6, 14) + n * 2 } : { op: 'x', v: R() < .7 ? 2 : 3 };
  const bad = () => R() < .65 ? { op: '-', v: ri(5, 10) + Math.floor(n * 1.5) } : { op: '/', v: 2 };
  for (let i = 0; i < segs; i++){
    if (i % 3 === 2){
      const e = Math.max(3, Math.floor(best * (.18 + R() * .17))); enemies.push({ z, n: e, x: (R() - .5) * 3, done: false, crowd: null }); best = Math.max(1, best - e);
    } else {
      let a = good(), b = R() < .25 ? { op: '+', v: ri(3, 8) } : bad();
      const left = R() < .5; const g = { z, L: left ? a : b, R: left ? b : a, used: false };
      gates.push(g); best = Math.max(gateApply(a, best), gateApply(b, best));
    }
    z -= SEG;
  }
  const bossZ = z - 6, hp = Math.max(8, Math.floor(best * (.5 + .06 * Math.min(n, 6))));
  LV = { n, gates, enemies, bossZ, hp, len: -bossZ, boss: { hp, crowd: null, obj: null, mixer: null } };

  // zemin
  const len = 22 - bossZ;                       // z=+12 ile z=bossZ-10 arası
  trackTex.repeat.set(1, len / 7.2);
  const road = new THREE.Mesh(new THREE.PlaneGeometry(TW * 2, len), new THREE.MeshStandardMaterial({ map: trackTex, roughness: .9 }));
  road.rotation.x = -Math.PI / 2; road.position.set(0, 0, (2 + bossZ) / 2); world.add(road);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(200, 400), new THREE.MeshStandardMaterial({ color: 0xcfeaff, roughness: 1 }));
  floor.rotation.x = -Math.PI / 2; floor.position.set(0, -.05, bossZ); world.add(floor);
  // kenar duvarları + buz kayaları
  const wallMat = new THREE.MeshStandardMaterial({ color: 0x8fd4ff, roughness: .35 }), topMat = new THREE.MeshStandardMaterial({ color: 0xe9f8ff, roughness: .5 });
  const Rw = rngMk(n + 5);
  for (let zz = 12; zz > bossZ - 30; zz -= 2.4){
    for (const s of [-1, 1]){
      const h = .7 + Rw() * .5, w = new THREE.Mesh(new THREE.BoxGeometry(.9, h, 2.4), wallMat); w.position.set(s * (TW + .45), h / 2, zz); world.add(w);
      const t = new THREE.Mesh(new THREE.BoxGeometry(1.0, .12, 2.5), topMat); t.position.set(s * (TW + .45), h + .05, zz); world.add(t);
      if (Rw() < .38){ const hh = 1.5 + Rw() * 3.2, ww = .8 + Rw() * 1.5, r = new THREE.Mesh(new THREE.BoxGeometry(ww, hh, ww), new THREE.MeshStandardMaterial({ color: new THREE.Color().setHSL(.55 + Rw() * .05, .8, .62 + Rw() * .15), roughness: .3 }));
        r.position.set(s * (TW + 1.8 + Rw() * 7), hh / 2 - .05, zz + Rw() * 2); r.rotation.y = Rw() * 3; r.rotation.z = (Rw() - .5) * .25; world.add(r); }
    }
  }
  // kapılar
  for (const g of gates){
    const grp = new THREE.Group(); grp.position.z = g.z; world.add(grp);
    for (const [side, spec] of [[-1, g.L], [1, g.R]]){
      const good = spec.op === '+' || spec.op === 'x';
      const m = new THREE.Mesh(new THREE.PlaneGeometry(TW - .12, 1.7), new THREE.MeshBasicMaterial({ map: gateTex(gateLabel(spec), good), transparent: true, opacity: .93, side: THREE.DoubleSide, toneMapped: false }));
      m.position.set(side * TW / 2, 1.55, 0); grp.add(m);
      const base = new THREE.Mesh(new THREE.BoxGeometry(TW - .12, .1, .5), new THREE.MeshStandardMaterial({ color: good ? 0x2c6cff : 0xee2d54, emissive: good ? 0x0a2a88 : 0x7a0a20 })); base.position.set(side * TW / 2, .05, 0); grp.add(base);
      g[side < 0 ? 'mL' : 'mR'] = m;
    }
    for (const x of [-TW, 0, TW]){ const p = new THREE.Mesh(new THREE.BoxGeometry(.22, 2.5, .22), new THREE.MeshStandardMaterial({ color: 0x31407a })); p.position.set(x, 1.25, 0); grp.add(p); }
    const top = new THREE.Mesh(new THREE.BoxGeometry(TW * 2, .2, .25), new THREE.MeshStandardMaterial({ color: 0x31407a })); top.position.set(0, 2.45, 0); grp.add(top);
    g.grp = grp;
  }
  // düşman sürüleri
  for (const e of enemies){ e.crowd = new Crowd('e'); e.crowd.set(e.n); e.crowd.group.position.set(e.x, 0, e.z); e.crowd.group.rotation.y = Math.PI; world.add(e.crowd.group); }
  // patron
  {
    const M = MODELS.alien_big, obj = SkeletonUtils.clone(M.scene); obj.scale.setScalar(M.norm * 5.2);
    obj.traverse(o => { if (o.isMesh){ o.material = o.material.clone(); o.material.emissive = new THREE.Color(0xff1d35); o.material.emissiveIntensity = .3; } });
    obj.rotation.y = 0; obj.position.set(0, 0, bossZ); world.add(obj);
    const mixer = new THREE.AnimationMixer(obj); const idle = mixer.clipAction(clip(M, 'Idle')); idle.play();
    LV.boss.obj = obj; LV.boss.mixer = mixer; LV.boss.clips = { idle, death: mixer.clipAction(clip(M, 'Death')), punch: mixer.clipAction(clip(M, 'Punch')) };
    const arch = new THREE.Mesh(new THREE.TorusGeometry(4.4, .28, 8, 40, Math.PI), new THREE.MeshStandardMaterial({ color: 0xffd45e, emissive: 0x6a4a00 })); arch.position.set(0, 0, bossZ - 3.2); world.add(arch);
  }
}

/* ---------- durum ---------- */
let state = 'load', player, cx = 0, cz = 0, tcx = 0, camX = 0, fightT = 0, fight = null, shake = 0, stateT = 0, best = +localStorage.getItem('blob-best') || 1, moved = false, flash = 0;
function reset(){
  if (player) player.dispose();
  buildLevel(level); player = new Crowd('p'); player.set(START); world.add(player.group);
  cx = tcx = 0; cz = 0; camX = 0; fight = null; shake = 0; moved = false; flash = 0; player.group.position.set(0, 0, 0); player.setPose('walk');
  hud();
}
function hud(){ $('lvn').textContent = level; $('best').textContent = best; }

/* ---------- ses ---------- */
let ac, soundOn = localStorage.getItem('blob-snd') !== '0';
function unlock(){ try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === 'suspended') ac.resume(); } catch (e) {} }
function tone(f, d, type = 'sine', v = .1, delay = 0, to = 0){
  if (!ac || !soundOn) return; const o = ac.createOscillator(), g = ac.createGain(), t0 = ac.currentTime + delay;
  o.type = type; o.frequency.setValueAtTime(f, t0); if (to) o.frequency.exponentialRampToValueAtTime(to, t0 + d);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .006); g.gain.exponentialRampToValueAtTime(.0005, t0 + d);
  o.connect(g); g.connect(ac.destination); o.start(t0); o.stop(t0 + d + .02);
}
const buzz = ms => { try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {} };

/* ---------- arayüz yardımcıları ---------- */
const tags = { p: $('tagP'), e: $('tagE'), b: $('tagB') };
const v3 = new THREE.Vector3();
function placeTag(el, wx, wy, wz, text, show){
  if (!show){ el.style.opacity = 0; return; }
  v3.set(wx, wy, wz).project(camera);
  const x = (v3.x * .5 + .5) * innerWidth, y = (-v3.y * .5 + .5) * innerHeight;
  if (v3.z > 1){ el.style.opacity = 0; return; }
  el.style.opacity = 1; el.style.transform = `translate(${x.toFixed(1)}px,${y.toFixed(1)}px) translate(-50%,-100%)`;
  if (el._t !== text){ el.firstChild.textContent = text; el._t = text; }
}
function popText(text, cls, wx, wy, wz){
  v3.set(wx, wy, wz).project(camera);
  const el = document.createElement('div'); el.className = 'pop ' + cls; el.textContent = text;
  el.style.left = (v3.x * .5 + .5) * innerWidth + 'px'; el.style.top = (-v3.y * .5 + .5) * innerHeight + 'px';
  $('pops').appendChild(el); setTimeout(() => el.remove(), 1000);
}
const fmt = n => n >= 10000 ? (n / 1000).toFixed(0) + 'B' : n >= 1000 ? (n / 1000).toFixed(1) + 'B' : String(n);

/* ---------- akış ---------- */
function start(){
  unlock(); reset(); state = 'play'; stateT = 0;
  $('menu').classList.remove('on'); $('over').classList.remove('on'); $('hud').style.opacity = 1; $('snd').classList.add('on');
  if (!+localStorage.getItem('blob-seen') && !DEMO){ $('toast').textContent = 'Parmağını sürükle. Doğru kapıdan geç!'; $('toast').style.opacity = 1; }
}
function win(){
  state = 'win'; stateT = 0; player.setPose('dance'); level++; localStorage.setItem('blob-lvl', level);
  if (level > best){ best = level; localStorage.setItem('blob-best', best); }
  [523, 659, 784, 1047].forEach((f, i) => tone(f, .4, 'sine', .1, i * .09)); buzz(60);
  for (let i = 0; i < 4; i++) setTimeout(() => emit(player.group.position.x + (Math.random() - .5) * 4, 3.5, cz - 2, [0xff5d8f, 0xffd45e, 0x5ee7ff, 0x8b6bff, 0x7dff9b], 40, 7, .22, .5, 1.4), i * 160);
  setTimeout(() => { $('ovt').textContent = 'Harika!'; $('ovd').textContent = 'Sürü ' + fmt(player.count) + ' blobla bitirdi'; $('again').textContent = 'DEVAM'; $('over').classList.add('on'); $('hud').style.opacity = 0; }, 1500);
}
function lose(){
  state = 'lose'; stateT = 0; player.group.visible = true; tone(220, .6, 'sawtooth', .1, 0, 60); buzz(120);
  setTimeout(() => { $('ovt').textContent = 'Sürü dağıldı'; $('ovd').textContent = 'Seviye ' + level + ' — bir daha dene'; $('again').textContent = 'TEKRAR'; $('over').classList.add('on'); $('hud').style.opacity = 0; }, 900);
}
function beginFight(target, isBoss){
  state = 'rush'; fight = { target, isBoss, t: 0, tick: 0 }; player.setPose('walk');
}

function update(dt){
  stateT += dt;
  const pg = player ? player.group : null;
  if (state === 'play' || state === 'rush' || state === 'fight') {
    if (DEMO && state === 'play'){ // otomatik oyuncu
      const g = LV.gates.find(g => !g.used && g.z < cz + 1), e = LV.enemies.find(e => !e.done && e.z < cz + 1);
      if (g && (!e || g.z > e.z)){ const sc = s => gateApply(s, player.count); tcx = sc(g.L) >= sc(g.R) ? -TW / 2 : TW / 2; }
      else if (e) tcx = e.x; else tcx = 0; moved = true;
    }
    cx += (tcx - cx) * Math.min(1, dt * 14);
    const lim = TW - Math.min(2.2, player.radius() * .6); cx = clamp(cx, -lim, lim);
  }
  if (state === 'play'){
    cz -= SPEED * dt; pg.position.set(cx, 0, cz);
    for (const g of LV.gates) if (!g.used && cz <= g.z){
      g.used = true; const spec = cx < 0 ? g.L : g.R, chosen = cx < 0 ? g.mL : g.mR, other = cx < 0 ? g.mR : g.mL;
      const before = player.count, after = gateApply(spec, before), good = after >= before;
      player.set(after); flash = .35; shake = .25; other.material.opacity = .25;
      popText((good ? '+' : '−') + Math.abs(after - before), good ? 'good' : 'bad', cx, 2.2, cz);
      emit(cx, .8, cz, good ? [0x46a6ff, 0xa6d6ff, 0xffffff] : [0xff6a7e, 0xffb0ba], 26, 6, .2, 1, 1.2);
      if (good){ tone(660, .12, 'triangle', .1); tone(880, .16, 'triangle', .1, .07); } else tone(180, .22, 'sawtooth', .09, 0, 90); buzz(good ? 14 : 30);
    }
    for (const e of LV.enemies) if (!e.done && cz - e.z < 11){ e.done = true; beginFight(e, false); break; }
    if (state === 'play' && cz - LV.bossZ < 12){ beginFight(LV.boss, true); }
    if (moved && !+localStorage.getItem('blob-seen')){ localStorage.setItem('blob-seen', 1); $('toast').style.opacity = 0; }
  } else if (state === 'rush'){
    const tz = fight.isBoss ? LV.bossZ + 2.6 : fight.target.z, tx = fight.isBoss ? 0 : fight.target.x;
    cz -= 11 * dt; cx += (tx - cx) * Math.min(1, dt * 6); tcx = cx; pg.position.set(cx, 0, cz);
    if (!fight.isBoss) fight.target.crowd.group.position.z += 2.4 * dt;
    const gap = cz - (fight.isBoss ? tz : fight.target.crowd.group.position.z);
    if (gap < (fight.isBoss ? 3.4 : player.radius() + fight.target.crowd.radius() * .6)){ state = 'fight'; fight.t = 0; if (fight.isBoss) LV.boss.clips.punch.reset().play(); }
  } else if (state === 'fight'){
    fight.t += dt; fight.tick -= dt;
    const e = fight.target, ec = fight.isBoss ? null : e.crowd;
    if (fight.tick <= 0){
      fight.tick = .055;
      const a = player.count, b = fight.isBoss ? e.hp : ec.count, step = Math.max(1, Math.ceil(Math.min(a, b) / (fight.isBoss ? 26 : 16)));
      player.set(a - step); if (fight.isBoss) e.hp = Math.max(0, e.hp - step); else ec.set(b - step);
      const mx = pg.position.x, mz = fight.isBoss ? LV.bossZ + 3.2 : ec.group.position.z + .5;
      emit(mx + (Math.random() - .5) * 2, .7, mz, [0xffffff, 0xcfe9ff, 0xff9fb0], 8, 5, .22, .8, 1.3); shake = Math.max(shake, .3);
      tone(300 + Math.random() * 120, .06, 'square', .05); if (Math.random() < .3) buzz(8);
      const eNow = fight.isBoss ? e.hp : ec.count;
      if (eNow <= 0){
        if (fight.isBoss){
          LV.boss.clips.punch.stop(); LV.boss.clips.death.setLoop(THREE.LoopOnce, 1); LV.boss.clips.death.clampWhenFinished = true; LV.boss.clips.death.reset().play();
          emit(0, 1.5, LV.bossZ, [0xff6a7e, 0xffffff, 0xffd45e], 70, 9, .3, .8, 1.2); shake = 1; if (player.count < 1) player.set(1); win();
        } else {
          emit(ec.group.position.x, .8, ec.group.position.z, [0xff6a7e, 0xffffff], 40, 7, .26, .8, 1.2); ec.clear(); e.done = true; player.setPose('walk'); state = 'play'; tone(520, .2, 'triangle', .1); tone(780, .25, 'triangle', .1, .08);
          if (player.count < 1) lose();
        }
      } else if (player.count <= 0){ player.clear(); lose(); }
    }
  } else if (state === 'win' || state === 'menu'){
    if (state === 'menu') player.group.rotation.y += dt * .25;
  }
  if (player) player.update(dt);
  if (LV) for (const e of LV.enemies) e.crowd.update(dt);
  if (LV && LV.boss.mixer) LV.boss.mixer.update(dt);
  updP(dt);

  // kamera
  shake = Math.max(0, shake - dt * 2); flash = Math.max(0, flash - dt);
  const px = pg ? pg.position.x : 0, pz = pg ? pg.position.z : 0;
  if (state === 'menu'){ camera.position.set(Math.sin(stateT * .35) * 1.8, 3.2, pz + 7.2); camera.lookAt(0, 1.0, pz); }
  else {
    camX += (px * .55 - camX) * Math.min(1, dt * 5);
    const back = state === 'fight' || state === 'win' ? 10.5 : 9.6;
    camera.position.set(camX + (Math.random() - .5) * shake * .5, 7.6 + (Math.random() - .5) * shake * .3, pz + back);
    camera.lookAt(camX * .8, .6, pz - 7);
  }
  // etiketler
  if (state === 'play' || state === 'rush' || state === 'fight' || state === 'win'){
    placeTag(tags.p, px, 1.6 + Math.min(2.2, player.radius() * .22), pz, fmt(player.count), player.count > 0 && state !== 'win');
    const e = LV.enemies.find(e => !e.done && e.crowd.count > 0 && e.z - pz > -26 && e.z < pz);
    if (e) placeTag(tags.e, e.crowd.group.position.x, 1.7 + Math.min(2, e.crowd.radius() * .2), e.crowd.group.position.z, fmt(e.crowd.count), true); else tags.e.style.opacity = 0;
    const bossNear = pz - LV.bossZ < 40 && LV.boss.hp > 0;
    placeTag(tags.b, 0, 5.7, LV.bossZ, fmt(LV.boss.hp), bossNear && state !== 'win');
    const prog = clamp(-pz / LV.len, 0, 1); $('fill').style.width = prog * 100 + '%';
  } else { for (const k in tags) tags[k].style.opacity = 0; }
  $('flash').style.opacity = flash * 1.4;
}

/* ---------- giriş ---------- */
let down = false, lastX = 0;
addEventListener('pointerdown', e => { if (e.target.closest('button')) return; unlock(); down = true; lastX = e.clientX; });
addEventListener('pointermove', e => {
  if (!down || !(state === 'play')) return;
  const dx = (e.clientX - lastX) / Math.min(innerWidth, 520) * 9; lastX = e.clientX; tcx = clamp(tcx + dx, -TW, TW); moved = true;
});
addEventListener('pointerup', () => down = false);
addEventListener('keydown', e => { if (state === 'play'){ if (e.key === 'ArrowLeft') tcx = clamp(tcx - .8, -TW, TW); if (e.key === 'ArrowRight') tcx = clamp(tcx + .8, -TW, TW); moved = true; } });
$('play').addEventListener('click', start);
$('again').addEventListener('click', start);
function setSnd(){ $('snd').classList.toggle('off', !soundOn); }
$('snd').addEventListener('click', () => { soundOn = !soundOn; localStorage.setItem('blob-snd', soundOn ? 1 : 0); setSnd(); unlock(); tone(660, .08); });
setSnd();

function resize(){
  const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); canvas.style.width = w + 'px'; canvas.style.height = h + 'px';
  camera.aspect = w / h; camera.fov = w / h < .62 ? 62 : 54; camera.updateProjectionMatrix();
}
addEventListener('resize', resize); resize();

/* ---------- döngü ---------- */
let last = performance.now();
function loop(now){
  const dt = Math.min(.04, (now - last) / 1000); last = now;
  if (state !== 'load') update(dt);
  renderer.render(scene, camera);
  requestAnimationFrame(loop);
}
(async () => {
  await loadAll();
  reset(); state = 'menu'; player.setPose('dance'); player.set(14);
  LV.gates.forEach(g => g.grp.visible = false); LV.enemies.forEach(e => e.crowd.group.visible = false);   // menüde sadece sürü görünsün
  $('load').classList.remove('on'); $('menu').classList.add('on');
  if (DEMO) start();
})();
requestAnimationFrame(loop);
window.__g = { get state(){ return state; }, get count(){ return player && player.count; }, get level(){ return level; }, start, get cz(){ return cz; }, get LV(){ return LV; }, get boss(){ return LV && LV.boss.hp; }, win, lose, setCx: v => { tcx = v; } };
