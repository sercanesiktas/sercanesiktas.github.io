// ads.config.js -> app.json: AdMob UYGULAMA kimliklerini iki yere yazar
// (expo.plugins icindeki eklenti ayari + ust duzey "react-native-google-mobile-ads" anahtari;
// kutuphanenin gradle betigi ikincisine bakiyor). Boylece kimlik tek yerde (ads.config.js) durur.
const fs = require('fs'), path = require('path');
const ads = require('../ads.config');
const f = path.join(__dirname, '..', 'app.json');
const app = JSON.parse(fs.readFileSync(f, 'utf8'));
const bos = v => !v || /X{4}/.test(v);
if (ads.enabled && !ads.useTestAds) {
  const eksik = [ads.android.appId, ads.android.rewarded, ads.android.interstitial, ads.ios.appId, ads.ios.rewarded, ads.ios.interstitial].some(bos);
  if (eksik) {
    console.error('\n[HATA] ads.config.js: useTestAds=false ama bazi reklam kimlikleri bos/ornek (XXXX).\n       Hepsini doldur ya da useTestAds:true birak.\n');
    process.exit(1);
  }
}
const sdk = ['react-native-google-mobile-ads', { androidAppId: ads.android.appId, iosAppId: ads.ios.appId, userTrackingUsageDescription: 'Sana daha ilgili reklamlar göstermek için kullanılıyor. İzin vermezsen de reklamlar görünür, yalnızca kişiselleştirilmez.' }];
const pl = app.expo.plugins || (app.expo.plugins = []);
const k = pl.findIndex(p => Array.isArray(p) && p[0] === sdk[0]);
if (k >= 0) pl[k] = sdk; else pl.push(sdk);
app['react-native-google-mobile-ads'] = { android_app_id: ads.android.appId, ios_app_id: ads.ios.appId };
fs.writeFileSync(f, JSON.stringify(app, null, 2) + '\n');
console.log('      reklam kimlikleri app.json\'a yazildi (' + (ads.useTestAds ? 'TEST reklamlari' : 'GERCEK reklamlar') + ')');
