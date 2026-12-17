// ../oyun klasorundeki oyunu uygulamaya kopyalar (cevrimdisi paketlenir).
// Oyunda degisiklik yapinca:  npm run sync
const fs = require('fs'), path = require('path');
const SRC = path.join(__dirname, '..', '..', 'oyun'), DST = path.join(__dirname, '..', 'assets', 'game');
const SKIP = new Set(['sw.js', 'manifest.webmanifest']), SKIPDIR = new Set(['blob']);
fs.rmSync(DST, { recursive: true, force: true });
const files = [];
(function walk(d, rel) {
  for (const n of fs.readdirSync(d)) {
    const p = path.join(d, n), r = rel ? rel + '/' + n : n, st = fs.statSync(p);
    if (st.isDirectory()) { if (SKIPDIR.has(n)) continue; walk(p, r); continue; }
    if (SKIP.has(r) || n.startsWith('.') || !/\.(html|js|png|webp|svg|mp3|woff2)$/.test(n)) continue;
    const out = r.endsWith('.js') ? r.replace(/\.js$/, '.gjs') : r; // .js metro kaynak kodu sayilir, dosya olarak paketlensin diye uzanti degisir
    fs.mkdirSync(path.dirname(path.join(DST, out)), { recursive: true });
    fs.copyFileSync(p, path.join(DST, out));
    files.push([r, out]);
  }
})(SRC, '');
files.sort((a, b) => a[0].localeCompare(b[0]));
const body = files.map(([name, out]) => `  [${JSON.stringify(name)}, require('./assets/game/${out}')],`).join('\n');
const ver = Date.now().toString(36);
fs.writeFileSync(path.join(__dirname, '..', 'gameFiles.js'),
  `// OTOMATIK URETILIR: npm run sync\nexport const GAME_VERSION = ${JSON.stringify(ver)};\nexport const GAME_FILES = [\n${body}\n];\n`);
console.log(files.length + ' dosya kopyalandi, surum ' + ver);
