// iOS imza dosyalarini App Store Connect API anahtariyla (apple-anahtar.bat) uretir:
//   dagitim sertifikasi (.p12) + App Store imza profili (.mobileprovision) + credentials.json
// Boylece Expo Apple'a giris yapmak zorunda kalmaz (eas.json: credentialsSource=local).
const fs = require('fs'), path = require('path'), https = require('https'), crypto = require('crypto');
const forge = require('node-forge');
const kok = path.join(__dirname, '..');
const bat = fs.readFileSync(path.join(kok, 'apple-anahtar.bat'), 'utf8').split(/\r?\n/);
const al = ad => { let v = ''; for (const s of bat) { const m = s.match(new RegExp('^\\s*set\\s+' + ad + '=(.*)$', 'i')); if (m) v = m[1].trim(); } return v; };
const BUNDLE = require(path.join(kok, 'app.json')).expo.ios.bundleIdentifier;
const dir = path.join(kok, 'anahtarlar');
const f = { p12: path.join(dir, 'prizma-dagitim.p12'), prof: path.join(dir, 'prizma.mobileprovision'), pem: path.join(dir, 'prizma-dagitim-ozel.pem'), cred: path.join(kok, 'credentials.json') };

if (fs.existsSync(f.cred) && fs.existsSync(f.p12) && fs.existsSync(f.prof)) { console.log('Imza dosyalari zaten var (credentials.json). Yenilemek icin anahtarlar\\prizma-* ve credentials.json dosyalarini sil.'); process.exit(0); }

const keyId = al('EXPO_ASC_KEY_ID'), issuer = al('EXPO_ASC_ISSUER_ID');
const p8 = al('EXPO_ASC_API_KEY_PATH').replace(/%~dp0/gi, kok + path.sep).replace(/[\\/]/g, path.sep);
const b64 = o => Buffer.from(JSON.stringify(o)).toString('base64url');
const jwt = () => { const iat = Math.floor(Date.now() / 1000); const v = b64({ alg: 'ES256', kid: keyId, typ: 'JWT' }) + '.' + b64({ iss: issuer, iat, exp: iat + 600, aud: 'appstoreconnect-v1' }); return v + '.' + crypto.sign('sha256', Buffer.from(v), { key: fs.readFileSync(p8, 'utf8'), dsaEncoding: 'ieee-p1363' }).toString('base64url'); };
const api = (method, yol, govde) => new Promise((res, rej) => {
  const d = govde ? JSON.stringify(govde) : null;
  const r = https.request({ host: 'api.appstoreconnect.apple.com', path: yol, method, headers: Object.assign({ Authorization: 'Bearer ' + jwt() }, d ? { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(d) } : {}) }, x => {
    let s = ''; x.on('data', c => s += c); x.on('end', () => { let j = {}; try { j = JSON.parse(s); } catch (e) {} if (x.statusCode >= 300) { const e = j.errors && j.errors[0]; rej(new Error('HTTP ' + x.statusCode + ' ' + (e ? e.code + ': ' + (e.detail || e.title) : s.slice(0, 200)))); } else res(j); });
  });
  r.on('error', rej); if (d) r.write(d); r.end();
});

(async () => {
  fs.mkdirSync(dir, { recursive: true });
  console.log('[1/5] ozel anahtar ve sertifika istegi (CSR) uretiliyor...');
  const { privateKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
  const pem = privateKey.export({ type: 'pkcs1', format: 'pem' });
  const fk = forge.pki.privateKeyFromPem(pem);
  const csr = forge.pki.createCertificationRequest();
  csr.publicKey = forge.pki.setRsaPublicKey(fk.n, fk.e);
  csr.setSubject([{ name: 'commonName', value: 'Prizma Distribution' }, { name: 'countryName', value: 'TR' }]);
  csr.sign(fk, forge.md.sha256.create());
  const csrPem = forge.pki.certificationRequestToPem(csr);

  console.log('[2/5] Apple\'dan dagitim sertifikasi aliniyor...');
  let cert;
  try {
    cert = await api('POST', '/v1/certificates', { data: { type: 'certificates', attributes: { certificateType: 'IOS_DISTRIBUTION', csrContent: csrPem } } });
  } catch (e) {
    console.error('\n[HATA] Sertifika olusturulamadi: ' + e.message);
    if (/limit|maximum|already/i.test(e.message)) console.error('Apple\'da en fazla 2-3 dagitim sertifikasi olur. developer.apple.com > Certificates bolumunden kullanilmayan eskiyi (Revoke) sil, tekrar calistir. HayalAI\'nin sertifikasini SILME.');
    process.exit(1);
  }
  const certId = cert.data.id;
  const der = forge.util.decode64(cert.data.attributes.certificateContent);
  const fc = forge.pki.certificateFromAsn1(forge.asn1.fromDer(der));

  console.log('[3/5] .p12 dosyasi yaziliyor...');
  const sifre = crypto.randomBytes(12).toString('hex');
  const p12 = forge.pkcs12.toPkcs12Asn1(fk, [fc], sifre, { algorithm: '3des', friendlyName: 'Prizma Distribution' });
  fs.writeFileSync(f.p12, Buffer.from(forge.asn1.toDer(p12).getBytes(), 'binary'));
  fs.writeFileSync(f.pem, pem);

  console.log('[4/5] paket kimligi (' + BUNDLE + ') bulunuyor ve imza profili olusturuluyor...');
  const b = await api('GET', '/v1/bundleIds?filter%5Bidentifier%5D=' + encodeURIComponent(BUNDLE));
  const bid = (b.data || []).find(x => x.attributes.identifier === BUNDLE);
  if (!bid) { console.error('[HATA] Paket kimligi Apple\'da bulunamadi: ' + BUNDLE); process.exit(1); }
  const prof = await api('POST', '/v1/profiles', { data: { type: 'profiles', attributes: { name: 'Prizma App Store ' + new Date().toISOString().slice(0, 10), profileType: 'IOS_APP_STORE' }, relationships: { bundleId: { data: { type: 'bundleIds', id: bid.id } }, certificates: { data: [{ type: 'certificates', id: certId }] } } } });
  fs.writeFileSync(f.prof, Buffer.from(prof.data.attributes.profileContent, 'base64'));

  console.log('[5/5] credentials.json ve eas.json ayarlaniyor...');
  fs.writeFileSync(f.cred, JSON.stringify({ ios: { provisioningProfilePath: 'anahtarlar/prizma.mobileprovision', distributionCertificate: { path: 'anahtarlar/prizma-dagitim.p12', password: sifre } } }, null, 2) + '\n');
  const ef = path.join(kok, 'eas.json'); const eas = JSON.parse(fs.readFileSync(ef, 'utf8'));
  eas.build['ios-yayin'].credentialsSource = 'local';
  fs.writeFileSync(ef, JSON.stringify(eas, null, 2) + '\n');
  console.log('\nTAMAM. Sertifika ve profil hazir. Simdi eas-ios.bat calistir.');
  console.log('anahtarlar\\ klasorunu (p12, p8, credentials.json) YEDEKLE, kimseyle paylasma.');
})().catch(e => { console.error('\n[HATA] ' + e.message); process.exit(1); });
