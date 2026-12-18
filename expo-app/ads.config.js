// ============ REKLAM AYARLARI — AKSAM BURAYI DOLDUR ============
// 1) AdMob'da (HayalAI ile ayni hesap) Prizma icin YENI uygulama ekle (Android ve iOS ayri). HayalAI'nin kimliklerini kullanma.
// 2) Asagiya App ID ve reklam birimi ID'lerini yaz (Odullu + Gecis).
// 3) useTestAds:false yap, yayinla.bat ile build al (yerel.bat / eas-ios.bat bu dosyadan app.json'u kendisi gunceller)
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
