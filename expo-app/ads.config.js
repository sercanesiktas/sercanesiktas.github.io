// ============ REKLAM AYARLARI — AKSAM BURAYI DOLDUR ============
// 1) AdMob (admob.google.com) hesabinda uygulamayi ekle (Android ve iOS ayri).
// 2) Asagiya App ID ve reklam birimi ID'lerini yaz (Odullu + Gecis).
// 3) useTestAds:false yap, yeni build al:  eas build -p android  /  eas build -p ios
// Test ID'leri Google'in resmi test reklamlaridir; yayinlamadan once mutlaka useTestAds:false yap.
module.exports = {
  enabled: true,        // false: gercek reklam yok, oyundaki 3 sn'lik sahte sayac calisir
  useTestAds: true,     // true: Google test reklamlari (tiklayinca gelir kaybi/ban riski yok)
  android: {
    appId: 'ca-app-pub-3940256099942544~3347511713',          // TEST app id — kendininkini yaz
    rewarded: 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX',        // Odullu reklam birimi
    interstitial: 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX',    // Gecis reklami birimi
  },
  ios: {
    appId: 'ca-app-pub-3940256099942544~1458002511',           // TEST app id — kendininkini yaz
    rewarded: 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX',
    interstitial: 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX',
  },
};
