/**
 * apple-anahtar.bat'ın ortam değişkenlerini eas.json > submit > ios-yayin'e yazar.
 *
 * `eas submit` (ve `eas build --auto-submit`'in yükleme adımı) API anahtarını
 * ortam değişkeninden DEĞİL eas.json'dan okuyor; ascAppId yoksa da App Store
 * Connect'teki uygulamayı bulmak için Apple ID ve şifre istiyor. Bu betik
 * ikisini de dolduruyor. Yazılanlar kimlik bilgisi değil, yalnız adlar:
 * .p8'in YOLU, anahtar kimliği, yayıncı kimliği ve uygulama numarası.
 */
const fs = require('fs');
const path = require('path');

const kok = path.join(__dirname, '..');
const dosya = path.join(kok, 'eas.json');
const e = process.env;
if (!e.EXPO_ASC_API_KEY_PATH || !e.EXPO_ASC_KEY_ID) process.exit(0);

const eas = JSON.parse(fs.readFileSync(dosya, 'utf8'));
const ios = ((eas.submit = eas.submit || {})['ios-yayin'] = eas.submit['ios-yayin'] || {}).ios =
  eas.submit['ios-yayin'].ios || {};

ios.ascApiKeyPath = path.relative(kok, e.EXPO_ASC_API_KEY_PATH).split(path.sep).join('/');
ios.ascApiKeyId = e.EXPO_ASC_KEY_ID;
if (e.EXPO_ASC_ISSUER_ID) ios.ascApiKeyIssuerId = e.EXPO_ASC_ISSUER_ID;
if (e.ASC_APP_ID) ios.ascAppId = e.ASC_APP_ID;
if (e.EXPO_APPLE_TEAM_ID) ios.appleTeamId = e.EXPO_APPLE_TEAM_ID;

fs.writeFileSync(dosya, JSON.stringify(eas, null, 2) + '\n');
console.log('      eas.json: yukleme ayarlari yazildi' + (ios.ascAppId ? '' : ' (ASC_APP_ID bos!)'));
