// apple-anahtar.bat'taki App Store Connect API anahtarini DOGRUDAN Apple'a sorar (Expo olmadan).
// Sifre/anahtar icerigi ekrana yazilmaz.
const fs = require('fs'), path = require('path'), https = require('https'), crypto = require('crypto');
const kok = path.join(__dirname, '..');
const bat = fs.readFileSync(path.join(kok, 'apple-anahtar.bat'), 'utf8').split(/\r?\n/);
const al = ad => { let v = ''; for (const s of bat) { const m = s.match(new RegExp('^\\s*set\\s+' + ad + '=(.*)$', 'i')); if (m) v = m[1].trim(); } return v; };
const keyId = al('EXPO_ASC_KEY_ID'), issuer = al('EXPO_ASC_ISSUER_ID'), appId = al('ASC_APP_ID');
let p8 = al('EXPO_ASC_API_KEY_PATH').replace(/%~dp0/gi, kok + path.sep).replace(/[\\/]/g, path.sep);
console.log('Key ID      :', keyId);
console.log('Issuer ID   :', issuer ? issuer.slice(0, 8) + '-...-' + issuer.slice(-4) + '  (uzunluk ' + issuer.length + ', 36 olmali)' : 'BOS!');
console.log('p8 dosyasi  :', p8, fs.existsSync(p8) ? '(var)' : '(YOK!)');
console.log('ASC_APP_ID  :', appId);
if (!fs.existsSync(p8)) { console.log('\n[HATA] .p8 dosyasi bulunamadi. Yolu kontrol et.'); process.exit(1); }
if (!p8.includes(keyId)) console.log('\n[UYARI] Key ID ile .p8 dosya adi uyusmuyor!');
const b64 = o => Buffer.from(JSON.stringify(o)).toString('base64url');
const iat = Math.floor(Date.now() / 1000);
const veri = b64({ alg: 'ES256', kid: keyId, typ: 'JWT' }) + '.' + b64({ iss: issuer, iat, exp: iat + 600, aud: 'appstoreconnect-v1' });
const imza = crypto.sign('sha256', Buffer.from(veri), { key: fs.readFileSync(p8, 'utf8'), dsaEncoding: 'ieee-p1363' }).toString('base64url');
const jwt = veri + '.' + imza;
const sor = (yol) => new Promise(res => {
  https.get({ host: 'api.appstoreconnect.apple.com', path: yol, headers: { Authorization: 'Bearer ' + jwt } }, r => {
    let d = ''; r.on('data', c => d += c); r.on('end', () => { let j = {}; try { j = JSON.parse(d); } catch (e) {} res({ kod: r.statusCode, j, date: r.headers.date }); });
  }).on('error', e => res({ kod: 0, j: { hata: e.message } }));
});
(async () => {
  const testler = [
    ['Uygulama listesi', '/v1/apps?limit=5'],
    ['Prizma uygulamasi', '/v1/apps/' + appId],
    ['Paket kimligi', '/v1/bundleIds?filter%5Bidentifier%5D=app.hayalai.prizma'],
    ['Sertifikalar (Admin gerekir)', '/v1/certificates?limit=1'],
  ];
  let hepsiTamam = true;
  for (const [ad, yol] of testler) {
    const r = await sor(yol);
    const ok = r.kod >= 200 && r.kod < 300;
    if (!ok) hepsiTamam = false;
    const e = r.j && r.j.errors && r.j.errors[0];
    console.log((ok ? '[TAMAM] ' : '[HATA ] ') + ad + '  -> HTTP ' + r.kod + (e ? '  ' + e.code + ': ' + e.detail : (r.j && r.j.hata ? '  ' + r.j.hata : '')));
    if (r.kod === 401 && r.date) console.log('        Apple saati: ' + r.date + '  |  senin saatin: ' + new Date().toUTCString());
  }
  console.log(hepsiTamam ? '\nANAHTAR SAGLAM. Sorun anahtarda degil.' : '\nANAHTARDA SORUN VAR. Yukaridaki satirlari oldugu gibi gonder.');
})();
