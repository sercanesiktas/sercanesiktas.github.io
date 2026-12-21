// En yeni build'i App Store Connect API ile TUM internal TestFlight gruplarina ekler (web ekrani gri kalinca).
const fs = require('fs'), path = require('path'), https = require('https'), crypto = require('crypto');
const kok = path.join(__dirname, '..');
const bat = fs.readFileSync(path.join(kok, 'apple-anahtar.bat'), 'utf8').split(/\r?\n/);
const al = ad => { let v = ''; for (const s of bat) { const m = s.match(new RegExp('^\\s*set\\s+' + ad + '=(.*)$', 'i')); if (m) v = m[1].trim(); } return v; };
const keyId = al('EXPO_ASC_KEY_ID'), issuer = al('EXPO_ASC_ISSUER_ID'), appId = al('ASC_APP_ID');
const p8 = al('EXPO_ASC_API_KEY_PATH').replace(/%~dp0/gi, kok + path.sep).replace(/[\\/]/g, path.sep);
const b64 = o => Buffer.from(JSON.stringify(o)).toString('base64url');
const iat = Math.floor(Date.now() / 1000);
const veri = b64({ alg: 'ES256', kid: keyId, typ: 'JWT' }) + '.' + b64({ iss: issuer, iat, exp: iat + 900, aud: 'appstoreconnect-v1' });
const jwt = veri + '.' + crypto.sign('sha256', Buffer.from(veri), { key: fs.readFileSync(p8, 'utf8'), dsaEncoding: 'ieee-p1363' }).toString('base64url');
const api = (method, yol, govde) => new Promise(res => {
  const d = govde ? JSON.stringify(govde) : null;
  const r = https.request({ host: 'api.appstoreconnect.apple.com', path: yol, method, headers: Object.assign({ Authorization: 'Bearer ' + jwt }, d ? { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(d) } : {}) }, x => {
    let t = ''; x.on('data', c => t += c); x.on('end', () => { let j = {}; try { j = JSON.parse(t); } catch (e) {} res({ kod: x.statusCode, j }); });
  });
  r.on('error', e => res({ kod: 0, j: { hata: e.message } })); if (d) r.write(d); r.end();
});
const hata = r => { const e = r.j && r.j.errors && r.j.errors[0]; return e ? e.code + ': ' + (e.detail || e.title) : (r.j && r.j.hata) || ''; };
(async () => {
  const b = await api('GET', '/v1/builds?filter%5Bapp%5D=' + appId + '&sort=-uploadedDate&limit=5&include=preReleaseVersion');
  if (b.kod !== 200) return console.log('[HATA] build listesi', b.kod, hata(b));
  const ver = {}; (b.j.included || []).forEach(i => ver[i.id] = i.attributes.version);
  const liste = b.j.data; console.log('Son build\'ler:');
  liste.forEach(x => console.log('  build', x.attributes.version, '(surum', ver[x.relationships.preReleaseVersion.data && x.relationships.preReleaseVersion.data.id] + ')', x.attributes.processingState, x.attributes.expired ? 'SURESI DOLMUS' : ''));
  const hedef = liste[0]; console.log('\nHedef: build', hedef.attributes.version);
  const g = await api('GET', '/v1/apps/' + appId + '/betaGroups?limit=50');
  if (g.kod !== 200) return console.log('[HATA] gruplar', g.kod, hata(g));
  for (const grp of g.j.data) {
    const a = grp.attributes;
    console.log('\nGrup:', a.name, '| internal:', a.isInternalGroup, '| tum build erisimi:', a.hasAccessToAllBuilds);
    if (!a.isInternalGroup) continue;
    const r = await api('POST', '/v1/betaGroups/' + grp.id + '/relationships/builds', { data: [{ type: 'builds', id: hedef.id }] });
    console.log(r.kod >= 200 && r.kod < 300 ? '  [TAMAM] build eklendi' : '  [HATA] HTTP ' + r.kod + ' ' + hata(r));
  }
  console.log('\nBitti. Telefonda TestFlight\'i ac, asagi cekip yenile.');
})();
